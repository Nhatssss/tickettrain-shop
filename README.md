# Hệ thống bán vé tàu hỏa

Web đặt vé tàu hỏa tuyến Bắc — Nam, xây bằng **ASP.NET Core MVC 8** + **ADO.NET thuần** (không ORM, không EF) trên **SQL Server**.

**Demo:** <http://tickettrain-shop.somee.com/>

---

## Chức năng

### Khách hàng

| Nhóm | Chi tiết |
|---|---|
| Tìm chuyến | Chọn ga đi / ga đến / ngày, xem giờ tàu và số chỗ trống |
| Chọn chỗ | Sơ đồ từng toa, trạng thái trống / đang giữ / đã bán; giữ chỗ **15 phút** |
| Giá vé | Tự tính theo loại toa, loại hành khách (người lớn, trẻ em, sinh viên, cao tuổi) |
| Mã giảm giá | Nhập coupon, kiểm tra hạn dùng và số lượt còn lại |
| Thanh toán | Ví điện tử / QR (QRCoder), sinh vé điện tử kèm mã QR soát vé |
| Hoàn vé | Theo mốc thời gian: ≥72h hoàn 100%, ≥24h 90%, ≥6h 80%, còn lại 70% |
| Tài khoản | Đăng ký, đăng nhập (cookie auth), xem lịch sử vé, hủy vé |
| Thông báo | Chuông thông báo real-time (SignalR) khi chuyến bị hoãn/hủy |

### Quản trị (`/quan-tri`, role `admin`)

- **Dashboard**: doanh thu, số vé, tỷ lệ lấp đầy
- **Chuyến tàu**: danh sách, hoãn chuyến (badge cam "Hoãn X phút"), hủy chuyến
- **Đơn hàng**: lọc theo trạng thái + tìm theo mã đơn / email / SĐT, xuất CSV
- **Người dùng**: tìm theo họ tên / email / SĐT, xuất CSV
- **Bảng giá**: lọc theo ga đi / ga đến / loại toa, xuất CSV
- **Mã giảm giá**, **thông báo**

Khi **hủy chuyến**: hoàn 100% tiền tự động (phí = 0) và tặng mỗi khách bị ảnh hưởng một mã `GIFF555` (giảm 10%).

CSV xuất kèm **BOM UTF-8** nên mở bằng Excel không lỗi font tiếng Việt.

---

## Công nghệ

| Thành phần | Lựa chọn |
|---|---|
| Runtime | .NET 8 (`net8.0`) |
| Web | ASP.NET Core MVC + Razor Views |
| Truy cập dữ liệu | ADO.NET thuần (`Microsoft.Data.SqlClient`) |
| CSDL | SQL Server / LocalDB (`MSSQLLocalDB`) |
| Mật khẩu | BCrypt.Net-Next (cost 12) |
| QR | QRCoder |
| Real-time | SignalR |
| Giao diện | CSS thuần, 4 màu chủ đạo `#1A73E8` `#E53935` `#2E7D32` `#FB8C00` |

Kiến trúc: **Controller → Service → Repository → DB**. Không dùng ORM.

---

## Cấu trúc repository

```
he_thong_ban_ve_tau/
├── TrainTicketWeb/                  # Project chính
│   ├── Controllers/                 # Home, Account, Booking, QuanTri, Notification
│   ├── Services/                    # Nghiệp vụ
│   ├── Repositories/                # Truy vấn ADO.NET
│   ├── Models/                      # Thực thể
│   ├── ViewModels/
│   ├── Views/                       # Razor
│   ├── Areas/
│   ├── Data/                        # Db.cs + script SQL nâng cấp
│   ├── Hubs/                        # SignalR
│   ├── Filters/                     # Action filters
│   ├── wwwroot/                     # CSS, JS, ảnh, thư viện
│   └── appsettings.json             # Chuỗi kết nối LocalDB
├── tao_csdl_ban_ve_tau.sql          # Tạo toàn bộ CSDL + dữ liệu mẫu
└── README.md
```

---

## Cơ sở dữ liệu

Script `tao_csdl_ban_ve_tau.sql` tạo **18 bảng**:

`users`, `stations`, `routes`, `route_stations`, `trains`, `coach_types`, `coaches`,
`seats`, `trips`, `trip_stops`, `fares`, `passenger_types`, `bookings`, `tickets`,
`payments`, `refunds`, `coupons`, `notifications`

Script nâng cấp nằm trong `TrainTicketWeb/Data/`:

| File | Nội dung |
|---|---|
| `nang_cap_magiamgia_hoan_chuyen.sql` | Bảng `coupons` + cột giảm giá/hoàn tiền |
| `nang_cap_thongbao.sql` | Bảng `notifications` |
| `sinh_chuyen_tuong_lai.sql` | Sinh chuyến cho các ngày sắp tới |
| `don_dep_kim_thu.sql` | Dọn dữ liệu rác |

### Tạo CSDL

Chạy lần lượt script gốc và các script nâng cấp (đều idempotent, chạy lại an toàn):

```powershell
sqlcmd -S "(localdb)\MSSQLLocalDB" -i tao_csdl_ban_ve_tau.sql
sqlcmd -S "(localdb)\MSSQLLocalDB" -d TrainTicketDB -i TrainTicketWeb\Data\nang_cap_magiamgia_hoan_chuyen.sql
sqlcmd -S "(localdb)\MSSQLLocalDB" -d TrainTicketDB -i TrainTicketWeb\Data\nang_cap_thongbao.sql
sqlcmd -S "(localdb)\MSSQLLocalDB" -d TrainTicketDB -i TrainTicketWeb\Data\sinh_chuyen_tuong_lai.sql
```

> Bỏ qua bước nâng cấp sẽ lỗi `Invalid column name 'delay_minutes'` ở trang tìm chuyến
> (thiếu `trips.delay_minutes`) và thiếu bảng `notifications` ở trang thông báo.

File SQL lưu bằng **UTF-8 kèm BOM** để `sqlcmd` đọc đúng tiếng Việt.

---

## Chạy local

```powershell
dotnet restore
dotnet run --project TrainTicketWeb\TrainTicketWeb.csproj
```

Mặc định: <http://localhost:5025>

Chuỗi kết nối trong `TrainTicketWeb/appsettings.json`:

```
Server=(LocalDB)\MSSQLLocalDB;Database=TrainTicketDB;Trusted_Connection=True;MultipleActiveResultSets=true;TrustServerCertificate=True
```

### Tài khoản mẫu

| Vai trò | Email |
|---|---|
| Quản trị | `admin@example.com` |
| Khách | `khach@example.com` |

Mật khẩu lưu dạng BCrypt trong script seed. Nếu cần đổi, sinh hash mới rồi cập nhật cột `password_hash`.

---

## Triển khai (IIS / hosting dùng chung)

1. Publish 32-bit self-contained (hosting Somee chạy app pool 32-bit):

```powershell
dotnet publish TrainTicketWeb\TrainTicketWeb.csproj -c Release -r win-x86 --self-contained true `
  -o deploy_somee\publish_x86 -p:DebugType=none -p:GenerateDocumentationFile=false
```

2. `web.config` dùng `hostingModel="outofprocess"` + `ASPNETCORE_ENVIRONMENT=Production`.
3. Điền chuỗi kết nối thật vào `appsettings.Production.json`.
4. Upload toàn bộ nội dung thư mục publish lên site, kiểm tra `/Health`.

---

## Lưu ý kỹ thuật

- **Route tham số nguyên**: action nhận `bookingId` / `ticketId` phải có `[Route(".../{id:int}")]`, nếu không model binding trả 0 và request bị chuyển hướng.
- **Mã ga**: bản seed dùng `HAN/VIN/HUE/DAD/NTR/SGN`, bản đang chạy trên Somee dùng `HN/VIN/HUE/DN/NT/SG`. View trang chủ chấp nhận **cả hai** bộ mã và dự phòng theo tên ga.
- **Ảnh ga**: `wwwroot/images/station-*.jpg`, 520×700, đúng nhà ga tương ứng.

---

## Phạm vi

Đồ án học phần — chỉ dùng cho mục đích học tập và thử nghiệm cục bộ.

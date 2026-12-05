SET NOCOUNT ON;
SET XACT_ABORT ON;

/* Sinh chuyến cho 30 ngày kể từ hôm nay, dựa trên chuyến mới nhất của mỗi tàu.
   An toàn: chỉ thêm chuyến chưa tồn tại, không xóa dữ liệu cũ. */
DECLARE @start DATE = CAST(SYSDATETIME() AS DATE);
DECLARE @end   DATE = DATEADD(DAY, 30, @start);

DECLARE @src INT, @train INT, @base DATE, @d DATE, @newId INT;

DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT tr.trip_id, tr.train_id, tr.departure_date
    FROM trips tr
    JOIN (SELECT train_id, MAX(departure_date) AS md
          FROM trips GROUP BY train_id) m
      ON m.train_id = tr.train_id AND m.md = tr.departure_date
    ORDER BY tr.train_id;

OPEN cur;
FETCH NEXT FROM cur INTO @src, @train, @base;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = @start;
    WHILE @d <= @end
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM trips WHERE train_id = @train AND departure_date = @d)
        BEGIN
            INSERT INTO trips (train_id, departure_date, [status])
            VALUES (@train, @d, 'scheduled');
            SET @newId = SCOPE_IDENTITY();

            INSERT INTO trip_stops (trip_id, station_id, stop_order, arrival_time, departure_time)
            SELECT @newId, station_id, stop_order,
                   CASE WHEN arrival_time IS NULL THEN NULL
                        ELSE DATEADD(DAY, DATEDIFF(DAY, @base, @d), arrival_time) END,
                   CASE WHEN departure_time IS NULL THEN NULL
                        ELSE DATEADD(DAY, DATEDIFF(DAY, @base, @d), departure_time) END
            FROM trip_stops
            WHERE trip_id = @src;
        END
        SET @d = DATEADD(DAY, 1, @d);
    END
    FETCH NEXT FROM cur INTO @src, @train, @base;
END
CLOSE cur;
DEALLOCATE cur;

SELECT COUNT(*) AS trips_30d,
       CONVERT(varchar(10), MIN(departure_date), 120) AS min_d,
       CONVERT(varchar(10), MAX(departure_date), 120) AS max_d
FROM trips
WHERE departure_date >= @start AND departure_date <= @end;

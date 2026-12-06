USE GymBooking;
GO

DECLARE @MemberID  INT;
DECLARE @SessionID INT;
DECLARE @BookingID INT;

-- 找一位有效會員
SELECT TOP 1 @MemberID = MemberID
FROM dbo.Member
WHERE IsActive = 1
ORDER BY MemberID;

-- 找一個 Open 的梯次
SELECT TOP 1 @SessionID = SessionID
FROM dbo.ClassSession
WHERE Status = 'Open'
ORDER BY StartTime;

BEGIN TRY
    BEGIN TRAN;   -- ★ 交易開始

    -------------------------------------------------
    -- 1) 檢查梯次是否存在、是否開放
    -------------------------------------------------
    IF NOT EXISTS (
        SELECT 1 FROM dbo.ClassSession
        WHERE SessionID = @SessionID
          AND Status = 'Open'
    )
        THROW 60001, N'課程梯次不存在或未開放。', 1;

    -------------------------------------------------
    -- 2) 檢查名額（這裡示範用 XLOCK 鎖住該筆，避免同時超賣）
    -------------------------------------------------
    DECLARE @Capacity INT, @Taken INT;

    SELECT @Capacity = cs.Capacity
    FROM dbo.ClassSession cs WITH (UPDLOCK, ROWLOCK)  -- ★ 取得更新鎖/列鎖
    WHERE cs.SessionID = @SessionID;

    SELECT @Taken = COUNT(*)
    FROM dbo.Booking b WITH (READCOMMITTEDLOCK)
    WHERE b.SessionID = @SessionID
      AND b.Status IN ('Active','CheckedIn');

    IF @Taken >= @Capacity
        THROW 60002, N'名額已滿，無法預約。', 1;

    -------------------------------------------------
    -- 3) 寫入 Booking（此處會對新列取得 X 鎖）
    -------------------------------------------------
    INSERT INTO dbo.Booking (SessionID, MemberID, BookedAt, Status, CheckInAt)
    VALUES (@SessionID, @MemberID, SYSDATETIME(), 'Active', NULL);

    SET @BookingID = SCOPE_IDENTITY();

    -------------------------------------------------
    -- 4) 若以上都成功 → 提交交易
    -------------------------------------------------
    COMMIT TRAN;   -- ★ 成功提交
    PRINT N'預約成功，BookingID = ' + CAST(@BookingID AS NVARCHAR(20));
END TRY
BEGIN CATCH
    -------------------------------------------------
    -- 5) 任一步失敗 → 回復資料
    -------------------------------------------------
    IF XACT_STATE() <> 0
        ROLLBACK TRAN;  -- ★ 回滾交易

    DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
    DECLARE @ErrNo  INT = ERROR_NUMBER();
    PRINT N'預約失敗，錯誤編號：' + CAST(@ErrNo AS NVARCHAR(10))
          + N'，訊息：' + @ErrMsg;
END CATCH;


-- Session A
USE GymBooking;
GO

BEGIN TRAN;

-- 假設有一筆 BookingID = 101，先看原始狀態
SELECT BookingID, Status
FROM dbo.Booking
WHERE BookingID = 101;

-- 將狀態改成 Cancelled，但先不要 COMMIT
UPDATE dbo.Booking
SET Status = 'Cancelled'
WHERE BookingID = 101;

-- 再查一次（在 Session A 自己看得到改成 Cancelled）
SELECT BookingID, Status
FROM dbo.Booking
WHERE BookingID = 101;

-- 此時先停在這裡，不要 COMMIT / ROLLBACK

-- Session B
USE GymBooking;
GO

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;   -- ★ 允許讀未提交資料

SELECT BookingID, Status
FROM dbo.Booking
WHERE BookingID = 101;


-- Session B
USE GymBooking;
GO

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;  -- 預設

SELECT BookingID, Status
FROM dbo.Booking
WHERE BookingID = 101;


-- Session A
USE GymBooking;
GO

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN TRAN;

-- 查詢目前 Open 梯次的數量
SELECT COUNT(*) AS OpenSessionCount
FROM dbo.ClassSession
WHERE Status = 'Open';

-- 不先 COMMIT，停在這裡

-- Session B
USE GymBooking;
GO

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;  -- 這裡不用特別改

DECLARE @ClassID   INT = (SELECT TOP 1 ClassID FROM dbo.Class ORDER BY ClassID);
DECLARE @TrainerID INT = (SELECT TOP 1 StaffID FROM dbo.Staff WHERE Role = 'Trainer');
DECLARE @RoomID    INT = (SELECT TOP 1 RoomID  FROM dbo.Room);

INSERT INTO dbo.ClassSession (ClassID, TrainerID, RoomID, StartTime, Capacity, Status)
VALUES (@ClassID, @TrainerID, @RoomID, DATEADD(DAY, 1, SYSDATETIME()), 20, 'Open');

-- Session A
COMMIT TRAN;

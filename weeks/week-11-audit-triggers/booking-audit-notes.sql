USE GymBooking;
GO
--範例1
CREATE OR ALTER TRIGGER trg_Booking_InsertAudit
ON Booking
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO BookingAudit('BookingID', 'MemberID', 'SessionID', 'Action', 'OldStatus', 'NewStatus')
    SELECT
        i.BookingID,
        i.MemberID,
        i.SessionID,
        'INSERT',
        NULL,              -- 新增沒有舊狀態
        i.Status
    FROM inserted i;
END
GO
USE GymBooking;
GO

SELECT
    t.name AS TriggerName,
    t.is_disabled
FROM sys.triggers t
WHERE t.name LIKE '%Booking%';
ENABLE TRIGGER trg_Booking_InsertAudit ON dbo.Booking;
ENABLE TRIGGER trg_Booking_StatusAudit ON dbo.Booking;

SELECT
    t.name AS TriggerName,
    t.is_disabled
FROM sys.triggers t
WHERE t.parent_id = OBJECT_ID('dbo.Booking');


USE GymBooking;
GO
--EX1_test
DECLARE @SessionID INT;
DECLARE @MemberID  INT;

-- 找一個真的存在而且狀態為 Open 的梯次
SELECT TOP 1 @SessionID = SessionID
FROM dbo.ClassSession
WHERE Status = 'Open'
ORDER BY StartTime;

-- 找一位有效會員
SELECT TOP 1 @MemberID = MemberID
FROM dbo.Member
WHERE IsActive = 1
ORDER BY MemberID;

-- 確認一下抓到誰（可看結果）
SELECT @SessionID AS SessionID, @MemberID AS MemberID;

-- 用這兩個 ID 來插入一筆預約（會觸發 AFTER INSERT Trigger）
INSERT INTO dbo.Booking (SessionID, MemberID, BookedAt, Status, CheckInAt)
VALUES (@SessionID, @MemberID, SYSDATETIME(), 'Active', NULL);

-- 看 Booking
SELECT * FROM dbo.Booking;

-- 看 BookingAudit（這裡應該要出現一筆 Action = 'INSERT'）
SELECT TOP 5 * FROM dbo.BookingAudit ORDER BY AuditID DESC;

USE GymBooking;
GO

DECLARE @SessionID INT;
DECLARE @MemberID  INT;

;WITH Candidate AS (
    SELECT
        s.SessionID,
        m.MemberID
    FROM dbo.ClassSession s
    CROSS JOIN dbo.Member m
    WHERE
        s.Status = 'Open'        -- 只選開放中的梯次
        AND m.IsActive = 1       -- 只選有效會員
        AND NOT EXISTS (         -- ★ 確保這組會員+梯次「原本沒有預約」
            SELECT 1
            FROM dbo.Booking b
            WHERE b.SessionID = s.SessionID
              AND b.MemberID  = m.MemberID
              AND b.Status IN ('Active', 'CheckedIn')
        )
)
SELECT TOP 1
    @SessionID = SessionID,
    @MemberID  = MemberID
FROM Candidate
ORDER BY NEWID();                -- ★ 隨機挑一組

IF @SessionID IS NULL OR @MemberID IS NULL
BEGIN
    PRINT N'目前沒有任何尚未預約的「會員 x 開課梯次」組合可供插入。';
END
ELSE
BEGIN
    -- 插入一筆隨機且原本不存在的預約
    INSERT INTO dbo.Booking (SessionID, MemberID, BookedAt, Status, CheckInAt)
    VALUES (@SessionID, @MemberID, SYSDATETIME(), 'Active', NULL);

    PRINT N'已隨機插入一筆新預約：';
    SELECT @SessionID AS SessionID, @MemberID AS MemberID;

    -- 看最新預約
    SELECT TOP 5 *
    FROM dbo.Booking
    ORDER BY BookingID DESC;

    -- 看對應的稽核紀錄（會觸發 INSERT Trigger）
    SELECT TOP 5 *
    FROM dbo.BookingAudit
    ORDER BY AuditID DESC;
END;

--EX2_test
UPDATE dbo.Booking
SET Status = 'Cancelled'
WHERE BookingID = 33;
SELECT TOP 5 *
FROM dbo.BookingAudit
ORDER BY AuditID DESC;

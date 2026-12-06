
/* =====================================================
   GymBooking - 2 UDFs + 1 Stored Procedure (T-SQL / MSSQL)
   =====================================================
   Objects:
     1) dbo.fn_SessionRemaining(@SessionID INT) RETURNS INT
     2) dbo.fn_CanMemberBook(@MemberID INT, @SessionID INT) RETURNS BIT
     3) dbo.usp_BookIfAvailable(@MemberID INT, @SessionID INT, @BookingID INT OUTPUT)
*/

USE GymBooking;
GO

/* 1) 剩餘名額：Capacity - 已預約(Active/CheckedIn) */
CREATE OR ALTER FUNCTION dbo.fn_SessionRemaining(@SessionID INT)
RETURNS INT
AS
BEGIN
    DECLARE @remaining INT;

    IF NOT EXISTS (SELECT 1 FROM dbo.ClassSession WHERE SessionID = @SessionID)
        RETURN NULL;  -- 不存在時回傳 NULL

    DECLARE @cap INT = (SELECT Capacity FROM dbo.ClassSession WHERE SessionID = @SessionID);
    DECLARE @taken INT = (
        SELECT COUNT(*)
        FROM dbo.Booking
        WHERE SessionID = @SessionID
          AND Status IN ('Active','CheckedIn')
    );

    SET @remaining = @cap - @taken;
    RETURN @remaining;
END;
GO

/* 2) 是否可預約：綜合檢查 (Open、未重複、名額足夠、會員有效) */
CREATE OR ALTER FUNCTION dbo.fn_CanMemberBook(@MemberID INT, @SessionID INT)
RETURNS BIT
AS
BEGIN
    -- 會員有效？
    IF NOT EXISTS (SELECT 1 FROM dbo.Member WHERE MemberID = @MemberID AND IsActive = 1)
        RETURN 0;

    -- 梯次存在且開放？
    IF NOT EXISTS (SELECT 1 FROM dbo.ClassSession WHERE SessionID = @SessionID AND Status = 'Open')
        RETURN 0;

    -- 已經預約過(Active/CheckedIn)？
    IF EXISTS (
        SELECT 1
        FROM dbo.Booking
        WHERE SessionID = @SessionID
          AND MemberID  = @MemberID
          AND Status IN ('Active','CheckedIn')
    )
        RETURN 0;

    -- 名額足夠？
    DECLARE @rem INT = dbo.fn_SessionRemaining(@SessionID);
    IF @rem IS NULL OR @rem <= 0
        RETURN 0;

    RETURN 1;
END;
GO

/* 3) 若可預約就自動下單（包裝版）：成功回傳新 BookingID */
CREATE OR ALTER PROCEDURE dbo.usp_BookIfAvailable
    @MemberID  INT,
    @SessionID INT,
    @BookingID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF dbo.fn_CanMemberBook(@MemberID, @SessionID) = 0
            THROW 51001, N'不可預約（會員/梯次/名額/重複條件不符）。', 1;

        BEGIN TRAN;
            INSERT INTO dbo.Booking(SessionID, MemberID, BookedAt, Status, CheckInAt)
            VALUES (@SessionID, @MemberID, SYSDATETIME(), 'Active', NULL);
            SET @BookingID = SCOPE_IDENTITY();
        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRAN;
        DECLARE @msg NVARCHAR(4000) = ERROR_MESSAGE(), @num INT = ERROR_NUMBER(), @sev INT = ERROR_SEVERITY(), @st INT = ERROR_STATE();
        THROW @num, @msg, @st;
    END CATCH
END;
GO

/* ================== 使用範例 ==================

-- A) 在 SELECT 中使用 fn_SessionRemaining：
SELECT cs.SessionID, c.Title, cs.StartTime,
       dbo.fn_SessionRemaining(cs.SessionID) AS Remaining
FROM dbo.ClassSession cs
JOIN dbo.Class c ON c.ClassID = cs.ClassID
ORDER BY cs.StartTime;

-- B) 在 SELECT 中批量評估會員是否可預約（fn_CanMemberBook）：
--    這裡示範用某位會員評估所有 Open 梯次
DECLARE @MemberID INT = (SELECT TOP 1 MemberID FROM dbo.Member WHERE IsActive=1 ORDER BY MemberID);
SELECT cs.SessionID, c.Title, cs.StartTime,
       dbo.fn_CanMemberBook(@MemberID, cs.SessionID) AS CanBook
FROM dbo.ClassSession cs
JOIN dbo.Class c ON c.ClassID = cs.ClassID
WHERE cs.Status='Open'
ORDER BY cs.StartTime;

-- C) 用預存程序 + 函數（若可預約則下單）
DECLARE @Bid INT, @AnyMember INT, @AnySession INT;
SELECT TOP 1 @AnyMember = MemberID FROM dbo.Member WHERE IsActive=1 ORDER BY MemberID;
SELECT TOP 1 @AnySession = SessionID FROM dbo.ClassSession WHERE Status='Open' ORDER BY StartTime;
EXEC dbo.usp_BookIfAvailable @MemberID=@AnyMember, @SessionID=@AnySession, @BookingID=@Bid OUTPUT;
SELECT @Bid AS NewBookingID;

*/
SELECT cs.SessionID, c.Title, cs.StartTime,
       dbo.fn_SessionRemaining(cs.SessionID) AS Remaining
FROM dbo.ClassSession cs
JOIN dbo.Class c ON c.ClassID = cs.ClassID
ORDER BY cs.StartTime;


DECLARE @MemberID INT = (SELECT TOP 1 MemberID FROM dbo.Member WHERE IsActive=1 ORDER BY MemberID);

SELECT cs.SessionID, c.Title, cs.StartTime,
       dbo.fn_CanMemberBook(@MemberID, cs.SessionID) AS CanBook
FROM dbo.ClassSession cs
JOIN dbo.Class c ON c.ClassID = cs.ClassID
WHERE cs.Status='Open'
ORDER BY cs.StartTime;

GO

USE GymBooking;

DECLARE @MemberID INT, @SessionID INT, @BookingID INT;

-- 挑一位有效會員
SELECT TOP 1 @MemberID = MemberID
FROM dbo.Member
WHERE IsActive = 1
ORDER BY MemberID;

-- 挑一個：Open、尚有剩餘名額、且該會員尚未預約的梯次
SELECT TOP 1 @SessionID = cs.SessionID
FROM dbo.ClassSession cs
WHERE cs.Status = 'Open'
  AND dbo.fn_SessionRemaining(cs.SessionID) > 0
  AND dbo.fn_CanMemberBook(@MemberID, cs.SessionID) = 1
ORDER BY cs.StartTime;

SELECT @MemberID AS MemberID, @SessionID AS SessionID,
       dbo.fn_CanMemberBook(@MemberID, @SessionID) AS CanBookBefore;

EXEC dbo.usp_BookIfAvailable
     @MemberID=@MemberID,
     @SessionID=@SessionID,
     @BookingID=@BookingID OUTPUT;

SELECT '預約成功' AS Msg,
       @BookingID AS NewBookingID,
       @MemberID  AS MemberID,
       @SessionID AS SessionID;

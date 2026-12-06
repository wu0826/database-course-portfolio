CREATE OR ALTER PROCEDURE dbo.usp_GetMemberAgenda
    @MemberID  INT,
    @StartDate DATETIME2(0) = NULL,
    @EndDate   DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- 預設查詢：今天 ~ 未來 30 天
    IF @StartDate IS NULL SET @StartDate = CONVERT(DATETIME2(0), SYSUTCDATETIME());
    IF @EndDate   IS NULL SET @EndDate   = DATEADD(DAY, 30, @StartDate);

    ;WITH S AS (
        SELECT
            cs.SessionID,
            cs.StartTime,
            cs.Capacity,
            cs.Status AS SessionStatus,
            c.Title,
            c.DurationMin,
            stf.FullName AS TrainerName,
            r.RoomName,
            (SELECT COUNT(*)
             FROM dbo.Booking b2
             WHERE b2.SessionID = cs.SessionID
               AND b2.Status IN ('Active','CheckedIn')) AS Taken
        FROM dbo.ClassSession cs
        JOIN dbo.Class  c   ON c.ClassID  = cs.ClassID
        JOIN dbo.Staff  stf ON stf.StaffID = cs.TrainerID
        JOIN dbo.Room   r   ON r.RoomID   = cs.RoomID
        WHERE cs.StartTime >= @StartDate AND cs.StartTime < @EndDate
    )
    SELECT
        b.BookingID,
        b.Status           AS BookingStatus,
        S.SessionID,
        S.Title,
        S.TrainerName,
        S.RoomName,
        S.StartTime,
        S.DurationMin,
        S.SessionStatus,
        S.Taken,
        S.Capacity,
        (S.Capacity - S.Taken) AS Remaining
    FROM dbo.Booking b
    JOIN S ON S.SessionID = b.SessionID
    WHERE b.MemberID = @MemberID
    ORDER BY S.StartTime;
END
GO


--EX
-- 取得會員 1 未來 14 天的行程
EXEC dbo.usp_GetMemberAgenda
     @MemberID  = 1,
     @StartDate = '2025-11-10 00:00:00',
     @EndDate   = '2025-11-24 23:59:59';

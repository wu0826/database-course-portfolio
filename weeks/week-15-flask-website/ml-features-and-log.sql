USE GymBooking;
GO

CREATE OR ALTER VIEW dbo.vw_ML_BookingCancel_Features
AS
WITH MemberStats AS (
    SELECT
        MemberID,
        COUNT(*) AS TotalBookings,
        CAST(SUM(CASE WHEN Status = 'Cancelled' THEN 1 ELSE 0 END) AS float)
        / NULLIF(CAST(COUNT(*) AS float),0) AS CancelRate
    FROM dbo.Booking
    GROUP BY MemberID
)
SELECT
    b.BookingID,
    CASE WHEN b.Status = 'Cancelled' THEN 1 ELSE 0 END AS IsCancelled,
    COALESCE(ms.TotalBookings, 0) AS MemberBookingCount,
    COALESCE(ms.CancelRate, 0)    AS MemberCancelRate,
    DATEDIFF(DAY, b.BookedAt, cs.StartTime) AS DaysBeforeClass,
    DATEPART(WEEKDAY, cs.StartTime)         AS Weekday,
    CASE c.Difficulty
        WHEN 'Beginner' THEN 1
        WHEN 'Intermediate' THEN 2
        WHEN 'Advanced' THEN 3
        ELSE 0
    END AS ClassDifficulty,
    cs.Capacity AS SessionCapacity
FROM dbo.Booking b
JOIN dbo.ClassSession cs ON b.SessionID = cs.SessionID
JOIN dbo.Class c ON cs.ClassID = c.ClassID
LEFT JOIN MemberStats ms ON b.MemberID = ms.MemberID
WHERE b.Status IN ('Active','Cancelled','CheckedIn')
  AND b.BookedAt IS NOT NULL
  AND cs.StartTime IS NOT NULL;
GO

IF OBJECT_ID('dbo.MLPredictionLog','U') IS NULL
BEGIN
    CREATE TABLE dbo.MLPredictionLog(
        LogID INT IDENTITY(1,1) PRIMARY KEY,
        CreatedAt DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        MemberBookingCount INT NOT NULL,
        MemberCancelRate FLOAT NOT NULL,
        DaysBeforeClass INT NOT NULL,
        Weekday INT NOT NULL,
        ClassDifficulty INT NOT NULL,
        SessionCapacity INT NOT NULL,
        PCancel FLOAT NOT NULL,
        PredCancelled BIT NOT NULL
    );
END
GO

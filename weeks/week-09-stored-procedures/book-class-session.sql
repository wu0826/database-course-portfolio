CREATE OR ALTER PROCEDURE dbo.usp_BookClassSession
    @MemberID   INT,
    @SessionID  INT,
    @BookingID  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        -- 1) 基本驗證
        IF NOT EXISTS (SELECT 1 FROM dbo.Member WHERE MemberID = @MemberID AND IsActive = 1)
            THROW 50001, N'會員不存在或已停用。', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.ClassSession WHERE SessionID = @SessionID)
            THROW 50002, N'課程梯次不存在。', 1;

        -- 2) 梯次狀態與容量
        DECLARE @Status VARCHAR(20), @Capacity INT;
        SELECT @Status = Status, @Capacity = Capacity
        FROM dbo.ClassSession
        WHERE SessionID = @SessionID;

        IF @Status <> 'Open'
            THROW 50003, N'此課程梯次未開放預約。', 1;

        -- 3) 重複預約檢查（避免撞 UQ）
        IF EXISTS (
            SELECT 1
            FROM dbo.Booking
            WHERE SessionID = @SessionID AND MemberID = @MemberID
                  AND Status IN ('Active','CheckedIn')
        )
            THROW 50004, N'此會員已預約該梯次。', 1;

        -- 4) 容量檢查：已報名（Active+CheckedIn） < Capacity
        DECLARE @Taken INT;
        SELECT @Taken = COUNT(*)
        FROM dbo.Booking
        WHERE SessionID = @SessionID
          AND Status IN ('Active','CheckedIn');

        IF @Taken >= @Capacity
            THROW 50005, N'此梯次名額已滿。', 1;

        -- 5) 建立預約
        BEGIN TRAN;
            INSERT INTO dbo.Booking (SessionID, MemberID, BookedAt, Status, CheckInAt)
            VALUES (@SessionID, @MemberID, SYSDATETIME(), 'Active', NULL);

            SET @BookingID = SCOPE_IDENTITY();
        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRAN;
        DECLARE @msg NVARCHAR(4000) = ERROR_MESSAGE(), @num INT = ERROR_NUMBER(), @sev INT = ERROR_SEVERITY(), @st INT = ERROR_STATE();
        THROW @num, @msg, @st;
    END CATCH
END
GO



--建立梯次
USE GymBooking;
GO

DECLARE @today DATETIME2(0) = SYSDATETIME();

-- 指派一個教練與教室
DECLARE @trainer INT = (SELECT TOP 1 StaffID FROM dbo.Staff WHERE Role='Trainer' ORDER BY StaffID);
DECLARE @room INT    = (SELECT TOP 1 RoomID FROM dbo.Room ORDER BY RoomID);

-- 自動為指定課程ID建立梯次
INSERT INTO dbo.ClassSession (ClassID, TrainerID, RoomID, StartTime, Capacity, Status)
SELECT c.ClassID, @trainer, @room,
       DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY c.ClassID), @today) AS StartTime,
       20 AS Capacity,
       'Open' AS Status
FROM dbo.Class c
WHERE c.ClassID IN (12,13,14,15,16,17,18,19,20,21)
  AND NOT EXISTS (
      SELECT 1 FROM dbo.ClassSession cs WHERE cs.ClassID = c.ClassID
  );

-- 檢查結果
SELECT SessionID, ClassID, StartTime, Capacity, Status
FROM dbo.ClassSession
WHERE ClassID IN (12,13,14,15,16,17,18,19,20,21)
ORDER BY ClassID;



--EX
DECLARE @MemberID INT = (SELECT TOP 1 MemberID FROM dbo.Member WHERE IsActive=1 ORDER BY MemberID);
DECLARE @SessionID INT = (SELECT TOP 1 SessionID FROM dbo.ClassSession WHERE ClassID IN (12,13,14,15,16,17,18,19,20,21));
DECLARE @NewBookingID INT;

EXEC dbo.usp_BookClassSession
     @MemberID = @MemberID,
     @SessionID = @SessionID,
     @BookingID = @NewBookingID OUTPUT;

SELECT @SessionID AS SessionID, @NewBookingID AS BookingID;

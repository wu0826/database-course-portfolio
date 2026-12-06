-- Run once on a local SQL Server without an existing GymBooking database.
CREATE DATABASE GymBooking;
GO
USE GymBooking;
GO

/* === SCHEMA: Tables === */
CREATE TABLE dbo.Member (
    MemberID     INT IDENTITY(1,1) PRIMARY KEY,
    FullName     NVARCHAR(100) NOT NULL,
    Gender       CHAR(1) NOT NULL CHECK (Gender IN ('M','F','O')),
    DOB          DATE NULL,
    Phone        NVARCHAR(30) NULL,
    Email        NVARCHAR(255) NOT NULL UNIQUE,
    JoinDate     DATE NOT NULL DEFAULT (GETDATE()),
    IsActive     BIT NOT NULL DEFAULT (1)
);

CREATE TABLE dbo.MembershipType (
    MembershipTypeID INT IDENTITY(1,1) PRIMARY KEY,
    TypeName         NVARCHAR(80) NOT NULL UNIQUE,
    DurationMonths   INT NOT NULL CHECK (DurationMonths >= 1),
    Price            DECIMAL(10,2) NOT NULL CHECK (Price >= 0)
);

CREATE TABLE dbo.Membership (
    MembershipID      INT IDENTITY(1,1) PRIMARY KEY,
    MemberID          INT NOT NULL,
    MembershipTypeID  INT NOT NULL,
    StartDate         DATE NOT NULL,
    EndDate           DATE NOT NULL,
    Status            VARCHAR(20) NOT NULL CHECK (Status IN ('Active','Expired','Cancelled')),
    CONSTRAINT FK_Membership_Member FOREIGN KEY(MemberID) REFERENCES dbo.Member(MemberID) ON DELETE CASCADE,
    CONSTRAINT FK_Membership_Type FOREIGN KEY(MembershipTypeID) REFERENCES dbo.MembershipType(MembershipTypeID) ON DELETE NO ACTION,
    CONSTRAINT CK_Membership_Dates CHECK (EndDate > StartDate)
);

CREATE TABLE dbo.Staff (
    StaffID    INT IDENTITY(1,1) PRIMARY KEY,
    FullName   NVARCHAR(100) NOT NULL,
    Role       VARCHAR(30) NOT NULL,
    Phone      NVARCHAR(30) NULL,
    Email      NVARCHAR(255) NOT NULL UNIQUE,
    HireDate   DATE NOT NULL,
    IsActive   BIT NOT NULL DEFAULT (1)
);

CREATE TABLE dbo.Specialty (
    SpecialtyID INT IDENTITY(1,1) PRIMARY KEY,
    Name        NVARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE dbo.TrainerSpecialty (
    StaffID     INT NOT NULL,
    SpecialtyID INT NOT NULL,
    CONSTRAINT PK_TrainerSpecialty PRIMARY KEY (StaffID, SpecialtyID),
    CONSTRAINT FK_TS_Staff FOREIGN KEY(StaffID) REFERENCES dbo.Staff(StaffID) ON DELETE CASCADE,
    CONSTRAINT FK_TS_Specialty FOREIGN KEY(SpecialtyID) REFERENCES dbo.Specialty(SpecialtyID) ON DELETE CASCADE
);

CREATE TABLE dbo.Class (
    ClassID      INT IDENTITY(1,1) PRIMARY KEY,
    Title        NVARCHAR(100) NOT NULL,
    Description  NVARCHAR(1000) NULL,
    Category     NVARCHAR(50) NULL,
    Difficulty   VARCHAR(12) NOT NULL CHECK (Difficulty IN ('Beginner','Intermediate','Advanced')),
    DurationMin  INT NOT NULL CHECK (DurationMin > 0)
);

CREATE TABLE dbo.Room (
    RoomID    INT IDENTITY(1,1) PRIMARY KEY,
    RoomName  NVARCHAR(50) NOT NULL UNIQUE,
    Location  NVARCHAR(100) NULL,
    Capacity  INT NOT NULL CHECK (Capacity > 0)
);

CREATE TABLE dbo.ClassSession (
    SessionID  INT IDENTITY(1,1) PRIMARY KEY,
    ClassID    INT NOT NULL,
    TrainerID  INT NOT NULL,
    RoomID     INT NOT NULL,
    StartTime  DATETIME2(0) NOT NULL,
    Capacity   INT NOT NULL CHECK (Capacity > 0),
    Status     VARCHAR(20) NOT NULL CHECK (Status IN ('Open','Closed','Cancelled')),
    CONSTRAINT FK_Session_Class   FOREIGN KEY(ClassID)   REFERENCES dbo.Class(ClassID)   ON DELETE CASCADE,
    CONSTRAINT FK_Session_Trainer FOREIGN KEY(TrainerID) REFERENCES dbo.Staff(StaffID)   ON DELETE NO ACTION,
    CONSTRAINT FK_Session_Room    FOREIGN KEY(RoomID)    REFERENCES dbo.Room(RoomID)     ON DELETE NO ACTION
);

CREATE TABLE dbo.Booking (
    BookingID  INT IDENTITY(1,1) PRIMARY KEY,
    SessionID  INT NOT NULL,
    MemberID   INT NOT NULL,
    BookedAt   DATETIME2(0) NOT NULL DEFAULT (SYSDATETIME()),
    Status     VARCHAR(20) NOT NULL CHECK (Status IN ('Active','CheckedIn','Cancelled','NoShow')),
    CheckInAt  DATETIME2(0) NULL,
    CONSTRAINT UQ_Booking UNIQUE (SessionID, MemberID),
    CONSTRAINT FK_Booking_Session FOREIGN KEY(SessionID) REFERENCES dbo.ClassSession(SessionID) ON DELETE CASCADE,
    CONSTRAINT FK_Booking_Member  FOREIGN KEY(MemberID)  REFERENCES dbo.Member(MemberID)       ON DELETE CASCADE
);

CREATE TABLE dbo.Equipment (
    EquipmentID   INT IDENTITY(1,1) PRIMARY KEY,
    Name          NVARCHAR(80) NOT NULL,
    Brand         NVARCHAR(80) NULL,
    Model         NVARCHAR(80) NULL,
    PurchaseDate  DATE NULL,
    Status        VARCHAR(20) NOT NULL CHECK (Status IN ('Active','Maintenance','Retired'))
);

CREATE TABLE dbo.EquipmentRental (
    RentalID    INT IDENTITY(1,1) PRIMARY KEY,
    EquipmentID INT NOT NULL,
    MemberID    INT NOT NULL,
    StaffID     INT NOT NULL,
    OutAt       DATETIME2(0) NOT NULL,
    DueAt       DATETIME2(0) NOT NULL,
    ReturnedAt  DATETIME2(0) NULL,
    Fee         DECIMAL(10,2) NOT NULL DEFAULT (0) CHECK (Fee >= 0),
    CONSTRAINT FK_ER_Equipment FOREIGN KEY(EquipmentID) REFERENCES dbo.Equipment(EquipmentID) ON DELETE NO ACTION,
    CONSTRAINT FK_ER_Member    FOREIGN KEY(MemberID)    REFERENCES dbo.Member(MemberID)       ON DELETE CASCADE,
    CONSTRAINT FK_ER_Staff     FOREIGN KEY(StaffID)     REFERENCES dbo.Staff(StaffID)         ON DELETE NO ACTION,
    CONSTRAINT CK_ER_Dates CHECK (DueAt > OutAt)
);

CREATE TABLE dbo.PaymentMethod (
    PaymentMethodID INT IDENTITY(1,1) PRIMARY KEY,
    MethodName      NVARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE dbo.Payment (
    PaymentID        INT IDENTITY(1,1) PRIMARY KEY,
    MemberID         INT NOT NULL,
    Amount           DECIMAL(10,2) NOT NULL CHECK (Amount >= 0),
    Currency         CHAR(3) NOT NULL DEFAULT ('TWD'),
    PaidAt           DATETIME2(0) NOT NULL DEFAULT (SYSDATETIME()),
    PaymentMethodID  INT NOT NULL,
    ReferenceNo      NVARCHAR(100) NULL,
    Note             NVARCHAR(400) NULL,
    CONSTRAINT FK_Payment_Member   FOREIGN KEY(MemberID)        REFERENCES dbo.Member(MemberID)       ON DELETE CASCADE,
    CONSTRAINT FK_Payment_Method   FOREIGN KEY(PaymentMethodID) REFERENCES dbo.PaymentMethod(PaymentMethodID) ON DELETE NO ACTION
);

/* === Helpful Indexes === */
CREATE INDEX IX_ClassSession_Class    ON dbo.ClassSession(ClassID);
CREATE INDEX IX_ClassSession_Trainer  ON dbo.ClassSession(TrainerID);
CREATE INDEX IX_ClassSession_Room     ON dbo.ClassSession(RoomID);
CREATE INDEX IX_Booking_Member        ON dbo.Booking(MemberID);
CREATE INDEX IX_Payment_Member        ON dbo.Payment(MemberID);
GO

/* === Seed Data (>=30 rows total) === */

/* Members (10) */

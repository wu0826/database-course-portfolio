USE GymBooking;
GO

-- Synthetic training data. Run once after 01-schema.sql.
INSERT INTO dbo.Member (FullName, Gender, DOB, Phone, Email, JoinDate, IsActive) VALUES
(N'示範會員01','M','2000-01-01',NULL,'member01@example.com','2025-01-05',1),
(N'示範會員02','F','2000-01-01',NULL,'member02@example.com','2025-01-06',1),
(N'示範會員03','M','2000-01-01',NULL,'member03@example.com','2025-01-07',1),
(N'示範會員04','F','2000-01-01',NULL,'member04@example.com','2025-01-10',1),
(N'示範會員05','M','2000-01-01',NULL,'member05@example.com','2025-01-12',1),
(N'示範會員06','M','2000-01-01',NULL,'member06@example.com','2025-01-13',1),
(N'示範會員07','F','2000-01-01',NULL,'member07@example.com','2025-01-15',1),
(N'示範會員08','M','2000-01-01',NULL,'member08@example.com','2025-01-18',1),
(N'示範會員09','F','2000-01-01',NULL,'member09@example.com','2025-01-20',1),
(N'示範會員10','F','2000-01-01',NULL,'member10@example.com','2025-01-20',1);

/* Membership Types (3) */
INSERT INTO dbo.MembershipType (TypeName, DurationMonths, Price) VALUES
(N'月卡',1,1200.00),
(N'季卡',3,3200.00),
(N'年卡',12,10800.00);

/* Staff (5) */
INSERT INTO dbo.Staff (FullName, Role, Phone, Email, HireDate, IsActive) VALUES
(N'示範員工01','Trainer',NULL,'staff01@example.com','2024-02-01',1),
(N'示範員工02','Trainer',NULL,'staff02@example.com','2024-06-10',1),
(N'示範員工03','Trainer',NULL,'staff03@example.com','2024-08-15',1),
(N'示範員工04','FrontDesk',NULL,'staff04@example.com','2023-11-01',1),
(N'示範員工05','Manager',NULL,'staff05@example.com','2023-09-01',1);

/* Specialty (5) */
INSERT INTO dbo.Specialty (Name) VALUES
(N'瑜伽'),
(N'有氧'),
(N'重訓'),
(N'飛輪'),
(N'皮拉提斯');

/* TrainerSpecialty (6 rows) */
INSERT INTO dbo.TrainerSpecialty (StaffID, SpecialtyID) VALUES
(1,1),(1,3),(2,2),(2,4),(3,3),(3,5);

/* Classes (6) */
INSERT INTO dbo.Class (Title, Description, Category, Difficulty, DurationMin) VALUES
(N'瑜伽入門',N'放鬆伸展，適合初學者','瑜伽','Beginner',60),
(N'有氧燃脂',N'高強度間歇燃脂課程','有氧','Intermediate',45),
(N'重訓進階',N'肌力與肌肥大訓練','重訓','Advanced',75),
(N'飛輪衝刺',N'配合音樂節奏的飛輪','飛輪','Intermediate',50),
(N'皮拉提斯核心',N'核心肌群穩定訓練','皮拉提斯','Beginner',55),
(N'瑜伽舒緩',N'舒緩放鬆、身心平衡','瑜伽','Beginner',60);

/* Rooms (5) */
INSERT INTO dbo.Room (RoomName, Location, Capacity) VALUES
(N'A101',N'一樓教室A',20),
(N'A102',N'一樓教室B',18),
(N'B201',N'二樓教室A',15),
(N'B202',N'二樓教室B',25),
(N'C301',N'三樓飛輪室',30);

/* Class Sessions (10) */
INSERT INTO dbo.ClassSession (ClassID, TrainerID, RoomID, StartTime, Capacity, Status) VALUES
(1,1,1,'2025-11-01 09:00:00',20,'Open'),
(1,1,2,'2025-11-03 09:00:00',18,'Open'),
(2,2,2,'2025-11-02 18:30:00',18,'Open'),
(2,2,4,'2025-11-06 18:30:00',25,'Open'),
(3,3,3,'2025-11-04 19:00:00',15,'Open'),
(3,3,4,'2025-11-10 19:00:00',25,'Open'),
(4,2,5,'2025-11-05 07:00:00',30,'Open'),
(4,2,5,'2025-11-12 07:00:00',30,'Open'),
(5,1,1,'2025-11-07 10:00:00',20,'Open'),
(6,1,1,'2025-11-08 11:00:00',20,'Open');

/* Bookings (20) */
INSERT INTO dbo.Booking (SessionID, MemberID, BookedAt, Status, CheckInAt) VALUES
(1,1,'2025-10-20 08:00:00','CheckedIn','2025-11-01 08:50:00'),
(1,2,'2025-10-21 09:10:00','CheckedIn','2025-11-01 08:55:00'),
(1,3,'2025-10-22 10:20:00','Cancelled',NULL),
(2,4,'2025-10-23 11:30:00','Active',NULL),
(2,5,'2025-10-24 13:05:00','Active',NULL),
(3,6,'2025-10-24 18:05:00','Active',NULL),
(3,7,'2025-10-25 08:40:00','Active',NULL),
(4,8,'2025-10-26 12:00:00','Active',NULL),
(4,9,'2025-10-27 14:15:00','Active',NULL),
(5,10,'2025-10-27 15:25:00','Active',NULL),
(5,1,'2025-10-27 16:00:00','Active',NULL),
(6,2,'2025-10-27 17:00:00','Active',NULL),
(7,3,'2025-10-28 07:00:00','Active',NULL),
(7,4,'2025-10-28 07:10:00','Active',NULL),
(7,5,'2025-10-28 07:20:00','Active',NULL),
(8,6,'2025-10-29 06:55:00','Active',NULL),
(8,7,'2025-10-29 07:05:00','Active',NULL),
(9,8,'2025-10-29 09:10:00','Active',NULL),
(9,9,'2025-10-29 09:20:00','Active',NULL),
(10,10,'2025-10-29 09:30:00','Active',NULL);

/* Equipment (6) */
INSERT INTO dbo.Equipment (Name, Brand, Model, PurchaseDate, Status) VALUES
(N'瑜伽墊',N'Lululemon',N'MatPro','2024-01-15','Active'),
(N'啞鈴 10kg',N'Rogue',N'DB10','2023-11-10','Active'),
(N'啞鈴 20kg',N'Rogue',N'DB20','2023-11-10','Active'),
(N'跑步機',N'LifeFitness',N'TR-500','2022-06-01','Maintenance'),
(N'飛輪車',N'Schwinn',N'Spin300','2023-03-08','Active'),
(N'壺鈴 12kg',N'KettlebellKings',N'KB12','2024-05-05','Active');

/* Equipment Rentals (5) */
INSERT INTO dbo.EquipmentRental (EquipmentID, MemberID, StaffID, OutAt, DueAt, ReturnedAt, Fee) VALUES
(1,1,4,'2025-10-20 09:00:00','2025-10-20 12:00:00','2025-10-20 11:45:00',0),
(2,2,4,'2025-10-21 09:30:00','2025-10-21 12:30:00','2025-10-21 12:20:00',0),
(3,3,4,'2025-10-22 10:00:00','2025-10-22 13:00:00',NULL,50.00),
(5,8,4,'2025-10-26 12:15:00','2025-10-26 14:00:00','2025-10-26 13:50:00',0),
(6,9,4,'2025-10-27 09:00:00','2025-10-27 11:00:00','2025-10-27 10:45:00',0);

/* Payment Methods (4) */
INSERT INTO dbo.PaymentMethod (MethodName) VALUES
(N'現金'),
(N'信用卡'),
(N'LINE Pay'),
(N'Apple Pay');

/* Payments (10) */
INSERT INTO dbo.Payment (MemberID, Amount, Currency, PaidAt, PaymentMethodID, ReferenceNo, Note) VALUES
(1,1200,'TWD','2025-01-05 10:00:00',2,N'INV-20250105-001',N'月卡'),
(2,10800,'TWD','2025-01-06 11:10:00',2,N'INV-20250106-002',N'年卡'),
(3,3200,'TWD','2025-01-07 12:20:00',3,N'INV-20250107-003',N'季卡'),
(4,600,'TWD','2025-10-20 08:10:00',1,N'PAY-20251020-101',N'課程預約'),
(5,600,'TWD','2025-10-23 11:35:00',1,N'PAY-20251023-102',N'課程預約'),
(6,800,'TWD','2025-10-24 18:10:00',3,N'PAY-20251024-103',N'課程預約'),
(7,600,'TWD','2025-10-25 08:45:00',4,N'PAY-20251025-104',N'課程預約'),
(8,600,'TWD','2025-10-26 12:05:00',3,N'PAY-20251026-105',N'課程預約'),
(9,600,'TWD','2025-10-27 14:20:00',2,N'PAY-20251027-106',N'課程預約'),
(10,800,'TWD','2025-10-27 15:30:00',2,N'PAY-20251027-107',N'課程預約');

/* Memberships (10) */
INSERT INTO dbo.Membership (MemberID, MembershipTypeID, StartDate, EndDate, Status) VALUES
(1,1,'2025-01-05','2025-02-04','Expired'),
(2,3,'2025-01-06','2026-01-05','Active'),
(3,2,'2025-01-07','2025-04-06','Expired'),
(4,1,'2025-02-01','2025-03-02','Expired'),
(5,2,'2025-02-15','2025-05-16','Expired'),
(6,1,'2025-03-01','2025-03-31','Expired'),
(7,1,'2025-04-01','2025-05-01','Expired'),
(8,2,'2025-09-01','2025-12-01','Active'),
(9,1,'2025-10-01','2025-10-31','Active'),
(10,1,'2025-10-15','2025-11-14','Active');

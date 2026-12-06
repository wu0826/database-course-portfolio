
-- Run in a fresh test database. The original column name is preserved for the exercises.
CREATE TABLE dbo.[員工] (
    [身份證字號] NVARCHAR(30) PRIMARY KEY,
    [姓名] NVARCHAR(50) NOT NULL,
    [城市] NVARCHAR(30) NOT NULL,
    [薪水] INT NOT NULL
);

INSERT INTO dbo.[員工] ([身份證字號], [姓名], [城市], [薪水])
VALUES (N'DEMO-001', N'示範員工甲', N'臺中市', 40000),
       (N'DEMO-002', N'示範員工乙', N'臺南市', 45000),
       (N'DEMO-003', N'示範員工丙', N'高雄市', 50000);

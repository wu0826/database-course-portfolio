# 第 7 週｜SQL Server 實體資料庫

[回課程總覽](../../README.md)

建立 GymBooking 的 14 張核心資料表與 5 個索引，涵蓋會員會籍、課程、梯次、場地、預約、器材及付款。`Booking` 的組合唯一限制 `UNIQUE (SessionID, MemberID)` 防止同一會員重複預約同一梯次。其他主鍵、外鍵及檢查條件維持欄位與參照關聯。

在全新的本機測試環境依序執行 [01-schema.sql](01-schema.sql) 和 [02-demo-data.sql](02-demo-data.sql)。這兩份是從繳交 SQL 整理出的建表與示範資料，首次執行即可。

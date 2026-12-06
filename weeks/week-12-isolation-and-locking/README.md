# 第 12 週｜交易、隔離層級與鎖定

[回課程總覽](../../README.md)

以 `BEGIN TRAN`、`COMMIT` 及 `ROLLBACK` 測試預約交易，將梯次狀態、名額檢查與新增紀錄納入同一交易。使用兩個 SQL Server 連線，觀察 `READ UNCOMMITTED`、`READ COMMITTED` 和 `SERIALIZABLE` 下的髒讀、等鎖阻塞與範圍鎖。

[測試腳本](transactions-and-locking.sql)中的 Session A、B 段落應在獨立查詢視窗操作，並在測試資料庫中執行。

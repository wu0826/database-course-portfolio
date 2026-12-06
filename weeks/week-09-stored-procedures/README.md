# 第 9 週｜預存程序

[回課程總覽](../../README.md)

以 `usp_GetMemberAgenda` 查詢會員在指定日期區間內的課程與預約狀態。以 `usp_BookClassSession` 封裝新增預約流程，處理重複預約與名額判斷，成功時回傳預約 ID。後續 Flask 新增預約功能使用同一支程序。

先完成第 7 週資料庫。從 GymBooking 執行[行程查詢](get-member-agenda.sql)與[新增預約程序](book-class-session.sql)。

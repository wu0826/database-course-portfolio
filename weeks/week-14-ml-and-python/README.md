# 第 14 週｜取消預測與 Python 資料處理

[回課程總覽](../../README.md)

將預約、梯次及課程資料整理為 6 項特徵，透過 SQL Server Machine Learning Services 呼叫 Python，以 Logistic Regression 預測預約是否取消。課堂實驗採 70%／30% 切分，程式輸出 Accuracy、Precision、Recall、F1 與混淆矩陣。

兩個加分練習分別示範以 [ODBC Cursor](cursor-query.py) 逐列讀取，以及用 [pandas](export-excel.py) 將查詢結果輸出為 Excel。

## 課堂實驗

- [SQL Server 訓練腳本](train-cancellation-model.sql)需要 SQL Server Machine Learning Services 的 Python 執行環境，以及第 15 週 SQL 所建立的特徵檢視表。訓練資料須包含足夠的取消及未取消預約。
- 課堂版本彙總全表的會員取消率。評估未來預約時，可改用該筆預約之前的紀錄並採時間切分。
- Python 加分練習使用 `COURSE_DB_CONN_STR` 取得 SQL Server ODBC 連線字串。可以先在測試資料庫執行[虛構員工資料](demo-employees.sql)，再安裝 `pyodbc`、`pandas` 與 `openpyxl`，執行 Cursor 或 Excel 範例。

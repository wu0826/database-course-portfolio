# 第 15 週｜Flask 網站與預測整合

[回課程總覽](../../README.md)

用 Flask 和 pyodbc 串接會員、課程梯次與預約管理。新增預約路由呼叫第 9 週的預存程序，預測路由以 scikit-learn 模型計算取消機率。網站 SQL 另外建立特徵檢視表和預測紀錄表結構。

目錄保留繳交的 [Flask 路由](app.py)、[網站 SQL](ml-features-and-log.sql)及[套件清單](requirements.txt)。網頁的 HTML 樣板未隨繳交檔提供。

## 設定與來源

Flask 程式從環境變數 `GYMBOOKING_CONN_STR` 讀取 ODBC 連線設定，並以 `FLASK_SECRET_KEY` 取得工作階段金鑰。資料庫以第 7 週的建表為基礎，新增預約另需第 9 週的 `usp_BookClassSession`。本資料夾可用來閱讀路由及 SQL 設計。

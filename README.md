# 大數據管理系統課程作品

我先以倉儲案例練習需求分析與實體關係建模，第 3 週改以 **健身房管理系統（GymBooking）** 作為期末專題。這份作品集依週次整理設計圖、SQL、Python 和 Flask 程式，呈現從資料建模到網站與機器學習整合的過程。

## 期末專題

以 SQL Server 管理會籍、教練與課程排程、預約、器材租借及付款。我用預存程序封裝預約規則，練習以交易與鎖定控制並行寫入，並以稽核紀錄追蹤預約異動。最後把取消分類的課堂實驗接到 Flask 網站，在頁面呈現每筆預約的取消機率。

![GymBooking 邏輯資料模型](weeks/week-03-gym-normalization/gym-relational.png)

## 週次索引

| 週次 | 作業與成果 |
| --- | --- |
| 01 | [倉儲案例的需求分析](weeks/week-01-requirements/) |
| 02 | [倉儲 ERM 與 ERD](weeks/week-02-warehouse-erm/) |
| 03 | [健身房專題與正規化](weeks/week-03-gym-normalization/) |
| 06 | [比較 ERM 與正規化](weeks/week-06-erm-vs-normalization/) |
| 07 | [SQL Server 實體資料庫](weeks/week-07-sql-server-schema/) |
| 09 | [預存程序](weeks/week-09-stored-procedures/) |
| 10 | [自訂函數與預約資格](weeks/week-10-user-defined-functions/) |
| 11 | [預約異動稽核](weeks/week-11-audit-triggers/) |
| 12 | [交易、隔離層級與鎖定](weeks/week-12-isolation-and-locking/) |
| 14 | [取消預測與 Python 資料處理](weeks/week-14-ml-and-python/) |
| 15 | [Flask 網站與預測整合](weeks/week-15-flask-website/) |
| 16 | [學習心得](weeks/week-16-reflection/) |

週次按作業開放日期與課程標示整理。網站開發於第 15 週開放，年末繳交。第 14 週同時包含機器學習報告及兩份 Python 加分練習。

## 閱讀與重現

1. 從[健身房邏輯關聯圖](weeks/week-03-gym-normalization/gym-relational.png)理解會員、梯次與預約如何連結。
2. 在本機測試用 SQL Server 依照[第 7 週說明](weeks/week-07-sql-server-schema/)建立 GymBooking，再閱讀循序加入的[預存程序](weeks/week-09-stored-procedures/)、[自訂函數](weeks/week-10-user-defined-functions/)和[交易實驗](weeks/week-12-isolation-and-locking/)。
3. 參考[第 14 週機器學習](weeks/week-14-ml-and-python/)及[第 15 週 Flask 整合](weeks/week-15-flask-website/)查看資料如何從 SQL 送到訓練與網站預測流程。

## 檔案整理

週次 README 根據繳交報告、程式和學期心得重寫。保留可分享的 ERD 與程式，將測試聯絡資料換成示範值，並改以環境變數設定資料庫連線。補考題本、原始試算表和含學號的作業 PDF 留在本機備份。

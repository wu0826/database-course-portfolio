USE GymBooking;
GO

WITH MemberStats AS (
    SELECT
        MemberID,
        COUNT(*) AS TotalBookings,
        SUM(CASE WHEN Status = 'Cancelled' THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS CancelRate
    FROM dbo.Booking
    GROUP BY MemberID
)
SELECT
    b.BookingID,

    -- ===== Label =====
    CASE WHEN b.Status = 'Cancelled' THEN 1 ELSE 0 END AS IsCancelled,

    -- ===== Member Features =====
    ms.TotalBookings          AS MemberBookingCount,
    ISNULL(ms.CancelRate, 0)  AS MemberCancelRate,

    -- ===== Time Features =====
    DATEDIFF(DAY, b.BookedAt, cs.StartTime) AS DaysBeforeClass,
    DATEPART(WEEKDAY, cs.StartTime) AS Weekday,

    -- ===== Class Features =====
    CASE c.Difficulty
        WHEN 'Beginner' THEN 1
        WHEN 'Intermediate' THEN 2
        WHEN 'Advanced' THEN 3
        ELSE 0
    END AS ClassDifficulty,

    cs.Capacity AS SessionCapacity

FROM dbo.Booking b
JOIN dbo.ClassSession cs ON b.SessionID = cs.SessionID
JOIN dbo.Class c ON cs.ClassID = c.ClassID
LEFT JOIN MemberStats ms ON b.MemberID = ms.MemberID
WHERE b.Status IN ('Active','Cancelled');







USE GymBooking;
GO

DECLARE @sql NVARCHAR(MAX) = N'
SELECT
    CAST(IsCancelled AS int) AS IsCancelled,
    CAST(MemberBookingCount AS int) AS MemberBookingCount,
    CAST(MemberCancelRate AS float) AS MemberCancelRate,      -- ★這行修正
    CAST(DaysBeforeClass AS int) AS DaysBeforeClass,
    CAST(Weekday AS int) AS Weekday,
    CAST(ClassDifficulty AS int) AS ClassDifficulty,
    CAST(SessionCapacity AS int) AS SessionCapacity
FROM dbo.vw_ML_BookingCancel_Features;
';


EXEC sp_execute_external_script
    @language = N'Python',
    @script = N'
import pandas as pd
import numpy as np
from collections import Counter

from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score, confusion_matrix

df = InputDataSet.copy()

# 基本清理
df = df.dropna()
y = df["IsCancelled"].astype(int)

feature_cols = ["MemberBookingCount","MemberCancelRate","DaysBeforeClass","Weekday","ClassDifficulty","SessionCapacity"]
X = df[feature_cols].astype(float)

# 防呆：樣本不足/類別不足時給出可讀訊息
counts = Counter(y)
if len(counts) < 2:
    OutputDataSet = pd.DataFrame([{
        "Error": "資料中只有單一類別，無法訓練二元分類模型",
        "ClassCounts": str(dict(counts))
    }])
else:
    min_class = min(counts.values())
    strat = y if min_class >= 2 else None

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.30, random_state=42, stratify=strat
    )

    model = Pipeline(steps=[
        ("scaler", StandardScaler()),
        ("clf", LogisticRegression(max_iter=2000, class_weight="balanced"))
    ])
    model.fit(X_train, y_train)

    y_pred = model.predict(X_test)

    acc  = float(accuracy_score(y_test, y_pred))
    prec = float(precision_score(y_test, y_pred, zero_division=0))
    rec  = float(recall_score(y_test, y_pred, zero_division=0))
    f1   = float(f1_score(y_test, y_pred, zero_division=0))
    cm   = confusion_matrix(y_test, y_pred).ravel()
    # cm order: TN, FP, FN, TP if both classes present
    if len(cm)==4:
        tn, fp, fn, tp = [int(v) for v in cm]
    else:
        tn=fp=fn=tp=0

    OutputDataSet = pd.DataFrame([{
        "Accuracy": acc,
        "Precision": prec,
        "Recall": rec,
        "F1": f1,
        "TN": tn, "FP": fp, "FN": fn, "TP": tp,
        "ClassCounts": str(dict(counts)),
        "StratifyUsed": bool(strat is not None),
        "TrainSize": int(len(X_train)),
        "TestSize": int(len(X_test))
    }])
',
    @input_data_1 = @sql,
    @output_data_1_name = N'OutputDataSet';
GO

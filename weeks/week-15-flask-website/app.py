import os
from pathlib import Path

import pyodbc
import pandas as pd
from flask import Flask, render_template, request, redirect, url_for, flash

from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score, confusion_matrix
import joblib

APP_DIR = Path(__file__).resolve().parent
MODEL_PATH = APP_DIR / "model_cancel_lr.joblib"

def get_conn():
    return pyodbc.connect(os.environ["GYMBOOKING_CONN_STR"])

FEATURE_SQL = """
WITH MemberStats AS (
    SELECT
        MemberID,
        COUNT(*) AS TotalBookings,
        CAST(SUM(CASE WHEN Status = 'Cancelled' THEN 1 ELSE 0 END) AS float)
        / NULLIF(CAST(COUNT(*) AS float),0) AS CancelRate
    FROM dbo.Booking
    GROUP BY MemberID
)
SELECT
    b.BookingID,
    CAST(CASE WHEN b.Status = 'Cancelled' THEN 1 ELSE 0 END AS int) AS IsCancelled,
    CAST(COALESCE(ms.TotalBookings, 0) AS int) AS MemberBookingCount,
    CAST(COALESCE(ms.CancelRate, 0) AS float) AS MemberCancelRate,
    CAST(DATEDIFF(DAY, b.BookedAt, cs.StartTime) AS int) AS DaysBeforeClass,
    CAST(DATEPART(WEEKDAY, cs.StartTime) AS int) AS Weekday,
    CAST(CASE c.Difficulty
        WHEN 'Beginner' THEN 1
        WHEN 'Intermediate' THEN 2
        WHEN 'Advanced' THEN 3
        ELSE 0
    END AS int) AS ClassDifficulty,
    CAST(cs.Capacity AS int) AS SessionCapacity
FROM dbo.Booking b
JOIN dbo.ClassSession cs ON b.SessionID = cs.SessionID
JOIN dbo.Class c ON cs.ClassID = c.ClassID
LEFT JOIN MemberStats ms ON b.MemberID = ms.MemberID
WHERE b.Status IN ('Active','Cancelled','CheckedIn')
  AND b.BookedAt IS NOT NULL
  AND cs.StartTime IS NOT NULL;
"""

app = Flask(__name__)
app.secret_key = os.environ["FLASK_SECRET_KEY"]

@app.route("/")
def index():
    return render_template("index.html", model_exists=MODEL_PATH.exists())

# -------- Members CRUD --------
@app.route("/members")
def members_list():
    with get_conn() as conn:
        df = pd.read_sql("SELECT MemberID, FullName, Phone, Email, JoinDate, IsActive FROM dbo.Member ORDER BY MemberID DESC", conn)
    return render_template("members.html", rows=df.to_dict("records"))

@app.route("/members/new", methods=["GET","POST"])
def members_new():
    if request.method == "POST":
        full = request.form.get("FullName","").strip()
        phone = request.form.get("Phone","").strip()
        email = request.form.get("Email","").strip()
        is_active = 1 if request.form.get("IsActive") == "1" else 0
        if not full:
            flash("FullName 必填", "danger")
            return redirect(url_for("members_new"))
        with get_conn() as conn:
            cur = conn.cursor()
            cur.execute(
                "INSERT INTO dbo.Member (FullName, Phone, Email, JoinDate, IsActive) VALUES (?, ?, ?, SYSDATETIME(), ?)",
                full, phone or None, email or None, is_active
            )
            conn.commit()
        flash("新增會員成功", "success")
        return redirect(url_for("members_list"))
    return render_template("member_form.html", mode="new", row={})

@app.route("/members/<int:member_id>/edit", methods=["GET","POST"])
def members_edit(member_id):
    with get_conn() as conn:
        if request.method == "POST":
            full = request.form.get("FullName","").strip()
            phone = request.form.get("Phone","").strip()
            email = request.form.get("Email","").strip()
            is_active = 1 if request.form.get("IsActive") == "1" else 0
            if not full:
                flash("FullName 必填", "danger")
                return redirect(url_for("members_edit", member_id=member_id))
            cur = conn.cursor()
            cur.execute(
                "UPDATE dbo.Member SET FullName=?, Phone=?, Email=?, IsActive=? WHERE MemberID=?",
                full, phone or None, email or None, is_active, member_id
            )
            conn.commit()
            flash("更新會員成功", "success")
            return redirect(url_for("members_list"))

        df = pd.read_sql("SELECT MemberID, FullName, Phone, Email, IsActive FROM dbo.Member WHERE MemberID=?", conn, params=[member_id])
        if df.empty:
            flash("找不到會員", "danger")
            return redirect(url_for("members_list"))
        row = df.iloc[0].to_dict()
    return render_template("member_form.html", mode="edit", row=row)

@app.route("/members/<int:member_id>/delete", methods=["POST"])
def members_delete(member_id):
    with get_conn() as conn:
        cur = conn.cursor()
        cur.execute("UPDATE dbo.Member SET IsActive=0 WHERE MemberID=?", member_id)
        conn.commit()
    flash("已停用會員（Soft delete）", "warning")
    return redirect(url_for("members_list"))

# -------- Sessions CRUD --------
@app.route("/sessions")
def sessions_list():
    sql = """
    SELECT TOP 200
        cs.SessionID, cs.ClassID, c.ClassName, cs.TrainerID, cs.RoomID,
        cs.StartTime, cs.Capacity, cs.Status
    FROM dbo.ClassSession cs
    JOIN dbo.Class c ON cs.ClassID = c.ClassID
    ORDER BY cs.StartTime DESC;
    """
    with get_conn() as conn:
        df = pd.read_sql(sql, conn)
    return render_template("sessions.html", rows=df.to_dict("records"))

@app.route("/sessions/new", methods=["GET","POST"])
def sessions_new():
    with get_conn() as conn:
        if request.method == "POST":
            class_id = request.form.get("ClassID")
            trainer_id = request.form.get("TrainerID") or None
            room_id = request.form.get("RoomID") or None
            start_time = request.form.get("StartTime")
            capacity = request.form.get("Capacity")
            status = request.form.get("Status")
            if not (class_id and start_time and capacity and status):
                flash("ClassID/StartTime/Capacity/Status 必填", "danger")
                return redirect(url_for("sessions_new"))
            cur = conn.cursor()
            cur.execute("""
                INSERT INTO dbo.ClassSession (ClassID, TrainerID, RoomID, StartTime, Capacity, Status)
                VALUES (?, ?, ?, ?, ?, ?)
            """, int(class_id), int(trainer_id) if trainer_id else None, int(room_id) if room_id else None,
                 start_time, int(capacity), status)
            conn.commit()
            flash("新增梯次成功", "success")
            return redirect(url_for("sessions_list"))

        classes = pd.read_sql("SELECT ClassID, ClassName FROM dbo.Class ORDER BY ClassName", conn).to_dict("records")
        trainers = pd.read_sql("SELECT StaffID, FullName FROM dbo.Staff WHERE Role='Trainer' ORDER BY FullName", conn).to_dict("records")
        rooms = pd.read_sql("SELECT RoomID, RoomName FROM dbo.Room ORDER BY RoomName", conn).to_dict("records")
    return render_template("session_form.html", mode="new", row={}, classes=classes, trainers=trainers, rooms=rooms)

@app.route("/sessions/<int:session_id>/edit", methods=["GET","POST"])
def sessions_edit(session_id):
    with get_conn() as conn:
        if request.method == "POST":
            capacity = request.form.get("Capacity")
            status = request.form.get("Status")
            if not (capacity and status):
                flash("Capacity/Status 必填", "danger")
                return redirect(url_for("sessions_edit", session_id=session_id))
            cur = conn.cursor()
            cur.execute("UPDATE dbo.ClassSession SET Capacity=?, Status=? WHERE SessionID=?",
                        int(capacity), status, session_id)
            conn.commit()
            flash("更新梯次成功", "success")
            return redirect(url_for("sessions_list"))

        df = pd.read_sql("""
            SELECT SessionID, ClassID, TrainerID, RoomID, StartTime, Capacity, Status
            FROM dbo.ClassSession WHERE SessionID=?
        """, conn, params=[session_id])
        if df.empty:
            flash("找不到梯次", "danger")
            return redirect(url_for("sessions_list"))
        row = df.iloc[0].to_dict()
        classes = pd.read_sql("SELECT ClassID, ClassName FROM dbo.Class ORDER BY ClassName", conn).to_dict("records")
        trainers = pd.read_sql("SELECT StaffID, FullName FROM dbo.Staff WHERE Role='Trainer' ORDER BY FullName", conn).to_dict("records")
        rooms = pd.read_sql("SELECT RoomID, RoomName FROM dbo.Room ORDER BY RoomName", conn).to_dict("records")
    return render_template("session_form.html", mode="edit", row=row, classes=classes, trainers=trainers, rooms=rooms)

@app.route("/sessions/<int:session_id>/delete", methods=["POST"])
def sessions_delete(session_id):
    with get_conn() as conn:
        cur = conn.cursor()
        cur.execute("UPDATE dbo.ClassSession SET Status='Closed' WHERE SessionID=?", session_id)
        conn.commit()
    flash("已將梯次設為 Closed（Soft delete）", "warning")
    return redirect(url_for("sessions_list"))

# -------- Bookings CRUD --------
@app.route("/bookings")
def bookings_list():
    sql = """
    SELECT TOP 200
        b.BookingID, b.MemberID, m.FullName AS MemberName,
        b.SessionID, cs.StartTime,
        b.BookedAt, b.Status, b.CheckInAt
    FROM dbo.Booking b
    JOIN dbo.Member m ON b.MemberID=m.MemberID
    JOIN dbo.ClassSession cs ON b.SessionID=cs.SessionID
    ORDER BY b.BookedAt DESC;
    """
    with get_conn() as conn:
        df = pd.read_sql(sql, conn)
    return render_template("bookings.html", rows=df.to_dict("records"))

@app.route("/bookings/new", methods=["GET","POST"])
def bookings_new():
    with get_conn() as conn:
        if request.method == "POST":
            member_id = request.form.get("MemberID")
            session_id = request.form.get("SessionID")
            if not (member_id and session_id):
                flash("MemberID/SessionID 必填", "danger")
                return redirect(url_for("bookings_new"))

            booking_id = None
            try:
                cur = conn.cursor()
                cur.execute("""
                    DECLARE @Bid INT;
                    EXEC dbo.usp_BookClassSession @MemberID=?, @SessionID=?, @BookingID=@Bid OUTPUT;
                    SELECT @Bid AS BookingID;
                """, int(member_id), int(session_id))
                row = cur.fetchone()
                booking_id = row[0] if row else None
                conn.commit()
            except Exception:
                cur = conn.cursor()
                cur.execute("""
                    INSERT INTO dbo.Booking (SessionID, MemberID, BookedAt, Status, CheckInAt)
                    VALUES (?, ?, SYSDATETIME(), 'Active', NULL);
                """, int(session_id), int(member_id))
                conn.commit()
                booking_id = cur.execute("SELECT SCOPE_IDENTITY();").fetchone()[0]

            flash(f"新增預約成功（BookingID={booking_id}）", "success")
            return redirect(url_for("bookings_list"))

        members = pd.read_sql("SELECT MemberID, FullName FROM dbo.Member WHERE IsActive=1 ORDER BY FullName", conn).to_dict("records")
        sessions = pd.read_sql("""
            SELECT SessionID, ClassID, StartTime
            FROM dbo.ClassSession
            WHERE Status='Open'
            ORDER BY StartTime
        """, conn).to_dict("records")
    return render_template("booking_form.html", members=members, sessions=sessions)

@app.route("/bookings/<int:booking_id>/edit", methods=["GET","POST"])
def bookings_edit(booking_id):
    with get_conn() as conn:
        if request.method == "POST":
            status = request.form.get("Status")
            if status not in ("Active","Cancelled","CheckedIn"):
                flash("Status 不合法", "danger")
                return redirect(url_for("bookings_edit", booking_id=booking_id))
            cur = conn.cursor()
            if status == "CheckedIn":
                cur.execute("UPDATE dbo.Booking SET Status=?, CheckInAt=SYSDATETIME() WHERE BookingID=?", status, booking_id)
            else:
                cur.execute("UPDATE dbo.Booking SET Status=? WHERE BookingID=?", status, booking_id)
            conn.commit()
            flash("更新預約狀態成功", "success")
            return redirect(url_for("bookings_list"))

        df = pd.read_sql("SELECT BookingID, MemberID, SessionID, Status FROM dbo.Booking WHERE BookingID=?",
                         conn, params=[booking_id])
        if df.empty:
            flash("找不到預約", "danger")
            return redirect(url_for("bookings_list"))
        row = df.iloc[0].to_dict()
    return render_template("booking_edit.html", row=row)

@app.route("/bookings/<int:booking_id>/delete", methods=["POST"])
def bookings_delete(booking_id):
    with get_conn() as conn:
        cur = conn.cursor()
        cur.execute("DELETE FROM dbo.Booking WHERE BookingID=?", booking_id)
        conn.commit()
    flash("已刪除預約", "warning")
    return redirect(url_for("bookings_list"))

# -------- ML train + predict --------
@app.route("/ml/train", methods=["POST"])
def ml_train():
    with get_conn() as conn:
        df = pd.read_sql(FEATURE_SQL, conn)

    df = df.dropna()
    y = df["IsCancelled"].astype(int)
    X = df[["MemberBookingCount","MemberCancelRate","DaysBeforeClass","Weekday","ClassDifficulty","SessionCapacity"]].astype(float)

    if y.nunique() < 2:
        flash("資料只有單一類別（例如幾乎沒有 Cancelled），無法訓練二元分類模型。", "danger")
        return redirect(url_for("index"))

    counts = y.value_counts().to_dict()
    strat = y if min(counts.values()) >= 2 else None

    X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.30, random_state=42, stratify=strat)

    model = Pipeline(steps=[
        ("scaler", StandardScaler()),
        ("clf", LogisticRegression(max_iter=2000, class_weight="balanced"))
    ])
    model.fit(X_train, y_train)
    y_pred = model.predict(X_test)

    acc  = accuracy_score(y_test, y_pred)
    prec = precision_score(y_test, y_pred, zero_division=0)
    rec  = recall_score(y_test, y_pred, zero_division=0)
    f1   = f1_score(y_test, y_pred, zero_division=0)
    tn, fp, fn, tp = confusion_matrix(y_test, y_pred, labels=[0,1]).ravel()

    joblib.dump(model, MODEL_PATH)
    flash(f"模型訓練完成 ✅ Accuracy={acc:.3f}, Precision={prec:.3f}, Recall={rec:.3f}, F1={f1:.3f} (TP={tp}, FP={fp}, TN={tn}, FN={fn})", "success")
    return redirect(url_for("index"))

@app.route("/ml/predict", methods=["GET","POST"])
def ml_predict():
    if not MODEL_PATH.exists():
        flash("尚未訓練模型，請先在首頁按『訓練模型』。", "warning")
        return redirect(url_for("index"))

    model = joblib.load(MODEL_PATH)
    result = None

    if request.method == "POST":
        try:
            vals = {k: float(request.form.get(k)) for k in [
                "MemberBookingCount","MemberCancelRate","DaysBeforeClass","Weekday","ClassDifficulty","SessionCapacity"
            ]}
            X = pd.DataFrame([vals])
            proba = float(model.predict_proba(X)[0][1])
            pred = int(proba >= 0.5)
            result = {"p_cancel": proba, "pred": pred}
        except Exception as e:
            flash(f"輸入資料格式錯誤：{e}", "danger")

    return render_template("predict.html", result=result)

if __name__ == "__main__":
    app.run()

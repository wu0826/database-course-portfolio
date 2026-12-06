import os
import pyodbc
Connection_string = os.environ["COURSE_DB_CONN_STR"]
try:
    Conn=pyodbc.connect(Connection_string)
    cursor=Conn.cursor()
    query="""
            SELECT 身份證字號,姓名,城市,薪水
            FROM 員工
            ORDER BY 身份證字號 DESC
    """
    cursor.execute(query)
    for row in cursor.fetchall():
        print(f"身份證字號:{row.身份證字號},姓名:{row.姓名},城市:{row.城市},薪水:{row.薪水}")
except Exception as e:
    print("連線或查詢失敗:",e)
finally:
    if 'Conn' in locals():
        Conn.close()

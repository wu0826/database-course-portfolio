import os
import pyodbc
import pandas as pd
Connection_string = os.environ["COURSE_DB_CONN_STR"]
try:
    Conn=pyodbc.connect(Connection_string)
    cursor=Conn.cursor()
    query="""
            SELECT 身份證字號,姓名,城市,薪水
            FROM 員工
            ORDER BY 身份證字號 DESC
    """
    df=pd.read_sql(query,Conn)
    output_file="employee_data.xlsx"
    df.to_excel(output_file,index=False,engine="openpyxl")
    print(f"查詢完成，已匯出至{output_file}")
except Exception as e:
    print("連線或查詢失敗:",e)
finally:
    if 'Conn' in locals():
        Conn.close()

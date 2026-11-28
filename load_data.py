import sqlite3
import pandas as pd

df = pd.read_csv("creditcard.csv")          # columns: Time, V1..V28, Amount, Class
df.insert(0, "txn_id", range(1, len(df) + 1))  # add a simple transaction id

with sqlite3.connect("bank.db") as conn:
    df.to_sql("transactions", conn, if_exists="replace", index=False)
    conn.execute("CREATE INDEX IF NOT EXISTS idx_class ON transactions(Class)")
    conn.execute("CREATE INDEX IF NOT EXISTS idx_time ON transactions(Time)")
    print(conn.execute("SELECT COUNT(*) FROM transactions").fetchone()[0], "rows loaded")

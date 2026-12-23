"""Builds funnel.db from events.csv and exports one CSV per dashboard table.
Usage: python run_pipeline.py   (needs pandas)"""
import sqlite3, pandas as pd, pathlib, sys, shutil, tempfile
here = pathlib.Path(__file__).parent
src = here / "events.csv"
if not src.exists():
    sys.exit("events.csv not found: download it from Kaggle (link in README.md) into this folder.")
tmp = pathlib.Path(tempfile.gettempdir()) / "funnel.db"
tmp.unlink(missing_ok=True)
con = sqlite3.connect(tmp)
for chunk in pd.read_csv(src, chunksize=200_000, dtype={"user_id": "int64", "product_id": "int64", "category_id": "int64"}):
    chunk.to_sql("events_raw", con, if_exists="append", index=False)
sqls = sorted((here / "sql").glob("*.sql"))
# 00: load & clean (several statements; last one is the DQ check)
load = sqls[0].read_text(encoding="utf-8")
body, dq = load.split("-- Data-quality checks")
con.executescript(body)
print(pd.read_sql(dq, con).to_string(index=False))
con.execute("DROP TABLE events_raw"); con.commit()
out = here / "outputs"; out.mkdir(exist_ok=True)
for f in sqls[1:]:
    df = pd.read_sql(f.read_text(encoding="utf-8"), con)
    name = f.stem.split("_", 1)[1]
    df.to_csv(out / f"{name}.csv", index=False)
    print(f"\n== {name} ({len(df)} rows)\n", df.head(12).to_string(index=False))
con.execute("VACUUM"); con.close()
shutil.copy(tmp, here / "funnel.db")

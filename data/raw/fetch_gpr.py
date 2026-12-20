"""Download the historical geopolitical risk index (Caldara and Iacoviello, 2022).

Writes data/raw/gpr_monthly.csv, January 2008 to December 2024:
  gprh  GPRH  historical geopolitical risk index, monthly, 1900-2019 mean = 100

Source: data_gpr_export.xls at https://www.matteoiacoviello.com/gpr.htm
(CC BY 4.0). The workbook was built from the release of March 2026; that
release and the one of December 2026 agree for 2008-2024.

No key needed. Run from the package root:

    uv run --project data/raw --group fetch python data/raw/fetch_gpr.py
"""

import io
from datetime import date
from pathlib import Path

import pandas as pd
import requests

URL = "https://www.matteoiacoviello.com/gpr_files/data_gpr_export.xls"

out = Path(__file__).with_name("gpr_monthly.csv")
resp = requests.get(URL, headers={"User-Agent": "mshipping-lng-replication"}, timeout=120)
resp.raise_for_status()
g = pd.read_excel(io.BytesIO(resp.content))
g.index = [f"{d.year}m{d.month}" for d in pd.to_datetime(g["month"])]
months = [f"{y}m{m}" for y in range(2008, 2025) for m in range(1, 13)]
wide = g.loc[months, ["GPRH"]].rename(columns={"GPRH": "gprh"}).astype(float)
assert len(wide) == 204 and wide.notna().all().all(), f"{len(wide)} months"
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# Caldara and Iacoviello (2022), {URL}, CC BY 4.0, downloaded {date.today():%Y-%m-%d}\n")
    f.write("# series: gprh GPRH\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

"""Download the raw US price and output indices from FRED.

Writes data/raw/fred_monthly.csv, January 2008 to December 2024:
  cpi    CPIAUCSL  CPI for all urban consumers, all items, 1982-84=100, seasonally adjusted
  indpro INDPRO    Industrial production index, 2017=100, seasonally adjusted

Needs a free FRED API key in FRED_API_KEY. Run from the package root:

    uv run --project data/raw --group fetch python data/raw/fetch_fred.py

Every series is read as FRED published it on 2026-11-14 (VINTAGE in _fred.py),
the author's download date, so the file matches the author's copy exactly.
"""

from datetime import date
from pathlib import Path

import pandas as pd

from _fred import VINTAGE, observations

SERIES = {"CPIAUCSL": "cpi", "INDPRO": "indpro"}

out = Path(__file__).with_name("fred_monthly.csv")
wide = pd.DataFrame({name: observations(sid) for sid, name in SERIES.items()})
assert len(wide) == 204 and wide.notna().all().all(), f"{len(wide)} months"
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# FRED, vintage {VINTAGE} (ALFRED), downloaded {date.today():%Y-%m-%d}\n")
    f.write("# series: " + "; ".join(f"{n} {s}" for s, n in SERIES.items()) + "\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

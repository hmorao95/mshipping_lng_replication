"""Download the US Economic Policy Uncertainty index (Baker, Bloom and Davis) from FRED.

Writes data/raw/epu_monthly.csv, January 2008 to December 2024:
  epu  USEPUINDXM  Economic Policy Uncertainty Index for the United States,
                   news-based, monthly, 1985-2009 mean = 100

Read as FRED published it on 2026-11-14 (VINTAGE in _fred.py), like
fetch_fred.py.

Needs a free FRED API key in FRED_API_KEY. Run from the package root:

    uv run --project data/raw --group fetch python data/raw/fetch_epu.py
"""

from datetime import date
from pathlib import Path

import pandas as pd

from _fred import VINTAGE, observations

SERIES = {"USEPUINDXM": "epu"}

out = Path(__file__).with_name("epu_monthly.csv")
wide = pd.DataFrame({name: observations(sid) for sid, name in SERIES.items()})
assert len(wide) == 204 and wide.notna().all().all(), f"{len(wide)} months"
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# FRED, vintage {VINTAGE} (ALFRED), downloaded {date.today():%Y-%m-%d}\n")
    f.write("# series: " + "; ".join(f"{n} {s}" for s, n in SERIES.items()) + "\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

"""Download the US Economic Policy Uncertainty index (Baker, Bloom and Davis) from FRED.

Writes data/raw/epu_monthly.csv, January 2008 to December 2024:
  epu  USEPUINDXM  Economic Policy Uncertainty Index for the United States,
                   news-based, monthly, 1985-2009 mean = 100

Kept apart from fetch_fred.py so that refreshing EPU does not re-download the
revised INDPRO vintage that fred_monthly.csv records.

Uses the fred-api wrapper (https://github.com/hmorao95/fred-api), which reads a
free FRED API key from FRED_API_KEY. Run from a clone of the wrapper:

    uv run --project <path-to-fred-api> python data/raw/fetch_epu.py
"""

from datetime import date
from pathlib import Path

from pyfred import FredClient

SERIES = {"USEPUINDXM": "epu"}

out = Path(__file__).with_name("epu_monthly.csv")
df = FredClient().observations(list(SERIES), start="2008-01", end="2024-12")
wide = df.pivot(index="date", columns="series_id", values="value")[list(SERIES)]
wide.columns = list(SERIES.values())
assert len(wide) == 204 and wide.notna().all().all(), f"{len(wide)} months"
wide.index = [f"{d.year}m{d.month}" for d in wide.index]
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# FRED, downloaded {date.today():%Y-%m-%d}\n")
    f.write("# series: " + "; ".join(f"{n} {s}" for s, n in SERIES.items()) + "\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

"""Download the raw US price and output indices from FRED.

Writes data/raw/fred_monthly.csv, January 2008 to December 2024:
  cpi    CPIAUCSL  CPI for all urban consumers, all items, 1982-84=100, seasonally adjusted
  indpro INDPRO    Industrial production index, 2017=100, seasonally adjusted

Uses the fred-api wrapper (https://github.com/hmorao95/fred-api), which reads a
free FRED API key from FRED_API_KEY. Run from a clone of the wrapper:

    uv run --project <path-to-fred-api> python data/raw/fetch_fred.py

FRED serves the latest vintage, and INDPRO is revised, so a later download can
differ slightly from the copy saved here (downloaded on the date in the header).
"""

from datetime import date
from pathlib import Path

from pyfred import FredClient

SERIES = {"CPIAUCSL": "cpi", "INDPRO": "indpro"}

out = Path(__file__).with_name("fred_monthly.csv")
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

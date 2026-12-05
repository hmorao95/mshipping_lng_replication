"""Download the raw EIA crude oil price behind the VAR oil price (poil).

Writes data/raw/eia_oil_monthly.csv: nominal monthly prices in dollars per barrel,
January 2008 to December 2024:
  rac_imported   U.S. crude oil imported acquisition cost by refiners  (R1300____3)

Uses the eia-api wrapper (https://github.com/hmorao95/eia-api), which reads a free
EIA API key from EIA_API_KEY. Run from a clone of the wrapper:

    uv run --project <path-to-eia-api> python data/raw/fetch_eia_oil.py

EIA revises recent months, so a later download can differ slightly from the copy
saved here (downloaded on the date in the file's header).
"""

from datetime import date
from pathlib import Path

import pandas as pd
from eia_api import EIA

SERIES = {
    ("petroleum/pri/rac2", "R1300____3"): "rac_imported",
}

out = Path(__file__).with_name("eia_oil_monthly.csv")
eia = EIA()
cols = {}
for (route, series), name in SERIES.items():
    df = eia.get_data(route, data="value", facets={"series": series},
                      frequency="monthly", start="2008-01", end="2024-12")
    s = df.set_index(pd.PeriodIndex(df["period"], freq="M"))["value"].astype(float).sort_index()
    assert len(s) == 204, f"{series}: {len(s)} months"
    cols[name] = s
wide = pd.DataFrame(cols)
wide.index = [f"{p.year}m{p.month}" for p in wide.index]
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# EIA crude oil prices, nominal monthly, $/bbl, downloaded {date.today():%Y-%m-%d}\n")
    f.write("# series: " + "; ".join(f"{n} {s}" for (_, s), n in SERIES.items()) + "\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

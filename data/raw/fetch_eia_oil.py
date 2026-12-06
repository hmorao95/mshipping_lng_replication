"""Download the raw EIA crude oil price behind the VAR oil price (poil).

Writes data/raw/eia_oil_monthly.csv: nominal monthly prices in dollars per barrel,
January 2008 to December 2024:
  rac_imported   U.S. crude oil imported acquisition cost by refiners  (R1300____3)

Calls the EIA API v2 directly (standard library). Needs a free EIA API key in
EIA_API_KEY (https://www.eia.gov/opendata/register.php). Run from the package root:

    uv run --project data/raw python data/raw/fetch_eia_oil.py

EIA revises recent months, so a later download can differ slightly from the copy
saved here (downloaded on the date in the file's header).
"""

import json
import os
import urllib.parse
import urllib.request
from datetime import date
from pathlib import Path

import pandas as pd

API = "https://api.eia.gov/v2/{route}/data/"
SERIES = {
    ("petroleum/pri/rac2", "R1300____3"): "rac_imported",
}

key = os.environ.get("EIA_API_KEY")
if not key:
    raise SystemExit("Set EIA_API_KEY to a free EIA API key: https://www.eia.gov/opendata/register.php")

out = Path(__file__).with_name("eia_oil_monthly.csv")
cols = {}
for (route, series), name in SERIES.items():
    query = urllib.parse.urlencode({
        "api_key": key, "frequency": "monthly", "data[0]": "value", "facets[series][]": series,
        "start": "2008-01", "end": "2024-12", "sort[0][column]": "period", "sort[0][direction]": "asc",
    })
    with urllib.request.urlopen(f"{API.format(route=route)}?{query}", timeout=60) as response:
        rows = json.load(response)["response"]["data"]
    s = pd.Series({f"{int(r['period'][:4])}m{int(r['period'][5:7])}": float(r["value"]) for r in rows})
    assert len(s) == 204, f"{series}: {len(s)} months"
    cols[name] = s
wide = pd.DataFrame(cols)
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# EIA crude oil prices, nominal monthly, $/bbl, downloaded {date.today():%Y-%m-%d}\n")
    f.write("# series: " + "; ".join(f"{n} {s}" for (_, s), n in SERIES.items()) + "\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

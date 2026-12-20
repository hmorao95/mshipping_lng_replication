"""Rebuild the price and index series of data/data_ngas.xlsx from the raw data.

Each series in the workbook is 100 x log of a raw series, real prices first
divided by CPI/100 (CPIAUCSL, 1982-84 = 100). The constant c absorbs the
units the workbook uses:
    stored = 100 * log(raw / deflator) + c
The script reports, for each series, the constant and the largest deviation
in log points. Deviations of a few hundredths reflect rounding and later
revisions of the raw data.

Run from the package root: uv run --project data/raw python data/raw/check_raw.py
"""

from pathlib import Path

import numpy as np
import pandas as pd

here = Path(__file__).parent
root = here.parent.parent


def read(name):
    if not (here / name).is_file():
        raise SystemExit(f"{name} not found: run data/raw/fetch_fred.py first (needs a free FRED_API_KEY).")
    return pd.read_csv(here / name, comment="#").set_index("date")


d = pd.read_excel(root / "data" / "data_ngas.xlsx", sheet_name="data")
d = d[d.iloc[:, 0].notna()].set_index(d.columns[0])
raw = (read("pinksheet_monthly.csv").join(read("eia_oil_monthly.csv")).join(read("fred_monthly.csv"))
       .join(read("gpr_monthly.csv")))
if (here / "epu_monthly.csv").is_file():
    raw = raw.join(read("epu_monthly.csv"))
assert list(raw.index) == list(d.index), "dates differ"
cpi = raw["cpi"] / 100

# stored column, raw column, deflated by CPI, in the VAR
MAP = [
    ("uscpi", "cpi", False, "endogenous"),
    ("usipi", "indpro", False, "endogenous"),
    ("lng_price", "lng_japan", True, "endogenous"),
    ("poil", "rac_imported", True, "endogenous"),
    ("gprh", "gprh", False, "exogenous"),
    ("epu", "epu", False, "endogenous in rob4"),
]
print(f"{'stored':10s} {'raw series':15s} {'deflated':8s} {'constant c':>10s} {'max dev':>8s}  role")
for col, src, real, role in MAP:
    if src not in raw:
        print(f"{col:10s} skipped: run data/raw/fetch_epu.py to create epu_monthly.csv")
        continue
    y = 100 * np.log(raw[src] / (cpi if real else 1.0))
    k = d[col].astype(float) - y
    c = round(k.mean(), 2)
    print(f"{col:10s} {src:15s} {'CPI' if real else 'no':8s} {c:10.2f} {np.abs(k - c).max():8.3f}  {role}")
print("\nNot rebuilt here: bulk_price and gecon (not redistributable; see data/restricted/README.md), "
      "gscpi (New York Fed), etu (policyuncertainty.com) and cdd (US EIA).")

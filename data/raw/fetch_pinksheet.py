"""Download the raw World Bank Pink Sheet price behind the VAR LNG price (lng_price).

Writes data/raw/pinksheet_monthly.csv: nominal monthly prices, January 2008 to
December 2024, in the World Bank's units.

Uses the worldbank-commodities wrapper (https://github.com/hmorao95/worldbank-commodities-api).
No API key is needed. Run from a clone of the wrapper:

    uv run --project <path-to-worldbank-commodities-api> python data/raw/fetch_pinksheet.py

The Pink Sheet is revised from time to time, so a later download can differ
slightly from the copy saved here (downloaded on the date in the file's header).
"""

from datetime import date
from pathlib import Path

from worldbank_commodities import WorldBankCommodities

SERIES = {
    "Liquefied natural gas, Japan": "lng_japan",   # $/mmbtu -> lng_price
}

out = Path(__file__).with_name("pinksheet_monthly.csv")
wb = WorldBankCommodities()
df = wb.get_prices(freq="monthly", start="2008-01", end="2024-12")
df = df[df["commodity"].isin(SERIES)]
missing = set(SERIES) - set(df["commodity"])
assert not missing, f"not in the Pink Sheet: {missing}"
units = df.drop_duplicates("commodity").set_index("commodity")["unit"]
wide = df.pivot(index="mdates", columns="commodity", values="price")
wide = wide.loc[df.drop_duplicates("mdates")["mdates"], list(SERIES)]
wide.columns = [SERIES[c] for c in wide.columns]
wide.index.name = "date"
with out.open("w", encoding="utf-8", newline="") as f:
    f.write(f"# World Bank Pink Sheet, nominal monthly prices, downloaded {date.today():%Y-%m-%d}\n")
    f.write("# units: " + "; ".join(f"{SERIES[c]} {units[c]}" for c in SERIES) + "\n")
    wide.to_csv(f)
print(f"wrote {out} ({len(wide)} months, {wide.index[0]} to {wide.index[-1]})")

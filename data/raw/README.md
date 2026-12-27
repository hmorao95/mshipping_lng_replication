# Raw price data

The price and index series in `data/data_ngas.xlsx` are stored transformed, as
100 × log, with real prices first divided by US CPI/100. This folder holds the
raw series behind them, the scripts that download them, and a check that
rebuilds the stored series from them.

| Stored series | Raw series | Source | Transformation |
|---|---|---|---|
| `lng_price` | Liquefied natural gas, Japan, $/mmbtu | World Bank Pink Sheet | 100 × log(price / (CPI/100)) + 690.77 |
| `poil` | U.S. crude oil imported acquisition cost by refiners, $/bbl (R1300____3) | US EIA | 100 × log(price / (CPI/100)) |
| `uscpi` | CPI, all urban consumers, SA, 1982–84 = 100 (CPIAUCSL) | FRED | 100 × log(index) |
| `usipi` | Industrial production, SA, 2017 = 100 (INDPRO) | FRED | 100 × log(index) |
| `epu` | Economic Policy Uncertainty Index for the United States (USEPUINDXM) | FRED (Baker, Bloom and Davis) | 100 × log(index) |
| `gprh` | Historical geopolitical risk index (GPRH), 1900–2019 = 100 | Caldara and Iacoviello (2022) | 100 × log(index) |

The constant (100 × log of 1,000) comes from the units the workbook uses. It
is absorbed by the VAR constant and does not affect any result. The VAR uses
`lng_price`, `poil`, `uscpi` and `usipi`, with `gprh` as an exogenous variable;
`epu` enters only the EPU robustness model (`rob4`).

**Files**

- `pinksheet_monthly.csv`: Pink Sheet nominal LNG price (Japan), from
  `fetch_pinksheet.py` (uses the
  [worldbank-commodities](https://pypi.org/project/worldbank-commodities/)
  package, no key).
- `eia_oil_monthly.csv`: EIA imported refiners' acquisition cost, from
  `fetch_eia_oil.py` (uses the
  [pyeia-client](https://pypi.org/project/pyeia-client/) package, needs a free
  `EIA_API_KEY`).
- `fred_monthly.csv` (**not shipped**; run `fetch_fred.py` to create it): CPI
  and industrial production, through the FRED API (needs a free `FRED_API_KEY`).
- `epu_monthly.csv` (**not shipped**; run `fetch_epu.py`): the US Economic
  Policy Uncertainty index, through the same API. It enters only the EPU
  robustness model (`rob4`).
- `gpr_monthly.csv`: the historical geopolitical risk index, from
  `fetch_gpr.py` (the authors' `data_gpr_export.xls`, no key; CC BY 4.0).
- `_fred.py`: the FRED client the two FRED scripts share. It reads each
  series as published on 2026-11-14 (FRED's real-time archive, ALFRED), so
  later revisions do not change the files.
- `check_raw.py`: rebuilds each stored series and reports the largest deviation.

The two FRED files are not shipped because the FRED API terms bar storing or
archiving content retrieved through the API. The series themselves are public
domain (BLS, Federal Reserve Board) or CC BY 4.0 (EPU), and their
stored transformations are in the workbook. This product uses the FRED® API but
is not endorsed or certified by the Federal Reserve Bank of St. Louis.

All files cover January 2008 to December 2024 and record their download date.

**Download** (run from the package root):

```bash
uv run --project data/raw --group fetch python data/raw/fetch_pinksheet.py
uv run --project data/raw --group fetch python data/raw/fetch_eia_oil.py
uv run --project data/raw --group fetch python data/raw/fetch_fred.py
uv run --project data/raw --group fetch python data/raw/fetch_epu.py
uv run --project data/raw --group fetch python data/raw/fetch_gpr.py
```

**Check** (run from the package root):

```bash
uv run --project data/raw python data/raw/check_raw.py
```

On the author's copies (2026-11-14), `uscpi`, `usipi`, `poil`, `gprh` and `epu` match exactly,
and `lng_price` matches to within 0.08 log points. The remaining deviation
reflects rounding and later revisions of the source data. FRED has since
revised INDPRO (an unpinned download moves `usipi` by up to 1.1 log points),
so `_fred.py` pins the 2026-11-14 vintage; the pinned files equal the
author's copies exactly.

**Not rebuilt here.** The Baltic Dry Index (`bulk_price`) and global economic
conditions (`gecon`) cannot be redistributed; see `data/restricted/README.md`.
The Global Supply Chain Pressure Index
(`gscpi`; New York Fed), the energy transportation uncertainty index (`etu`) and cooling-degree
days (`cdd`; US EIA) come from their providers' own files; the license table in
the package README lists their terms.

**Oil price.** `poil` is the real imported refiners' acquisition cost, not WTI.

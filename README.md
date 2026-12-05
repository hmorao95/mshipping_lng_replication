# Replication package — *The effects of shipping disruptions on LNG prices*

**Author:** Hugo Morão (ISEG, University of Lisbon)

This package reproduces every figure and table in the paper from a Bayesian VAR
estimated with the [BEAR toolbox](https://github.com/european-central-bank/BEAR-toolbox).
One driver, `main_replication.m`, builds the main figures and tables. Scripts for
the second-round analyses are listed further down.

**Two kinds of input are not included**, because their owners do not allow
redistribution. The first is the BEAR toolbox 5.2.2: install the official
release as described in `toolboxes/README.md`. The second is three series:

- the shipping price surcharge series of Bini (2025), the instrument (`gscs`
  and its Covid-purged version `gscs_nocovid`);
- the Baltic Dry Index (`bulk_price`);
- the global economic conditions indicator (`gecon`).

`data/restricted/README.md` explains how to obtain them, and
`data/restricted/fill_restricted.m` writes them into the workbook. It also
checks them against the vintage used in the paper. Until they are filled, every
estimation script stops with a message saying what is missing. The figures and
tables in `figures/` and `tables/` are the published outputs, except those that
print a restricted series (listed in `data/restricted/README.md`).

---

## Quick start

1. Open MATLAB (R2024a or later) and `cd` into this folder.
2. Install BEAR 5.2.2 in `toolboxes/BEAR-toolbox` (see `toolboxes/README.md`).
3. Fill the licensed series (see `data/restricted/README.md`).
4. Open **`main_replication.m`**, set `replication_mode = true` and run it. It
   re-estimates the 21 BVARs (hours) and rebuilds `figures/fig1.png` …
   `figures/fig23.png` and the tables, including the ones not shipped.
5. Later runs can use `replication_mode = false`, which reloads the estimates
   just written to `results/` and rebuilds the figures in minutes.

(Optional) run `check_requirements` first. It reports `[OK]/[X]` for the MATLAB
release, the bundled toolboxes and the inputs.

You do **not** need to `addpath` anything or edit any path. The driver
self-resolves its own location and wires everything up. The seed is fixed
(`rng default`) in the driver header, before any estimation. BEAR draws in
parallel (`parfor`), so a rerun reproduces the estimates up to Monte Carlo
error rather than bit for bit: a test rerun of the baseline from this package
(2026-12-05) gave an LNG response at 36 months of 15.06 [6.74, 24.01], against
15.00 [6.74, 24.05] in the paper.

---

## Data availability and licenses

Terms were read on the providers' own pages on 2026-12-05. "Derived" means the
transformed series stored in the workbook (for example 100 × log, CPI-deflated).

| Series (column) | Provider | License or terms | Use allowed | Automated download | Raw redistributable | Derived redistributable | Package ships |
|---|---|---|---|---|---|---|---|
| Shipping price surcharges (`gscs`, `gscs_nocovid`, sheets `data` and `IV`; `price_surcharges_index.xlsx`) | [Lapo Bini](https://lapobini.github.io/), Bini (2025) | No public license; the paper's vintage was shared privately by the author. A later vintage is public at [lapobini.github.io](https://lapobini.github.io/) (`IV_shock.xlsx`) | Research | n/a | No | No | **No** (columns not included; no Figure 1, no event tables) |
| Baltic Dry Index (`bulk_price`) | Baltic Exchange | [Data Policy](https://www.balticexchange.com/en/site-services/data-policy.html) (Nov 2025) and [Terms](https://www.balticexchange.com/en/site-services/terms-and-conditions.html) | Paid licence | No (scraping barred) | No | No | **No** (column not included; no Figure 2) |
| Global economic conditions (`gecon`) | Baumeister, Korobilis and Lee (2022), [datasets page](https://sites.google.com/site/cjsbaumeister/datasets) | No terms found; citation requested | Research, cite | Not stated | Not cleared | Not cleared | **No** (column not included) |
| Global Supply Chain Pressure Index (`gscpi`) | Federal Reserve Bank of New York | [Terms of Use](https://www.newyorkfed.org/privacy/termsofuse) (updated 2023-06-09) | Commercial and non-commercial | Yes | Yes, under the NY Fed terms | Yes, not attributed to the NY Fed | Yes, **under the NY Fed terms**, not CC BY |
| Real LNG price, Japan (`lng_price`) | World Bank Commodity Price Data (Pink Sheet) | [CC BY 4.0](https://datacatalog.worldbank.org/search/dataset/0038238/commodity-prices-history-and-projections) | Any | Not addressed | Yes | Yes, changes indicated | Yes (`data/raw/pinksheet_monthly.csv`, stored column) |
| Real oil price: imported refiners' acquisition cost (`poil`); cooling-degree days (`cdd`) | US Energy Information Administration | [Public domain](https://www.eia.gov/about/copyrights_reuse.php); [API terms](https://www.eia.gov/opendata/terms-of-service.php) | Any | Yes, with key and throttling | Yes | Yes, not presented as EIA's | Yes (`data/raw/eia_oil_monthly.csv`, stored columns) |
| US CPI (`uscpi`) | US Bureau of Labor Statistics (CPIAUCSL) | [Public domain](https://www.bls.gov/opub/copyright-information.htm) | Any | Via FRED API (see below) | Yes | Yes | Stored column; raw file via `fetch_fred.py` |
| US industrial production (`usipi`) | Federal Reserve Board (INDPRO) | [Public domain](https://www.federalreserve.gov/disclaimer.htm) | Any | Via FRED API | Yes | Yes | Stored column; raw file via `fetch_fred.py` |
| Geopolitical risk, historical (`gprh`) | Caldara and Iacoviello (2022) | [CC BY 4.0](https://www.matteoiacoviello.com/gpr.htm) | Any, with attribution | Not stated | Yes | Yes | Yes (stored column) |
| Economic policy uncertainty, US (`epu`) | Baker, Bloom and Davis (2016) | [CC BY 4.0](https://www.policyuncertainty.com) | Any, with attribution | Not stated | Yes | Yes | Stored column; raw file via `fetch_epu.py` |
| Energy transportation uncertainty (`etu`) | Morão (2025), hosted at [policyuncertainty.com](https://www.policyuncertainty.com) | CC BY 4.0 | Any, with attribution | Not stated | Yes | Yes | Yes (stored column) |
| Linear trend (`trend`) | Author | CC BY 4.0 | Any | n/a | Yes | Yes | Yes |

### Versions and extraction dates

The workbook columns were downloaded in March 2026, from the release each
provider had current then. The master workbook they come from was last saved
on 2026-03-29. The columns cover 2008m1–2024m12. The shipped columns are the
version used in the paper, and `mlock.lock.json` records the SHA-256 of each
workbook. The columns that are not shipped are identified by the SHA-256
fingerprints in `data/restricted/README.md`.

| Series (column) | Version | Extracted |
|---|---|---|
| Shipping price surcharges (`gscs`, `gscs_nocovid`) | Vintage shared by Lapo Bini, the author of Bini (2025): 46 non-zero months, 2014–2024 | On file since 2025-07-11 |
| Baltic Dry Index (`bulk_price`) | Month-end close, index points | March 2026 |
| Global economic conditions (`gecon`) | "Standardized GECON", `GECON_indicator.xlsx` | March 2026 |
| Global Supply Chain Pressure Index (`gscpi`) | NY Fed GSCPI | March 2026 |
| LNG Japan (`lng_price`) | World Bank Pink Sheet, monthly prices | March 2026 |
| Oil price (`poil`); cooling-degree days (`cdd`) | EIA, imported refiners' acquisition cost (R1300____3); EIA cooling-degree days | March 2026 |
| US CPI (`uscpi`); US industrial production (`usipi`) | FRED CPIAUCSL; FRED INDPRO | March 2026 |
| Geopolitical risk (`gprh`) | Caldara–Iacoviello historical GPR index | March 2026 |
| Energy transportation uncertainty (`etu`) | Morão (2025) | March 2026 |
| US economic policy uncertainty (`epu`) | FRED USEPUINDXM | 2026-12-05 |
| Raw files `data/raw/pinksheet_monthly.csv`, `eia_oil_monthly.csv` | Pink Sheet and EIA releases current on the download date | 2026-11-14 (recorded in each file) |
| Raw FRED files (not shipped; `fetch_fred.py`, `fetch_epu.py`) | Current FRED vintage when you run the scripts | The author's copies: 2026-11-14 (`fred_monthly.csv`) and 2026-12-05 (`epu_monthly.csv`) |
| BEAR toolbox (not shipped) | 5.2.2, tag `v5.2.2`, commit `29551e6ba54f333a3f3f51ca4518ea967fc5a0f1` | n/a |

The raw files are later vintages than the workbook columns. `data/raw/check_raw.py`
reports how far each stored series is from them.

**Notes.**

- **FRED.** The raw CPI, industrial production and EPU files are not
  shipped: the FRED API terms bar storing or archiving content retrieved through
  the API. `data/raw/fetch_fred.py` and `fetch_epu.py` recreate them with a free
  key. This product uses the FRED® API but is not endorsed or certified by the
  Federal Reserve Bank of St. Louis.
- **Pink Sheet sources.** The World Bank lists third-party sources for some of
  these prices. Its catalog entry licenses the dataset under CC BY 4.0 and
  states no carve-out.
- **Software.** The BEAR toolbox's End User Licence Agreement (European
  Central Bank) bars distribution without the ECB's permission, so it is not
  bundled; `toolboxes/README.md` gives the release tag and commit. export_fig
  (BSD 3-Clause) and mlock (MIT) are bundled under their own licences.
- **What else is not shipped.** Outputs that print a restricted series:
  `fig1.png` (the surcharge series), `fig2.png` (the model's data), and
  `tables/table_events.tex`, `table_events_full.tex` and `table_hd_events.tex`
  (surcharge amounts by month), with `gen_table_events_full.m`, which transcribes
  those amounts. The package also ships no BEAR `results/*.mat` or
  `results/*.xlsx` files, because they store the data. The estimation outputs
  that are shipped (responses, decompositions, coefficient summaries) are model
  results and do not reproduce any series.
- **Citations.** Bini (2025); Benigno, di Giovanni, Groen and Noble (2022) for
  the GSCPI; Baumeister, Korobilis and Lee (2022);
  Caldara and Iacoviello (2022); Baker, Bloom and Davis (2016).
  Sources: World Bank, Commodity Price Data (Pink Sheet); U.S. Energy Information
  Administration; U.S. Bureau of Labor Statistics; Board of Governors of the
  Federal Reserve System.

---

## What's here

```
mshipping_lng_replication/
├── main_replication.m       # the driver: estimation (replication_mode = true) and figures
├── check_inputs.m           # stops any estimation if BEAR or a licensed series is missing
├── check_requirements.m     # environment/dependency check ([OK]/[X])
├── generate_lock.m          # regenerates mlock.lock.json on a clean path
├── mlock.lock.json          # dependency lockfile (SHA-256 of every tracked file)
├── figure_map.csv           # machine-readable Figure ↔ code ↔ data map
├── run_*.m                  # Round-2 estimations (not part of the driver); see below
├── joint_p21a.m, p24_cpi.m, p25_hd.m, p25_out.m, diag_p26.m
│                            # Round-2 post-estimation scripts; see below
├── REQUIREMENTS.txt         # human manifest (products + toolbox versions)
├── LICENSE                  # CC BY 4.0 (author materials) + third-party terms
├── CITATION.cff             # how to cite
├── data/                    # data_ngas.xlsx (licensed columns not included)
│   ├── raw/                 # raw prices behind the 100 x log series, fetch scripts, check
│   └── restricted/          # how to obtain and fill the licensed series
├── settings/                # 21 BEAR specs, the single source of truth
│   └── not_used_in_paper/   # specs behind the Round-2 analyses (sign-only draws, 10,000-draw rerun)
├── results/                 # BEAR estimation summaries (.txt); .mat files are written here
├── figures/                 # final outputs, named by build order (fig1..fig23)
├── tables/                  # generated LaTeX tables, which the paper \inputs
├── toolboxes/               # export_fig (bundled); install BEAR 5.2.2 here (see its README)
└── mlock-0.6.0/             # the lockfile tool (+mlock package), VCS stripped
```

`settings/` is authoritative; everything a run generates flows to `results/`,
`figures/` and `tables/`. Nothing is written to the package root.

---

## Requirements

- **MATLAB R2024a+** (developed on R2024).
- **BEAR 5.2.2**, installed by you from the ECB's GitHub release (its licence
  does not allow redistribution), and **export_fig**, bundled. Versions are
  pinned in `REQUIREMENTS.txt` and `toolboxes/README.md`.
- BEAR uses the Statistics/ML and Optimization toolboxes on some paths.
- Raw-data check (optional): [uv](https://docs.astral.sh/uv/) (`uv run --project data/raw …`).

No internet access is required once BEAR is installed and the licensed series are filled.

---

## Figure ↔ code ↔ data map

Every output traces to the code block that builds it, the spec(s) that feed it
and the `results/*.mat` it reads. The driver builds figures in build order;
`figures/fig<N>.png` was the paper's Figure N in the first submission. The
numbering has since changed (see "Figure numbers in the current manuscript"
below). The full machine-readable manifest is `figure_map.csv`.

| Fig | Title | Spec (`settings/…`) | Result (`results/…`) |
|----:|-------|---------------------|----------------------|
| 1  | Exogenous price surcharges from shipping disruptions (**not shipped**: plots licensed data) | — (reads `data/price_surcharges_index.xlsx`, written by `fill_restricted.m`) | — |
| 2  | The data series in the baseline model (**not shipped**: plots licensed data) | `bear_settings_ngas_proxy.m` | `results_ngas_proxy.mat` |
| 3  | Impulse responses to the shipping disruption shock | `bear_settings_ngas_proxy.m` | `results_ngas_proxy.mat` |
| 4  | Historical decomposition of LNG prices | `bear_settings_ngas_proxy.m` | `results_ngas_proxy.mat` |
| 5  | Impulse responses: identification comparison | `…_proxy.m` + `…_chol.m` | `…_proxy.mat` + `…_chol.mat` |
| 6  | Excluding Covid from the instrument / removing RU–UA war | `…_rob1.m` + `…_rob2.m` | `…_rob1.mat` + `…_rob2.mat` |
| 7  | Including ETU index (exogenous) | `bear_settings_ngas_rob3.m` | `results_ngas_rob3.mat` |
| 8  | Including EPU index (exogenous) | `bear_settings_ngas_rob4.m` | `results_ngas_rob4.mat` |
| 9  | Including cooling-degree days (exogenous) | `bear_settings_ngas_rob5.m` | `results_ngas_rob5.mat` |
| 10 | BVAR(6) | `bear_settings_ngas_rob6.m` | `results_ngas_rob6.mat` |
| 11 | BVAR(9) | `bear_settings_ngas_rob7.m` | `results_ngas_rob7.mat` |
| 12 | Normal-Wishart prior | `bear_settings_ngas_rob8.m` | `results_ngas_rob8.mat` |
| 13 | Normal-Diffuse prior | `bear_settings_ngas_rob9.m` | `results_ngas_rob9.mat` |
| 14 | Independent Normal-Wishart prior | `bear_settings_ngas_rob10.m` | `results_ngas_rob10.mat` |
| 15 | λ₁=2, λ₂=1 | `bear_settings_ngas_rob11.m` | `results_ngas_rob11.mat` |
| 16 | Hyperparameters by grid search | `bear_settings_ngas_rob12.m` | `results_ngas_rob12.mat` |
| 17 | Diagonal residual covariance matrix (Minnesota prior 12) | `bear_settings_ngas_rob13.m` | `results_ngas_rob13.mat` |
| 18 | Without sum-of-coefficients prior | `bear_settings_ngas_rob14.m` | `results_ngas_rob14.mat` |
| 19 | Without dummy-initial-observation prior | `bear_settings_ngas_rob15.m` | `results_ngas_rob15.mat` |
| 20 | Linear trend | `bear_settings_ngas_rob16.m` | `results_ngas_rob16.mat` |
| 21 | Without a constant | `bear_settings_ngas_rob17.m` | `results_ngas_rob17.mat` |
| 22 | Re-estimated over Feb 2014 – Dec 2024 (subsample) | `bear_settings_ngas_2014.m` | `results_ngas_2014.mat` |
| 23 | Alternative variable ordering (standard vs reordered Cholesky) | `…_chol.m` + `…_chol2.m` | `…_chol.mat` + `…_chol2.mat` |
| Table | FEVD | `bear_settings_ngas_proxy.m` | `results_ngas_proxy.mat` |

All models share one IRF horizon, and the sign-restricted models share one
7-variable panel. The driver asserts this (the "consistency guard") right after
loading, so a mixed-vintage `results/` fails with a plain-English message
rather than a cryptic error. (The Cholesky specs `chol`/`chol2` order the
surcharge series first, giving them an 8-variable vector.)

> **A few section headers in the driver are historical labels** (e.g. the
> block that builds Fig 9 is titled "4 lags" but the spec adds cooling-degree
> days; Fig 15's block says "VAR-OLS"). The paper title and the spec are what
> each figure actually shows; see the `notes` column of `figure_map.csv`.

### Covid robustness (Figure 6)

For rob1 the Covid robustness **purges the pandemic from the instrument**. The
correlation instrument is `gscs_nocovid` (the surcharge series with the
Covid-period events zeroed, in the `data_ngas.xlsx` `IV` sheet), and no Covid
dummy is added. This re-identifies the shock so
it cannot load on the pandemic period by construction.

### Alternative variable ordering (Figure 23)

`bear_settings_ngas_chol2` is a Cholesky spec with the endogenous variables
**reordered** (US CPI and US IPI moved up, right after GSCPI). Figure 23 overlays
`chol` (standard order) and `chol2` (reordered) under Cholesky identification,
because the baseline sign+correlation scheme is ordering-invariant. Because
`chol2` reorders the vector, each panel pulls a different IRF row
(`chol2Remap = [2 5 6 7 8 3 4]`).

---

## Round-2 analyses (reviewer points P2.1a–P2.6)

The revision adds analyses that are **not** run by `main_replication.m`. They
read the estimates and, where marked, the larger sign-restricted draws below.
All tables and figures are written to `tables/` and `figures/`, and the paper
`\input`s or `\includegraphics`-es them. Paper numbers refer to the current
manuscript.

| Paper object | Script | Reads | Reply point |
|---|---|---|---|
| Table 7 (joint specification, instrument contribution) | `joint_p21a.m` | `dev/…prewarsign.mat`, `dev/…proxysign.mat`, `data_ngas.xlsx` | P2.1a |
| Table 8, Figure 5 (US CPI across specifications) | `p24_cpi.m` | `proxy`, `rob1`, `rob2`, `dev/…prewarsign.mat`, `dev/…proxysign.mat` | P2.4 |
| Table 5, Figure 4 (event-level historical decomposition; Table 5 not shipped) | `p25_hd.m`, then `p25_out.m` | `results_ngas_proxy.mat` | P2.5 |
| Table 11, Figure 7 (posterior diagnostics, appendix) | `diag_p26.m` | `proxy`, `dev/…proxy10k.mat` | P2.6 |

(`dev/` is `results/dev_not_used_in_paper/`.)

**Estimations that feed them** (long; each writes to
`results/dev_not_used_in_paper/` and leaves the baseline untouched):

| Script | Specification (`settings/not_used_in_paper/`) | Draws | Time |
|---|---|---|---|
| `run_prewarsign.m` | `bear_settings_ngas_prewarsign`: sign restrictions only, sample to 2021m12 | 12,000 | about 20 min |
| `run_signonly.m` | `bear_settings_ngas_proxysign`: sign restrictions only, full sample | 3,000 | minutes |
| `run_p26_10k.m` | `bear_settings_ngas_proxy10k`: baseline, new seed | 10,000 | about 20 min |

**Run order:** `main_replication` with `replication_mode = true`, then the
`run_*.m` estimations, then the post-estimation scripts, each with
`matlab -batch "<name>"`: `diag_p26`, `joint_p21a`, `p24_cpi`, `p25_hd`,
`p25_out`. `check_requirements` reports which inputs are present. The
month-by-month instrument table of the appendix (Table 10) transcribes Bini
(2025) and is not part of this package.

**Why the joint specification is filtered, not estimated.** Imposing the
Covid-purged instrument and the pre-war sample together accepts almost no
draws, so BEAR cannot simulate it directly. A correlation-restricted
specification is the sign-restricted one filtered by the correlation test
(`bear.CheckCorrelWithIV`), so `joint_p21a.m` and `p24_cpi.m` start from
sign-restricted draws and keep those that pass the test with the named
instrument. Applied with the full instrument, the filter reproduces the directly
estimated baseline. The scripts print the check. A direct estimation of the
joint specification was stopped after 75 minutes with almost no accepted draws.

**Instrument vintage.** The paper uses the surcharge series shared by its author
(46 non-zero months; not shipped). The series he currently releases
(`IV_shock.xlsx` at [lapobini.github.io](https://lapobini.github.io/)) differs in
12 of those months, including March 2020, which is absent from the current
release. `fill_restricted.m` reports whether the series you supply matches the
paper's vintage.

**Raw price data.** The price series in `data/data_ngas.xlsx` are stored as
100 × log, real prices deflated by US CPI. `data/raw/` holds the raw series, the
scripts that download them and a check that rebuilds the stored series; see its
README. The oil price is the real imported refiners' acquisition cost (EIA),
not WTI.

**Figure numbers in the current manuscript.** The PNG numbering follows the
driver's build order. In the manuscript, `fig3` is Figure 3, `fig2` is
Figure 6, `fig5` is Figure 8, `fig6` is Figure 9, `fig22` is Figure 10, `fig23`
is Figure 11 and `fig7`…`fig21` are Figures 12–26 in the same order. `fig1`
and `fig4` are no longer used.

---


## Integrity lock (mlock)

The lockfile `mlock.lock.json` is produced by [mlock](https://github.com/hmorao95/mlock)
(bundled under `mlock-0.6.0/`). It discovers the driver's dependencies via
`requiredFilesAndProducts`, pins every tracked file by SHA-256, and records the
MATLAB release and product versions. A run verifies against it and warns on
drift. The shipped lock describes the package as distributed: without BEAR and
without the licensed columns. Adding them and re-estimating therefore
produces expected drift.
Regenerate it after a full re-estimation with:

```matlab
generate_lock
```

To gate the package in one call (it PASSes only if contents, the dependency set
and the environment all match):

```matlab
addpath('mlock-0.6.0'); mlock.audit('mlock.lock.json')
```

The lock must contain **0 external files**; a non-empty `external_files` means
an unbundled dependency or a polluted path. It stores relative and
`$MATLABROOT` paths, so it is portable.

---

## Notes

- Prefer a full top-to-bottom run over section-by-section execution. Absolute
  paths make the driver robust to it, but a clean run (`clear; run main_replication`)
  from a fresh workspace is the intended path.
- A full re-estimation writes into this package's `results/`.

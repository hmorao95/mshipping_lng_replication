# Replication package — *Shipping disruptions and LNG prices: evidence from shipping surcharges*

**Author:** Hugo Morão (ISEG, University of Lisbon)

This package reproduces the paper's estimated figures and tables from a Bayesian
VAR estimated with the [BEAR toolbox](https://github.com/european-central-bank/BEAR-toolbox).
The driver, `main_replication.m`, estimates the models and builds most of them;
five short scripts build the rest (see "Tables built outside the driver").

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
   re-estimates the 21 BVARs (hours), writes the figures to `figures/` and
   Tables 1, 3, 4 and 6 to `tables/`, including Figure 6 (`fig2.png`) and
   Table 1, which are not shipped.
5. Later runs can use `replication_mode = false`, which reloads the estimates
   just written to `results/` and rebuilds the figures in minutes.

(Optional) run `check_requirements` first. It reports `[OK]/[X]` for the MATLAB
release, the bundled toolboxes and the inputs.

You do **not** need to `addpath` anything or edit any path. The driver
self-resolves its own location and wires everything up. The seed is fixed
(`rng default`) in the driver header, before any estimation. BEAR draws in
parallel (`parfor`), so a rerun reproduces the estimates up to Monte Carlo
error rather than bit for bit. For scale, the baseline LNG response at 36
months is 8.80 [2.14, 15.54] in the paper, and its replication with 10,000 draws
and a different seed gives a median of 8.87 (Table 11).

---

## Data availability and licenses

Terms were read on the providers' own pages on 2026-12-05. "Derived" means the
transformed series stored in the workbook (for example 100 × log, CPI-deflated).

| Series (column) | Provider | License or terms | Use allowed | Automated download | Raw redistributable | Derived redistributable | Package ships |
|---|---|---|---|---|---|---|---|
| Shipping price surcharges (`gscs`, `gscs_nocovid`, sheets `data` and `IV`; `price_surcharges_index.xlsx`) | [Lapo Bini](https://lapobini.github.io/), Bini (2025) | No public license; the paper's vintage was shared privately by the author. A later vintage is public at [lapobini.github.io](https://lapobini.github.io/) (`IV_shock.xlsx`) | Research | n/a | No | No | **No** (columns not included; no event tables) |
| Baltic Dry Index (`bulk_price`) | Baltic Exchange | [Data Policy](https://www.balticexchange.com/en/site-services/data-policy.html) (Nov 2025) and [Terms](https://www.balticexchange.com/en/site-services/terms-and-conditions.html) | Paid licence | No (scraping barred) | No | No | **No** (column not included; no Figure 6) |
| Global economic conditions (`gecon`) | Baumeister, Korobilis and Lee (2022), [datasets page](https://sites.google.com/site/cjsbaumeister/datasets) | No terms found; citation requested | Research, cite | Not stated | Not cleared | Not cleared | **No** (column not included) |
| Global Supply Chain Pressure Index (`gscpi`) | Federal Reserve Bank of New York | [Terms of Use](https://www.newyorkfed.org/privacy/termsofuse) (updated 2023-06-09) | Commercial and non-commercial | Yes | Yes, under the NY Fed terms | Yes, not attributed to the NY Fed | Yes, **under the NY Fed terms**, not CC BY |
| Real LNG price, Japan (`lng_price`) | World Bank Commodity Price Data (Pink Sheet) | [CC BY 4.0](https://datacatalog.worldbank.org/search/dataset/0038238/commodity-prices-history-and-projections) | Any | Not addressed | Yes | Yes, changes indicated | Yes (`data/raw/pinksheet_monthly.csv`, stored column) |
| Real oil price: imported refiners' acquisition cost (`poil`); cooling-degree days (`cdd`) | US Energy Information Administration | [Public domain](https://www.eia.gov/about/copyrights_reuse.php); [API terms](https://www.eia.gov/opendata/terms-of-service.php) | Any | Yes, with key and throttling | Yes | Yes, not presented as EIA's | Yes (`data/raw/eia_oil_monthly.csv`, stored columns) |
| US CPI (`uscpi`) | US Bureau of Labor Statistics (CPIAUCSL) | [Public domain](https://www.bls.gov/opub/copyright-information.htm) | Any | Via FRED API (see below) | Yes | Yes | Stored column; raw file via `fetch_fred.py` |
| US industrial production (`usipi`) | Federal Reserve Board (INDPRO) | [Public domain](https://www.federalreserve.gov/disclaimer.htm) | Any | Via FRED API | Yes | Yes | Stored column; raw file via `fetch_fred.py` |
| Geopolitical risk, historical (`gprh`) | Caldara and Iacoviello (2022) | [CC BY 4.0](https://www.matteoiacoviello.com/gpr.htm) | Any, with attribution | Not stated | Yes | Yes | Yes (`data/raw/gpr_monthly.csv`, stored column) |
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
| Raw file `data/raw/gpr_monthly.csv` | Caldara–Iacoviello `data_gpr_export.xls`; equal to the March 2026 release for 2008–2024 | 2026-12-18 (recorded in the file) |
| Raw FRED files (not shipped; `fetch_fred.py`, `fetch_epu.py`) | FRED vintage of 2026-11-14 (ALFRED), pinned in `_fred.py` | Fetched when you run the scripts; equal to the author's copies |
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
  `figures/fig2.png` (Figure 6, the model's data), and
  `tables/table_events.tex`, `table_events_full.tex` and `table_hd_events.tex`
  (Tables 1, 10 and 5: surcharge amounts by month), with `gen_table_events_full.m`,
  which transcribes those amounts. The package also ships no BEAR `results/*.mat` or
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
├── run_*.m                  # estimations for Tables 7, 8 and 11 (outside the driver)
├── table_*.m, hd_events.m   # build Tables 5, 7, 8, 11 and Figures 4, 5, 7; see below
├── REQUIREMENTS.txt         # human manifest (products + toolbox versions)
├── LICENSE                  # CC BY 4.0 (author materials) + third-party terms
├── CITATION.cff             # how to cite
├── data/                    # data_ngas.xlsx (licensed columns not included)
│   ├── raw/                 # raw prices behind the 100 x log series, fetch scripts, check
│   └── restricted/          # how to obtain and fill the licensed series
├── settings/                # 21 BEAR specs, the single source of truth
│   └── auxiliary/           # specs for Tables 7, 8 and 11 (sign-only draws, 10,000-draw rerun)
├── results/                 # BEAR estimation summaries (.txt); .mat files are written here
├── figures/                 # final outputs, under the names the paper uses (see the map)
├── tables/                  # generated LaTeX tables, which the paper \inputs
├── toolboxes/               # export_fig (bundled); install BEAR 5.2.2 here (see its README)
└── mlock-0.7.1/             # the lockfile tool (+mlock package), VCS stripped
```

`settings/` is authoritative; everything a run generates flows to `results/`,
`figures/` and `tables/`. Nothing is written to the package root.

---

## Requirements

- **MATLAB R2024a+** (developed on R2024a; last tested on R2026a, 2026-12-05).
- **BEAR 5.2.2**, installed by you from the ECB's GitHub release (its licence
  does not allow redistribution), and **export_fig**, bundled. Versions are
  pinned in `REQUIREMENTS.txt` and `toolboxes/README.md`.
- MATLAB products BEAR calls: Econometrics, Global Optimization, Optimization,
  Parallel Computing, and Statistics and Machine Learning toolboxes.
- Raw-data check (optional): [uv](https://docs.astral.sh/uv/) (`uv run --project data/raw …`).

No internet access is required once BEAR is installed and the licensed series are filled.

---

## Figure ↔ code ↔ data map

Every estimated figure and table in the manuscript, in manuscript order, with
the code that builds it and the specifications (`settings/…`; `auxiliary/` is
`settings/auxiliary/`) whose results it reads. A spec `<tag>` writes
`results/results_ngas_<tag>.mat`. The PNG names are the ones the paper's
`\includegraphics` uses, so they do not follow the manuscript numbers.
`figure_map.csv` holds the same map with the result files, inputs and notes.
Tables 2 and 9 (sign restrictions, data sources) are typed in the paper.
Numbers run through the appendix. In the journal's layout the appendix items
carry a letter with the same number: Table 9 is Table A.9, Figure 6 is
Figure A.6 and Figure 8 is Figure B.8.

| Manuscript | Content | Output | Code | Specs |
|---|---|---|---|---|
| Table 1 (**not shipped**) | Major disruption events in the surcharge series | `tables/table_events.tex` | `main_replication.m:401` | — |
| Figure 3 | Impulse responses to the shipping disruption shock | `figures/fig3.png` | `main_replication.m:482` | `proxy` |
| Table 3 | Forecast error variance decomposition | `tables/table_fevd.tex` | `main_replication.m:246` | `proxy` |
| Table 4 | Shipping disruption shock: contribution to the 2020-2022 price surge | `tables/table_hd.tex` | `main_replication.m:444` | `proxy` |
| Table 5 (**not shipped**) and Figure 4 | Event-level historical decomposition of the LNG price | `tables/table_hd_events.tex`, `figures/fig_hd_events.pdf` | `hd_events.m`, `table_hd_events.m` | `proxy` |
| Table 6 | Robustness summary: LNG price response at h = 36 | `tables/table_rob_summary.tex` | `main_replication.m:317` | all specs |
| Table 7 | What the instrument adds: pandemic events and the pre-war sample | `tables/table_joint.tex` | `table_joint.m` | `auxiliary/prewarsign`, `auxiliary/proxysign` |
| Table 8 and Figure 5 | US consumer prices across specifications | `tables/table_cpi_specs.tex`, `figures/fig_cpi_specs.pdf` | `table_cpi_specs.m` | `proxy`, `rob1`, `rob2`, `auxiliary/prewarsign`, `auxiliary/proxysign` |
| Figure 6 (**not shipped**) | The data series in the baseline model | `figures/fig2.png` | `main_replication.m:214` | `proxy` |
| Table 10 (**not in this package**) | The surcharge instrument, month by month | `tables/table_events_full.tex` | — | — |
| Table 11 and Figure 7 | Posterior simulation diagnostics | `tables/table_convergence.tex`, `figures/fig_convergence.pdf` | `table_convergence.m` | `proxy`, `auxiliary/proxy10k` |
| Figure 8 | Impulse responses: identification strategy comparison | `figures/fig5.png` | `main_replication.m:529` | `proxy`, `chol` |
| Figure 9 | Covid-related surcharges purged from the instrument and pre-2022 sample | `figures/fig6.png` | `main_replication.m:593` | `rob1`, `rob2` |
| Figure 10 | Re-estimated over February 2014 to December 2024 | `figures/fig22.png` | `main_replication.m:1597` | `2014` |
| Figure 11 | Alternative variable ordering (standard vs reordered Cholesky) | `figures/fig23.png` | `main_replication.m:1661` | `chol`, `chol2` |
| Figure 12 | Model including ETU index as exogenous variable | `figures/fig7.png` | `main_replication.m:660` | `rob3` |
| Figure 13 | Model including EPU index as exogenous variable | `figures/fig8.png` | `main_replication.m:723` | `rob4` |
| Figure 14 | Model including cooling-degree days as exogenous variable | `figures/fig9.png` | `main_replication.m:786` | `rob5` |
| Figure 15 | Results from a BVAR(6) | `figures/fig10.png` | `main_replication.m:849` | `rob6` |
| Figure 16 | Results from a BVAR(9) | `figures/fig11.png` | `main_replication.m:911` | `rob7` |
| Figure 17 | BVAR with Normal-Wishart prior | `figures/fig12.png` | `main_replication.m:974` | `rob8` |
| Figure 18 | BVAR with Normal-Diffuse prior | `figures/fig13.png` | `main_replication.m:1036` | `rob9` |
| Figure 19 | BVAR with Independent Normal-Wishart prior | `figures/fig14.png` | `main_replication.m:1098` | `rob10` |
| Figure 20 | BVAR with lambda1=2 and lambda2=1 | `figures/fig15.png` | `main_replication.m:1163` | `rob11` |
| Figure 21 | BVAR with hyperparameters optimized by grid search | `figures/fig16.png` | `main_replication.m:1225` | `rob12` |
| Figure 22 | BVAR with the residual covariance fixed at its diagonal | `figures/fig17.png` | `main_replication.m:1288` | `rob13` |
| Figure 23 | BVAR without sum-of-coefficients prior | `figures/fig18.png` | `main_replication.m:1351` | `rob14` |
| Figure 24 | BVAR without dummy initial observation prior | `figures/fig19.png` | `main_replication.m:1413` | `rob15` |
| Figure 25 | BVAR with a linear trend | `figures/fig20.png` | `main_replication.m:1475` | `rob16` |
| Figure 26 | BVAR without a constant | `figures/fig21.png` | `main_replication.m:1536` | `rob17` |

All models share one IRF horizon, and the sign-restricted models share one
7-variable panel. The driver asserts this (the "consistency guard") right after
loading, so a mixed-vintage `results/` fails with a plain-English message
rather than a cryptic error. (The Cholesky specs `chol`/`chol2` order the
surcharge series first, giving them an 8-variable vector.)

### Covid robustness (Figure 9)

For rob1 the Covid robustness **purges the pandemic from the instrument**. The
correlation instrument is `gscs_nocovid` (the surcharge series with the
Covid-period events zeroed, in the `data_ngas.xlsx` `IV` sheet), and no Covid
dummy is added. This re-identifies the shock so
it cannot load on the pandemic period by construction.

### Alternative variable ordering (Figure 11)

`bear_settings_ngas_chol2` is a Cholesky spec with the endogenous variables
**reordered** (US CPI and US IPI moved up, right after GSCPI). Figure 11 (`fig23.png`) overlays
`chol` (standard order) and `chol2` (reordered) under Cholesky identification,
because the baseline sign+correlation scheme is ordering-invariant. Because
`chol2` reorders the vector, each panel pulls a different IRF row
(`chol2Remap = [2 5 6 7 8 3 4]`).

---

## Tables built outside the driver

These tables and figures are **not** built by `main_replication.m`. The scripts
read the estimates and, where marked, the larger sign-restricted draws below.
All tables and figures are written to `tables/` and `figures/`, and the paper
`\input`s or `\includegraphics`-es them. Paper numbers refer to the current
manuscript.

| Paper object | Script | Reads |
|---|---|---|
| Table 7 (joint specification, instrument contribution) | `table_joint.m` | `aux/…prewarsign.mat`, `aux/…proxysign.mat`, `data_ngas.xlsx` |
| Table 8, Figure 5 (US CPI across specifications) | `table_cpi_specs.m` | `proxy`, `rob1`, `rob2`, `aux/…prewarsign.mat`, `aux/…proxysign.mat` |
| Table 5, Figure 4 (event-level historical decomposition; Table 5 not shipped) | `hd_events.m`, then `table_hd_events.m` | `results_ngas_proxy.mat` |
| Table 11, Figure 7 (posterior diagnostics, appendix) | `table_convergence.m` | `proxy`, `aux/…proxy10k.mat` |

(`aux/` is `results/auxiliary/`.)

**Estimations that feed them** (long; each writes to
`results/auxiliary/` and leaves the baseline untouched):

| Script | Specification (`settings/auxiliary/`) | Draws | Time |
|---|---|---|---|
| `run_prewarsign.m` | `bear_settings_ngas_prewarsign`: sign restrictions only, sample to 2021m12 | 12,000 | about 20 min |
| `run_signonly.m` | `bear_settings_ngas_proxysign`: sign restrictions only, full sample | 3,000 | minutes |
| `run_proxy10k.m` | `bear_settings_ngas_proxy10k`: baseline, new seed | 10,000 | about 20 min |

**Run order:** `main_replication` with `replication_mode = true`, then the
`run_*.m` estimations, then the post-estimation scripts, each with
`matlab -batch "<name>"`: `table_convergence`, `table_joint`,
`table_cpi_specs`, `hd_events`, `table_hd_events`. `check_requirements`
reports which inputs are present. The month-by-month instrument table of the
appendix (Table 10) transcribes Bini (2025) and is not part of this package.

**Why the joint specification is filtered, not estimated.** Imposing the
Covid-purged instrument and the pre-war sample together accepts almost no
draws, so BEAR cannot simulate it directly. A correlation-restricted
specification is the sign-restricted one filtered by the correlation test
(`bear.CheckCorrelWithIV`), so `table_joint.m` and `table_cpi_specs.m` start from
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

---

## Integrity lock (mlock)

The lockfile `mlock.lock.json` is produced by [mlock](https://github.com/hmorao95/mlock)
(bundled under `mlock-0.7.1/`). It discovers the driver's dependencies via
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
addpath('mlock-0.7.1'); mlock.audit('mlock.lock.json', AllowShadowing=true)
```

`AllowShadowing=true` is needed once BEAR is installed: BEAR ships a
`Contents.m` and its own `mustBeInRange.m`, which share names with core MATLAB
files, and mlock otherwise stops before analysing a project that shadows them.

The lock must contain **0 external files**; a non-empty `external_files` means
an unbundled dependency or a polluted path. It stores relative and
`$MATLABROOT` paths, so it is portable.

---

## Notes

- Prefer a full top-to-bottom run over section-by-section execution. Absolute
  paths make the driver robust to it, but a clean run (`clear; run main_replication`)
  from a fresh workspace is the intended path.
- A full re-estimation writes into this package's `results/`.

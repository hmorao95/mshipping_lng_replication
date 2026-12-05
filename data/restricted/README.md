# Series not included in this package

Three series used by the models are not redistributed. The workbook
`data/data_ngas.xlsx` holds only the series that may be shared: their columns,
and the instrument columns of sheet `IV`, are not included, and `data/price_surcharges_index.xlsx` is not shipped. Every
estimation script calls `check_inputs.m` first and stops with a message
pointing here when they are missing.

| Column | Series | Provider | Why it is not included | Used by |
|---|---|---|---|---|
| `gscs`, `gscs_nocovid` (sheets `data` and `IV`) | Shipping price surcharge series, USD per forty-foot container, and the same series without the Covid-related events (Bini, 2025) | Lapo Bini | The paper uses a vintage shared privately by its author. No license allows redistribution. | every model (instrument; `gscs_nocovid` in `rob1`; endogenous in `chol`, `chol2`) |
| `bulk_price` | Baltic Dry Index | Baltic Exchange | Paid licence. The [Data Policy](https://www.balticexchange.com/en/site-services/data-policy.html) (read 2026-12-05) bars redistribution, derived data and display on a public website. | every model (endogenous) |
| `gecon` | Global economic conditions indicator (Baumeister, Korobilis and Lee, 2022) | [Christiane Baumeister](https://sites.google.com/site/cjsbaumeister/datasets) | No terms of use found; the file only asks for a citation. | every model (endogenous) |

For the same reason the package ships no output that prints these series:

- no `results/*.mat` files (BEAR stores the data inside them);
- no BEAR `results/*.xlsx` files (their "actual fitted" sheets hold the data);
- no `figures/fig1.png`, which plots the surcharge series;
- no `figures/fig2.png`, which plots the model's data;
- no `tables/table_events.tex`, `table_events_full.tex` or `table_hd_events.tex`,
  which list surcharge amounts. The script behind `table_events_full.tex`,
  `gen_table_events_full.m`, is also left out, because it transcribes amounts
  from Bini (2025).

## How to fill them

1. Obtain the series, monthly, January 2008 to December 2024:
   - **Surcharge series:** the paper's vintage comes from Lapo Bini, the author
     of Bini (2025); ask him for it.
     - His current public release (`IV_shock.xlsx` at
       [lapobini.github.io](https://lapobini.github.io/)) is a later vintage. It
       differs in 12 of the 46 non-zero months and has no Covid-purged variant.
     - `gscs_nocovid` removes the Covid-related events from `gscs`.
     - The series is zero before 2014.
   - **Baltic Dry Index:** from the Baltic Exchange or a licensed vendor. The
     paper uses the **close on the last trading day of each month**, in index points.
   - **GECON:** download `GECON_indicator.xlsx` from Baumeister's datasets page and
     take the column **"Standardized GECON"**.
2. Save them in this folder as CSV files with a header row and dates as `YYYY-MM`:

   ```
   surcharges_monthly.csv  date,gscs,gscs_nocovid
   bdi_monthly.csv         date,bdi
   gecon_monthly.csv       date,gecon
   ```

3. In MATLAB, from this folder, run `fill_restricted`. It adds the columns
   below to the workbook, after the last column (the surcharge columns to the
   `data` and `IV` sheets). BEAR finds every column by its
   header, so the position does not matter. It also writes `data/price_surcharges_index.xlsx` from `gscs`.

   | Column | Stored value |
   |---|---|
   | `gscs`, `gscs_nocovid` | as given |
   | `bulk_price` | `100*log(bdi)` |
   | `gecon` | `gecon` as downloaded |

   The filled workbook, your CSV files and the outputs listed above contain
   data that cannot be redistributed: do not commit or share them. `.gitignore`
   excludes the CSV files and the outputs, but not the workbook, which is
   tracked.

## Vintage used in the paper

The paper uses the Baltic Dry Index and GECON as downloaded in March 2026,
and the surcharge series in the version Lapo Bini shared, on file since
2025-07-11. `fill_restricted` compares each column it writes with that
vintage. The fingerprint is the SHA-256 of the lines `<label>,<value to 4 decimals>`
for 2008m1–2024m12, with labels as in the workbook (`2008m1`, …), joined by
newlines:

| Column | SHA-256 of the paper vintage |
|---|---|
| `gscs` | `12e4dad8dc90b858e2aca6eabc976b694b43e908281f6994cdb15f56dab93796` |
| `gscs_nocovid` | `06932dae1707b07c2bff0f4c8909724ec0895bf366028772b41f3497c88c2523` |
| `bulk_price` | `6523efd63d0e612b5025af7cc5af13eb8eccb4b8e3440b26b0fccc66e64764d5` |
| `gecon` | `ce49a4071e5fc43fc6ff8aaec3d5f10923fea7c8b92e8ef0c0ff6ed08d178520` |

The month-end Baltic Dry Index closes should reproduce the `bulk_price`
fingerprint exactly. GECON is revised as new data arrive. A download after March 2026 may
not match (the December 2026 GECON file already differs), and
the estimates will then differ slightly from the published ones. The script
reports a mismatch but still writes the column.

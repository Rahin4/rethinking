# Replication Package: Degrees Without Direction

**Title:** Degrees Without Direction: How Skill Composition and Governance Shape Macroeconomic Growth  
**Author:** Ataharul Islam Rahin (Department of Economics, SUST)

## Directory Structure

* `master.do` — Master orchestrator script; sets global paths, installs required SSC packages, and executes Scripts `01` through `04`.
* `code/01\_clean\_build.do` — Imports raw data from `data/raw/`, constructs log skill ratios, workforce shares, DOLS first-difference leads/lags, and saves `data/clean\_panel.dta`.
* `code/02\_diagnostics.do` — Generates descriptive statistics and VIFs (Table A2), panel specification diagnostics, Pesaran (2007) CIPS unit-root tests, Pedroni (2004) cointegration tests, and CCE-MG benchmarks (Table 2).
* `code/03\_main\_models.do` — Estimates Aligned Pooled Panel DOLS, Two-Way Fixed Effects, institutional moderation (Tables 3 and A3), and development-regime split/interacted models with Wald tests (Table 4).
* `code/04\_robustness.do` — Estimates workforce share specifications, fiscal lag and winsorized FDI checks, attrition audits (Table 5), 5-year structural period averages, and diagnostic annual Difference GMM models (Table 6).
* `output/tables/` — Automated `.rtf` regression tables generated via `esttab`.
* `output/logs/` — Full execution log (`master\_replication.log`).

## Instructions to Replicate

1. Place the raw panel CSV file in `data/raw/`.
2. Open `master.do` in Stata (version 17.0 or higher) and update `global ROOT` on line 18 to match your local folder path.
3. Run `master.do`. All datasets, logs, and `.rtf` tables will build automatically.


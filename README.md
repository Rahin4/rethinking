<div align="center">

# Rethinking Human Capital and Growth
### *The Roles of Skill Composition and Institutional Quality*

**Ataharul Islam Rahin**  
*Department of Economics, Shahjalal University of Science and Technology (SUST), Sylhet 3114, Bangladesh*  
📧 [rahin4464@gmail.com](mailto:rahin4464@gmail.com)

[![Stata 17+](https://img.shields.io/badge/Stata-17.0%2B-1a5f7a?style=for-the-badge&logo=stata&logoColor=white)](https://www.stata.com/)
[![Sample](https://img.shields.io/badge/Panel-43%20Economies%20%7C%201996--2019-2e8b57?style=for-the-badge)](https://databank.worldbank.org/source/world-development-indicators)
[![Observations](https://img.shields.io/badge/Observations-871%20Country--Years-4a6fa5?style=for-the-badge)](#data--sample-overview)
[![License: MIT](https://img.shields.io/badge/License-MIT-f4a261?style=for-the-badge)](LICENSE)

---

*A reproducible Stata replication package investigating why national schooling booms often fail to accelerate macroeconomic growth.*

</div>

## Overview

Empirical macroeconomics faces a stubborn puzzle: an extra year of schooling reliably raises an individual's wages, yet higher national education averages often show a weak or even negative link with GDP per capita growth. Standard growth models collapse a country's human capital into a single number (such as mean years of schooling), treating all workers as interchangeable inputs.

Using panel data from **43 developing and developed economies (1996–2019)**, this project disaggregates active workers into **basic, intermediate, and advanced** skill tiers and examines how their relative shares interact with **regulatory quality** across stages of economic development.

---

## Key Empirical Findings

| Core Finding | Econometric Evidence | Economic Takeaway |
| :--- | :--- | :--- |
| **1. Skill-Tier Bifurcation** | `RelAdv`: **+0.575\*\*\*** (`DOLS`)<br>`RelInter`: **−0.558\*\*\*** (`DOLS`) | Raising advanced-to-basic skills lifts long-run GDP per capita; expanding intermediate skills alone lowers output by nearly the same amount, explaining why aggregate averages cancel out. |
| **2. Diminishing Institutional Moderation** | `c_RelAdv × c_reg_quality`:<br>**−0.137\*\*\*** (`FE`) · **−0.237\*\*\*** (`DOLS`) | Tertiary education yields its largest marginal growth payoff in economies reforming from weak governance baselines and tapers off near the institutional frontier. |
| **3. Development-Regime Divergence** | Developing (`N=437`): `RelAdv` **+0.455\*\*\***, `RelInter` **−0.518\*\*\***<br>Developed (`N=434`): Both **insignificant** (*Wald p < 0.01*) | Skill composition drives growth in developing economies, whereas mature economies rely more on labor force size, trade openness, and physical investment. |
| **4. Long-Run Structural Horizon** | 5-Yr Avg FE: `RelAdv` **+0.649\*\***, `RelInter` **−0.673\*\***<br>Annual Diff. GMM: `L.lny` **0.964\*\*\*** | Human capital shapes output over medium- to long-run cointegrating equilibria rather than year-to-year business-cycle fluctuations. |

> **Significance levels:** `* p < 0.10`, `** p < 0.05`, `*** p < 0.01`

---

## Econometric Pipeline

The replication package runs as a modular four-stage Stata pipeline orchestrated by `master.do`:

```mermaid
graph LR
    A[clean_macro_panel_baseline.xlsx] --> B[01_clean_build.do]
    B -->|clean_panel.dta| C[02_diagnostics.do]
    B -->|clean_panel.dta| D[03_main_models.do]
    B -->|clean_panel.dta| E[04_robustness.do]
    C --> F[Table 1 & A2<br/>Diagnostics, CIPS, Pedroni, CCE-MG]
    D --> G[Tables 3, 4 & A3<br/>DOLS, TWFE, Moderation & Regimes]
    E --> H[Tables 5, 6, A4 & A5<br/>Robustness, 5-Yr Avg & Diff. GMM]
```

### Step-by-Step Breakdown

1. **`master.do` — Orchestrator**
   * Configures global folder paths, creates `output/logs/` and `output/tables/`, automatically installs missing SSC packages (`estout`, `xtscc`, `xtcd`, `xtcsd`, `xttest3`, `xtserial`, `multipurt`, `xtmg`, `xtabond2`, `ivreg2`, `ranktest`), opens a full execution log, and runs scripts `01`–`04` sequentially.
2. **`code/01_clean_build.do` — Data Ingestion & Feature Engineering**
   * Imports `clean_macro_panel_baseline.xlsx`, cleans string missing values (`..`, `NA`, `N/A`, `null`, `.`), restricts the sample to **1996–2019**, and declares the panel (`xtset id year`).
   * Builds logged controls (`lny`, `lnk`, `lnL`, `lnTrade`, `lnEducExp`, `lnUrban`), log skill ratios (`RelInter`, `RelAdv`, `SeqAdvInt`), active workforce shares (`ShareBasic`, `ShareInter`, `ShareAdv`), and the IMF `developed` indicator.
   * Locks in `esample_base`, mean-centers `RelAdv` and `reg_quality` to construct `c_RelAdv_x_R`, generates DOLS first differences/leads/lags (`d_`, `ld_`, `fd_`), creates `L5_lnEducExp`, winsorizes FDI at the 1st/99th percentiles (`fdi_win`), and saves `data/clean_panel.dta`.
3. **`code/02_diagnostics.do` — Diagnostics, Unit Roots & Cointegration**
   * Produces descriptive statistics, pairwise correlations, and VIFs (**Table A2**).
   * Runs Hausman (FE vs. RE), Modified Wald heteroskedasticity (`xttest3`), Wooldridge serial correlation (`xtserial`), Pesaran (2004) CD tests (`xtcd`), Pesaran (2007) CIPS unit-root tests (`multipurt`), Pedroni (2004) / Kao (1999) cointegration tests (`xtcointtest`), and Pesaran (2006) CCE-MG benchmarks (`xtmg ..., cce`) (**Table 1**).
4. **`code/03_main_models.do` — Core Long-Run & Regime Models**
   * Estimates Aligned Pooled Panel DOLS with Driscoll–Kraay and country-clustered SEs, Baseline Two-Way FE, and Institutional Moderation FE with `lincom` marginal effects (**Table 3**).
   * Re-estimates institutional moderation within a parsimonious Panel DOLS framework (**Table A3**).
   * Runs split-sample regressions for developing vs. developed economies alongside fully interacted pooled models and cross-regime Wald tests (**Table 4**).
5. **`code/04_robustness.do` — Sensitivity & Structural Horizons**
   * Tests active workforce shares, excluding/lagging education spending, winsorized FDI, Driscoll–Kraay `lag(3)`, and sample attrition checks excluding short-spell countries (`JOR`, `NZL`, `USA`) or restoring full US observations (**Table 5**).
   * Runs single-ratio and orthogonalized multicollinearity checks with post-orthogonalization VIFs (**Table A4**), and exports the full country coverage list (**Table A5**).
   * Compares 5-year non-overlapping structural averages (1996–2000 through 2016–2019) against diagnostic annual two-step Difference GMM (`xtabond2`) (**Table 6**).

---

## Repository Structure

```text
├── master.do                              # Master orchestrator script
├── README.md                              # Project documentation
├── data/
│   ├── raw/
│   │   └── clean_macro_panel_baseline.xlsx  # Raw WDI/WGI panel input
│   └── clean_panel.dta                    # Cleaned estimation dataset (generated)
├── code/
│   ├── 01_clean_build.do                  # Data cleaning & variable construction
│   ├── 02_diagnostics.do                  # Summary stats, CD, CIPS, Pedroni, CCE-MG
│   ├── 03_main_models.do                  # DOLS, TWFE, moderation & regime Wald tests
│   └── 04_robustness.do                   # Robustness, 5-yr averages & Diff. GMM
└── output/
    ├── logs/
    │   └── master_replication.log         # Full Stata execution log (generated)
    └── tables/                            # Automated .rtf & .xlsx tables (generated)
```

---

## Output-to-Manuscript Table Mapping

| Generated File | Script | Manuscript Table | Description |
| :--- | :--- | :--- | :--- |
| *(console / log)* | `02_diagnostics.do` | **Table 1** | Panel diagnostics, CIPS unit roots, Pedroni cointegration & CCE-MG |
| `Table_3_main.rtf` | `03_main_models.do` | **Table 2** | Aligned Pooled Panel DOLS, Baseline FE & Institutional Moderation |
| `Table_4_regimes.rtf` | `03_main_models.do` | **Table 3** | Development-Regime Divergence & Cross-Regime Wald Tests |
| `Table_5_robustness.rtf` | `04_robustness.do` | **Table 4** | Active shares, fiscal lags, winsorized FDI, DK `lag(3)` & attrition |
| `Table_6_horizons.rtf` | `04_robustness.do` | **Table 5** | 5-Year structural averages & diagnostic annual Difference GMM |
| `Table_A2_summary.rtf` | `02_diagnostics.do` | **Table A2** | Descriptive statistics & VIF diagnostics |
| `Table_A3_dols_mod.rtf` | `03_main_models.do` | **Table A3** | Institutional moderation within Panel DOLS |
| `Table_A4_collinearity.rtf` | `04_robustness.do` | **Appendix** | Multicollinearity sensitivity & orthogonalized ratios |
| `Table_A5_country_list.xlsx` | `04_robustness.do` | **Appendix** | Country coverage, start/end years & observation counts |

---

## Data & Sample Overview

* **Sources:** World Bank [World Development Indicators (WDI)](https://databank.worldbank.org/source/world-development-indicators) and [Worldwide Governance Indicators (WGI)](https://info.worldbank.org/governance/wgi/)
* **Period:** 1996–2019 (excludes pre-1996 missing WGI data and post-2019 COVID-19 shocks)
* **Coverage:** 43 economies (`23` developing/emerging, `20` developed per IMF classification), `871` baseline observations
* **Core Variables:**
  * `lny` — Log real GDP per capita (constant prices)
  * `RelInter`, `RelAdv` — Log ratios of intermediate and advanced skilled workers relative to basic-skill workers
  * `reg_quality` — World Bank WGI Regulatory Quality index (`-2.5` to `+2.5`)
  * Controls: `lnk` (GFCF % GDP), `lnL` (total labor force), `lnTrade`, `lnEducExp`, `lnUrban`, `fdi`

---

## How to Replicate

1. **Clone this repository:**
   ```bash
   git clone https://github.com/<your-username>/<your-repo-name>.git
   cd <your-repo-name>
   ```
2. **Verify the raw dataset** is located at `data/raw/clean_macro_panel_baseline.xlsx`.
3. **Update the root path** in `master.do` (line 18) to match your local directory:
   ```stata
   global ROOT "YOUR/LOCAL/PATH/TO/REPO"
   ```
4. **Run `master.do`** in **Stata 17.0+** from top to bottom. Missing SSC packages will install automatically, and all datasets, logs, and formatted `.rtf`/`.xlsx` tables will be generated under `data/` and `output/`.

---

## Citation

If you use this code or data in your research, please cite:

```bibtex
@article{rahin2026rethinking,
  title   = {Rethinking Human Capital and Growth: The Roles of Skill Composition and Institutional Quality},
  author  = {Rahin, Ataharul Islam},
  journal = {Working Paper, Department of Economics, Shahjalal University of Science and Technology},
  year    = {2026}
}
```

## License

This project is released under the **MIT License**. All macroeconomic data are compiled from publicly available World Bank repositories.

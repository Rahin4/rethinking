/*==============================================================================
  03_main_models.do

  Purpose:
    Table 3: Aligned DOLS and Two-Way Fixed Effects
    Appendix Table A3: DOLS Institutional Moderation
    Table 4: Development-Regime Divergence and Wald Tests

  Dataset: $DATA/clean_panel.dta
  Period: 1996-2019
==============================================================================*/

clear all
set more off

*==============================================================================
* 0. LOAD DATA AND DEFINE GLOBALS
*==============================================================================

use "$DATA/clean_panel.dta", clear

xtset id year

* Define controls using actual dataset variable names
global CONTROLS "lnk lnL lnTrade lnEducExp lnUrban fdi reg_quality"

* Create output directory if it does not already exist
capture mkdir "$TABLES"

* Verify panel structure
isid id year
xtdescribe

* Verify baseline sample
tab esample_base
count if esample_base == 1

*==============================================================================
* 1. TABLE 3: ALIGNED DOLS AND TWO-WAY FIXED EFFECTS
*==============================================================================

eststo clear

* DOLS first-difference leads and lags
* Corresponding variables were generated in 01_clean_build.do
global DOLS_CORE "d_lnk ld_lnk fd_lnk d_lnL ld_lnL fd_lnL d_RelInter ld_RelInter fd_RelInter d_RelAdv ld_RelAdv fd_RelAdv d_lnUrban ld_lnUrban fd_lnUrban d_lnTrade ld_lnTrade fd_lnTrade d_lnEducExp ld_lnEducExp fd_lnEducExp d_fdi ld_fdi fd_fdi"

*--------------------------------------------------------------------------
* Column (1): Aligned DOLS - Driscoll-Kraay standard errors
*--------------------------------------------------------------------------

eststo t3_c1: xtscc lny RelInter RelAdv $CONTROLS $DOLS_CORE ///
    i.year if esample_base == 1, fe lag(2)

* Sample-tracking diagnostic: identify country dropped due to DOLS lead/lag trimming (42 vs 43 countries)
gen byte dols_esample = e(sample)
display "Countries excluded from DOLS (N=742) due to contiguous spell length:"
tab id if esample_base == 1 & dols_esample == 0

*--------------------------------------------------------------------------
* Column (2): Aligned DOLS - Country-clustered standard errors
*--------------------------------------------------------------------------

eststo t3_c2: xtreg lny RelInter RelAdv $CONTROLS $DOLS_CORE ///
    i.year if esample_base == 1, fe vce(cluster id)

*--------------------------------------------------------------------------
* Column (3): Baseline Two-Way Fixed Effects
*--------------------------------------------------------------------------

eststo t3_c3: xtscc lny RelInter RelAdv $CONTROLS ///
    i.year if esample_base == 1, fe lag(2)

* Fixed-sample TWFE benchmark on exact N=742 DOLS sample (logged for referee verification)
quietly xtscc lny RelInter RelAdv $CONTROLS i.year if dols_esample == 1, fe lag(2)
estimates store twfe_n742
display "Fixed-sample TWFE on exact DOLS N=742 sample:"
estimates table twfe_n742, keep(RelInter RelAdv) b(%9.3f) se(%9.3f)
drop dols_esample

*--------------------------------------------------------------------------
* Column (4): Institutional Moderation - Two-Way FE
*--------------------------------------------------------------------------

eststo t3_c4: xtscc lny RelInter c_RelAdv c_reg_quality ///
    c_RelAdv_x_R lnk lnL lnTrade lnEducExp lnUrban fdi ///
    i.year if esample_base == 1, fe lag(2)

*--------------------------------------------------------------------------
* Conditional marginal effects of advanced skills
* at minimum, mean and maximum regulatory quality
*--------------------------------------------------------------------------

quietly summarize reg_quality if esample_base == 1, detail

local rmin  = r(min)
local rmean = r(mean)
local rmax  = r(max)

display "---------------------------------------------"
display "Marginal Effect: Minimum Regulatory Quality"
display "---------------------------------------------"

estimates restore t3_c4
lincom c_RelAdv + (`rmin' - `rmean')*c_RelAdv_x_R

display "---------------------------------------------"
display "Marginal Effect: Mean Regulatory Quality"
display "---------------------------------------------"

lincom c_RelAdv

display "---------------------------------------------"
display "Marginal Effect: Maximum Regulatory Quality"
display "---------------------------------------------"

lincom c_RelAdv + (`rmax' - `rmean')*c_RelAdv_x_R

*--------------------------------------------------------------------------
* Export Table 3
*--------------------------------------------------------------------------

esttab t3_c1 t3_c2 t3_c3 t3_c4 ///
    using "$TABLES/Table_3_main.rtf", replace ///
    keep(RelInter RelAdv c_RelAdv c_reg_quality c_RelAdv_x_R ///
         lnk lnL lnTrade lnEducExp lnUrban fdi reg_quality) ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N N_g r2_w, fmt(0 0 3) ///
    labels("Observations" "Countries" "Within R-squared")) ///
    title("Table 3: Aligned DOLS and Two-Way Fixed Effects") ///
    mtitles("DOLS (DK)" "DOLS (Clustered)" "Baseline FE" "Moderation FE") ///
    compress

*==============================================================================
* 2. APPENDIX TABLE A3: DOLS INSTITUTIONAL MODERATION
*==============================================================================

eststo clear

* Parsimonious DOLS terms for core I(1) variables to preserve degrees of freedom
global DOLS_MOD "d_lnk ld_lnk fd_lnk d_lnL ld_lnL fd_lnL d_RelInter ld_RelInter fd_RelInter d_c_RelAdv ld_c_RelAdv fd_c_RelAdv d_c_reg_quality ld_c_reg_quality fd_c_reg_quality d_c_RelAdv_x_R ld_c_RelAdv_x_R fd_c_RelAdv_x_R"

*--------------------------------------------------------------------------
* Appendix Model: Institutional Moderation with DOLS terms
*--------------------------------------------------------------------------

eststo ta3: xtscc lny RelInter c_RelAdv c_reg_quality ///
    c_RelAdv_x_R lnk lnL lnTrade lnEducExp lnUrban fdi ///
    $DOLS_MOD i.year if esample_base == 1, fe lag(2)

*--------------------------------------------------------------------------
* Export Appendix Table A3
*--------------------------------------------------------------------------

esttab ta3 using "$TABLES/Table_A3_dols_mod.rtf", replace ///
    keep(RelInter c_RelAdv c_reg_quality c_RelAdv_x_R ///
         lnk lnL lnTrade lnEducExp lnUrban fdi) ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N N_g r2_w, fmt(0 0 3) ///
    labels("Observations" "Countries" "Within R-squared")) ///
    title("Appendix Table A3: Institutional Moderation - Panel DOLS") ///
    compress

*==============================================================================
* 3. TABLE 4: DEVELOPMENT-REGIME DIVERGENCE
*==============================================================================

eststo clear

*--------------------------------------------------------------------------
* Column (1): Developing and Emerging Economies
*--------------------------------------------------------------------------

eststo t4_c1: xtscc lny RelInter RelAdv $CONTROLS i.year ///
    if esample_base == 1 & developed == 0, fe lag(2)

*--------------------------------------------------------------------------
* Column (2): Developed Economies
*--------------------------------------------------------------------------

eststo t4_c2: xtscc lny RelInter RelAdv $CONTROLS i.year ///
    if esample_base == 1 & developed == 1, fe lag(2)

*--------------------------------------------------------------------------
* Column (3): Fully Interacted Pooled Model - Driscoll-Kraay SE
*--------------------------------------------------------------------------

* i.year moved outside the interaction parenthesis to avoid redundant year-regime dummies
eststo t4_c3: xtscc lny ///
    i.developed##(c.RelInter c.RelAdv c.lnk c.lnL ///
    c.lnTrade c.lnEducExp c.lnUrban c.fdi c.reg_quality) i.year ///
    if esample_base == 1, fe lag(2)

* Wald test: Advanced skill coefficient difference
display "Wald Test: Advanced Skills"
test 1.developed#c.RelAdv = 0

* Wald test: Intermediate skill coefficient difference
display "Wald Test: Intermediate Skills"
test 1.developed#c.RelInter = 0

* Joint Wald test
display "Joint Wald Test: Skill Coefficient Differences"
test 1.developed#c.RelAdv 1.developed#c.RelInter

*--------------------------------------------------------------------------
* Column (4): Fully Interacted Pooled Model - Clustered SE
*--------------------------------------------------------------------------

eststo t4_c4: xtreg lny ///
    i.developed##(c.RelInter c.RelAdv c.lnk c.lnL ///
    c.lnTrade c.lnEducExp c.lnUrban c.fdi c.reg_quality) i.year ///
    if esample_base == 1, fe vce(cluster id)

* Wald tests for clustered specification
display "Clustered Wald Test: Advanced Skills"
test 1.developed#c.RelAdv = 0

display "Clustered Wald Test: Intermediate Skills"
test 1.developed#c.RelInter = 0

display "Clustered Joint Wald Test"
test 1.developed#c.RelAdv 1.developed#c.RelInter

*--------------------------------------------------------------------------
* Export Table 4
*--------------------------------------------------------------------------

esttab t4_c1 t4_c2 t4_c3 t4_c4 ///
    using "$TABLES/Table_4_regimes.rtf", replace ///
    keep(RelInter RelAdv ///
         1.developed#c.RelInter 1.developed#c.RelAdv ///
         lnk lnL lnTrade lnEducExp lnUrban fdi reg_quality) ///
    nobaselevels ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N N_g r2_w, fmt(0 0 3) ///
    labels("Observations" "Countries" "Within R-squared")) ///
    title("Table 4: Development-Regime Divergence") ///
    mtitles("Developing" "Developed" "Pooled DK" "Pooled Clustered") ///
    compress

*==============================================================================
* 4. FINAL VERIFICATION
*==============================================================================

display "============================================="
display "MAIN MODELS COMPLETED"
display "============================================="

display "Table 3: $TABLES/Table_3_main.rtf"
display "Appendix A3: $TABLES/Table_A3_dols_mod.rtf"
display "Table 4: $TABLES/Table_4_regimes.rtf"

* Verify stored estimation results
estimates dir

* Verify development-regime sample
tab developed if esample_base == 1

* Verify baseline sample size
count if esample_base == 1

display "============================================="
display "END OF 03_main_models.do"
display "============================================="
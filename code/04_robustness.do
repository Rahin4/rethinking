/*==============================================================================
  04_robustness.do
  Purpose: Estimates Table 5 (Shares, Fiscal Timing, Winsorized FDI, DK lag 3,
           & Attrition Checks), Multicollinearity Sensitivity (Table A4),
           Country Coverage List (Table A5), and Table 6 (5-Year Structural
           Averages & Diagnostic Annual Difference GMM).
==============================================================================*/

use "$DATA/clean_panel.dta", clear
xtset id year

* Define controls macro so the script runs independently
global CONTROLS "lnk lnL lnTrade lnEducExp lnUrban fdi reg_quality"

* Ensure output directory exists
capture mkdir "$TABLES"

* --- 1. TABLE 5: SPECIFICATION & SAMPLE ROBUSTNESS ---
eststo clear

* Col (1): Active Workforce Shares (omitting basic share)
eststo t5_c1: xtscc lny ShareInter ShareAdv $CONTROLS i.year if esample_base == 1, fe lag(2)

* Col (2): Excluding Public Education Expenditure
eststo t5_c2: xtscc lny RelInter RelAdv lnk lnL lnTrade lnUrban fdi reg_quality i.year if esample_base == 1, fe lag(2)

* Col (3): 5-Year Lagged Public Education Expenditure
eststo t5_c3: xtscc lny RelInter RelAdv lnk lnL lnTrade L5_lnEducExp lnUrban fdi reg_quality i.year if esample_base == 1, fe lag(2)

* Col (4): Winsorized FDI (1%-99%)
eststo t5_c4: xtscc lny RelInter RelAdv lnk lnL lnTrade lnEducExp lnUrban fdi_win reg_quality i.year if esample_base == 1, fe lag(2)

* Col (5): Wider Driscoll-Kraay Bandwidth lag(3)
eststo t5_c5: xtscc lny RelInter RelAdv $CONTROLS i.year if esample_base == 1, fe lag(3)

* Col (6): Attrition Check A - Drop short-spell countries (JOR, NZL, USA)
eststo t5_c6: xtscc lny RelInter RelAdv $CONTROLS i.year ///
    if esample_base == 1 & !inlist(country_code, "JOR", "NZL", "USA"), fe lag(2)

* Col (7): Attrition Check B - Restore full US observations by omitting lnEducExp
eststo t5_c7: xtscc lny RelInter RelAdv lnk lnL lnTrade lnUrban fdi reg_quality i.year, fe lag(2)

esttab t5_c1 t5_c2 t5_c3 t5_c4 t5_c5 t5_c6 t5_c7 using "$TABLES/Table_5_robustness.rtf", replace ///
    keep(RelInter RelAdv ShareInter ShareAdv lnk lnL reg_quality fdi fdi_win) ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N N_g r2_w, fmt(0 0 3) labels("Observations" "Countries" "Within R-squared")) ///
    title("Table 5: Specification and Sample Robustness") ///
    mtitles("Active Shares" "Excl. Educ." "5-Yr Lag Educ." "Winsor. FDI" "DK lag(3)" "Excl. Short" "Full USA") ///
    compress

* --- 2. APPENDIX TABLE A4: MULTICOLLINEARITY SENSITIVITY CHECKS ---
eststo clear

* Col (1): Intermediate-to-basic ratio entered alone
eststo ta4_c1: xtscc lny RelInter $CONTROLS i.year if esample_base == 1, fe lag(2)

* Col (2): Advanced-to-basic ratio entered alone
eststo ta4_c2: xtscc lny RelAdv $CONTROLS i.year if esample_base == 1, fe lag(2)

* Col (3): Orthogonalized check (Advanced-to-Intermediate ratio + Total Non-Basic Share)
gen ShareNonBasic = ShareInter + ShareAdv
eststo ta4_c3: xtscc lny SeqAdvInt ShareNonBasic $CONTROLS i.year if esample_base == 1, fe lag(2)

* Post-orthogonalization VIF check (documents elimination of shared-denominator collinearity)
quietly regress lny SeqAdvInt ShareNonBasic $CONTROLS if esample_base == 1
vif

esttab ta4_c1 ta4_c2 ta4_c3 using "$TABLES/Table_A4_collinearity.rtf", replace ///
    keep(RelInter RelAdv SeqAdvInt ShareNonBasic lnk lnL reg_quality) ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N N_g r2_w, fmt(0 0 3) labels("Observations" "Countries" "Within R-squared")) ///
    title("Appendix Table A4: Multicollinearity Sensitivity Checks") ///
    mtitles("Inter. Alone" "Adv. Alone" "Orthogonalized") ///
    compress

* --- 3. APPENDIX TABLE A5: SAMPLE COUNTRY LIST & COVERAGE ---
preserve
keep if esample_base == 1
collapse (min) start_yr=year (max) end_yr=year (count) obs=year (first) developed, by(country_name country_code)
sort developed country_name
list country_name country_code developed start_yr end_yr obs, noobs clean
export excel using "$TABLES/Table_A5_country_list.xlsx", firstrow(variables) replace
restore

* --- 4. TABLE 6 COLS (1)-(2): 5-YEAR NON-OVERLAPPING STRUCTURAL AVERAGES ---
eststo clear

preserve
keep if esample_base == 1

gen period5 = .
replace period5 = 1 if inrange(year, 1996, 2000)
replace period5 = 2 if inrange(year, 2001, 2005)
replace period5 = 3 if inrange(year, 2006, 2010)
replace period5 = 4 if inrange(year, 2011, 2015)
replace period5 = 5 if inrange(year, 2016, 2019)

collapse (mean) lny RelInter RelAdv c_RelAdv c_reg_quality c_RelAdv_x_R $CONTROLS, by(id period5)
xtset id period5

eststo t6_c1: xtreg lny RelInter RelAdv $CONTROLS i.period5, fe vce(cluster id)

eststo t6_c2: xtreg lny RelInter c_RelAdv c_RelAdv_x_R lnk lnL lnTrade lnEducExp lnUrban fdi c_reg_quality i.period5, fe vce(cluster id)

restore

* --- 5. TABLE 6 COLS (3)-(4): DIAGNOSTIC ANNUAL DIFFERENCE GMM ---
eststo t6_c3: xtabond2 lny L.lny RelInter RelAdv $CONTROLS i.year if esample_base == 1, ///
    gmm(L.lny RelInter RelAdv lnk, lag(2 3) collapse) ///
    iv(lnL lnTrade lnEducExp lnUrban fdi reg_quality i.year) ///
    noleveleq twostep orthogonal robust small

eststo t6_c4: xtabond2 lny L.lny RelInter c_RelAdv c_RelAdv_x_R lnk lnL lnTrade lnEducExp lnUrban fdi c_reg_quality i.year if esample_base == 1, ///
    gmm(L.lny RelInter c_RelAdv c_RelAdv_x_R lnk, lag(2 3) collapse) ///
    iv(lnL lnTrade lnEducExp lnUrban fdi c_reg_quality i.year) ///
    noleveleq twostep orthogonal robust small

esttab t6_c1 t6_c2 t6_c3 t6_c4 using "$TABLES/Table_6_horizons.rtf", replace ///
    keep(L.lny RelInter RelAdv c_RelAdv c_RelAdv_x_R lnk) ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N N_g j jp ar1p ar2p, fmt(0 0 0 3 3 3) ///
    labels("Observations" "Countries" "Instruments" "Hansen J p-val" "AR(1) p-val" "AR(2) p-val")) ///
    title("Table 6: Structural Horizons - 5-Year Period Averages and Diagnostic Difference GMM") ///
    mtitles("5-Yr Avg FE" "5-Yr Avg Mod." "Diff. GMM" "Diff. GMM Mod.") ///
    compress
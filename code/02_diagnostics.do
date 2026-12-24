/*==============================================================================
  02_diagnostics.do
  Purpose: Produces Appendix Table A2 (Summary Statistics & VIFs) and
           Table 1 (Panel Diagnostics, CIPS Unit Roots, Pedroni Cointegration,
           and Pesaran CCE-MG Benchmark).
==============================================================================*/

use "$DATA/clean_panel.dta", clear
xtset id year

* Define controls macro so the script runs independently
global CONTROLS "lnk lnL lnTrade lnEducExp lnUrban fdi reg_quality"

* Ensure output folder exists
capture mkdir "$TABLES"

* --- 1. APPENDIX TABLE A2: DESCRIPTIVE STATS, CORRELATIONS & VIFS ---
estpost summarize lny lnk lnL RelInter RelAdv lnTrade lnEducExp lnUrban fdi reg_quality ///
    if esample_base == 1
esttab using "$TABLES/Table_A2_summary.rtf", replace ///
    cells("mean(fmt(3)) sd(fmt(3)) min(fmt(3)) max(fmt(3))") ///
    title("Table A2: Descriptive Statistics (1996-2019)") noobs

pwcorr lny lnk lnL RelInter RelAdv lnTrade lnEducExp lnUrban fdi reg_quality ///
    if esample_base == 1, star(0.05)

quietly regress lny RelInter RelAdv $CONTROLS if esample_base == 1
vif

* --- 2. TABLE 1 PANEL A: STATIC DIAGNOSTICS ---
quietly xtreg lny RelInter RelAdv $CONTROLS if esample_base == 1, fe
estimates store fe_diag
quietly xtreg lny RelInter RelAdv $CONTROLS if esample_base == 1, re
estimates store re_diag
hausman fe_diag re_diag, sigmamore

quietly xtreg lny RelInter RelAdv $CONTROLS i.year if esample_base == 1, fe
xttest3

xtserial lny RelInter RelAdv $CONTROLS if esample_base == 1

* --- 3. PESARAN CD TEST & TABLE 1 PANEL B: CIPS UNIT ROOT TESTS ---
* Restrict to contiguous spells Ti >= 12 and save to tempfile
preserve
keep if esample_base == 1
bysort id (year): gen gap = year - year[_n-1]
bysort id: egen max_gap = max(gap)
bysort id: gen Ti = _N
keep if Ti >= 12 & (max_gap == 1 | missing(max_gap))
xtset id year

tempfile ti12_sample
save `ti12_sample', replace

* Pesaran (2004) CD test on contiguous panels with sufficient overlap (Ti >= 20)
keep if Ti >= 20
xtset id year
foreach v in lny lnk lnL RelInter RelAdv {
    display as text "Pesaran CD Test (Ti >= 20): `v'"
    capture noisily xtcd `v'
}

* Reload Ti >= 12 contiguous sample for CIPS, Cointegration, and CCE-MG
use `ti12_sample', clear
xtset id year

* Pesaran (2007) CIPS unit-root tests
foreach v in lny lnk lnL RelInter RelAdv lnUrban lnTrade lnEducExp reg_quality fdi {
    display as text "CIPS Levels: `v'"
    capture noisily multipurt `v', lags(1)
    gen d_`v'_ur = D.`v'
    display as text "CIPS First Diff: `v'"
    capture noisily multipurt d_`v'_ur, lags(1)
}

* --- 4. TABLE 1 PANEL C: PEDRONI (2004) & KAO (1999) COINTEGRATION ---
xtcointtest pedroni lny RelAdv RelInter lnk lnUrban lnL, demean
xtcointtest pedroni lny RelAdv RelInter lnk lnUrban lnL, trend demean
xtcointtest kao lny RelAdv RelInter lnk lnUrban lnL, demean

* --- 5. TABLE 1 PANEL D: PESARAN (2006) CCE-MG BENCHMARK ---
* Run inside contiguous spell filter to prevent gap errors in xtmg
capture drop __000*
capture noisily xtmg lny RelInter RelAdv lnk lnL reg_quality, cce

capture drop __000*
capture noisily xtmg lny RelInter RelAdv $CONTROLS, cce

restore
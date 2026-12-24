
/*==============================================================================
  01_clean_build.do
  Purpose: Import Excel macro panel, clean data, construct skill ratios,
           shares, interactions, DOLS leads/lags, and save clean_panel.dta.
==============================================================================*/

* --- 1. IMPORT EXCEL DATA ---
import excel "$RAW/clean_macro_panel_baseline.xlsx", clear firstrow

* Check actual variable names
describe

* Clean numeric variables only if they are strings
local numvars year ln_gdp_pc ln_gfcf ln_labor_total ///
              ln_skill_basic ln_skill_inter ln_skill_adv ///
              ln_trade ln_educ_exp ln_rnd ln_urban ///
              labor_part fdi reg_quality

foreach v of local numvars {
    capture confirm string variable `v'
    if !_rc {
        replace `v' = "" if inlist(trim(`v'), "..", "NA", "N/A", "null", ".")
        destring `v', replace force
    }
}

* Restrict study period
keep if year >= 1996 & year <= 2019

* --- 2. PANEL IDENTIFIER & PANEL DECLARATION ---

* Recreate ID from country_code
capture drop id
encode country_code, gen(id)

xtset id year

* Check uniqueness
isid id year

* --- 3. VARIABLE CONSTRUCTION ---

* GDP per capita (already logged)
gen lny = ln_gdp_pc

* Existing logged controls
gen lnk       = ln_gfcf
gen lnL       = ln_labor_total
gen lnTrade   = ln_trade
gen lnEducExp = ln_educ_exp
gen lnUrban   = ln_urban

* Relative skill ratios (difference between logarithms)
gen RelInter  = ln_skill_inter - ln_skill_basic
gen RelAdv    = ln_skill_adv   - ln_skill_basic
gen SeqAdvInt = ln_skill_adv   - ln_skill_inter

* Reconstruct employment levels from logged employment variables
gen skill_basic_level = exp(ln_skill_basic)
gen skill_inter_level = exp(ln_skill_inter)
gen skill_adv_level   = exp(ln_skill_adv)

* Total skilled workforce
gen skill_tot = skill_basic_level + skill_inter_level + skill_adv_level

* Workforce shares
gen ShareBasic = skill_basic_level / skill_tot
gen ShareInter = skill_inter_level / skill_tot
gen ShareAdv   = skill_adv_level   / skill_tot

* --- 4. DEVELOPED ECONOMY INDICATOR ---

gen byte developed = 0

replace developed = 1 if inlist(country_code, ///
    "AUS","AUT","BEL","CAN","CHE","CZE","DEU","DNK")

replace developed = 1 if inlist(country_code, ///
    "ESP","EST","FIN","FRA","GBR","GRC","IRL","ITA")

replace developed = 1 if inlist(country_code, ///
    "JPN","KOR","LTU","LVA","NLD","NOR","NZL","PRT")

replace developed = 1 if inlist(country_code, ///
    "SVK","SVN","SWE","USA")

* --- 5. BASELINE ESTIMATION SAMPLE ---

global CONTROLS "lnk lnL lnTrade lnEducExp lnUrban fdi reg_quality"

quietly xtreg lny RelInter RelAdv $CONTROLS i.year, fe

gen byte esample_base = e(sample)

* --- 6. MEAN-CENTERING & INTERACTION ---

quietly summarize RelAdv if esample_base == 1
gen c_RelAdv = RelAdv - r(mean)

quietly summarize reg_quality if esample_base == 1
gen c_reg_quality = reg_quality - r(mean)

gen c_RelAdv_x_R = c_RelAdv * c_reg_quality

* --- 7. DOLS FIRST DIFFERENCES, LEADS & LAGS ---

xtset id year

foreach v in lnk lnL RelInter RelAdv lnUrban lnTrade lnEducExp ///
             fdi c_RelAdv c_reg_quality c_RelAdv_x_R {

    gen d_`v'  = D.`v'
    gen ld_`v' = L.D.`v'
    gen fd_`v' = F.D.`v'
}

* --- 8. FIVE-YEAR LAGGED EDUCATION EXPENDITURE ---

gen L5_lnEducExp = L5.lnEducExp

* --- 9. WINSORIZE FDI AT 1st & 99th PERCENTILES ---

quietly summarize fdi if esample_base == 1, detail

gen fdi_win = fdi

replace fdi_win = r(p1) if fdi < r(p1) & !missing(fdi)
replace fdi_win = r(p99) if fdi > r(p99) & !missing(fdi)

* --- 10. FILTER SAMPLE, LABEL & SAVE ---

* Retain baseline sample and USA (moved after lag/lead construction to preserve continuity)
keep if esample_base == 1 | country_code == "USA"

label data "Clean Panel Dataset (Economies, 1996-2019)"

save "$DATA/clean_panel.dta", replace
/*==============================================================================
  MASTER REPLICATION ORCHESTRATOR
  Title:  Rethinking Human Capital and Growth: The Roles of Skill Composition and Institutional Quality
  Author: Ataharul Islam Rahin (SUST, Bangladesh)
  
  Instructions:
  1. Place raw CSV/XLSX inputs inside /data/raw/
  2. Set global ROOT below to the replication_package directory
  3. Run this master.do file from top to bottom
==============================================================================*/

version 17.0
clear all
set more off
set matsize 5000
set seed 12345

* --- 1. SET ROOT DIRECTORY ---
global ROOT "C:\Users\user\Downloads\dwd\replica"
cd "$ROOT"

global RAW    "$ROOT/data/raw"
global DATA   "$ROOT/data"
global CODE   "$ROOT/code"
global LOGS   "$ROOT/output/logs"
global TABLES "$ROOT/output/tables"

capture mkdir "$ROOT/output"
capture mkdir "$LOGS"
capture mkdir "$TABLES"

* --- 2. CHECK REQUIRED USER-WRITTEN PACKAGES ---
foreach pkg in estout xtscc xtcd xtcsd xttest3 xtserial multipurt xtmg xtabond2 ivreg2 ranktest {
    capture which `pkg'
    if _rc != 0 {
        display as text "Installing missing package: `pkg'..."
        capture ssc install `pkg', replace
    }
}

* --- 3. EXECUTE MODULAR PIPELINE ---
capture log close
log using "$LOGS/master_replication.log", text replace

display as result "=== STEP 1: DATA INGESTION & CLEANING ==="
do "$CODE/01_clean_build.do"

display as result "=== STEP 2: DIAGNOSTICS, UNIT ROOTS & COINTEGRATION ==="
do "$CODE/02_diagnostics.do"

display as result "=== STEP 3: MAIN MODELS (TABLES 3, 4, A3) ==="
do "$CODE/03_main_models.do"

display as result "=== STEP 4: ROBUSTNESS & STRUCTURAL HORIZONS (TABLES 5, 6, A4, A5) ==="
do "$CODE/04_robustness.do"

display as result "=== REPLICATION COMPLETE ==="
log close
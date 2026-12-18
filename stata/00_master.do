*==============================================================================
* 00_master.do
* Project : The Economic Complexity of Uzbekistan's Exports and Directions for
*           Its Structural Modernization: A Product Space Analysis
* Author  : Sunnatilla Tursunov (ORCID 0009-0004-5215-9483)
* Software: Stata 17. Code written with the assistance of Claude Opus 5.5
*           (Anthropic); run and reviewed by the author.
* Purpose : Runs the whole pipeline
*             01_import        raw Atlas CSV files  -> .dta
*             02_build         country-product-year panel, entry, density
*             03_descriptives  Figs 1-4, Table 2, stylised facts (RQ1)
*             04_regressions   Tables 3-5 (H1, H2, H3, robustness)
*             05_opportunities Fig 5, Table 6 (RQ4)
* Outputs : tables  -> folder manuscript\tables (.tex files)
*           figures -> folder manuscript\figs (.pdf and .png files)
*           logs    -> folder stata\logs (.log files)
* Data    : see README.md for the five files to download
*==============================================================================

version 17
clear all
set more off
set varabbrev off
set linesize 120
capture log close _all

*------------------------------------------------------------------------------
* 1. Paths. ROOT is the folder that contains data/, stata/ and manuscript/.
*    Either edit the default below or set it before running this file:
*      global ROOT "C:/path/to/replication"
*------------------------------------------------------------------------------
if `"$ROOT"' == "" global ROOT "D:/Desktop/Article"
global RAW     "$ROOT/data/raw"
global WORK    "$ROOT/data/work"
global CODE    "$ROOT/stata"
global LOGS    "$ROOT/stata/logs"
global TABLES  "$ROOT/manuscript/tables"
global FIGS    "$ROOT/manuscript/figs"

foreach d in "$ROOT/data" "$RAW" "$WORK" "$LOGS" "$TABLES" "$FIGS" {
    capture mkdir "`d'"
}

*------------------------------------------------------------------------------
* 2. Research parameters (change here, never inside the step files)
*------------------------------------------------------------------------------
global FIRSTYEAR 1995
global LASTYEAR  2024
global H         5        // baseline entry horizon in years (must be 3, 5 or 10)
global RCA_LOW   0.5      // product "not exported" if RCA < 0.5 at t-1 and t
global RCA_HIGH  1        // product "exported" if RCA >= 1 at t+H
global POSTYEAR  2017     // first year of the reform period
global PS_BASE   1996     // base year of the fixed product space (robustness)
global EDGE_THR  0.5      // proximity threshold for the exported edge list

global FOCUS     "UZB"
* Central Asia (5) and the other former Soviet economies (10)
global CA5       `""KAZ","KGZ","TJK","TKM","UZB""'
* (space-separated: inlist() takes at most 10 text values, so 02_build loops)
global FSU10     "ARM AZE BLR EST GEO LTU LVA MDA RUS UKR"

*------------------------------------------------------------------------------
* 3. User-written packages (installed once from SSC)
*------------------------------------------------------------------------------
foreach pkg in ftools require reghdfe estout binscatter {
    capture which `pkg'
    if _rc {
        display as text "Installing `pkg' from SSC ..."
        ssc install `pkg', replace
    }
}
* Optional speed-up for reghdfe (safe to skip if it fails)
capture ftools, compile
capture reghdfe, compile

* Graph style used for all figures
set scheme s2color
graph set window fontface "Times New Roman"

*------------------------------------------------------------------------------
* 4. Run the steps (comment out steps you do not want to re-run)
*------------------------------------------------------------------------------
local steps 01_import 02_build 03_descriptives 04_regressions 05_opportunities

* Skip the slow import if its outputs already exist (set to 1 to force it)
global FORCE_IMPORT 0
local have_import 1
foreach f in cpy_raw cy_raw products countries {
    capture confirm file "$WORK/`f'.dta"
    if _rc local have_import 0
}
if `have_import' & !$FORCE_IMPORT {
    local steps 02_build 03_descriptives 04_regressions 05_opportunities
    display as text "Imported .dta files found in $WORK: skipping 01_import."
}

* To run only some steps, set them before calling this file, e.g.
*   global STEPS "03_descriptives 05_opportunities"
* (the global is cleared at the end, so the next run is complete again)
if `"$STEPS"' != "" {
    local steps $STEPS
    display as text "Running only: $STEPS"
}

foreach s of local steps {
    display as result _n "===== Running `s'.do =====" _n
    * log names must start with a letter, so "01_import" becomes "log_01_import"
    log using "$LOGS/`s'.log", replace text name(log_`s')
    do "$CODE/`s'.do"
    log close log_`s'
}
global STEPS ""

display as result _n "All steps finished. Tables: $TABLES  Figures: $FIGS"

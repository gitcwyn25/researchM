*==============================================================================
* 04_regressions.do  -  H1, H2, H3 and robustness
*
* Outputs
*   tables/tab3_entry.tex       H1, H2: relatedness, complexity and entry
*   tables/tab4_reform.tex      H3: did the 2017 reforms change the path?
*   tables/tab5_robustness.tex  Uzbekistan's density effect across specifications
*
* Notation (see manuscript, Section 4)
*   z_density, z_pci : standardised density and PCI (1 sd = 1 unit), so each
*                      coefficient is the change in the probability of entry
*                      per standard deviation (x100 = percentage points)
*   cy, py, cp       : country-year, product-year, country-product ids
*==============================================================================

use at_risk entry entry3 entry10 entry_strict z_density z_density_fixed z_pci lnrca0 ///
    world_growth nbr_share uzb post fsu gold natural_resource show_feasibility ///
    country_id product_id year hs2 sector_id cy py cp ///
    if at_risk using "$WORK/panel.dta", clear

label var z_density    "Density (std.)"
label var z_pci        "PCI (std.)"
label var lnrca0       "ln(RCA + 0.01) at t"
label var world_growth "World export growth, t to t+H"
label var nbr_share    "Central Asian neighbours exporting p"

local stars   "star(* 0.10 ** 0.05 *** 0.01)"
local labels3 `"z_density "Density" 1.uzb#c.z_density "Density $\times$ UZB" z_pci "PCI" 1.uzb#c.z_pci "PCI $\times$ UZB" lnrca0 "ln(RCA + 0.01) at t" world_growth "World export growth" nbr_share "Neighbour share""'

*==============================================================================
* TABLE 3  -  H1 (density) and H2 (complexity)
*==============================================================================
eststo clear

* (1) All countries: density, Uzbekistan-specific slope; country-year + product FE
reghdfe entry c.z_density##i.uzb lnrca0, absorb(cy product_id) vce(cluster cp)
lincom z_density + 1.uzb#c.z_density
estadd scalar d_uzb    = r(estimate)
estadd scalar d_uzb_se = r(se)
estadd local  fe     "Country-year, product"
estadd local  sample "All"
eststo t3_1

* (2) Add PCI. Product FE replaced by HS2 FE so PCI is identified across products
reghdfe entry c.z_density 1.uzb#c.z_density c.z_pci 1.uzb#c.z_pci lnrca0, ///
    absorb(cy hs2) vce(cluster cp)
lincom z_density + 1.uzb#c.z_density
estadd scalar d_uzb    = r(estimate)
estadd scalar d_uzb_se = r(se)
lincom z_pci + 1.uzb#c.z_pci
estadd scalar p_uzb    = r(estimate)
estadd scalar p_uzb_se = r(se)
estadd local  fe     "Country-year, HS2"
estadd local  sample "All"
eststo t3_2

* (3) Uzbekistan only, linear probability model
reghdfe entry z_density z_pci lnrca0 world_growth nbr_share if uzb, ///
    absorb(year hs2) vce(cluster product_id)
estadd local fe     "Year, HS2"
estadd local sample "Uzbekistan"
eststo t3_3

* (4) Uzbekistan only, logit, average marginal effects
logit entry z_density z_pci lnrca0 world_growth nbr_share i.year i.sector_id ///
    if uzb, vce(cluster product_id)
margins, dydx(z_density z_pci lnrca0 world_growth nbr_share) post
estadd local fe     "Year, sector"
estadd local sample "Uzbekistan"
eststo t3_4

esttab t3_1 t3_2 t3_3 t3_4 using "$TABLES/tab3_entry.tex", replace booktabs ///
    b(4) se(4) `stars' ///
    keep(z_density 1.uzb#c.z_density z_pci 1.uzb#c.z_pci lnrca0 world_growth nbr_share) ///
    order(z_density 1.uzb#c.z_density z_pci 1.uzb#c.z_pci lnrca0 world_growth nbr_share) ///
    coeflabels(`labels3') ///
    mtitles("LPM" "LPM" "LPM" "Logit (AME)") ///
    stats(d_uzb d_uzb_se p_uzb p_uzb_se fe sample N r2, ///
          labels("Density effect for UZB" "\quad s.e." "PCI effect for UZB" "\quad s.e." ///
                 "Fixed effects" "Sample" "Observations" "R$^2$") ///
          fmt(4 4 4 4 0 0 %12.0fc 3)) ///
    nonotes addnotes("Dependent variable: 1 if RCA $<$ $RCA_LOW at t-1 and t and RCA $\geq$ $RCA_HIGH at t+$H." ///
                     "Standard errors clustered by country-product (1)-(2) or product (3)-(4)." ///
                     "* p$<$0.10, ** p$<$0.05, *** p$<$0.01.")

*==============================================================================
* TABLE 4  -  H3: the 2017 reforms
*==============================================================================
eststo clear

* (1) Slope change: country-year + product-year FE (all levels absorbed)
reghdfe entry c.z_density##i.uzb##i.post lnrca0, absorb(cy py) vce(cluster cp)
lincom z_density + 1.uzb#c.z_density
estadd scalar d_pre    = r(estimate)
estadd scalar d_pre_se = r(se)
lincom z_density + 1.uzb#c.z_density + 1.post#c.z_density + 1.uzb#1.post#c.z_density
estadd scalar d_post    = r(estimate)
estadd scalar d_post_se = r(se)
estadd local fe "Country-year, product-year"
estadd local h  "$H"
eststo t4_1

* (2) Level change in the entry rate (difference-in-differences):
*     country, year and product FE leave 1.uzb#1.post identified
reghdfe entry c.z_density##i.uzb##i.post lnrca0, ///
    absorb(country_id year product_id) vce(cluster cp)
estadd local fe "Country, year, product"
estadd local h  "$H"
eststo t4_2

* (3) Uzbekistan only: level shift and slope changes after 2017
reghdfe entry 1.post c.z_density 1.post#c.z_density c.z_pci 1.post#c.z_pci ///
    lnrca0 world_growth nbr_share ///
    if uzb, absorb(hs2) vce(cluster product_id)
estadd local fe "HS2"
estadd local h  "$H"
eststo t4_3

* (4) As (1) with a 3-year horizon: more post-2017 windows (2017-2021)
reghdfe entry3 c.z_density##i.uzb##i.post lnrca0, absorb(cy py) vce(cluster cp)
lincom z_density + 1.uzb#c.z_density
estadd scalar d_pre    = r(estimate)
estadd scalar d_pre_se = r(se)
lincom z_density + 1.uzb#c.z_density + 1.post#c.z_density + 1.uzb#1.post#c.z_density
estadd scalar d_post    = r(estimate)
estadd scalar d_post_se = r(se)
estadd local fe "Country-year, product-year"
estadd local h  "3"
eststo t4_4

* noomitted: terms absorbed by the fixed effects are left blank, not "0 (.)"
esttab t4_1 t4_2 t4_3 t4_4 using "$TABLES/tab4_reform.tex", replace booktabs ///
    b(4) se(4) `stars' noomitted ///
    keep(z_density 1.uzb#c.z_density 1.post#c.z_density 1.uzb#1.post#c.z_density ///
         1.uzb#1.post 1.post z_pci 1.post#c.z_pci) ///
    order(z_density 1.uzb#c.z_density 1.post#c.z_density 1.uzb#1.post#c.z_density ///
          1.uzb#1.post 1.post z_pci 1.post#c.z_pci) ///
    coeflabels(z_density "Density" 1.uzb#c.z_density "Density $\times$ UZB" ///
               1.post#c.z_density "Density $\times$ Post" ///
               1.uzb#1.post#c.z_density "Density $\times$ UZB $\times$ Post" ///
               1.uzb#1.post "UZB $\times$ Post" 1.post "Post (UZB only)" ///
               z_pci "PCI" 1.post#c.z_pci "PCI $\times$ Post") ///
    mtitles("All" "All" "UZB" "All") ///
    stats(d_pre d_pre_se d_post d_post_se h fe N r2, ///
          labels("UZB density effect, pre-$POSTYEAR" "\quad s.e." ///
                 "UZB density effect, post-$POSTYEAR" "\quad s.e." ///
                 "Horizon (years)" "Fixed effects" "Observations" "R$^2$") ///
          fmt(4 4 4 4 0 0 %12.0fc 3)) ///
    nonotes addnotes("Post = 1 for windows starting in $POSTYEAR or later. All models control for ln(RCA + 0.01) at t." ///
                     "Standard errors clustered by country-product, or by product in column (3)." ///
                     "* p$<$0.10, ** p$<$0.05, *** p$<$0.01.")

*==============================================================================
* TABLE 5  -  Robustness of the density effect
*   Each row re-estimates Table 3, column (1) under one change.
*==============================================================================
capture postclose robpf
postfile robpf str60 spec double(b_all se_all b_uzb se_uzb) double N ///
    using "$WORK/robustness.dta", replace

capture program drop rob
program define rob
    args label depvar densvar cond
    capture drop dens_used
    quietly generate dens_used = `densvar'
    reghdfe `depvar' c.dens_used##i.uzb lnrca0 if `cond', ///
        absorb(cy product_id) vce(cluster cp)
    local b_all  = _b[dens_used]
    local se_all = _se[dens_used]
    local n      = e(N)
    lincom dens_used + 1.uzb#c.dens_used
    post robpf ("`label'") (`b_all') (`se_all') (r(estimate)) (r(se)) (`n')
end

rob "Baseline (5-year horizon)"            entry         z_density       "1"
rob "3-year horizon"                       entry3        z_density       "1"
rob "10-year horizon"                      entry10       z_density       "1"
rob "Sustained entry (3 years RCA >= 1)"   entry_strict  z_density       "1"
rob "Non-overlapping 5-year windows"       entry         z_density       "mod(year - 1996, 5) == 0"
rob "Excluding gold and natural resources" entry         z_density       "gold == 0 & natural_resource == 0"
rob "Atlas feasibility products only"      entry         z_density       "show_feasibility == 1"
rob "Former Soviet countries only"         entry         z_density       "fsu == 1"
rob "Product space fixed in $PS_BASE"      entry         z_density_fixed "1"
postclose robpf

* Write the LaTeX table
preserve
use "$WORK/robustness.dta", clear
capture program drop starsfor
program define starsfor, rclass
    args b se
    local p = 2 * normal(-abs(`b' / `se'))
    return local s = cond(`p' < 0.01, "***", cond(`p' < 0.05, "**", cond(`p' < 0.10, "*", "")))
end

tempname fh
file open `fh' using "$TABLES/tab5_robustness.tex", write replace
file write `fh' "\begin{tabular}{lccccr}" _n "\toprule" _n
file write `fh' " & \multicolumn{2}{c}{All countries} & \multicolumn{2}{c}{Uzbekistan} & \\" _n
file write `fh' "\cmidrule(lr){2-3}\cmidrule(lr){4-5}" _n
file write `fh' "Specification & Coef. & s.e. & Coef. & s.e. & Obs. \\" _n "\midrule" _n
forvalues i = 1/`=_N' {
    starsfor `=b_all[`i']' `=se_all[`i']'
    local sa "`r(s)'"
    starsfor `=b_uzb[`i']' `=se_uzb[`i']'
    local su "`r(s)'"
    local lab = subinstr(spec[`i'], ">=", "$\geq$", .)
    file write `fh' "`lab' & " %6.4f (b_all[`i']) "`sa' & (" %6.4f (se_all[`i']) ") & " ///
        %6.4f (b_uzb[`i']) "`su' & (" %6.4f (se_uzb[`i']) ") & " %12.0fc (N[`i']) " \\" _n
}
file write `fh' "\bottomrule" _n "\end{tabular}" _n
file close `fh'
restore

display as result "04_regressions finished."

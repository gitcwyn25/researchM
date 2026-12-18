*==============================================================================
* 05_opportunities.do  -  RQ4: where can Uzbekistan diversify next?
*
* Candidate products: not yet exported with comparative advantage in
* $LASTYEAR (RCA < 1), shown in the Atlas feasibility analysis, and not
* natural-resource products. Each is scored on three standardised criteria
*   density  - feasibility (closeness to existing capabilities)
*   PCI      - value (complexity of the product)
*   COG      - strategic value (new paths to other complex products)
* Two weightings are reported (the weights are a researcher choice; report
* both and discuss sensitivity in the paper):
*   balanced  : 0.50 density + 0.25 PCI + 0.25 COG
*   strategic : 0.25 density + 0.375 PCI + 0.375 COG
* Groups: relatedness-complexity quadrants (Balland et al., 2019), cut at the
* medians of the candidate products
*   Low-hanging fruit : density >= median, PCI >= median
*   Strategic bet     : density <  median, PCI >= p75 and COG >= p75
*   Safe bet          : density >= median, PCI <  median
*   Other             : everything else
*
* Outputs
*   figs/fig5_opportunities.pdf        opportunity map
*   tables/tab6_opportunities.tex      top 10 low-hanging fruit + top 10 strategic bets
*   data/work/uzb_opportunities.csv    full ranked list (appendix)
*==============================================================================

use "$WORK/panel_uzb.dta", clear
keep if year == $LASTYEAR
merge m:1 product_id using "$WORK/products.dta", keep(master match) ///
    keepusing(product_name_short sector) nogen

keep if export_rca < 1 & show_feasibility == 1 & natural_resource == 0
drop if missing(density, pci, cog)
display as text "Candidate products for Uzbekistan in $LASTYEAR: " _N

*------------------------------------------------------------------------------
* Scores
*------------------------------------------------------------------------------
foreach v in density pci cog {
    egen s_`v' = std(`v')
}
generate score_bal = 0.50 * s_density + 0.25  * s_pci + 0.25  * s_cog
generate score_str = 0.25 * s_density + 0.375 * s_pci + 0.375 * s_cog
label var score_bal "Opportunity score, balanced weights"
label var score_str "Opportunity score, strategic weights"

* The relatedness-complexity trade-off among Uzbekistan's candidate products
display as text _n "Correlation between density and PCI among candidates:"
pwcorr density pci cog, sig
spearman score_bal score_str

*------------------------------------------------------------------------------
* Groups (quadrants)
*------------------------------------------------------------------------------
quietly summarize density, detail
local d50 = r(p50)
quietly summarize pci, detail
local p50 = r(p50)
local p75 = r(p75)
quietly summarize cog, detail
local c75 = r(p75)
display as text "Cut-offs: density median = " %5.3f `d50' ///
    ", PCI median = " %5.2f `p50' ", PCI p75 = " %5.2f `p75' ", COG p75 = " %5.2f `c75'

generate str18 group = "Other"
replace group = "Low-hanging fruit" if density >= `d50' & pci >= `p50'
replace group = "Safe bet"          if density >= `d50' & pci <  `p50'
replace group = "Strategic bet"     if density <  `d50' & pci >= `p75' & cog >= `c75'

display as text _n "Opportunities by sector and group"
tabulate sector group
tabstat density pci cog, by(group) statistics(mean n) format(%6.3f)

*------------------------------------------------------------------------------
* Rankings: overall and within group
*------------------------------------------------------------------------------
gsort -score_bal
generate rank_bal = _n
gsort -score_str
generate rank_str = _n
* (ascending sort within group, so the best product gets rank 1)
bysort group (score_bal): generate grank_bal = _N - _n + 1
bysort group (score_str): generate grank_str = _N - _n + 1
sort rank_bal

export delimited hs4 product_name_short sector group density pci cog ///
    score_bal rank_bal score_str rank_str export_value ///
    using "$WORK/uzb_opportunities.csv", replace

*------------------------------------------------------------------------------
* Fig. 5  Opportunity map: density (x) vs PCI (y), quadrants at the medians;
*         the five best products of each priority group are labelled (HS4)
*------------------------------------------------------------------------------
generate lab = hs4 if (group == "Low-hanging fruit" & grank_bal <= 5) | ///
                      (group == "Strategic bet"     & grank_str <= 5)
* Label positions (clock) by rank, so labels of neighbouring points do not overlap
generate rk  = cond(group == "Low-hanging fruit", grank_bal, grank_str)
generate byte lpos = 12
replace lpos = 9 if rk == 1
replace lpos = 3 if rk == 3
replace lpos = 6 if rk == 5
twoway ///
    (scatter pci density if group == "Other",    msymbol(o) msize(small) mcolor(gs13)) ///
    (scatter pci density if group == "Safe bet", msymbol(o) msize(small) mcolor(gs9)) ///
    (scatter pci density if group == "Low-hanging fruit", ///
        msymbol(O) msize(medsmall) mcolor(navy%80)) ///
    (scatter pci density if group == "Strategic bet", ///
        msymbol(D) msize(medsmall) mcolor(maroon%80)) ///
    (scatter pci density if lab != "", msymbol(none) mlabel(lab) ///
        mlabsize(vsmall) mlabcolor(black) mlabvposition(lpos) mlabgap(*1.5)), ///
    xline(`d50', lpattern(dash) lcolor(gs10)) yline(`p50', lpattern(dash) lcolor(gs10)) ///
    xtitle("Density (closeness to Uzbekistan's current exports)") ///
    ytitle("Product Complexity Index", margin(medium)) ylabel(, angle(0)) ///
    legend(order(3 "Low-hanging fruit" 4 "Strategic bet" 2 "Safe bet" 1 "Other") ///
           rows(1) size(small)) ///
    note("Products with RCA < 1 in $LASTYEAR. Dashed lines: medians of density and PCI. Labels: HS4 codes of the top five per group.", ///
         size(vsmall)) ///
    graphregion(color(white))
graph export "$FIGS/fig5_opportunities.pdf", replace
graph export "$FIGS/fig5_opportunities.png", replace width(2000)

*------------------------------------------------------------------------------
* Table 6  Panel A: top 10 low-hanging fruit (balanced score)
*          Panel B: top 10 strategic bets (strategic score)
*------------------------------------------------------------------------------
* Escape characters that LaTeX treats specially
generate name_tex = product_name_short
foreach c in "&" "%" "_" "#" {
    replace name_tex = subinstr(name_tex, "`c'", char(92) + "`c'", .)
}
* < and > print as other characters in LaTeX text mode: use math mode
replace name_tex = subinstr(name_tex, "<", "$<$", .)
replace name_tex = subinstr(name_tex, ">", "$>$", .)

capture program drop writerows
program define writerows
    args fh grp rankvar scorevar
    preserve
    keep if group == "`grp'" & `rankvar' <= 10
    sort `rankvar'
    forvalues i = 1/`=_N' {
        file write `fh' (`rankvar'[`i']) " & " (hs4[`i']) " & " (name_tex[`i']) " & " ///
            (sector[`i']) " & " %5.3f (density[`i']) " & " %5.2f (pci[`i']) " & " ///
            %5.2f (cog[`i']) " & " %5.2f (`scorevar'[`i']) " \\" _n
    }
    restore
end

tempname fh
file open `fh' using "$TABLES/tab6_opportunities.tex", write replace
file write `fh' "\begin{tabular}{@{}r l p{0.36\linewidth} l r r r r@{}}" _n "\toprule" _n
file write `fh' "Rank & HS4 & Product & Sector & Density & PCI & COG & Score \\" _n "\midrule" _n
file write `fh' "\multicolumn{8}{@{}l}{\textit{Panel A. Low-hanging fruit (balanced score)}} \\" _n
writerows `fh' "Low-hanging fruit" grank_bal score_bal
file write `fh' "\midrule" _n
file write `fh' "\multicolumn{8}{@{}l}{\textit{Panel B. Strategic bets (strategic score)}} \\" _n
writerows `fh' "Strategic bet" grank_str score_str
file write `fh' "\bottomrule" _n "\end{tabular}" _n
file close `fh'

display as result "05_opportunities finished."

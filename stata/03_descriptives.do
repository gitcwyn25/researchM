*==============================================================================
* 03_descriptives.do  -  RQ1: evolution of complexity and product-space position
*
* Outputs
*   figs/fig1_eci_ca5.pdf         ECI of the five Central Asian countries
*   figs/fig2a_uzb_complexity.pdf Uzbek exports by product-complexity tercile
*   figs/fig2b_uzb_sectors.pdf    Uzbek exports by Atlas sector
*   figs/fig3_strategy_space.pdf  Density vs PCI, products exported in 2005/2024
*   figs/fig4_binscatter.pdf      Density vs probability of entry
*   tables/tab2_descriptives.tex  Descriptive statistics of the entry sample
*   data/work/uzb_facts.csv       Yearly stylised facts for Uzbekistan
*==============================================================================

local selyears "1995 2000 2005 2010 2016 2020 $LASTYEAR"

*------------------------------------------------------------------------------
* Fig. 1  ECI of Central Asian countries, and Uzbekistan's ECI rank
*------------------------------------------------------------------------------
use "$WORK/cy_raw.dta", clear
merge m:1 country_id using "$WORK/countries.dta", keep(master match) ///
    keepusing(in_rankings) nogen

* Rank among countries in the Growth Lab rankings (1 = most complex)
generate double eci_r = -eci if in_rankings == 1 | iso3 == "$FOCUS"
bysort year: egen eci_rank = rank(eci_r), track
bysort year: egen n_ranked = count(eci_r)
display as text _n "Uzbekistan: ECI and rank by year"
list year eci eci_rank n_ranked if iso3 == "$FOCUS", noobs sep(0)

keep if inlist(iso3, $CA5)
twoway ///
    (line eci year if iso3 == "UZB", lwidth(thick) lcolor(navy)) ///
    (line eci year if iso3 == "KAZ", lcolor(maroon)) ///
    (line eci year if iso3 == "KGZ", lcolor(forest_green) lpattern(dash)) ///
    (line eci year if iso3 == "TJK", lcolor(dkorange) lpattern(shortdash)) ///
    (line eci year if iso3 == "TKM", lcolor(gs8) lpattern(longdash_dot)), ///
    xline($POSTYEAR, lpattern(dash) lcolor(gs10)) ///
    legend(order(1 "Uzbekistan" 2 "Kazakhstan" 3 "Kyrgyzstan" 4 "Tajikistan" ///
           5 "Turkmenistan") rows(2) size(small) symxsize(10)) ///
    ytitle("Economic Complexity Index", margin(medium)) xtitle("") ///
    ylabel(, angle(0) format(%3.1f)) xlabel(1995(5)2020 $LASTYEAR) ///
    graphregion(color(white) margin(r+4))
graph export "$FIGS/fig1_eci_ca5.pdf", replace
graph export "$FIGS/fig1_eci_ca5.png", replace width(2000)

*------------------------------------------------------------------------------
* Uzbekistan's export basket over time
*------------------------------------------------------------------------------
use "$WORK/panel_uzb.dta", clear
merge m:1 product_id using "$WORK/products.dta", keep(master match) ///
    keepusing(product_name_short sector) nogen
* The Atlas sector "Other" contains only HS 9999 (commodities not specified)
replace sector = "Unspecified" if hs4 == "9999"

* PCI terciles across products, year by year (one row per product here)
generate byte pci_band = .
levelsof year, local(yrs)
foreach y of local yrs {
    * HS 9999 is not a product, so it gets no tercile
    quietly xtile tmp = pci if year == `y' & hs4 != "9999", nquantiles(3)
    quietly replace pci_band = tmp if year == `y'
    drop tmp
}
label define band_lbl 1 "Low complexity" 2 "Moderate complexity" 3 "High complexity"
label values pci_band band_lbl

* Stylised facts by year
preserve
    bysort year: egen tot_exp  = total(export_value)
    bysort year: egen gold_exp = total(export_value * gold)
    bysort year: egen unsp_exp = total(export_value * (hs4 == "9999"))
    generate byte new_export = entry == 1
    collapse (first) tot_exp gold_exp unsp_exp ///
             (sum) diversity = M n_at_risk = at_risk n_entries = new_export, ///
             by(year)
    generate gold_share = gold_exp / tot_exp
    generate unsp_share = unsp_exp / tot_exp
    format tot_exp gold_exp unsp_exp %15.0fc
    display as text _n "Uzbekistan: stylised facts by year"
    list year tot_exp gold_share unsp_share diversity n_at_risk n_entries, noobs sep(0)
    export delimited using "$WORK/uzb_facts.csv", replace
restore

* Mean complexity of new exports vs products that were at risk
display as text _n "Mean PCI: entered products vs all at-risk products (Uzbekistan)"
tabstat pci if at_risk, by(entry) statistics(mean sd n) format(%6.3f)
tabstat pci if at_risk & entry == 1, by(post) statistics(mean sd n) format(%6.3f)

* Fig. 2a  export shares by complexity tercile
preserve
    keep if strpos(" `selyears' ", " " + string(year) + " ")
    * Shares of classified exports (HS 9999 was 22-34% of exports in 2000-2009)
    drop if missing(pci_band)
    collapse (sum) export_value, by(year pci_band)
    bysort year: egen tot = total(export_value)
    generate share = 100 * export_value / tot
    format share %5.1f
    display as text _n "Fig. 2a: share of classified exports by PCI tercile (%)"
    list year pci_band share, noobs sepby(year)
    graph bar (asis) share, over(pci_band) over(year) asyvars stack ///
        bar(1, color(gs12)) bar(2, color(gs7)) bar(3, color(navy)) ///
        ytitle("Share of goods exports (%)", margin(medium)) ylabel(0(20)100, angle(0)) ///
        legend(rows(1) size(small)) ///
        graphregion(color(white))
    graph export "$FIGS/fig2a_uzb_complexity.pdf", replace
    graph export "$FIGS/fig2a_uzb_complexity.png", replace width(2000)
restore

* Fig. 2b  export shares by Atlas sector
preserve
    keep if strpos(" `selyears' ", " " + string(year) + " ")
    collapse (sum) export_value, by(year sector)
    bysort year: egen tot = total(export_value)
    generate share = 100 * export_value / tot
    graph bar (asis) share, over(sector) over(year) asyvars stack ///
        ytitle("Share of goods exports (%)", margin(medium)) ylabel(0(20)100, angle(0)) ///
        legend(cols(4) size(small)) ///
        graphregion(color(white))
    graph export "$FIGS/fig2b_uzb_sectors.pdf", replace
    graph export "$FIGS/fig2b_uzb_sectors.png", replace width(2000)
restore

* Fig. 3  "strategy space": density vs PCI, exported products highlighted
foreach y in 2005 $LASTYEAR {
    twoway ///
        (scatter pci density if year == `y' & M == 0, msymbol(o) msize(vsmall) mcolor(gs12)) ///
        (scatter pci density if year == `y' & M == 1, msymbol(O) msize(small) mcolor(navy)), ///
        title("`y'", size(medium)) xtitle("Density") ytitle("PCI", margin(medium)) ylabel(, angle(0)) ///
        legend(order(2 "Exported (RCA >= 1)" 1 "Not exported") rows(1) size(small)) ///
        graphregion(color(white)) name(ss`y', replace) nodraw
}
graph combine ss2005 ss$LASTYEAR, rows(1) ycommon xcommon graphregion(color(white))
graph export "$FIGS/fig3_strategy_space.pdf", replace
graph export "$FIGS/fig3_strategy_space.png", replace width(2400)
* For a network map of the product space use data/work/ps_edges_*.csv and
* ps_nodes.csv in Gephi (or Python networkx), colouring Uzbekistan's exports.

*------------------------------------------------------------------------------
* Fig. 4 and Table 2: the entry sample (all countries)
*------------------------------------------------------------------------------
use at_risk entry density pci cog lnrca0 world_growth nbr_share uzb post ///
    if at_risk & !missing(entry, density, pci) using "$WORK/panel.dta", clear

label define uzb_lbl 0 "Other countries" 1 "Uzbekistan"
label values uzb uzb_lbl

binscatter entry density, by(uzb) nquantiles(20) ///
    xtitle("Density at t") ytitle("Probability of a new export by t+$H", margin(medium)) ylabel(, angle(0)) ///
    legend(order(1 "Other countries" 2 "Uzbekistan") rows(1)) ///
    mcolors(gs8 navy) lcolors(gs8 navy) graphregion(color(white))
graph export "$FIGS/fig4_binscatter.pdf", replace
graph export "$FIGS/fig4_binscatter.png", replace width(2000)

* Raw entry rates before and after the reform
display as text _n "Entry rate (%) by period: other countries vs Uzbekistan"
table uzb post, statistic(mean entry) statistic(count entry) nformat(%6.4f mean)

label var entry        "New export (0/1)"
label var density      "Density"
label var pci          "PCI"
label var cog          "COG"
label var lnrca0       "ln(RCA + 0.01) at t"
label var world_growth "World export growth"
label var nbr_share    "Neighbour share"

eststo clear
estpost summarize entry density pci cog lnrca0 world_growth nbr_share
eststo sum_all
estpost summarize entry density pci cog lnrca0 world_growth nbr_share if uzb
eststo sum_uzb
esttab sum_all sum_uzb using "$TABLES/tab2_descriptives.tex", replace booktabs label ///
    cells("mean(fmt(3)) sd(fmt(3))") collabels("Mean" "SD") ///
    mtitles("All countries" "Uzbekistan") nonumbers noobs ///
    stats(N, labels("Observations") fmt(%12.0fc)) ///
    addnotes("At-risk country-product-years, $FIRSTYEAR--$LASTYEAR.")

*------------------------------------------------------------------------------
* Facts quoted in Section 3 (context): main products and destinations
*------------------------------------------------------------------------------
* (a) Shares of selected products in Uzbek goods exports
use hs4 year export_value using "$WORK/panel_uzb.dta", clear
keep if inlist(year, 1995, 2005, 2016, 2024)
generate str16 item = ""
replace item = "Raw cotton"  if hs4 == "5201"
replace item = "Cotton yarn" if inlist(hs4, "5204", "5205", "5206", "5207")
replace item = "Apparel"     if inlist(substr(hs4, 1, 2), "61", "62")
replace item = "Gold"        if hs4 == "7108"
replace item = "Natural gas" if hs4 == "2711"
replace item = "Refined copper" if hs4 == "7403"
replace item = "Copper wire" if hs4 == "7408"
replace item = "Cars"        if hs4 == "8703"
replace item = "Potash"      if hs4 == "3104"
replace item = "Unspecified" if hs4 == "9999"
bysort year: egen double tot = total(export_value)
collapse (sum) export_value (first) tot, by(year item)
generate share = 100 * export_value / tot
generate tot_bn = tot / 1e9
format share %5.1f
format tot_bn %6.2f
display as text _n "Section 3: share of goods exports (%), total in billion US dollars"
list year item share tot_bn if item != "", noobs sepby(year)

* (b) Destinations, from the country-country file
import delimited using "$RAW/hs92_country_country_year.csv", ///
    varnames(1) case(lower) encoding("utf-8") asdouble clear
keep if country_iso3_code == "UZB"
bysort year: egen double tot = total(export_value)
generate share = 100 * export_value / tot
format share %5.1f
foreach y in 2005 2016 2024 {
    preserve
        keep if year == `y'
        gsort -share
        display as text _n "Section 3: main destinations of Uzbek exports, `y' (%)"
        list partner_iso3_code share in 1/8, noobs
    restore
}
* Switzerland + United Kingdom (gold hubs) and Central Asia + Afghanistan
bysort year: egen double hub_exp = total(export_value * inlist(partner_iso3_code, "CHE", "GBR"))
bysort year: egen double nbr_exp = total(export_value * inlist(partner_iso3_code, "KAZ", "KGZ", "TJK", "TKM", "AFG"))
bysort year: keep if _n == 1
generate hub_share = 100 * hub_exp / tot
generate ca_share  = 100 * nbr_exp / tot
format hub_share ca_share %5.1f
display as text _n "Section 3: share of exports to CHE+GBR and to Central Asia+AFG (%)"
display as text "(compare hub_share with gold_share + unsp_share in the stylised facts above)"
list year hub_share ca_share if year >= 2000, noobs sep(0)

display as result "03_descriptives finished."

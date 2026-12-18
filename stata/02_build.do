*==============================================================================
* 02_build.do  -  Build the country x product x year panel
*
* Creates (saved to $WORK/panel.dta):
*   at_risk         product not exported at t-1 and t (RCA < $RCA_LOW)
*   entry3/5/10     new export: RCA >= $RCA_HIGH at t+h (h = 3, 5, 10)
*   entry           baseline entry with h = $H
*   entry_strict    RCA >= 1 in each of t+H-2, t+H-1, t+H
*   density         1 - Atlas distance (Hidalgo et al., 2007)
*   density_fixed   density from a product space fixed in $PS_BASE that
*                   excludes Uzbekistan (robustness, computed in Mata)
*   z_*             standardised versions (mean 0, sd 1 over at-risk obs)
*   world_growth    ln growth of world exports of p between t and t+H
*   nbr_share       share of KAZ, KGZ, TJK, TKM with RCA >= 1 in p at t
*   uzb ca5 fsu post gold hs2 cy py cp   indicators and fixed-effect ids
*==============================================================================

use "$WORK/cpy_raw.dta", clear

* Only numeric attributes are merged here: long name strings would multiply
* the size of a 5-10 million row panel. Names are added later where needed.
merge m:1 country_id using "$WORK/countries.dta", keep(master match) ///
    keepusing(in_rankings) nogen
merge m:1 product_id using "$WORK/products.dta", keep(match) ///
    keepusing(sector_id show_feasibility natural_resource green_product) nogen
* Drop the Atlas placeholder "XXXX - Trade data discrepancies" (not a product)
drop if hs4 == "XXXX"

generate byte uzb = iso3 == "$FOCUS"
generate byte ca5 = inlist(iso3, $CA5)
generate byte fsu = ca5
foreach c of global FSU10 {
    quietly replace fsu = 1 if iso3 == "`c'"
}
generate byte M   = export_rca >= $RCA_HIGH if !missing(export_rca)

quietly count if uzb
if r(N) == 0 {
    display as error "Uzbekistan ($FOCUS) not found in the data."
    exit 459
}

*------------------------------------------------------------------------------
* 1. Product-level variables computed on ALL countries (before sample limits)
*------------------------------------------------------------------------------
* 1a. Growth of world exports of each product over the entry horizon
preserve
    collapse (sum) wx = export_value, by(product_id year)
    xtset product_id year
    generate world_growth = ln(F$H.wx) - ln(wx)
    keep product_id year world_growth
    tempfile wg
    save `wg'
restore
merge m:1 product_id year using `wg', keep(master match) nogen
label var world_growth "World export growth of product, t to t+H (log)"

* 1b. Regional knowledge diffusion: Central Asian neighbours exporting p
generate byte nbr_tmp = (M == 1) & inlist(iso3, "KAZ", "KGZ", "TJK", "TKM")
bysort product_id year: egen nbr_count = total(nbr_tmp)
generate nbr_share = nbr_count / 4
drop nbr_tmp nbr_count
label var nbr_share "Share of KAZ, KGZ, TJK, TKM with RCA >= 1 in product"

*------------------------------------------------------------------------------
* 2. Country sample: Growth Lab ranking countries + all of Central Asia
*------------------------------------------------------------------------------
quietly count if !missing(in_rankings)
if r(N) == 0 {
    * Fallback rule used by the Atlas: average annual exports >= US$1 billion
    bysort country_id year: egen tot = total(export_value)
    bysort country_id: egen avg_tot = mean(tot)
    replace in_rankings = avg_tot >= 1e9
    drop tot avg_tot
}
keep if in_rankings == 1 | ca5 == 1

*------------------------------------------------------------------------------
* 3. Balance the panel (every country x product x year)
*------------------------------------------------------------------------------
fillin country_id product_id year
replace export_value = 0 if _fillin
replace export_rca   = 0 if _fillin
replace M            = 0 if _fillin
drop _fillin

* Copy time-invariant attributes into the added rows
bysort country_id (iso3): replace iso3 = iso3[_N] if iso3 == ""
foreach v in in_rankings uzb ca5 fsu {
    bysort country_id (`v'): replace `v' = `v'[1] if missing(`v')
}
bysort product_id (hs4): replace hs4 = hs4[_N] if hs4 == ""
foreach v in sector_id show_feasibility natural_resource green_product {
    bysort product_id (`v'): replace `v' = `v'[1] if missing(`v')
}
* Product-year attributes
foreach v in pci world_growth nbr_share {
    bysort product_id year (`v'): replace `v' = `v'[1] if missing(`v')
}
replace nbr_share = 0 if missing(nbr_share)

*------------------------------------------------------------------------------
* 4. Panel structure, entry and controls
*------------------------------------------------------------------------------
egen long cp = group(country_id product_id)
xtset cp year

generate density = 1 - distance
label var density "Density (1 - Atlas distance)"

generate lnrca0 = ln(export_rca + 0.01)
label var lnrca0 "ln(RCA + 0.01) at t"

generate byte at_risk = export_rca < $RCA_LOW & L.export_rca < $RCA_LOW ///
    & !missing(export_rca, L.export_rca)
* HS 9999 "Commodities not specified according to kind" is not a product: its
* export value stays in the descriptive shares, but it is never a candidate
* new export
replace at_risk = 0 if hs4 == "9999"
label var at_risk "Not exported at t-1 and t (at risk of entry)"

foreach h in 3 5 10 {
    generate byte entry`h' = (F`h'.export_rca >= $RCA_HIGH) ///
        if at_risk & !missing(F`h'.export_rca)
    label var entry`h' "New export within `h' years"
}
capture confirm variable entry$H
if _rc {
    display as error "Global H must be 3, 5 or 10."
    exit 198
}
clonevar entry = entry$H
label var entry "New export (RCA >= $RCA_HIGH at t+$H)"

local h1 = $H - 1
local h2 = $H - 2
generate byte entry_strict = (F$H.export_rca >= 1 & F`h1'.export_rca >= 1 ///
    & F`h2'.export_rca >= 1) if at_risk & !missing(F$H.export_rca)
label var entry_strict "New export sustained 3 years (t+H-2 to t+H)"

generate byte post = year >= $POSTYEAR
generate byte gold = hs4 == "7108"
generate int  hs2  = real(substr(hs4, 1, 2))
egen long cy = group(country_id year)
egen long py = group(product_id year)
label var post "Reform period (t >= $POSTYEAR)"
label var gold "Non-monetary gold (HS 7108)"

*------------------------------------------------------------------------------
* 5. Density from a FIXED product space (robustness)
*    Proximity phi(p,q) = C(p,q) / max(U(p), U(q))  (Hidalgo et al., 2007),
*    computed from the $PS_BASE export matrix of all sample countries except
*    Uzbekistan, then applied to every year's export basket.
*------------------------------------------------------------------------------
capture mata: mata drop ps_fixed_density()
mata:
void ps_fixed_density(real scalar C, real scalar P, real scalar base,
                      real scalar excl, string scalar edgefile, real scalar thr)
{
    real colvector yr, m, idx, years, kp
    real matrix    M, phi, Uq, Up, maxU, D
    real rowvector U, denom
    real scalar    i, p, q, fh

    yr = st_data(., "year")
    m  = st_data(., "export_rca")
    m  = (m :>= 1) :& (m :< .)          // missing is +inf in Mata

    idx = selectindex(yr :== base)
    if (rows(idx) != C*P) {
        _error(459, sprintf("base-year block has %f rows, expected %f", rows(idx), C*P))
    }
    M    = rowshape(m[idx], C)           // C x P (rows = countries)
    kp   = selectindex((1::C) :!= excl)
    M    = M[kp, .]
    U    = colsum(M)                     // ubiquity of each product
    Uq   = J(P, 1, U)
    Up   = Uq'
    maxU = Uq :* (Uq :>= Up) + Up :* (Up :> Uq)
    phi  = (M' * M) :/ maxU
    _editmissing(phi, 0)
    _diag(phi, 0)
    denom = colsum(phi)

    years = uniqrows(yr)
    for (i = 1; i <= rows(years); i++) {
        idx = selectindex(yr :== years[i])
        if (rows(idx) != C*P) continue
        M = rowshape(m[idx], C)
        D = (M * phi) :/ J(C, 1, denom)
        _editmissing(D, 0)
        st_store(idx, "density_fixed", rowshape(D, C*P))
    }

    // Edge list of the fixed product space (for a network figure in Gephi/Python)
    if (fileexists(edgefile)) unlink(edgefile)
    fh = fopen(edgefile, "w")
    fput(fh, "source_pid,target_pid,phi")
    for (p = 1; p <= P; p++) {
        for (q = p + 1; q <= P; q++) {
            if (phi[p, q] >= thr) {
                fput(fh, strofreal(p) + "," + strofreal(q) + "," + strofreal(phi[p, q], "%5.3f"))
            }
        }
    }
    fclose(fh)
}
end

egen int cid = group(country_id)
egen int pid = group(product_id)
quietly summarize cid, meanonly
local C = r(max)
quietly summarize pid, meanonly
local P = r(max)
quietly summarize cid if uzb, meanonly
local ucid = r(min)

sort year cid pid
generate double density_fixed = .
mata: ps_fixed_density(`C', `P', $PS_BASE, `ucid', "$WORK/ps_edges_$PS_BASE.csv", $EDGE_THR)
label var density_fixed "Density, product space fixed in $PS_BASE (excl. UZB)"

* Sanity check: the fixed and the Atlas densities should be highly correlated
display as text "Correlation of Atlas density and fixed-space density, $PS_BASE:"
correlate density density_fixed if year == $PS_BASE

* Node list matching the edge list (pid -> product), with Uzbekistan's exports
preserve
    keep if uzb & inlist(year, 2005, $LASTYEAR)
    keep pid product_id year M pci
    reshape wide M pci, i(pid product_id) j(year)
    merge 1:1 product_id using "$WORK/products.dta", keep(master match) ///
        keepusing(hs4 product_name_short sector) nogen
    order pid hs4 product_name_short sector
    sort pid
    export delimited using "$WORK/ps_nodes.csv", replace
restore

*------------------------------------------------------------------------------
* 6. Standardise the key regressors over the at-risk sample
*------------------------------------------------------------------------------
foreach v in density density_fixed pci cog {
    quietly summarize `v' if at_risk
    generate z_`v' = (`v' - r(mean)) / r(sd)
    label var z_`v' "`v' (standardised)"
}

*------------------------------------------------------------------------------
* 7. Save
*------------------------------------------------------------------------------
order country_id iso3 product_id hs4 sector_id ///
      year export_value export_rca M at_risk entry*
compress
save "$WORK/panel.dta", replace

preserve
    keep if uzb
    save "$WORK/panel_uzb.dta", replace
restore

display as result "02_build finished: " _N " country-product-year observations."

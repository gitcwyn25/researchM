*==============================================================================
* 01_import.do  -  Import the Harvard Growth Lab (Atlas) CSV files into Stata
*
* Download these four files into  data/raw/  (Harvard Dataverse, CC0 licence):
*   From "International Trade Data (HS, 92)", doi:10.7910/DVN/T4CHWJ
*     hs92_country_product_year_4.csv   (~431 MB)  country x HS4 product x year
*     hs92_country_year.csv             (~0.4 MB)  country x year (ECI, COI)
*   From "Classifications Data", doi:10.7910/DVN/3BAL1O
*     product_hs92.csv                  (~0.8 MB)  product names and flags
*     location_country.csv              (~10 KB)   country names, ranking flag
*
* Columns (checked against the files published 22 Apr 2026):
*   hs92_country_product_year_4: country_id country_iso3_code product_id
*     product_hs92_code year export_value import_value global_market_share
*     export_rca distance cog pci
*   hs92_country_year: country_id country_iso3_code year export_value
*     import_value eci coi diversity growth_proj
*   product_hs92: product_id product_hs92_code product_level product_name
*     product_name_short product_parent_id product_id_hierarchy
*     show_feasibility natural_resource green_product
*==============================================================================

foreach f in hs92_country_product_year_4 hs92_country_year product_hs92 location_country {
    capture confirm file "$RAW/`f'.csv"
    if _rc {
        display as error "Missing file: $RAW/`f'.csv"
        display as error "Download it from Harvard Dataverse (see the header of 01_import.do)."
        exit 601
    }
}

* Helper: turn "True"/"False" text columns into 0/1 bytes
capture program drop tf2byte
program define tf2byte
    syntax varlist
    foreach v of local varlist {
        capture confirm string variable `v'
        if !_rc {
            generate byte `v'_tmp = lower(strtrim(`v')) == "true"
            drop `v'
            rename `v'_tmp `v'
        }
        else {
            replace `v' = 0 if missing(`v')
            recast byte `v'
        }
    }
end

*------------------------------------------------------------------------------
* 1. Country x product x year (HS92, 4-digit)  -  the main file
*------------------------------------------------------------------------------
display as text "Importing hs92_country_product_year_4.csv (this takes a few minutes) ..."
import delimited using "$RAW/hs92_country_product_year_4.csv", ///
    varnames(1) case(lower) encoding("utf-8") clear

rename country_iso3_code iso3
rename product_hs92_code hs4

* HS codes must keep their leading zero ("0101", not 101)
capture confirm string variable hs4
if _rc {
    tostring hs4, replace format(%04.0f)
}
replace hs4 = substr("000" + strtrim(hs4), -4, .)

keep country_id iso3 product_id hs4 year export_value export_rca distance cog pci
keep if inrange(year, $FIRSTYEAR, $LASTYEAR)

isid country_id product_id year
recast double export_value
foreach v in export_rca distance cog pci {
    recast float `v', force
}
compress

label var country_id   "Growth Lab country id"
label var iso3         "ISO3 country code"
label var product_id   "Growth Lab product id (HS92)"
label var hs4          "HS92 4-digit code"
label var export_value "Exports, current US$"
label var export_rca   "Revealed comparative advantage (Balassa)"
label var distance     "Atlas distance (1 - density)"
label var cog          "Complexity outlook gain"
label var pci          "Product Complexity Index"

save "$WORK/cpy_raw.dta", replace

*------------------------------------------------------------------------------
* 2. Country x year (ECI)
*------------------------------------------------------------------------------
import delimited using "$RAW/hs92_country_year.csv", ///
    varnames(1) case(lower) encoding("utf-8") clear
rename country_iso3_code iso3
rename export_value total_exports
keep country_id iso3 year total_exports eci coi diversity growth_proj
keep if inrange(year, $FIRSTYEAR, $LASTYEAR)
isid country_id year
label var total_exports "Total goods exports, current US$"
label var eci           "Economic Complexity Index"
label var coi           "Complexity Outlook Index"
label var diversity     "Number of products with RCA >= 1"
save "$WORK/cy_raw.dta", replace

*------------------------------------------------------------------------------
* 3. Product classification (names, sectors, flags)
*    Imported as text so that codes such as "0101" and hierarchies such as
*    "2.100" are not converted to numbers.
*------------------------------------------------------------------------------
import delimited using "$RAW/product_hs92.csv", ///
    varnames(1) case(lower) encoding("utf-8") stringcols(_all) clear
destring product_id product_level, replace
tf2byte show_feasibility natural_resource green_product

* 1-digit sectors (Textiles, Agriculture, Stone, Minerals, Metals, Chemicals,
* Vehicles, Machinery, Electronics, Other)
preserve
    keep if product_level == 1
    keep product_id product_name_short
    rename product_id         sector_id
    rename product_name_short sector
    tempfile sectors
    save `sectors'
restore

keep if product_level == 4
rename product_hs92_code hs4
replace hs4 = substr("000" + strtrim(hs4), -4, .)
generate sector_id = real(word(subinstr(product_id_hierarchy, ".", " ", .), 1))
merge m:1 sector_id using `sectors', keep(master match) nogen

keep product_id hs4 product_name product_name_short sector_id sector ///
     show_feasibility natural_resource green_product
isid product_id
label var product_name_short "Product name (short)"
label var sector             "Atlas sector (1-digit)"
label var show_feasibility   "Atlas: shown in feasibility analysis"
label var natural_resource   "Atlas: natural-resource product"
label var green_product      "Atlas: green enabler"
save "$WORK/products.dta", replace

*------------------------------------------------------------------------------
* 4. Countries (names and Growth Lab ranking flag)
*------------------------------------------------------------------------------
import delimited using "$RAW/location_country.csv", ///
    varnames(1) case(lower) encoding("utf-8") stringcols(_all) clear
destring country_id, replace
capture confirm variable in_rankings
if _rc {
    display as text "Note: in_rankings not found; 02_build.do will use the US$1bn rule."
    generate byte in_rankings = .
}
else {
    tf2byte in_rankings
}
keep country_id country_name in_rankings
isid country_id
label var in_rankings "Included in Growth Lab ECI rankings"
save "$WORK/countries.dta", replace

display as result "01_import finished."

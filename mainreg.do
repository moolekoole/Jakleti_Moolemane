


clear all
set more off
cd "/Users/mamu/Desktop/tus2024 dta"

capture log close
log using "step4_main_regression.log", replace text

local xl "Tables_Main.xlsx"
capture erase "`xl'"



use "tus_jjm_panel.dta", clear

bysort dist_id female: egen n_ok = count(X)
keep if n_ok == 2
drop n_ok


gen X10 = 10 * X
label var X10 "Households with piped water (per 10 percentage points)"


gen pct_water = 100 * p_water

gen long pid = dist_id * 10 + female
xtset pid year


bysort dist_id female: egen w = max(cond(year == 2019, pop, .))

global C "log_mpce educ_sec hh_size sc_st married age"

label var m_water    "Fetching water (min/day)"
label var pct_water  "Share who fetch water (% points)"
label var m_employ   "Paid work (min/day)"
label var m_ownprod  "Growing/making things for own use (min/day)"
label var m_domestic "Housework (min/day)"
label var m_care     "Caring for others (min/day)"
label var m_leisure  "Leisure (min/day)"

save "reg_panel.dta", replace


quietly tab dist_id
local nd = r(r)
display _n "Districts in the regression: `nd'"



display _n "Summary: rural women, district averages"
tabstat X m_water pct_water m_employ m_ownprod m_domestic m_care m_leisure $C ///
    [aw = w] if female == 1, by(year) stat(mean sd) format(%9.2f) nototal



capture program drop grab
program define grab, rclass
    return scalar b  = _b[X10]
    return scalar se = _se[X10]
    return scalar p  = 2*ttail(e(df_r), abs(_b[X10]/_se[X10]))
    return scalar n  = e(N)
    return scalar r2 = e(r2_w)
end

local outs "m_water pct_water m_employ m_ownprod m_domestic m_care m_leisure"

tempname R
postfile `R' str12 outcome order b_w0 se_w0 p_w0 b_w1 se_w1 p_w1 r2_w1 b_m1 se_m1 p_m1 n ///
    using "main_results.dta", replace

use "reg_panel.dta", clear
xtset pid year
local k = 0
foreach y of local outs {
    local ++k

    quietly xtreg `y' X10 i.year [aw = w] if female == 1, fe vce(cluster dist_id)
    grab
    local b0 = r(b)
    local s0 = r(se)
    local p0 = r(p)


    display _n "=== MAIN REGRESSION, women: `y' ==="
    xtreg `y' X10 $C i.year [aw = w] if female == 1, fe vce(cluster dist_id)
    grab
    local b1 = r(b)
    local s1 = r(se)
    local p1 = r(p)
    local r2 = r(r2)
    local nn = r(n)

 
    quietly xtreg `y' X10 $C i.year [aw = w] if female == 0, fe vce(cluster dist_id)
    grab
    post `R' ("`y'") (`k') (`b0') (`s0') (`p0') (`b1') (`s1') (`p1') (`r2') (r(b)) (r(se)) (r(p)) (`nn')
}
postclose `R'



use "main_results.dta", clear
foreach c in w0 w1 m1 {
    gen str3 st = ""
    replace st = "*"   if p_`c' < 0.10
    replace st = "**"  if p_`c' < 0.05
    replace st = "***" if p_`c' < 0.01
    gen str24 cell_`c' = string(b_`c', "%6.2f") + st + " (" + string(se_`c', "%5.2f") + ")"
    drop st
}
gen str50 name = ""
replace name = "Fetching water (min/day)"                    if outcome == "m_water"
replace name = "Share of women who fetch water (% points)"   if outcome == "pct_water"
replace name = "Paid work (min/day)"                         if outcome == "m_employ"
replace name = "Growing/making things for own use (min/day)" if outcome == "m_ownprod"
replace name = "Housework (min/day)"                         if outcome == "m_domestic"
replace name = "Caring for others (min/day)"                 if outcome == "m_care"
replace name = "Leisure (min/day)"                           if outcome == "m_leisure"
sort order
gen nd = n / 2
replace r2_w1 = round(r2_w1, 0.01)

label var name    "Outcome"
label var cell_w0 "Women: no controls"
label var cell_w1 "Women: MAIN (with controls)"
label var cell_m1 "Men: with controls (comparison)"
label var r2_w1   "R-squared (within), women main"
label var nd      "Districts"

display _n "MAIN TABLE. Change in time use for a 10-point rise in households with piped water"
list name cell_w0 cell_w1 cell_m1 nd, noobs sep(0) abbreviate(12)

export excel name cell_w0 cell_w1 cell_m1 r2_w1 nd using "`xl'", ///
    sheet("Main", replace) cell(A4) firstrow(varlabels)
putexcel set "`xl'", sheet("Main") modify
putexcel A1 = "Main result. How does time use change when more households have piped water?", bold
putexcel A2 = "Each cell: change in the outcome when the share of households with piped water rises by 10 percentage points. Standard error in brackets."
putexcel A13 = "Method: panel of `nd' districts observed in 2019 and 2024. Each district is compared with itself over time (district effects), and the 2019-2024 change common to all districts is removed (year effect)."
putexcel A14 = "Piped water = households with a tap connection from any source (not only JJM) divided by all rural households."
putexcel A15 = "Controls (change over time): household spending, share with secondary education, household size, share SC/ST, share married, average age."
putexcel A16 = "Stars: * 90%, ** 95%, *** 99% confident the effect is not zero. Districts weighted by 2019 rural population. Standard errors clustered by district."
putexcel A17 = "Source: Time Use Survey 2019 and 2024 (rural, ages 15+); Jal Jeevan Mission district data."

log close

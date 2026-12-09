

clear all
set more off
cd "/Users/mamu/Desktop/tus2024 dta"

capture log close
log using "step3_analysis.log", replace text

label define statelbl 1 "Jammu & Kashmir" 2 "Himachal Pradesh" 3 "Punjab" ///
    4 "Chandigarh" 5 "Uttarakhand" 6 "Haryana" 7 "Delhi" 8 "Rajasthan" ///
    9 "Uttar Pradesh" 10 "Bihar" 11 "Sikkim" 12 "Arunachal Pradesh" ///
    13 "Nagaland" 14 "Manipur" 15 "Mizoram" 16 "Tripura" 17 "Meghalaya" ///
    18 "Assam" 19 "West Bengal" 20 "Jharkhand" 21 "Odisha" 22 "Chhattisgarh" ///
    23 "Madhya Pradesh" 24 "Gujarat" 25 "Daman & Diu" 26 "Dadra & Nagar Haveli" ///
    27 "Maharashtra" 28 "Andhra Pradesh" 29 "Karnataka" 30 "Goa" ///
    31 "Lakshadweep" 32 "Kerala" 33 "Tamil Nadu" 34 "Puducherry" ///
    35 "Andaman & Nicobar" 36 "Telangana", replace



use "jjm_annual_distid.dta", clear
gen state = floor(dist_id/100)
label values state statelbl


gen conn_jjm    = X_jjm    * hh
gen conn_nonjjm = X_nonjjm * hh
drop if hh == . | conn == .


preserve
collapse (sum) hh conn conn_jjm conn_nonjjm (count) n_districts = dist_id, by(year)
gen coverage_pct = 100 * conn        / hh
gen jjm_pct      = 100 * conn_jjm    / hh
gen nonjjm_pct   = 100 * conn_nonjjm / hh
gen hh_crore     = hh / 1e7
format coverage_pct jjm_pct nonjjm_pct %5.1f
format hh_crore %5.2f

display _n "TABLE 1a. National piped-water coverage, rural households (1 April)"
list year n_districts hh_crore coverage_pct jjm_pct nonjjm_pct, noobs sep(0) abbreviate(14)

export excel year n_districts hh_crore coverage_pct jjm_pct nonjjm_pct ///
    using "Tables_Step3.xlsx", sheet("Table1a_National", replace) firstrow(variables)
restore


display _n "TABLE 1b. Distribution of district coverage (%) by year"
gen X_pct = 100 * X
tabstat X_pct, by(year) stat(n mean p25 p50 p75 min max) format(%5.1f) nototal


preserve
collapse (sum) hh conn, by(state year)
gen coverage_pct = 100 * conn / hh
keep state year coverage_pct
reshape wide coverage_pct, i(state) j(year)
gen gain_2019_24 = coverage_pct2024 - coverage_pct2019
format coverage_pct* gain_2019_24 %5.1f
gsort -gain_2019_24

display _n "TABLE 1c. Piped-water coverage by state (%), 1 April each year"
list state coverage_pct2019 coverage_pct2021 coverage_pct2022 coverage_pct2024 gain_2019_24, ///
    noobs sep(0) abbreviate(16)

label define statelbl 1 "Jammu & Kashmir" 2 "Himachal Pradesh" 3 "Punjab" ///
    4 "Chandigarh" 5 "Uttarakhand" 6 "Haryana" 7 "Delhi" 8 "Rajasthan" ///
    9 "Uttar Pradesh" 10 "Bihar" 11 "Sikkim" 12 "Arunachal Pradesh" ///
    13 "Nagaland" 14 "Manipur" 15 "Mizoram" 16 "Tripura" 17 "Meghalaya" ///
    18 "Assam" 19 "West Bengal" 20 "Jharkhand" 21 "Odisha" 22 "Chhattisgarh" ///
    23 "Madhya Pradesh" 24 "Gujarat" 25 "Daman & Diu" 26 "Dadra & Nagar Haveli" ///
    27 "Maharashtra" 28 "Andhra Pradesh" 29 "Karnataka" 30 "Goa" ///
    31 "Lakshadweep" 32 "Kerala" 33 "Tamil Nadu" 34 "Puducherry" ///
    35 "Andaman & Nicobar" 36 "Telangana", replace
label values state statelbl
decode state, gen(state_name)
order state_name
drop state
export excel using "Tables_Step3.xlsx", sheet("Table1c_ByState", replace) firstrow(variables)
restore


use "tus_jjm_panel.dta", clear
label values state statelbl

bysort dist_id female: egen n_ok = count(X)
keep if n_ok == 2
drop n_ok

quietly tab dist_id
display _n "Districts in the analysis sample: " r(r)

save "analysis_sample.dta", replace



use "analysis_sample.dta", clear


collapse (mean) m_water m_employ m_ownprod m_domestic m_care m_leisure m_self [aw = pop], ///
    by(female year)

reshape long m_, i(female year) j(activity) string
reshape wide m_, i(female activity) j(year)
rename m_2019 min_2019
rename m_2024 min_2024
gen change = min_2024 - min_2019


gen order = .
replace order = 1 if activity == "water"
replace order = 2 if activity == "employ"
replace order = 3 if activity == "ownprod"
replace order = 4 if activity == "domestic"
replace order = 5 if activity == "care"
replace order = 6 if activity == "leisure"
replace order = 7 if activity == "self"
replace activity = "Fetching water"              if activity == "water"
replace activity = "Employment (paid work)"      if activity == "employ"
replace activity = "Own-use production"          if activity == "ownprod"
replace activity = "Unpaid domestic work"        if activity == "domestic"
replace activity = "Unpaid care"                 if activity == "care"
replace activity = "Socialising and leisure"     if activity == "leisure"
replace activity = "Self-care, sleep, eating"    if activity == "self"

label define sexlbl 0 "Men" 1 "Women"
label values female sexlbl
gsort -female order
format min_2019 min_2024 change %6.1f

display _n "TABLE 2. Rural time use, ages 15+, minutes per day"
list female activity min_2019 min_2024 change, noobs sepby(female) abbreviate(10)

drop order
export excel using "Tables_Step3.xlsx", sheet("Table2_TimeUse", replace) firstrow(variables)



use "analysis_sample.dta", clear
keep if female == 1                   // women; change to 0 for men

keep state dist_id year X m_water m_employ m_ownprod m_domestic m_care m_leisure pop
reshape wide X m_water m_employ m_ownprod m_domestic m_care m_leisure pop, i(state dist_id) j(year)

gen dX = 100 * (X2024 - X2019)        // change in coverage, percentage points
label var dX "Change in share of households with piped water, 2019-24 (pct points)"

foreach v in water employ ownprod domestic care leisure {
    gen d_`v' = m_`v'2024 - m_`v'2019
}
label var d_water    "Change in minutes/day: fetching water"
label var d_employ   "Change in minutes/day: employment"
label var d_ownprod  "Change in minutes/day: own-use production"
label var d_domestic "Change in minutes/day: domestic work"
label var d_care     "Change in minutes/day: care work"
label var d_leisure  "Change in minutes/day: leisure"


foreach v in water employ ownprod domestic care leisure {
    quietly regress d_`v' dX [aw = pop2019]
    display "`v': slope = " %6.3f _b[dX] " min/day per 1 pt   (x10 = per 10 pts)   p = " %5.3f 2*ttail(e(df_r), abs(_b[dX]/_se[dX]))
}


local t_water    "Fetching water"
local t_employ   "Employment (paid work)"
local t_ownprod  "Own-use production"
local t_domestic "Unpaid domestic work"
local t_care     "Unpaid care"
local t_leisure  "Leisure"

foreach v in water employ ownprod domestic care leisure {
    twoway (scatter d_`v' dX [aw = pop2019], msymbol(Oh) mcolor(navy%40)) ///
           (lfit d_`v' dX [aw = pop2019], lcolor(maroon) lwidth(medthick)), ///
           yline(0, lpattern(dash) lcolor(gs10)) ///
           title("`t_`v''") ///
           ytitle("Change in minutes/day, 2019-24") ///
           xtitle("Change in piped-water coverage (pct points)") ///
           legend(off) name(g_`v', replace) ///
           note("Rural women 15+. One circle per district, sized by population. Line: weighted linear fit.")
    graph export "fig_`v'.png", replace width(1600)
}

graph combine g_water g_employ g_domestic, rows(1) xsize(12) ysize(4) ///
    title("Rural women: change in time use vs change in piped-water coverage")
graph export "fig_combined.png", replace width(2400)

save "scatter_data_women.dta", replace

log close

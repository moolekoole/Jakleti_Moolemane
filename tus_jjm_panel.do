clear all
set more off
cd "/Users/mamu/Desktop/tus2024 dta"


use "/Users/mamu/Desktop/tus2019 dta/tus2019_district.dta", clear
rename *_2019 *          // m_water_2019 -> m_water, etc.
gen year = 2019
tempfile t19
save `t19'

use "tus2024_district.dta", clear
rename *_2024 *
gen year = 2024
append using `t19'
bysort dist_id female: gen n_years = _N
keep if n_years == 2
drop n_years


bysort dist_id (year): replace state = state[1]
label var m_water    "Min/day: fetching water"
label var m_employ   "Min/day: employment (paid work)"
label var m_ownprod  "Min/day: own-use production (excl. water)"
label var m_domestic "Min/day: unpaid domestic work"
label var m_care     "Min/day: unpaid care"
label var m_leisure  "Min/day: socialising and leisure"

order state dist_id year female
sort dist_id female year
save "tus_district_panel_2019_2024.dta", replace


use "tus_district_panel_2019_2024.dta", clear
merge m:1 dist_id year using "jjm_panel.dta"
tab _merge             // most should be 3
keep if _merge == 3
drop _merge

bysort dist_id female: gen n_years = _N
keep if n_years == 2
drop n_years

tabstat X X_jjm X_nonjjm, by(year) stat(mean min max) format(%9.3f)
tabstat m_water m_employ m_domestic m_leisure [aw = pop] if female == 1, by(year) format(%9.1f)

label var X        "Share of rural HHs with piped water"
label var X_jjm    "Piped-water share: JJM connections"
label var X_nonjjm "Piped-water share: pre-JJM connections"

order state dist_id year female X X_jjm X_nonjjm m_water m_employ m_ownprod m_domestic m_care m_leisure ///
      log_mpce sc_st educ_sec hh_size married age pop n_obs
sort dist_id female year
save "tus_jjm_panel.dta", replace

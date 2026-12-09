clear all
set more off
cd "/Users/mamu/Desktop/tus2024 dta"

use "/Users/mamu/Desktop/tus2019 dta/tus2019_district.dta", clear
merge 1:1 dist_id female using "tus2024_district.dta"
tab _merge                      // 
keep if _merge == 3
drop _merge


foreach v in water employ ownprod domestic care leisure unpaid {
    gen d_`v' = m_`v'_2024 - m_`v'_2019
}

summ m_water_2019 m_water_2024 m_employ_2019 m_employ_2024 [aw = pop_2019] if female == 1


areg d_employ d_water m_employ_2019 m_water_2019 sc_st_2019 log_mpce_2019 if female == 1 [aw = pop_2019], absorb(state) vce(cluster state)


save "diddata1.dta", replace

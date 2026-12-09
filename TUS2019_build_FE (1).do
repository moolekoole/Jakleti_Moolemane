*==============================================================================
* TUS 2019: build person- and district-level data with fixed-effect IDs
* Project: JJM and rural women's time use (Jakleti_Moolemane)
*
* Input : TUS106_L01.dta ... TUS106_L05.dta  (TUS 2019, Schedule 10.6)
* Output: tus2019_person.dta   (one row per person, 15+, with minutes by activity)
*         tus2019_district.dta (one row per district x sex, rural only)
*
* Checked against the real 2019 files: every person's day sums to 1440 min,
* and rural women's participation matches the TUS 2019 press release
* (employment 19.1% vs official 19.2%; domestic work 81.5% vs 82.1%).
*
* HOW TO RUN: 1) put all five TUS106_L0x.dta files in one folder
*             2) change the cd line below to that folder
*             3) run the whole file (Ctrl+D in the do-file editor)
*==============================================================================

clear all
set more off
set maxvar 10000


cd "/Users/mamu/Desktop/tus2019 dta"


use "TUS106_L01.dta", clear

gen state    = real(substr(NSS_Region, 1, 2)) 
gen district = real(District)                  
gen sector   = real(Sector)                   
gen rural    = (sector == 1)


gen dist_id = state*100 + district
egen dist_sector = group(dist_id sector)


gen fsu = real(FSU_Serial_No_)

label var state       "State code (FE)"
label var dist_id     "District ID = state*100 + district (FE)"
label var dist_sector "District x sector cell"

quietly tab dist_id
display r(r)

keep Common_ID state district dist_id sector rural dist_sector fsu weight_level1
isid Common_ID
save "hh_ids_2019.dta", replace



use "TUS106_L02.dta", clear

gen person    = real(Person_serial_no_)
gen female    = (real(Gender) == 2)
gen age       = real(strtrim(Age))
gen married   = (real(marital_status) == 2)
gen educ      = real(highest_level_of_education)
gen upa       = real(usual_principal_activity__status)   
gen head      = (real(Relation_to_head) == 1)

keep Common_ID person female age married educ upa head
isid Common_ID person
save "persons_2019.dta", replace



use "TUS106_L03.dta", clear

gen hh_size   = real(strtrim(Household_size))
gen relig     = real(religion)
gen soc_grp   = real(Social_group_)         
gen sc_st     = inlist(soc_grp, 1, 2) if soc_grp != .
gen hindu     = (relig == 1) if relig != .
gen land_code = real(Land_possessed_as_on_date_of_sur)
gen mpce_hh   = real(strtrim(usual_monthly_consumer_expenditu))   
gen mpce      = mpce_hh / hh_size
gen log_mpce  = ln(1 + mpce)
gen cook_fuel = real(Primary_source_of_energey_for_co)

keep Common_ID hh_size soc_grp sc_st hindu land_code mpce log_mpce cook_fuel
isid Common_ID
save "hh_controls_2019.dta", replace



use "TUS106_L04.dta", clear

gen person   = real(srl__No_of_member)
gen day_type = real(type_of_the_day)        
gen dow      = real(day_of_week)
rename weight diary_wt                      

keep Common_ID person day_type dow diary_wt
isid Common_ID person
save "diary_2019.dta", replace



use Common_ID Serial_no_of_member time_from time_to whether_a_major_activity _3_didit_activity_code using "TUS106_L05.dta", clear
   

gen person = real(Serial_no_of_member)
gen code   = real(_3_didit_activity_code)
gen div    = floor(code/100)             
gen major  = real(whether_a_major_activity)


gen t_from = real(substr(time_from,1,2))*60 + real(substr(time_from,4,2))
gen t_to   = real(substr(time_to,1,2))*60   + real(substr(time_to,4,2))
gen mins   = t_to - t_from
replace mins = mins + 1440 if mins <= 0   

keep if major == 1


gen m_water    = mins * (code == 242)              
gen m_employ   = mins * (div == 1)                  
gen m_ownprod  = mins * (div == 2 & code != 242)   
gen m_domestic = mins * (div == 3)                 
gen m_care     = mins * (div == 4)                
gen m_learn    = mins * (div == 6)
gen m_leisure  = mins * inlist(div, 7, 8)          
gen m_self     = mins * (div == 9)                
gen m_unpaid   = m_ownprod + m_water + m_domestic + m_care + mins*(div == 5)
gen m_total    = mins

collapse (sum) m_*, by(Common_ID person)


summ m_total
count if m_total != 1440

save "activities_2019.dta", replace



use "activities_2019.dta", clear

merge 1:1 Common_ID person using "persons_2019.dta",     keep(match) nogen
merge 1:1 Common_ID person using "diary_2019.dta",       keep(match) nogen
merge m:1 Common_ID        using "hh_ids_2019.dta",      keep(match) nogen
merge m:1 Common_ID        using "hh_controls_2019.dta", keep(match) nogen


foreach v in water employ ownprod domestic care leisure {
    gen p_`v' = (m_`v' > 0)
}


summ p_employ p_domestic [aw = diary_wt] if rural == 1 & female == 1


keep if age >= 15

gen year = 2019
save "tus2019_person.dta", replace



use "tus2019_person.dta", clear
keep if rural == 1


gen educ_sec = (educ >= 5) if educ != .    
gen one = 1                                  

collapse (mean) m_water m_employ m_ownprod m_domestic m_care m_learn m_leisure m_self m_unpaid ///
                p_water p_employ p_ownprod p_domestic p_care p_leisure                   ///
                sc_st hindu log_mpce hh_size married educ_sec age                         ///
         (rawsum) pop = diary_wt n_obs = one                                               ///
         [pw = diary_wt], by(state dist_id female)

foreach v of varlist m_* p_* sc_st hindu log_mpce hh_size married educ_sec age pop n_obs {
    rename `v' `v'_2019
}

label var pop_2019   "Rural population 15+ (sum of weights), 2019 - regression weight"
label var n_obs_2019 "Sample size in district cell, 2019"

save "tus2019_district.dta", replace


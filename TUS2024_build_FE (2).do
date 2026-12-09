*==============================================================================
* TUS 2024: build person- and district-level data, SAME as the 2019 do-file
* Project: JJM and rural women's time use (Jakleti_Moolemane)
*
* Input : two CSV files from TUS 2024 (MoSPI)
*           household file  -> 139,489 rows, 37 columns
*           person file     -> 10.2 million rows (one per activity), 41 columns
* Output: the same 7 files as 2019, with _2024 in the name:
*         hh_ids_2024, persons_2024, hh_controls_2024, diary_2024,
*         activities_2024, tus2024_person, tus2024_district
*
* Checked on the real 2024 files: every diary sums to 1440 minutes, and
* rural women 6+ show employment 21.8%, domestic work 81.2%, water 10.3%.
*
* HOW TO RUN: 1) put BOTH CSV files in the folder "tus2024 dta"
*             2) name them TUS106HH.csv and TUS106PER.csv, check the cd line
*             3) select everything and press Cmd+Shift+D
*             The person file is 1.3 GB, so the import takes several minutes.
*==============================================================================

clear all
set more off

cd "/Users/mamu/Desktop/tus2024 dta"



import delimited using "TUS106HH.csv", varnames(nonames) rowrange(2) clear

rename v2  fsu
rename v5  sector
rename v6  region          // 
rename v7  district
rename v12 hhno
rename v17 hh_size
rename v18 relig
rename v19 soc_grp
rename v20 land_code
rename v26 mpce_hh         //
rename v27 cook_fuel
rename v37 mult

gen long hhid = fsu*100 + hhno       // 
isid hhid

gen state = floor(region/10)         // 
gen rural = (sector == 1)
gen hh_wt = mult/100                 // 
replace district = 3 if state == 37 & district == 1   // 
replace district = 4 if state == 37 & district == 2   // 
replace state    = 1 if state == 37                   // 



replace district = 13 if state == 6  & district == 22   // 
replace district = 4  if state == 7  & district == 10   // 
replace district = 9  if state == 7  & district == 11   // 
replace district = 2  if state == 9  & district == 72   // 
replace district = 9  if state == 9  & district == 73   // 
replace district = 4  if state == 9  & district == 74   //
replace district = 48 if state == 9  & district == 75   // 
replace district = 4  if state == 11 & district == 5    // 
replace district = 2  if state == 11 & district == 6    // 
replace district = 6  if state == 12 & district == 17   // 
replace district = 15 if state == 12 & district == 18   // 
replace district = 10 if state == 12 & district == 19   // 
replace district = 6  if state == 12 & district == 20   // 
replace district = 6  if state == 12 & district == 21   // 
replace district = 6  if state == 12 & district == 22   //
replace district = 5  if state == 13 & inlist(district, 12, 13)  // 
replace district = 7  if state == 14 & district == 10   // 
replace district = 1  if state == 14 & district == 11   // 
replace district = 9  if state == 14 & district == 12   // 
replace district = 5  if state == 14 & district == 13   // 
replace district = 4  if state == 16 & district == 5    // 
replace district = 1  if state == 16 & inlist(district, 6, 7)    // 
replace district = 2  if state == 16 & district == 8    // 
replace district = 2  if state == 17 & district == 8    //
replace district = 1  if state == 17 & district == 9    // 
replace district = 4  if state == 17 & inlist(district, 10, 13)  // 
replace district = 7  if state == 17 & inlist(district, 11, 12)  // 
replace district = 6  if state == 18 & district == 28   // 
replace district = 15 if state == 18 & district == 29   // 
replace district = 12 if state == 18 & district == 30   // 
replace district = 2  if state == 18 & district == 31   // 
replace district = 7  if state == 18 & district == 32   // 
replace district = 13 if state == 18 & district == 33   // 
replace district = 7  if state == 23 & district == 51   // 
replace district = 19 if state == 23 & district == 52   // 
replace district = 21 if state == 27 & district == 36   // 
replace district = 7  if state == 28 & inlist(district, 14, 15)  // 
replace district = 13 if state == 28 & district == 16   // 
replace district = 10 if state == 28 & district == 17   // 
replace district = 11 if state == 28 & district == 18   // 
replace district = 12 if state == 28 & district == 19   // 
replace district = 3  if state == 28 & inlist(district, 20, 21)  // 
replace district = 4  if state == 28 & inlist(district, 22, 24)  // 
replace district = 5  if state == 28 & district == 23   // 
replace district = 2  if state == 28 & district == 25   // 
replace district = 6  if state == 28 & district == 26   
replace district = 11 if state == 29 & district == 31   // 
replace district = 3  if state == 33 & district == 33   // 
replace district = 6  if state == 33 & district == 34   // 
replace district = 4  if state == 33 & inlist(district, 35, 36)  // 
replace district = 17 if state == 33 & district == 38   // 
replace district = 27 if state == 33 & district == 37   // 
replace district = 25 if state == 36 & inlist(district, 27, 33)  // 
replace district = 8  if state == 36 & district == 32   //


gen dist_id = state*100 + district
egen dist_sector = group(dist_id sector)


replace dist_id = 2601 if dist_id == 2503
replace state   = 26   if dist_id == 2601

label var state   "State code, 2019 numbering (FE)"
label var dist_id "District ID, 2019 boundaries = state*100 + district (FE)"

quietly tab dist_id
display r(r)


preserve
keep hhid state district dist_id sector rural dist_sector fsu hh_wt
save "hh_ids_2024.dta", replace
restore


gen sc_st    = inlist(soc_grp, 1, 2) if soc_grp != .
gen hindu    = (relig == 1) if relig != .
gen mpce     = mpce_hh / hh_size
gen log_mpce = ln(1 + mpce)

keep hhid hh_size soc_grp sc_st hindu land_code mpce log_mpce cook_fuel
save "hh_controls_2024.dta", replace



import delimited using "TUS106PER.csv", varnames(nonames) rowrange(2) clear


local i = 0
foreach v of varlist _all {
    local ++i
    rename `v' c`i'
}

rename c2  fsu
rename c12 hhno
rename c13 person
rename c14 rel_head
rename c15 gender
rename c16 age
rename c17 marital
rename c18 educ
rename c19 upa
rename c25 dow
rename c26 day_type
rename c28 act_member
rename c31 time_from
rename c32 time_to
rename c35 major
rename c36 code
rename c41 mult

gen long hhid = fsu*100 + hhno
keep hhid person rel_head gender age marital educ upa dow day_type act_member ///
     time_from time_to major code mult
compress
save "TUS106PER_small.dta", replace      // 
count if act_member != . & act_member != person

gen diary_wt = mult/100

preserve
bysort hhid person: keep if _n == 1
gen female  = (gender == 2)
gen married = (marital == 2)
gen head    = (rel_head == 1)
keep hhid person female age married educ upa head
isid hhid person
save "persons_2024.dta", replace
restore


preserve
keep if code != .
bysort hhid person: keep if _n == 1
keep hhid person day_type dow diary_wt
isid hhid person
save "diary_2024.dta", replace
restore


keep if code != .
keep hhid person time_from time_to major code

gen div = floor(code/100)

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

collapse (sum) m_*, by(hhid person)


summ m_total
count if m_total != 1440

save "activities_2024.dta", replace



use "activities_2024.dta", clear

merge 1:1 hhid person using "persons_2024.dta",     keep(match) nogen
merge 1:1 hhid person using "diary_2024.dta",       keep(match) nogen
merge m:1 hhid        using "hh_ids_2024.dta",      keep(match) nogen
merge m:1 hhid        using "hh_controls_2024.dta", keep(match) nogen

foreach v in water employ ownprod domestic care leisure {
    gen p_`v' = (m_`v' > 0)
}


summ p_employ p_domestic p_water [aw = diary_wt] if rural == 1 & female == 1

keep if age >= 15

gen year = 2024
save "tus2024_person.dta", replace


use "tus2024_person.dta", clear
keep if rural == 1

gen educ_sec = (educ >= 5) if educ != .      // 
gen one = 1

collapse (mean) m_water m_employ m_ownprod m_domestic m_care m_learn m_leisure m_self m_unpaid ///
                p_water p_employ p_ownprod p_domestic p_care p_leisure                   ///
                sc_st hindu log_mpce hh_size married educ_sec age                         ///
         (rawsum) pop = diary_wt n_obs = one                                               ///
         [pw = diary_wt], by(state dist_id female)

foreach v of varlist m_* p_* sc_st hindu log_mpce hh_size married educ_sec age pop n_obs {
    rename `v' `v'_2024
}

label var pop_2024   "Rural population 15+ (sum of weights), 2024"
label var n_obs_2024 "Sample size in district cell, 2024"

save "tus2024_district.dta", replace








/************************************************************************************* 
 Project:    Sanctions and State Capture in Myanmar Tax Administration
 Created:    April 2025 | Last update: April 2026
 Code:    2_2_dica_fixed
 Purpose: Build prior_dica_consolidated.dta (firms with only a prior
		  registration number) and dica_consolidated_fixed.dta (firm-level
		  wide dataset: holdings, sector dummies, addresses, firm names).
 Input:   output/dica_consolidated_raw.dta
 Output:  output/prior_dica_consolidated.dta
          output/dica_consolidated_fixed.dta
***************************************************************************************/


clear all
set more off

global output "output"
global data   "Registry Data"

* Logging
global logs "logs"
cap mkdir "$logs"
log using "$logs/2_2_dica_fixed.txt", text replace


***************************************************************************************		
clear 

* import the new correspondance dica raw dataset (46 vars, 1,276,362 obs)
use "output/dica_consolidated_raw.dta"

/* here is the list and group of variables i will clean or reshape:
1. (holdings): holding_name, holding_reg, holding_jurisdiction 
2. (sector): sector, sectorid 
3. (address): address_type, street1 *, street2 *, city *, state *, country, zip, phone, email	   
comment: here i will convert the following variables into a single variable: street1, street2, city, state, others will remain as single variable
4. (officer): officer_id, officer_name, officer_nationality, officer_type, officer_apptdate, 
5. (filing): filing_type, filing_date, filing_effectivedate, filing_attachment, filing_response 
comment: i will keep only the dica number to then use it to merge */

// checking for duplicates for the prior_dica dataset:

preserve 

* keep only the observations that have no dica and have prior_dica
keep if dica == . // (1,242,030 observations deleted)
drop if name == ""

duplicates report name // 54
* duplicates list name

/* variables holdingcompanyname, holdingcompanyregnumber, holdingcompanyjurisdiction:
are unique per firm, but do not appear constant, most of the time missing. 
to avoid missing them i create a flag for each firm, the flag should have the registrationnumber 
this will allow me to double check after dropping duplicates*/

duplicates report prior_dica //  total of 34234 firms and 0 duplicates - 

/* check if firms that have no dica and have prior_dica number hold any information in the variables:
it is evident that for the following variables there is information :

name dica prior_dica name_original companytype corpid status reg_date altname isforeign issmall totalshares

but! for the rest there is no information. This is important to know because firms without dica number will be only relevant for the 
dica_consolidated_fixed (wide) dataset and not for the rest (officer and filing datasets). */

list name if (holding_name != "" | holding_reg != "" | holding_jurisdiction != "" | officer_id != "" | ///
officer_name != "" | officer_nationality != "" | officer_type != "" | officer_apptdate != "" | ///
filing_type != . | filing_date != . | filing_effectivedate != . | filing_attachment != . | ///
filing_response != . | sector != "" | address_type != "" | street1 != "" | street2 != "" | ///
city != "" | state != "" | country != "" | zip != "" | phone != "" | email != "") & missing(dica)

* comment: there are no rows where at least one of those fields is not empty

restore

// A. dataset A : prior_dica_consolidated_fixed 
***************************************************************************************	 
preserve 

* keep only the firms that have prior_dica and no dica 
keep if dica == . // (1,242,030 observations deleted)

keep name prior_dica name_original companytype status reg_date reg_year altname isforeign issmall totalshares
drop if name == "" // 0

tempfile prior_dica_1
save `prior_dica_1'
* this dataset has all the observations and variables including duplicates 

* comment: we have 34,276 total firms that only have prior_dica

duplicates report name // 55 duplicates
*duplicates list name  
duplicates report prior_dica // 0
count if prior_dica == "" // 0
count if status != "" & prior_dica== "" // 0 ; it means that if prior_dica is empty, the only variable that matters is name
* comment: there are 140 firms with no prior_dica that do not hold information in any of the variables, but we keep them!

// treat the duplicated firms separately

* flag duplicates by name 
bysort name: gen name_duplicate = cond(_N > 1, 1, 0) // 110 observations 

keep if name_duplicate == 0 // (110 observations deleted)

tempfile dica_prior_2
save `dica_prior_2' 
* this dataset has all the observations and variables without duplicates 

// treat duplicates 

use `prior_dica_1', clear 

* flag duplicates by name same as above 
bysort name: gen name_duplicate = cond(_N > 1, 1, 0) // 108 observations 	  
keep if name_duplicate == 1 // only 110 observations to treat 

tempfile dica_prior_3 
save `dica_prior_3' 
* this dataset has all the duplicates 

duplicates report prior_dica // 0

// reshape make duplicates one name and keep variables of interest 
gen obs_id = _n
bysort name (obs_id): gen dupnum = _n

* keep only relevant columns (reshape likes clean input)
keep name dupnum prior_dica status reg_date reg_year

gen str244 name_str = substr(name, 1, 244)
drop name
rename name_str name

// reshape wide
reshape wide prior_dica status reg_date reg_year, i(name) j(dupnum)

*check when status is the same to keep only one
gen status_same = status1 == status2
* replace status2 = "" if status1 == status2 : many times the status is the same 

// cleaning 

rename prior_dica1 prior_dica
rename status1 status
rename reg_date1 reg_date
drop status_same

tempfile dica_prior_4 
save `dica_prior_4' 
* this dataset has all the initial duplicates already dropped; only 55 firms  

// merge dataset without the duplicates VS with the duplicate to recover variables and have a final dataset

use `dica_prior_3', clear 

keep name name_original companytype altname isforeign issmall totalshares 
* comment: with the exception of corpid and altname, the other observations are fixed, but dropping one
* corpid and altname is irrelevant since we do not use it for the analysis 
* Convert strL -> str244
gen str244 name_str = substr(name, 1, 244)
drop name
rename name_str name

duplicates drop name, force // (55 observations deleted)

merge 1:1 name using "`dica_prior_4'"

/* Result                    Number of obs
-----------------------------------------
Not matched                0
Matched                   55  (_merge==3)
----------------------------------------- 	  
* comment: good, full match only the duplicated firms */


* now integrate the clean version of the duplicates to the full version of the firms that have only prior_dica

// cleaning

order name prior_dica prior_dica2 name_original companytype altname isforeign issmall totalshares status status2 reg_date reg_date2
drop _merge 

tempfile dica_prior_5 
save `dica_prior_5' 
* this is the clean version with no duplicates and already reshaped to wide to append to the no duplicates dataset 

// produce only one dataset of no_dica_consolidated_fixed 

* append datasets 

use `dica_prior_2', clear 

append using "`dica_prior_5'"

* comment: a total of 34,179 observations 

// check for duplicates again 

duplicates report name //  0
duplicates report prior_dica // 0 : only empty observations 

// more cleaning 

drop name_duplicate
order name prior_dica prior_dica2 name_original companytype status status2 reg_date reg_date2 altname isforeign issmall totalshares

* label 
* create a variable to count how many firms have two dicas
gen two_prior_dicas = 1 if prior_dica != "" & prior_dica2 != "" // 55
replace two_prior_dicas = 0 if two_prior_dicas == . 
count if two_prior_dicas == 1 // 55
label var two_prior_dicas "== 1 if firm has two prior_dica numbers"

* create a flag variable for the dataset 
gen in_prior_dica = 1
label var in_prior_dica "== 1 if firm has prior dica / registrationnumber"

sort name
drop altname

* rename 
rename prior_dica prior_dica1 
rename companytype companytype_prior
rename status status_prior1
rename status2 status_prior2
rename reg_date reg_date_prior1
rename reg_date2 reg_date_prior2
rename isforeign isforeign_prior
rename issmall issmall_prior
rename totalshares totalshares_prior

* comment: later in the routine this dataset will be merged with the firms that only have dica number
* some of these firms also have prior_dica.

gen str244 name_str = substr(name, 1, 244)
drop name
rename name_str name

* save new output dataset
save "output/prior_dica_consolidated.dta", replace 
* this dataset has 34,179 observations and it only includes firms that have priorregistrationnumber and no dica / registrationnumber


restore 

// B. create a dica_consolidated_fixed dataset
***************************************************************************************	 		 
* objective: for each variable, keep all the observations per dica number

// 1. (holdings): 
* vars: holding_name, holding_reg, holding_jurisdiction 
***************************************************************************************	  

* import the new correspondance dica dataset 
use "output/dica_consolidated_raw.dta", clear 

drop if dica == . // (34,234 observations deleted)

* comment:  Observations: 1,242,030   

* declaring first tempfile
tempfile raw_dica 
save `raw_dica' // easier for code in the future, it can be slow to load the raw dataset from Excel sheet


// holding_name
***************************************************************************************
preserve

* declaring tempfile
tempfile holding_name   
* keep only variables of interest
keep dica holding_name
* dopping missing for variable to be cleaned
duplicates drop
drop if missing(holding_name) | inlist(holding_name, "", ".", "-", "n/a","N.A", "n/a", "n.a" ) 
duplicates report dica // 3306  observations left and no duplicates
* dopping duplicates for dica number
* install the required package  
* ssc install egenmore
* now count distinct values per each dica number
bysort dica: egen unique = nvals(holding_name)
tab dica if unique!=1 // comment: i am reviewing if holding_name is repeated. Good, no observations repeated 
* now we have no duplicates or missing in both variables
drop unique
* save temp data  
save `holding_name'     

restore

// holding_reg 	 
***************************************************************************************         

preserve 

* keep only variables of interest
keep dica holding_reg 
* declaring tempfile
tempfile holding_reg
* dopping missing for variable to be cleaned
duplicates drop  
drop if missing(holding_reg) | inlist(holding_reg, "", ".", "-", "n/a")
duplicates report dica // 3280 observations left and no duplicates
* now count distinct values per each dica number
bysort dica: egen unique = nvals(holding_reg)
tab dica if unique!=1 // comment: Good, no observations repeated 
* now we have no duplicates or missing in both variables
drop unique
* save temp data  
save `holding_reg' 

restore 

// holding_jurisdiction	 
***************************************************************************************  		   

preserve

* keep only variables of interest
keep dica holding_jurisdiction 
* dopping missing for variable to be cleaned
* declaring tempfile
tempfile holding_jurisdiction
duplicates drop
drop if missing(holding_jurisdiction) | inlist(holding_jurisdiction, "", ".", "-", "n/a")
* now count distinct values per each dica number
bysort dica: egen unique = nvals(holding_jurisdiction)
tab dica if unique!=1 // Good, no observations repeated 
* now we have no duplicates or missing in both variables
drop unique

* clean countries and creating iso3 code 
isocodes holding_jurisdiction, gen(iso3n)
decode iso3n, gen(iso3n_str)

rename iso3n_str Country
replace Country = "England" if Country ==""
drop iso3n

* merge to bring the ISO3 codes 
merge m:1 Country using "data/worldbank_income.dta"

drop Region_wb Incomegroup Lendingcategory

tab Country if _merge==1 // check countries that did not match 
sort _merge 

* rename / replace countries that did not match, since they were not properly spelled before 
replace iso3n = "BHS" if Country == "Bahamas"
replace iso3n = "GBR" if Country == "England" | Country == "United Kingdom"
replace iso3n = "HKG" if Country == "Hong Kong"
replace iso3n = "JEY" if Country == "Jersey"
replace iso3n = "LAO" if Country == "Laos" | Country == "Lao PDR"
replace iso3n = "MAC" if Country == "Macao"
replace iso3n = "PRK" if Country == "North Korea"
replace iso3n = "MAF" if Country == "Sint Maarten"
replace iso3n = "KOR" if Country == "South Korea"
replace iso3n = "TWN" if Country == "Taiwan"
replace iso3n = "AIA" if Country == "Anguilla"
replace iso3n = "IOT" if Country == "British Indian Ocean Territory"
replace iso3n = "COK" if Country == "Cook Islands"
replace iso3n = "GGY" if Country == "Guernsey"
replace iso3n = "RUS" if Country == "Russia"
replace iso3n = "TUR" if Country == "Turkey"

* cleaning  
drop if _merge ==2
drop _merge holding_jurisdiction Country
rename iso3n holding_jurisdiction 
label var holding_jurisdiction "holding_jurisdiction"

* save temp data  
save `holding_jurisdiction' 

restore 

// 2. sector: // only 73,326 firms have a sector 
******************************************************************************	

preserve				 

* keep only variables of interest
keep dica sector 
* dopping missing for variable to be cleaned
* declaring tempfile
tempfile sector 
duplicates drop
drop if missing(sector) | inlist(sector, "", ".", "-", "n/a")
* count how many dica do not show a sector:
egen tag = tag(dica)
summarize tag
di "Unique values: " r(sum) // 73,326
drop tag
* comment: 
* now count distinct values per each dica number
bysort dica: egen unique = nvals(sector )
* tab dica if unique!=1 // it needs reshape
gen corp=substr(sector, 1,2) 
keep dica corp
gen sector =1
* reshape data to extract relevant obs.
reshape wide sector, i(dica) j ( corp ) string //  73,326 obs. Here i generate a dummy 1/0 indicating sector number
* set missing values to 0
forvalues i = 1/99 {
local var : display %02.0f `i'
local vname = "sector`var'"
capture confirm variable `vname'
if !_rc {
replace `vname' = 0 if missing(`vname')
}
}
duplicates report dica // 0 (double check)
* now we have no duplicates or missing in both variables

* save temp data  
save `sector' 

restore

// 3. (address): 
* vars: address_type, street1 *, street2 *, city *, state *, country, phone, email
******************************************************************************			 

use `raw_dica', clear

* keep only vars of interest
keep dica address_type street1 street2 city state country phone email 

* declaring tempfile
tempfile address

duplicates drop

* verify missing observations in address_type where other fields are non-missing
foreach var in street1 street2 city state  {
tab `var' if address_type == "" & `var' != ""
} // comment: in all cases there are no observations, therefore, i can drop address_type when missing 
drop if address_type==""
drop if street1 == "" & street2 == "" & city == "" & state == "" // all empty obs. 

// basic cleaning variables observations

foreach var in street1 street2 city state {
capture confirm variable `var'_original // preserve original values
if _rc {
gen `var'_original = `var'
}
else {
replace `var'_original = `var'
}
* convert to lowercase and trim spaces
replace `var' = strlower(strtrim(`var'))
replace `var' = stritrim(`var') // remove multiple spaces
* standardize punctuation
replace `var' = subinstr(`var', " ,", ",", .)
replace `var' = subinstr(`var', " , ", ",", .)
* replace `var' = subinstr(`var', ", ", ",", .)
replace `var' = subinstr(`var', " .", ".", .)
replace `var' = subinstr(`var', ". ", ".", .)
replace `var' = subinstr(`var', "( ", "(", .)
replace `var' = subinstr(`var', " )", ")", .)
replace `var' = subinstr(`var', " - ", "-", .)
replace `var' = subinstr(`var', " / ", "/", .)
replace `var' = subinstr(`var', "×", "x", .)
* standardize common abbreviations
replace `var' = subinstr(`var', " st,", " street,", .)
replace `var' = subinstr(`var', " str,", " street,", .)
replace `var' = subinstr(`var', " st ", " street ", .)
replace `var' = subinstr(`var', " st", " street ", .)
replace `var' = subinstr(`var', " street,", " street, ", .)
replace `var' = subinstr(`var', " rd,", " road,", .)
replace `var' = subinstr(`var', " rd ", " road ", .)
replace `var' = subinstr(`var', " btw ", " between ", .)
replace `var' = subinstr(`var', " bet ", " between ", .)
replace `var' = subinstr(`var', " bldg ", " building ", .)
replace `var' = subinstr(`var', " blg ", " building ", .)
replace `var' = subinstr(`var', " bul:", " building ", .)
replace `var' = subinstr(`var', " bul ", " building ", .)
replace `var' = subinstr(`var', " flr ", " floor ", .)
replace `var' = subinstr(`var', " qtr ", " quarter ", .)
* standardize numbering
replace `var' = subinstr(`var', "no.", "no. ", .)
replace `var' = subinstr(`var', "no ", "no. ", .)
replace `var' = subinstr(`var', "n0 ", "no. ", .)
* final trim
replace `var' = strtrim(`var')
}

// variable speficic cleaning
foreach var in street1 street2 {
* standardize floor references
replace `var' = regexr(`var', "1st floor", "floor 1")
replace `var' = regexr(`var', "2nd floor", "floor 2")
replace `var' = regexr(`var', "3rd floor", "floor 3")
replace `var' = regexr(`var', "4th floor", "floor 4")
replace `var' = regexr(`var', "ground floor", "floor 0")
replace `var' = regexr(`var', "gf", "floor 0")
* room references
replace `var' = subinstr(`var', " rm,", " room,", .)
replace `var' = subinstr(`var', " rm ", " room ", .)
replace `var' = subinstr(`var', " r ", " room ", .) if !regexm(`var', "[0-9]r[0-9]")
* compound numbers cleanup
replace `var' = subinstr(`var', " c/", "c", .)
* corner references
replace `var' = subinstr(`var', "corner of", "corner", .)
replace `var' = subinstr(`var', "conor of", "corner", .)
* remove redundancies
replace `var' = subinstr(`var', "street street", "street", .)
replace `var' = subinstr(`var', "road road", "road", .)
* fix ordinal numbers in "Xth street", etc.
quietly {
foreach suffix in street road avenue {
gen temp_clean = ""
gen byte fixdone = 0 if !missing(`var')
replace temp_clean = `var'
replace fixdone = 1 if regexm(temp_clean, "([0-9]+)(st|nd|rd|th)( `suffix')")
while sum(fixdone) {
replace temp_clean = ///
regexs(1) + " `suffix'" ///
if regexm(temp_clean, "([0-9]+)(st|nd|rd|th)( `suffix')")
replace fixdone = 0
}
replace `var' = temp_clean if temp_clean != ""
drop temp_clean fixdone
}
}
}

// city and state
foreach var in city state {
replace `var' = subinstr(`var', "townhsip", "township", .)
replace `var' = subinstr(`var', "towhship", "township", .)
replace `var' = subinstr(`var', "t/s", "township", .)
replace `var' = subinstr(`var', " tsp", " township", .)
replace `var' = subinstr(`var', " myothit", " township", .)
replace `var' = subinstr(`var', " qr", " quarter", .)
replace `var' = subinstr(`var', " ts", " township", .)
replace `var' = subinstr(`var', "twonship", " township", .)
replace `var' = subinstr(`var', "twonshipip", " township", .)
replace `var' = subinstr(`var', "township township", "township", .)
replace `var' = subinstr(`var', "quarter quarter", "quarter", .)
replace `var' = subinstr(`var', "devision", "division", .)
replace `var' = regexr(`var', "([a-z]+), ([a-z]+)", "`=regexs(1)' `=regexs(2)'")
}

// converting country into ISO3 code 

isocodes country, gen(iso3n)
decode iso3n, gen(iso3n_str)
drop country
rename iso3n_str Country
replace Country = "England" if Country ==""
drop iso3n

* merge to bring the ISO3 codes 
merge m:1 Country using "data/worldbank_income.dta"

tab Country if _merge==1 // check countries that did not match 
sort _merge 

// rename / replace countries that did not match, since they were not properly spelled before 
replace iso3n = "BHS" if Country == "Bahamas"
replace iso3n = "GBR" if Country == "England" | Country == "United Kingdom"
replace iso3n = "HKG" if Country == "Hong Kong"
replace iso3n = "JEY" if Country == "Jersey"
replace iso3n = "LAO" if Country == "Laos" | Country == "Lao PDR"
replace iso3n = "MAC" if Country == "Macao"
replace iso3n = "PRK" if Country == "North Korea"
replace iso3n = "MAF" if Country == "Sint Maarten"
replace iso3n = "KOR" if Country == "South Korea"
replace iso3n = "TWN" if Country == "Taiwan"
rename iso3n country 
rename Region_wb region 

* cleaning  
drop if _merge ==2
drop country _merge Lendingcategory Incomegroup region 


// create a single observation key address matching street1 street2 city state 

* create clean variable versions for matching
foreach var in street1 street2 city state {
gen clean_`var' = `var'
replace clean_`var' = ustrregexra(clean_`var', "[^a-z0-9 ,.-]", " ")
replace clean_`var' = subinstr(clean_`var', "(", " ", .)
replace clean_`var' = subinstr(clean_`var', ")", " ", .)
replace clean_`var' = strtrim(stritrim(clean_`var'))
gen match_`var' = substr(clean_`var', 1, 40)
}

* deduplication to match observations among variables 
egen address_key = concat(match_street1 match_street2 match_city match_state), punct(" | ")
gen similarity_score = 0
replace similarity_score = similarity_score + 3 if match_street1 != "" & match_street1 == match_street1[_n-1]
replace similarity_score = similarity_score + 2 if match_street2 != "" & match_street2 == match_street2[_n-1]
replace similarity_score = similarity_score + 2 if match_city == match_city[_n-1]
replace similarity_score = similarity_score + 1 if match_state == match_state[_n-1]
bysort dica (address_key): gen dup_flag = (similarity_score >= 5)
bysort dica (address_key): gen exact_dup = (address_key == address_key[_n-1] & _n > 1)
order dica street* city state *_original clean_* match_* address_key similarity_score dup_flag exact_dup
gsort dica -similarity_score

* identify some of the duplicated address by street1 (many duplicates)
gen dup_tag = 0
bysort dica clean_street1: gen dup_order = _n
replace dup_tag = 1 if dup_order > 1
sort dup_tag // check if a relevant obs. is part of this group
list dica if clean_street1=="" & dup_tag==1 

* comment: these firms are the only ones that appear with duplicated street1 address because of empty obs.
* [REDACTED] the rest can be drooped because it is the same address per firm
* in order not to miss these four above, i will create a tempfile after and append them to the final result

preserve
tempfile firms
* keep if inlist(dica, [REDACTED])
save `firms' 
restore

drop if dup_tag == 1  
drop dup_tag dup_order

* append using `firms' // previously defined: [REDACTED]

* clean key address
replace address_key = strtrim(address_key)   
replace address_key = subinstr(address_key, "| |", " | ", .)  
replace address_key = subinstr(address_key, "| ", " | ", .)     
replace address_key = subinstr(address_key, " |", " | ", .)    
replace address_key = subinstr(address_key, " |   | ", " | ", .)    
replace address_key = subinstr(address_key, " |    | ", " | ", .)     

// preserve all address types since some firms have multiple addresses 

* pre-cleaning 
rename Country country
keep dica address_type clean_street1 clean_street2 clean_city clean_state address_key country phone email  
* rename 
rename clean_street1 street
rename clean_street2 building
rename clean_city city
rename clean_state state

* generate ids 
sort dica 
gen addr_num = _n
bysort dica (addr_num): gen addr_id = _n
drop addr_num

* clean address_type
tab address_type, sort // check 

/* address_type in order of relevance:
a. registered office in union                                      85%
b. principal place of business in union                            14% 
c. registered office in jurisdiction of inc.orporation             0.6%
d. principal place of business in jurisdiction of inc.orporation < 0.6% *
e. location of registers and indexes                             < 0.6% *
f. mailing address                                               < 0.6% *

comment: transform the last three (*) into a single address_type to make it more compact 

hamonize address_types, but before check each type:
* d/ principal place of business in jurisdiction of inc.orporation:
list dica country if address_type=="principal place of business in jurisdiction of inc.orporation" // almost all abroad
list dica country if address_type=="principal place of business in jurisdiction of inc.orporation" & country=="myanmar"
* comment: only 11 / 343 are from Myanmar, but practically all have a duplicated dica from abroad 

* e/ location of registers and indexes
list dica country if address_type=="location of registers and indexes"
* comment: after randomly checking various addresses, practically all are alternative legitimate addresses in Myanmar

* f/ mailing address 
list dica if address_type=="mailing address"
drop (duplicates): 
[REDACTED]*/

* drop if address_type == "mailing address" & inlist(dica, [REDACTED])

* replace / clean observations 
replace address_type = "alternative business address" if inlist(address_type, "principal place of business in jurisdiction of inc.orporation", "location of registers and indexes", "mailing address")
replace address_type = "registered office in jurisdiction of incorporation" if address_type == "registered office in jurisdiction of inc.orporation"

// keep track when dica is duplicated (multiple addresses) 
sort dica
by dica: gen dica_count = _N   
gen multiple_address = (dica_count > 1)
label variable multiple_address "Dummy: 1 if multiple address, 0 otherwise"
tostring dica_count, replace
tostring multiple_address, replace 

* create simplified address_type labels
gen address_short = ""
replace address_short = "alternative" if regexm(address_type, "alternative business address")  // = 1 
replace address_short = "principal" if regexm(address_type, "principal place of business in union") // = 3
replace address_short = "jurisdiction" if regexm(address_type, "registered office in jurisdiction of") // = 2
replace address_short = "union" if regexm(address_type, "registered office in union") // = 4 
* the order of statistical significance is: 4, 3, 2, 1 (from largest to lowest)

* verify
* tab address_short, missing

* sort and flag duplicates (multiple address)
sort dica address_short
by dica address_short: gen dup = _N
list dica address_short if dup > 1, clean
bysort dica address_short: gen concat_key = address_key[1] + " | " + address_key[2] if _N == 2
replace address_key = concat_key if !missing(concat_key)
drop concat_key
bysort dica address_short: keep if _n == 1  // keep only one row per group
encode address_short, gen(addr_type_encoded) //  encode address_short for reshape

* only relevant vars for reshape
keep dica address_key phone email country multiple_address addr_type_encoded 

// reshape wide allowing to keep all address per dica
bysort dica: gen address_seq = _n
reshape wide address_key phone email country multiple_address addr_type_encoded, i(dica) j(address_seq)
*reshape wide address_key phone email country multiple_address, i(dica) j(addr_type_encoded)

// cleaning 
order dica  address_key3 address_key2 address_key1  phone3 ///
phone2 phone1 email3 email2 email1  country3 country2 country1

* check which vars are worth keeping: 
* phone, email, country
foreach var of varlist phone* email* country* {
qui count if !missing(`var')
if r(N) > 0 {
di "Keep `var' (" r(N) " non-missing values)"
}
else {
di "Drop `var' (all missing)"
}
}

drop phone3 phone2 phone1 email3 email2 email1 // all missing obs.

* keep track of multiple addresses by creating a dummy

* convert string variables to numeric
foreach var of varlist multiple_address1-multiple_address3 {
capture confirm numeric variable `var'
if _rc {
destring `var', replace
}
}

* generate an unified dummy for multiple addresses 
egen multiple_address = rowmax(multiple_address1-multiple_address3) 
drop multiple_address1 multiple_address2 multiple_address3  

// rename and labelling
rename address_key1 address_alternative
rename address_key2 address_jurisdiction 
rename address_key3 address_principal

* country variables:
rename country1 country_alternative
rename country2 country_jurisdiction
rename country3 country_principal 

* label variables:
label var address_alternative "Alternative business address"
label var address_jurisdiction "Registered office in jurisdiction"
label var address_principal "Principal place of business" 
*label var phone "Phone number for union-registered office"
*label var email "Email for union-registered office"
label var country_alternative "Country for alternative address"
label var country_jurisdiction "Country for jurisdictional address"
label var country_principal "Country for principal address"
*label var country_union "Country for union-registered address"
label var multiple_address "Single address=0; multiple address=1"

* comment: there is more cleaning that can be done, but for now it works

* save temp data  
save `address' 


// merge to create a fixed dica dataset  
***************************************************************************************			 

use `raw_dica', clear // this dataset has only the firms with dica number in "dica_consolidated_raw.dta"

* prepare the dataset 
keep name dica prior_dica name_original companytype status reg_date altname isforeign issmall totalshares sharecurrency
* comment: these are all the variabels defined previously as "fixed" showing duplicated long obs.
* dropping duplicates
duplicates drop // 91,468 obs.
duplicates report dica //  0

/* here is the list of variables i will merge using their respective temp files:
holding_name, holding_reg, holding_jurisdiction; vars in address and sector */

local files `holding_name' `holding_reg' `holding_jurisdiction' `address' `sector' 
foreach file of local files {
merge 1:1 dica using "`file'"
drop _merge
}

gen str244 name_str = substr(name, 1, 244)
drop name
rename name_str name 

* save fixed dica dataset 
save "output/dica_consolidated_fixed.dta", replace		


// merge : dica_consolidated_fixed VS prior_dica_consolidated to have a full fixed dataset 
merge m:1 name using "output/prior_dica_consolidated.dta" 


/*    Result               Number of obs
-----------------------------------------
Not matched          125,178
from master       91,233  (_merge==1)
from using        33,943  (_merge==2) remember that these do not have dica number and all have dica_prior
Matched                  235  (_merge==3)
-----------------------------------------   */

tostring companytype_prior status_prior1 status_prior2 reg_date_prior1 reg_date_prior2 ///
isforeign_prior two_prior_dicas in_prior_dica, replace force

// extra cleaning the fixed dica dataset 
***************************************************************************************			

/* agenda:
- replacing dicas and prior_dica
- setting vars. to string
- labelling vars.
- replacing duplicates names*/

// replacing dicas 

replace prior_dica = prior_dica1 if prior_dica == ""
replace prior_dica1 = "" if prior_dica != ""
replace prior_dica = prior_dica2 if prior_dica == ""
replace prior_dica1 = prior_dica2 if prior_dica1 == ""
replace prior_dica2 = "" if prior_dica1 != ""
count if prior_dica2 != "" // 0 
drop prior_dica2

// replacing variables from prior_dica dataset 
replace companytype = companytype_prior if companytype == "" & _merge == 2
replace status = status_prior1 if status == "" & _merge == 2
destring reg_date_prior1, replace 
destring reg_date_prior2, replace 

replace reg_date = reg_date_prior1 if reg_date == . & _merge == 2
replace isforeign = isforeign_prior  if isforeign == ""  & _merge == 2
replace issmall = issmall_prior if issmall == . & _merge == 2
replace totalshares = totalshares_prior if missing(totalshares)  & _merge == 2

replace companytype_prior = "" if _merge == 2
replace status_prior1 = "" if _merge == 2
replace reg_date_prior1 = . if _merge == 2
replace isforeign_prior = "" if _merge == 2
replace issmall_prior = . if _merge == 2
replace totalshares_prior =.  if _merge == 2

replace status_prior1 = status_prior2 if _merge == 2
replace reg_date_prior1 = reg_date_prior2 if _merge == 2
replace status_prior2 = "" if _merge == 2
replace reg_date_prior2 = .  if _merge == 2

order name  dica prior_dica prior_dica1 name_original companytype companytype_prior status status_prior1 ///
status_prior2 reg_date reg_date_prior1 reg_date_prior2 reg_year reg_year1 reg_year2 altname isforeign isforeign_prior issmall issmall_prior ///
totalshares totalshares_prior two_prior_dicas in_prior_dica


// setting all dataset to string (but dica, totalshares and dates)
ds dica totalshares reg_date reg_date_prior1 reg_date_prior2 reg_year reg_year1 reg_year2, not  
foreach var of varlist `r(varlist)' {
capture confirm string variable `var'
if _rc {  // if not already string
gen str var_`var' = string(`var')
drop `var'
rename var_`var' `var'
}
}

* destring all variables starting with "sector"
ds sector*
destring `r(varlist)', replace

// label vars. 
label var name "Firm name"
label var dica "DICA number"
label var prior_dica "Prior registration / dica number"
label var prior_dica1 "Prior registration / dica number - second"
label var name_original "Original firm name"
label var companytype "Firm type"
label var companytype_prior "Firm type - prior"
label var status_prior1 "Status - prior 1" 
label var status_prior2 "Status - prior 2" 
label var reg_date "Registration date"
label var reg_date_prior1 "Registration date - prior 1"
label var reg_date_prior2 "Registration date - prior 2"
label var altname "Alternative name"
label var isforeign "Is a foreign firm"
label var isforeign_prior "Is a foreign firm - prior"
label var totalshares "Total shares"
label var totalshares_prior "Total shares - prior"
label var sharecurrency "Share currency"
label var holding_name "Holding company Name"
label var holding_reg "Holding company Reg. number"
label var holding_jurisdiction "Holding company jurisdiction"
label var issmall "Is small"
label var issmall_prior "Is small - prior"


* label sector variables from sector01 to sector99
forvalues i = 1/99 {
local j = string(`i', "%02.0f")  // Formats numbers as two digits (01, 02,...99)
capture confirm variable sector`j'
if _rc == 0 {
label var sector`j' "Sector `j'"
}
}

* label sectors again in a more comprehensive way:
label var sector01 "Crop & animal prod."
label var sector02 "Forestry & logging"
label var sector03 "Fishing & aquaculture"
label var sector05 "Coal & lignite mining"
label var sector06 "Crude petroleum & gas"
label var sector07 "Metal ore mining"
label var sector08 "Other mining"
label var sector09 "Mining support svcs"
label var sector10 "Food manufacturing"
label var sector11 "Beverage manufacturing"
label var sector12 "Tobacco manufacturing"
label var sector13 "Textile manufacturing"
label var sector14 "Apparel manufacturing"
label var sector15 "Leather products"
label var sector16 "Wood & cork products"
label var sector17 "Paper products"
label var sector18 "Printing & media"
label var sector19 "Coke & petroleum prod."
label var sector20 "Chemical products"
label var sector21 "Pharmaceuticals"
label var sector22 "Rubber & plastics"
label var sector23 "Non-metallic minerals"
label var sector24 "Basic metals"
label var sector25 "Fabricated metals"
label var sector26 "Computers & optics"
label var sector27 "Electrical equipment"
label var sector28 "Machinery n.e.c."
label var sector29 "Motor vehicles"
label var sector30 "Other transport equip."
label var sector31 "Furniture"
label var sector32 "Other manufacturing"
label var sector33 "Repair of machinery"
label var sector35 "Electricity & gas"
label var sector36 "Water supply"
label var sector37 "Sewerage"
label var sector38 "Waste mgmt & recovery"
label var sector41 "Building construction"
label var sector42 "Civil engineering"
label var sector43 "Specialized construction"
label var sector45 "Trade & repair of vehicles"
label var sector46 "Wholesale trade"
label var sector47 "Retail trade"
label var sector49 "Land transport"
label var sector50 "Water transport"
label var sector51 "Air transport"
label var sector52 "Warehousing & transport svcs"
label var sector53 "Postal & courier"
label var sector55 "Accommodation"
label var sector56 "Food & beverage svcs"
label var sector58 "Publishing"
label var sector59 "Film & music production"
label var sector60 "Broadcasting"
label var sector61 "Telecommunications"
label var sector62 "IT services"
label var sector63 "Info services"
label var sector64 "Financial services"
label var sector65 "Insurance & pensions"
label var sector66 "Auxiliary finance svcs"
label var sector68 "Real estate"
label var sector69 "Legal & accounting"
label var sector70 "Head offices & consultancy"
label var sector71 "Architecture & engineering"
label var sector72 "Scientific R&D"
label var sector73 "Advertising & research"
label var sector74 "Other prof. & tech. svcs"
label var sector75 "Veterinary"
label var sector77 "Rental & leasing"
label var sector78 "Employment services"
label var sector79 "Travel & reservation svcs"
label var sector80 "Security services"
label var sector81 "Building & landscape svcs"
label var sector82 "Biz support services"
label var sector84 "Public admin & defense"
label var sector85 "Education"
label var sector86 "Healthcare"
label var sector87 "Residential care"
label var sector88 "Social work"
label var sector90 "Arts & entertainment"
label var sector91 "Cultural institutions"
label var sector92 "Gambling & betting"
label var sector93 "Sports & recreation"
label var sector94 "Membership orgs"
label var sector95 "Repair of goods"
label var sector96 "Other personal svcs"
label var sector97 "Domestic personnel"
label var sector98 "Household production"
label var sector99 "Extraterritorial orgs"
label variable multiple_address "Dummy: 1 if multiple address, 0 otherwise"

// * create a more direct indicator using missing() function
gen no_sector = missing(sector01, sector02, sector03, sector05, sector06, sector07, ///
sector08, sector09, sector10, sector11, sector12, sector13, ///
sector14, sector15, sector16, sector17, sector18, sector19, ///
sector20, sector21, sector22, sector23, sector24, sector25, ///
sector26, sector27, sector28, sector29, sector30, sector31, ///
sector32, sector33, sector35, sector36, sector37, sector38, ///
sector41, sector42, sector43, sector45, sector46, sector47, ///
sector49, sector50, sector51, sector52, sector53, sector55, ///
sector56, sector58, sector59, sector60, sector61, sector62, ///
sector63, sector64, sector65, sector66, sector68, sector69, ///
sector70, sector71, sector72, sector73, sector74, sector75, ///
sector77, sector78, sector79, sector80, sector81, sector82, ///
sector84, sector85, sector86, sector87, sector88, sector90, ///
sector91, sector92, sector93, sector94, sector95, sector96, ///
sector97, sector98, sector99)

label variable no_sector "=1 if firm with no sector - all sectors missing, 0 otherwise"

// sectors by firm 

// primary & extractive
* a. extractive 
egen extractive = rowmax(sector05 sector06 sector07 sector08 sector09)
label variable extractive "Extractive Industries (Mining & Quarrying: 05-09)"
* b. agriculture, forestry and fishing 
egen agriculture_forestry_fishing = rowmax(sector01 sector02 sector03)
label variable agriculture_forestry_fishing "Agriculture, Forestry, and Fishing (01-03)"
* c. primary sector (a + b)
egen primary_sector = rowmax(sector01 sector02 sector03 sector05 sector06 sector07 sector08 sector09)
label variable primary_sector "Primary Sector (Agriculture & Extractive: 01-03, 05-09)"

// manufacturing & industry
* d. light_manufacturing
egen light_manufacturing = rowmax(sector10 sector11 sector12 sector13 sector14 sector15 sector16 sector18 sector31 sector32)
label variable light_manufacturing "Light Manufacturing (Food, Textiles, Wood, etc.)"
* e. heavy_manufacturing
egen heavy_manufacturing = rowmax(sector19 sector20 sector21 sector22 sector23 sector24 sector25)
label variable heavy_manufacturing "Heavy Manufacturing (Chemicals, Metals, Petroleum, etc.)"
* f. high_tech_manufacturing
egen high_tech_manufacturing = rowmax(sector26 sector27)
label variable high_tech_manufacturing "High-Tech Manufacturing (Comp, Elec, Optical: 26-27)" 
* g. transport_equipment_manufacturing
egen transport_equip_manufacturing = rowmax(sector29 sector30)
label variable transport_equip_manufacturing "Transport Equipment Manufacturing (29-30)" 
* h. total_manufacturing : sector10-sector33
egen total_manufacturing = rowmax(sector10-sector33)
label variable total_manufacturing "Total Manufacturing (10-33)"

// i. construction
egen construction = rowmax(sector41 sector42 sector43)
label variable construction "Construction (41-43)"

// services
* j. trade
egen trade = rowmax(sector45 sector46 sector47)
label variable trade "Wholesale and Retail Trade (45-47)"
* k. transportation_storage
egen transportation_storage = rowmax(sector49 sector50 sector51 sector52 sector53)
label variable transportation_storage "Transportation and Storage (49-53)"
* l. hospitality
egen hospitality = rowmax(sector55 sector56)
label variable hospitality "Hospitality (Accommodation & Food Services: 55-56)"
* m. information_communication
egen information_communication = rowmax(sector58 sector59 sector60 sector61 sector62 sector63)
label variable information_communication "Information & Communication (58-63)"
* n. finance_insurance
egen finance_insurance = rowmax(sector64 sector65 sector66)
label variable finance_insurance "Financial and Insurance Activities (64-66)"

// real Estate and professional services
* o. professional_technical
egen professional_technical = rowmax(sector69 sector70 sector71 sector72 sector73 sector74)
label variable professional_technical "Professional, Scientific & Technical Activities (69-74)"
* p. admin_support_services
egen admin_support_services = rowmax(sector77 sector78 sector79 sector80 sector81 sector82)
label variable admin_support_services "Admin & Support Service Activities (77-82)"

// public and Human Services
* q. public_sector
egen public_sector = rowmax(sector84)
label variable public_sector "Public Admin & Defence; Social Security (84)"
* r. education_health_social 
egen education_health_social = rowmax(sector85 sector86 sector87 sector88)
label variable education_health_social "Education, Human Health, and Social Work (85-88)"
* s. arts_entertainment_recreation
egen arts_entertainment_recreation = rowmax(sector90 sector91 sector92 sector93)
label variable arts_entertainment_recreation "Arts, Entertainment, and Recreation (90-93)"
* t. other Services and Household Activities
egen other_services = rowmax(sector94 sector95 sector96)
label variable other_services "Other Services (Membership, Repair, Personal: 94-96)"
* u. household_activities
egen household_activities = rowmax(sector97 sector98)
label variable household_activities "Household Activities (97-98)"
* v. extraterritorial
egen extraterritorial = rowmax(sector99)
label variable extraterritorial "Extraterritorial Organizations & Bodies (99)"

// all services 
* create a broader "Services" aggregate that includes all service-related categories
egen total_services = rowmax(trade transportation_storage hospitality information_communication finance_insurance professional_technical admin_support_services public_sector education_health_social arts_entertainment_recreation other_services household_activities)
label variable total_services "Total Services Sector (All Service Aggregates)"

// create a new variable that is the sum of all the sector variables
egen total_sectors = rowtotal(sector01-sector99)
label variable total_sectors "Total Sectors by Firm" // 73 / 93 

// review duplicates for firm names
duplicates report name // 9
duplicates list name // same amount as duplicates spoted above (8 pairs)
duplicates tag name, gen(dup_flag)
gsort name -dup_flag
list name dica if dup_flag ==1
drop dup_flag 

// correct firms names after verifying the real name in DICA's website: 
* DICA website: https://www.myco.dica.gov.mm/corp/search.aspx
* [REDACTED]

* the following are called exactly the same in DICA website; therefore, i change their names here for diferentiation in the future
* [REDACTED]
* replacing empty name observation 
* [REDACTED]

* double check names
duplicates list name // (0 observations are duplicates)
duplicates report dica // 0 
duplicates report prior_dica // 3 
* duplicates list prior_dica // they do not create an issue since they are firms that one has dica and the other does not 

drop _merge

// reg year  
replace reg_year = year(reg_date) if missing(reg_year)

// convert string variables to lowercase
foreach var in prior_dica name_original country_jurisdiction country_alternative {
replace `var' = lower(`var')
}

// descriptive statistics to consider
* total firms in the dica dataset
count
* total firms with dica number
count if !missing(dica)
* total firms with no dica number & only prior_dica
count if missing(dica) & !missing(prior_dica)
* total firms with prior_dica
count if !missing(prior_dica)
* total firms only with prior_dica (same as no dica number & only prior_dica)
count if missing(dica) & !missing(prior_dica)
* total firms with prior_dica & dica number
count if !missing(dica) & !missing(prior_dica)

d

/* key statistics dica_consolidated_fixed: 

- total firms in the dica dataset                           = 125,411  
- total firms with dica number :                            = 91,468
- total firms with no dica number & only prior_dica         = 33,943

- total firms with prior_dica                               = 83,343
- total firms only with prior_dica                          = 33,943
- total firms with prior_dica & dica number                 = 49,400 */


* save fixed dica dataset 
save "output/dica_consolidated_pre_fixed_1.dta", replace	

log close 

/************************************************************************************* 
End do file
**************************************************************************************/

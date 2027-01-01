/************************************************************************************* 
 Project:    Sanctions and State Capture in Myanmar Tax Administration
 Created: April 2025 | Last update: April 2026
 Code:    2_1_dica_raw_import
 Purpose: Import consolidated_company_addend_september.csv, clean all string
          variables, rename, convert dates, and save dica_consolidated_raw.dta
 Input:   Registry Data/consolidated_company_addend_september.csv
 Output:  output/dica_consolidated_raw.dta
***************************************************************************************/



clear all
set more off

global output "output"
global data   "Registry Data"

* Logging
global logs "logs"
cap mkdir "$logs"
log using "$logs/2_1_dica_raw_import.txt", text replace

// 1. cleaning the raw DICA consolidated dataset
***************************************************************************************	    	 
* dataset 1: 
* description: consolidated_company_addend_september.csv (dica registration number dataset)
* (51 vars, 1,124,489 obs)
***************************************************************************************

* importing file (csv):
	*import delimited "Registry Data/consolidated_company_addend_july.csv", bindquote(strict)

import delimited "Registry Data/consolidated_company_addend_september.csv", bindquote(strict)
assert _N == 1124489   // expected obs count — update if source file changes


/* comment: explanation of why we are using this dataset instead of the previous one:
			the previous dataset we had been using for the DICA registry (consolidated_company_addend) did not include firms 
			that only had a prior registration number and were never assigned a new registration number (what we refer to as the tinnumber).
			As a result, these firms were excluded from our analysis — for example, when matching DICA registry 
			firms against military connected (MC) firms — which reduced our overall matching potential.
			This updated dataset corrects that issue by including those previously missing firms.
			By using this dataset we have now around 30K + new firms
																	 */


/*   // data description:

after observing the dataset, it is required to collapse it 
to be able to end with a single registration number (dica) per company

There are three (3) type of variables / observations in the dataset:
1. fixed observations (duplicated - long)
2. variable observations (not duplicated)
3. empty observations (not relevant)

1. fixed : 
companyname registrationnumber priorregistrationnumber corpid companytype status registrationdateformatted altname 
isforeign issmall totalshares sharecurrency annualreturnduedateformatted financialstatementduedateformatt

2. variable: 
officer_corpofficerid officer_fullname officer_nationality officer_officertype filing_corpfilingtype 
filing_filingdateformatted filing_effectivedateformatted filing_attachmenttype filing_responsedocumenttype 
corpactivitytype corpactivitytypeid address_corpaddressid addresstype street1 street2 street3 city state 
country zip phonenumber_address emailaddress_address

3. empty (drop them): 
to drop because no observatios: registeredofficeaddress principalplaceofbusinessaddress 
filing_corpfilingid phonenumber emailaddress street3

// pre cleaning:
agenda:
- drop empty observations
- setting all observations to minuscule
- replace observations by cleaning comas, parenthesis, random simbols, spaces, etc.
- rename variables  */

order companyname registrationnumber priorregistrationnumber corpid companytype status registrationdateformatted altname isforeign ///
issmall totalshares sharecurrency annualreturnduedateformatted financialstatementduedateformatt

* drop variables with empty or irrelevant obs. :
drop registeredofficeaddress principalplaceofbusinessaddress address_corpaddressid phonenumber emailaddress ///
street3 filing_corpfilingid corpid officer_gender officer_birthdate officer_phone officer_email

* keep the original firm names for the record
gen name_original = companyname  
label var name_original "Name original"

// set to lowercase:
rename *, lower

// clean the observations of variables of interest

quietly {
foreach var in companyname companytype status altname isforeign sharecurrency holdingcompanyname ///
officer_fullname filing_filingdateformatted filing_attachmenttype ///
filing_responsedocumenttype corpactivitytype address_corpaddressid addresstype street1 street2 ///
city state country phonenumber_address zip {

capture confirm variable `var'
if !_rc {
// Check if variable is string type
capture confirm string variable `var'
if !_rc {
* standardize punctuation spacing
replace `var' = subinstr(`var', "(", " (", .)
replace `var' = subinstr(`var', ")", ") ", .)
replace `var' = subinstr(`var', ".", ". ", .)
replace `var' = subinstr(`var', ",", ", ", .)
replace `var' = subinstr(`var', ";", "; ", .)
replace `var' = subinstr(`var', " ,", ",", .)
* trim and normalize spaces
replace `var' = strtrim(`var')
replace `var' = stritrim(`var')
replace `var' = subinstr(`var', "  ", " ", .)
* remove trailing periods and commas
replace `var' = subinstr(`var', ".", "", .) if substr(`var', -1, 1) == "."
replace `var' = subinstr(`var', ",", "", .) if substr(`var', -1, 1) == ","
* remove zero-width and unwanted characters
replace `var' = subinstr(`var', "​", "", .)   // U+200B
replace `var' = subinstr(`var', "‌", "", .)   // U+200C
replace `var' = subinstr(`var', "^1", "", .)
replace `var' = subinstr(`var', "??", "", .)
replace `var' = subinstr(`var', "??????", "", .)
* remove special characters
replace `var' = ustrregexra(`var', "[@#$%*]", "", .)
replace `var' = subinstr(`var', char(34), "", .) // remove quotation mark (")
replace `var' = subinstr(`var', "'", "", .)
* clean leading/trailing patterns
replace `var' = ustrregexra(`var', "^ +", "")
replace `var' = ustrregexra(`var', "^(\.\s*)+", "")
* normalize casing
replace `var' = strtrim(stritrim(lower(`var')))
* --- standardize common company terms ---
* variations of "company limited" / "co ltd"
replace `var' = subinstr(`var', " co.,ltd", " company limited", .)
replace `var' = subinstr(`var', " co., ltd", " company limited", .)
replace `var' = subinstr(`var', " co, ltd", " company limited", .)
replace `var' = subinstr(`var', " co,ltd", " company limited", .)
replace `var' = subinstr(`var', " co;ltd", " company limited", .)
replace `var' = subinstr(`var', " co.ltd", " company limited", .)
replace `var' = subinstr(`var', " co.ltd.", " company limited", .)
replace `var' = subinstr(`var', " )co.,ltd", " company limited", .)
replace `var' = subinstr(`var', " company limited *", " company limited", .)
replace `var' = subinstr(`var', " company*", " company", .)
replace `var' = subinstr(`var', " limited *", " limited", .)
replace `var' = subinstr(`var', " limited*", " limited", .)
replace `var' = subinstr(`var', "company, limited", " company limited", .)
replace `var' = subinstr(`var', "companyltd", " company limited", .)
replace `var' = subinstr(`var', " companyltd ", " company limited", .)
* "co." and similar
replace `var' = subinstr(`var', " co.", " company", .)
replace `var' = subinstr(`var', " co,", " company", .)
replace `var' = subinstr(`var', " co ", " company", .)
replace `var' = subinstr(`var', " co; ", " company", .)
replace `var' = subinstr(`var', " co:ltd ", " company ", .)
replace `var' = subinstr(`var', "company.,", " company ", .)
replace `var' = subinstr(`var', "corp.,", " corporation ", .)
* "limited" variations
replace `var' = subinstr(`var', " ltd.", " limited", .)
replace `var' = subinstr(`var', " ltd", " limited", .)
replace `var' = subinstr(`var', " lt d", " limited ", .)
* "inc" variations
replace `var' = subinstr(`var', " inc ", " incorporated ", .)
replace `var' = subinstr(`var', " inc. ", " incorporated ", .)
replace `var' = subinstr(`var', " inc", " inc.", .)
replace `var' = ustrregexra(`var', "\binc\b", "incorporated")
* "pte / pvt" variations
replace `var' = subinstr(`var', " pte ", " private ", .)
replace `var' = subinstr(`var', " pvt ", " private ", .)
replace `var' = subinstr(`var', "Pte.", " private", .)
replace `var' = subinstr(`var', "pte.", " private", .)
* "int" variations
replace `var' = subinstr(`var', " int'l ", " international ", .)
replace `var' = ustrregexra(`var', "\bint['']l\b", "international")
replace `var' = ustrregexra(`var', "\bint\b", "international")
replace `var' = subinstr(`var', "international,", " international ", .)
* miscellaneous cleaning
replace `var' = subinstr(`var', " cp,", "company", .)
replace `var' = subinstr(`var', " & ", " and ", .)
replace `var' = subinstr(`var', "& ", " and ", .)
replace `var' = subinstr(`var', " &", " and ", .)
replace `var' = subinstr(`var', "&", " and ", .)
replace `var' = subinstr(`var', " .", "", .)   // remove space before period
* fix accented characters
replace `var' = subinstr(`var', "Ä", "A", .)
replace `var' = subinstr(`var', "ä", "a", .)
replace `var' = subinstr(`var', "Ü", "U", .)
replace `var' = subinstr(`var', "ü", "u", .)
* final trim and strip leading/trailing spaces/dots/commas
replace `var' = strtrim(`var')
replace `var' = ustrregexra(`var', "^[.,]+", "")
replace `var' = ustrregexra(`var', "[.,]+$", "")
replace `var' = ustrregexra(`var', "\bcompanyltd\b", "company limited", 1)
}
else {
di "Variable `var' is numeric, skipping string cleaning"
}
}   // close the if !_rc
}   // close the foreach


// now clean just for email address:
foreach var in emailaddress_address  {
capture confirm variable `var'
if !_rc {
* fix spacing around punctuation and parentheses
replace `var' = subinstr(`var', "(", " (", .)
replace `var' = subinstr(`var', ")", ") ", .)
replace `var' = subinstr(`var', ",", ", ", .)
replace `var' = subinstr(`var', ";", "; ", .)
replace `var' = subinstr(`var', " ,", ",", .)
* remove quotation marks
replace `var' = subinstr(`var', `"""', "", .)
replace `var' = subinstr(`var', "'", "", .)
* remove leading spaces and ". " patterns
replace `var' = ustrregexra(`var', "^ +", "")
replace `var' = ustrregexra(`var', "^(\.\s*)+", "")
}
}
// special cases (zip and phone number)
foreach var in zip phonenumber_address {
replace `var' = strtrim(`var') // Remove leading/trailing spaces
replace `var' = ustrregexra(`var', "[^0-9]", "") // only numbers  
replace `var' = stritrim(`var') //  Remove extra internal spaces 
}
}

// rename variables, names are too long
rename companyname name
rename registrationnumber dica 
rename priorregistrationnumber prior_dica
rename holdingcompanyname holding_name
rename holdingcompanyregnumber holding_reg
rename holdingcompanyjurisdiction holding_jurisdiction
rename registrationdateformatted reg_date
rename annualreturnduedateformatted annualreturn_due
rename financialstatementduedateformatt financialstmt_due
rename officer_appointmentdateformatted officer_apptdate
rename officer_corpofficerid officer_id
rename officer_fullname officer_name
rename officer_nationality officer_nationality   
rename officer_officertype officer_type
rename filing_corpfilingtype filing_type
rename filing_filingdateformatted filing_date
rename filing_effectivedateformatted filing_effectivedate
rename filing_attachmenttype filing_attachment
rename filing_responsedocumenttype filing_response
rename corpactivitytype sector
rename corpactivitytypeid sectorid
rename addresstype address_type      
rename phonenumber_address phone
rename emailaddress_address email

// date: convert from string (dd/mm/yyyy)  
gen reg_date2 = date(reg_date, "DMY")
drop reg_date
rename reg_date2 reg_date
label var reg_date "Registration date"
* apply a readable date format
format reg_date %td 
gen reg_year = year(reg_date)
label var reg_year "Registration year"


/* given the new names here is the new list:

1. fixed: 
name dica prior_dica corpid companytype status reg_date altname isforeign issmall totalshares 
sharecurrency annualreturn_due financialstmt_due
2. variable: 
holding_name holding_reg holding_jurisdiction officer_id officer_name officer_nationality 
officer_type officer_apptdate filing_type filing_date filing_effectivedate filing_attachment 
filing_response sector sectorid address_type street1 street2 city state country zip phone email  */

// order		 
sort name 
* order by placing first the variables (fixed) that show duplicated observations 
order name dica prior_dica name_original companytype status reg_date reg_year altname isforeign issmall ///
totalshares sharecurrency annualreturn_due financialstmt_due 

// final corrections:

* [REDACTED]

d

// save new output dataset
save "output/dica_consolidated_raw.dta", replace 

log close

/************************************************************************************* 
 End do file
**************************************************************************************/

/*******************************************************************************
 Project:    Sanctions and State Capture in Myanmar Tax Administration
 Code:       2_0_master_dica
 Purpose:    Master dofile — runs the full DICA import pipeline in order. Each dofile is self-contained and can also be run independently.
*******************************************************************************
* RUN ORDER:
*   2_1_dica_raw_import.do        import CSV, clean strings, save raw dataset
*   2_2_dica_fixed.do             prior-DICA firms + fixed wide firm dataset
*   2_3_dica_holding_registry.do  fuzzy match + manual holding DICA assignments
*   2_4_dica_extra_import.do      append daily-registration firms (2020-2022)

*******************************************************************************
 INPUTS:
   Registry Data/consolidated_company_addend_september.csv
   data/dica_daily_registered_companies.xlsx
   docs/DICA-registrations/co-details-2021june07to2021june13.xlsx
 OUTPUTS:
   output/dica_consolidated_raw.dta
   output/prior_dica_consolidated.dta
   output/dica_consolidated_fixed.dta       
   output/dica_daily_registration.dta
*******************************************************************************/


clear all
set more off

global code "code/stata"

* STEP 1  
*******************************************************************************
* Import raw CSV, clean all string variables, rename, convert dates
* Output: dica_consolidated_raw.dta

do "$code/2_1_dica_raw_import.do"


* STEP 2  
*******************************************************************************
* Build prior_dica_consolidated.dta and dica_consolidated_fixed.dta
* (holdings, sector dummies, addresses — wide format)

do "$code/2_2_dica_fixed.do"


* STEP 3  
*******************************************************************************
* Enrich dica_consolidated_fixed.dta with verified holding company DICA numbers
* (fuzzy matching + ~1,400 manual assignments)

do "$code/2_3_dica_holding_registry.do"


* STEP 4  
*******************************************************************************
* Import 18,717 daily-registration firms (2020-2022) from PDFs,
* append to dica_consolidated_fixed.dta → final dataset (132,144 firms)

do "$code/2_4_dica_extra_import.do"


* STEP 5  
*******************************************************************************
* Build officer dataset (military title detection, honorific detection,
* ID merge key) and filing events dataset

* 2_5_dica_officer_filing.do (officer dataset) is not part of this repository


*******************************************************************************
* End do-file 
*******************************************************************************

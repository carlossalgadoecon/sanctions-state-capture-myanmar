/************************************************************************************* 
 Project:    Sanctions and State Capture in Myanmar Tax Administration
 Created:    September 2025 | Last update: September 18, 2025
 Code:       2_4_extra_import
 Purpose:    Import and clean extra DICA dataset, data not included in the main DICA dataset

 Input:      dica_daily_registered_companies.xls
             co-details-2021june07to2021june13.xlsx

 Output:     dica_daily_registration.dta
             dica_consolidated_fixed.dta
***************************************************************************************/
	
					
		 *	
																					
		 

		 
		 clear all		
		 
		 * Logging
		 global logs "logs"
		 cap mkdir "$logs"
		 log using "$logs/2_4_dica_extra_import.txt", text replace

		 
    /* How did we get this dataset, and what are we going to do with it?
		 - link: https://www.dica.gov.mm/details-of-daily-registered-companies // details of daily registered companies
		 - this list of DICA firms are normally not part of out DICA main dataset
		 - we used Python code to extract from PDFs
		 - the objective of this dofile is to clean this dataset    */
		 
	/* work agenda:
		 1. import raw datasets that were extracted from PDFs 
		 2. cleaning dataset 
		 3. append extra DICA to main DICA dataset  */
		 
***************************************************************************************
// 1. import raw datasets that were extracted from PDFs 
***************************************************************************************	
   
    /* work flow:
		   - import main raw data
		   - import only one PDF file that was turned into excel since the formatting was not ok when downloaded
		   - append both  */

********* 
		   
 // import main raw data 
 import excel "data/dica_daily_registered_companies.xlsx", sheet("Sheet1") firstrow clear 
         
		 * set to lowercase 
		 rename *, lower
		 drop if sourcefile =="co-details-2021june07to2021june13.pdf"
		 
         // declare tempfile
		 tempfile first_extract
		 save `first_extract'
		 
********* 
		 
 // import only one PDF file that was turned into excel since the formatting was not ok when downloaded
  import excel "docs/DICA-registrations/co-details-2021june07to2021june13.xlsx", sheet("import") firstrow clear 
         
	// clean to append to first_extract
		 rename *, lower 
		 format registrationnumber %12.0f
		 tostring sr, replace 
		 tostring registrationnumber, replace
		 
		 // declare tempfile
		 tempfile second_extract
		 save `second_extract'

***************************************************************************************	
		 
	// appending both extracts      
		 use "`first_extract'", clear 
		 append using "`second_extract'"


***************************************************************************************
// 2. cleaning
***************************************************************************************	
    
	/* work flow:
		   - A. first cleaning all variables 
		   - B. revise data quality by comparing to PDF original version   
		   - C. second cleaning after comparing to PDFs 
		   - D. keeping track and correcting non correspondin tinnumber vs name */

    // A. cleaning all variables 		   
***************************************************************************************	
    
	// cleaning 
	     
		 * rename variables 
		 rename i tinnumber1  
		 rename j tinnumber2  
		 rename k company_name1
		 rename l tinnumber3 
		 rename m company_type2
		 rename n filing_time2
		 rename o approve_time1
		 rename p elapsed_time_hours2
		 rename r approve_time2
		 rename s approve_time3
		 *rename elapsedtimehourminutes elapsedtime 
		 rename companyname name 
		 rename registrationnumber tinnumber

	     /* comment: clean variable by variable: the end result should be to keep only the following variables from the original raw file:
	          sr, name, tinnumber, companytype, filingtime, approvetime, elapsedtime, sourcefile ...
	          and add others considered relevant */
			  
	// var 1 : sr :
		 tab sr 
		 * check for the non numeric 
		 gen non_numeric = missing(real(sr))
		 list sr sourcefile tinnumber1  if non_numeric == 1 & sr!=""	 
              order sr name tinnumber non_numeric
		
		* extract firm names from sr 
		 list sourcefile non_numeric if non_numeric == 1 & sr!=""
		 replace name = sr if non_numeric == 1 & sr!=""
		 replace sr = "" if non_numeric == 1 & sr!=""
		 drop non_numeric
		 destring sr, replace

		 
	// var 2 : tinnumber:
		 
		 * keep track of the tinnumbers outside main tinnumber
		 gen flag_notinnumber = 1 if tinnumber == "" & tinnumber1!="" | tinnumber2!="" | tinnumber3!=""
		 label var flag_notinnumber "Flag to keep track of tinnumber outside"
		 replace flag_notinnumber = 0 if missing(flag_notinnumber)
 
		      order sr name tinnumber flag_notinnumber
		 
		 replace tinnumber = tinnumber1 if tinnumber=="" & flag_notinnumber==1
		 replace tinnumber = tinnumber2 if tinnumber=="" & flag_notinnumber==1
		 replace tinnumber = tinnumber3 if tinnumber=="" & flag_notinnumber==1
		 drop tinnumber1 tinnumber2 tinnumber3 flag_notinnumber
		 
		 gen non_numeric_flag = 0
         replace non_numeric_flag = 1 if !missing(tinnumber) & regexm(tinnumber, "[^0-9]")
         list tinnumber if non_numeric_flag == 1	
		 drop non_numeric_flag
		 
		 * clean if tinnumber has anomalies 
		 * [REDACTED] 

		 destring tinnumber, replace 
		 format tinnumber %12.0f
		 
	// var 3 : companytype:
		 gen extract_tin = regexs(1) if regexm(companytype, "^([0-9]{9})")
		 destring extract_tin, replace 
		 format extract_tin %12.0f
		 
		 replace tinnumber = extract_tin if tinnumber == . // (2,952 real changes made)
		 gen companytype_clean = regexr(companytype, "^[0-9]{9}\s*", "")
		 replace companytype = "" if companytype_clean!=""
		 replace companytype = companytype_clean
		 replace companytype = company_type2 if companytype==""
	 
		 drop extract_tin company_type2 companytype_clean
		 
	// var 4 : name :
         rename name name_original
		 label var name_original "Name original"
		 
		 gen name = name_original
		 label var name "Firm Name - clean"
		 
		 replace name = company_name1 if name==""
		 drop company_name1
		 
		      order sr name tinnumber name_original
			  
	// List of TIN numbers to flag because the company name starts with a number. 
	     * comment: we do not want them to be affected equally in the cleaning process
		 
		 local keep_tin ///
			 * [REDACTED]

		* create flag variable (1 if tinnumber is in the list, 0 otherwise)
		gen byte flag_special_name = 0

		* loop through each value in the list and set flag to 1 for matching observations
		foreach tin of local keep_tin {
			replace flag_special_name = 1 if tinnumber == `tin'
		}

		* label the flag variable for clarity
		label variable flag_special_name "Flag for special names that start with #"
		label define flag_label 0 "Not special" 1 "Special name"
		label values flag_special_name flag_label
		
	// create a tempfile dataset only for names starting with numbers 
        
		 preserve 
		
		      keep if flag_special_name == 1
			  // Declare tempfile
			  tempfile names_withnumber
			  save `names_withnumber'
	
		 restore 

		 drop if flag_special_name == 1 
		 
		 // clean the names, particularly the numbers at the begining of the observation

		 replace name = regexr(name, "^[0-9]+\.\s*", "")	
		 replace name = regexr(name, "^[^a-zA-Z0-9]+", "")
		 replace name = regexr(name, "^ *[0-9]+\.* *", "")
		 
	// append the group of variables in tempfile names_withnumber
 append using `names_withnumber'
		
		 // clean the observations of variables of interest
         quietly {
		 foreach var in name {
		 	
		 // convert all types of whitespace (including non-breaking spaces) to standard spaces
		 replace `var' = ustrnormalize(`var', "nfc")  
		 replace `var' = ustrregexra(`var', "\s", " ")  

         capture confirm variable `var'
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
				replace `var' = subinstr(`var', "  ", " ", .)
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
				replace `var' = subinstr(`var', " co,  ltd", " company limited", .)
				replace `var' = subinstr(`var', " co. ltd", " company limited", .)
				replace `var' = subinstr(`var', " co.  ltd", " company limited", .)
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
				replace `var' = subinstr(`var', " companyltd", " company limited", .)
				replace `var' = subinstr(`var', "companyltd" , " company limited", .)
				replace `var' = ustrregexra(`var', "\bcompanyltd\b", "company limited", 1)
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
				 
			 }   // close the if !_rc
             }   // close the foreach
		 }
         /*
		 replace name = regexr(name, "^[0-9]+\.\s*", "")	
		 replace name = regexr(name, "^[^a-zA-Z0-9]+", "")
		 replace name = regexr(name, "^ *[0-9]+\.* *", "")
		 */
		 
		 replace name_original = lower(name_original)
		 
	// var 5 : filingtime: 
		 replace filingtime = filing_time2 if filingtime==""
		 
		 gen double filing_datetime = clock(filingtime, "DMYhm", 2025)
         format filing_datetime %tcDD-Mon-YY_HH:MM
		 * generate a numeric date
		 gen filing_date = dofC(filing_datetime)
		 label variable filing_date "Filing Date"
		 * generate a year 
		 gen filing_year = year(filing_date)
		 label variable filing_year "Filing Year"
		 
		 drop filing_time2
		 
	// var 6 : approvetime
		 replace approvetime = approve_time1 if approvetime == ""
		 replace approvetime = approve_time2 if approvetime == ""
		 replace approvetime = approve_time3 if approvetime == ""
        
		 gen double approve_datetime = clock(approvetime, "DMYhm", 2025)
		 format approve_datetime %tcDD-Mon-YY_HH:MM
         * generate a numeric date
		 gen approve_date = dofC(approve_datetime)
         label variable approve_date "Approval Date" 
		 * generate a year 
		 gen approve_year = year(approve_date)
         label variable approve_year "Approval Year"
		 
         format filing_date approve_date %tdDD-Mon-YY
		 
		 * generate a flag variable for approvetime format
		 gen approvetime_format = 0
		 replace approvetime_format = 1 if regexm(approvetime, "^[0-9][0-9]-[0-9][0-9]-[0-9][0-9] ") // Flag 1 for DD-MM-YY
		 replace approvetime_format = 2 if regexm(approvetime, "^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] ") // Flag 2 for YYYY-MM-DD
		 * label the values for clarity
		 label define format_lbl 0 "Unknown/Missing" 1 "DD-MM-YY" 2 "YYYY-MM-DD"
		 label values approvetime_format format_lbl		 
		 * correct approve_datetime for YYYY-MM-DD format observations
		 replace approve_datetime = clock(approvetime, "YMDhm", 2025) if approvetime_format == 2 & missing(approve_datetime)
		 format approve_datetime %tcDD-Mon-YY_HH:MM
		 * now update approve_date and approve_year for the previously missing values
		 replace approve_date = dofC(approve_datetime) if missing(approve_date)
		 replace approve_year = year(approve_date) if missing(approve_year)
		 * format the date variable
		 format approve_date %tdDD-Mon-YY

		 * process observations with Unknown/Missing format
		 replace approve_datetime = clock(approvetime, "DMY", 2025) if approvetime_format == 0 & regexm(approvetime, "^[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]$")
		 replace approve_datetime = clock(approvetime, "DMY", 2025) if approvetime_format == 0 & regexm(approvetime, "^[0-9][0-9]-[0-9][0-9]-[0-9][0-9]$")
		 replace approve_datetime = clock(approvetime, "YMD", 2025) if approvetime_format == 0 & regexm(approvetime, "^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$")
		 * for the invalid date with extra digit, clean it first then process
		 replace approvetime = "14/03/2020" if approvetime == "14/03/20201"
		 replace approve_datetime = clock(approvetime, "DMY", 2025) if approvetime == "14/03/2020"
		 * for the entry with time on new line, extract and process the date part only
		 replace approvetime = "14/03/2020" if regexm(approvetime, "14/03/20201")
		 replace approve_datetime = clock("14/03/2020", "DMY", 2025) if regexm(approvetime, "14/03/20201")
		 * update approve_date and approve_year for the processed observations
		 replace approve_date = dofC(approve_datetime) if missing(approve_date) & !missing(approve_datetime)
		 replace approve_year = year(approve_date) if missing(approve_year) & !missing(approve_date)
		 * format the variables
		 format approve_datetime %tcDD-Mon-YY_HH:MM
		 format approve_date %tdDD-Mon-YY
		 * process the DD/MM/YYYY format for the Unknown/Missing observation
		 replace approve_datetime = clock(approvetime, "DMY", 2025) if approvetime == "14/03/2020" & missing(approve_datetime)
		 * update approve_date and approve_year
		 replace approve_date = dofC(approve_datetime) if approvetime == "14/03/2020" & missing(approve_date)
		 replace approve_year = year(approve_date) if approvetime == "14/03/2020" & missing(approve_year)
		 * format the variables
		 format approve_datetime %tcDD-Mon-YY_HH:MM
         format approve_date %tdDD-Mon-YY

		 
		 drop approve_time1 approve_time2 approve_time3 filingtimeapprovetime
		 drop filingtime approvetime filing_datetime approve_datetime elapsedtime elapsed_time_hours2
		 
	// var 7: sourcefile

		 * extract just the date range portion
		 gen sourcefile_short = regexs(1) if regexm(sourcefile, "([0-9].*[0-9])")
		 replace sourcefile_short = subinstr(sourcefile_short, "2020", "20", .)
		 replace sourcefile_short = subinstr(sourcefile_short, "2021", "21", .)
		 replace sourcefile_short = subinstr(sourcefile_short, "2022", "22", .)
		 replace sourcefile_short = subinstr(sourcefile_short, "_", "", .)
		 replace sourcefile_short = subinstr(sourcefile_short, "to", "-", .)

		 * create ID (same as above)
		 sort sourcefile_short approve_date
		 egen sourcefile_id = group(sourcefile)
		 *sort sourcefile_id

		 * label
		 label var sourcefile "Source File Orginal Name" 
		 label variable sourcefile_short "Short version Name of Source file"
		 label variable sourcefile_id "Source File ID"
		 
		 drop elapsedtimehourminutes
		 
	 
	 // B. revise data quality by comparing to PDF original version 
***************************************************************************************		  
	      
		 sort sourcefile sr
		 
		 // declare tempfile
		 tempfile pdf_revision
		 save `pdf_revision'
		 
		 tab sourcefile_id if sourcefile_id >= 1 & sourcefile_id <= 73 // check how many observations by PDF
         
	// bring data for revision 
		 use "`pdf_revision'", clear

		 * loop through each ID from 1 to 73
			forvalues i = 1/73 {
				
		 * preserve the original data in memory
		 preserve
				
			  * Keep only the observations for the current ID `i'
			  keep if sourcefile_id == `i'				
			  * perform your sequence of commands
			  gen lag_sr = sr[_n-1]
			  gen gap = sr - lag_sr
			  * display a header for the current ID to make output readable
			  noisily display _newline(2)
			  noisily display ">>>>>>>>>> ANALYSIS FOR sourcefile_id == `i' <<<<<<<<<<"
			  tab gap
			  list sr if gap == 2, clean noobs  
 
		  restore
			}
		 
		 * first: after revising, for each file the # of firms corresponds to those in the PDF. No missing data 
		 * second: take notes on the files that present anomalies to revise PDFs: 1, 20, 22, 57, 69, 71  
		 
		 keep if inlist(sourcefile_id, 1, 20, 22, 57, 69, 71)
		 
		 // 1
		 preserve 
			  keep if sourcefile_id == 1
		      gen lag_sr = sr[_n-1]
		      gen gap = sr - lag_sr
		      tab gap
			  * like in PDF, therefore, good.
		 restore 		 
		 // 20		 
		 preserve 
			  keep if sourcefile_id == 20
		      gen lag_sr = sr[_n-1]
		      gen gap = sr - lag_sr
		      list lag_sr name tinnumber if gap!= 1  
		 restore	 
		 // 22  
		 preserve 	  
			  keep if sourcefile_id == 22
		      gen lag_sr = sr[_n-1]
		      gen gap = sr - lag_sr
		      list lag_sr name tinnumber if gap!= 1
		 restore  
		 // 57  
		 preserve   
			  keep if sourcefile_id == 57
		      gen lag_sr = sr[_n-1]
		      gen gap = sr - lag_sr
		      list lag_sr name tinnumber if gap!= 1
		 restore 	 
		 // 69
		 preserve   
			  keep if sourcefile_id == 69
		      gen lag_sr = sr[_n-1]
		      gen gap = sr - lag_sr
		      list lag_sr name tinnumber if gap!= 1 
		 restore 
		  // 71: 
		 preserve  
			  keep if sourcefile_id == 71
		      gen lag_sr = sr[_n-1]
		      gen gap = sr - lag_sr
		      list lag_sr name tinnumber if gap!= 1 	  
		 restore 
		 
	     * comment: in conclusion, the lack of sequence in the enumeration is coming from the cleaning itself, not from missing data in the PDFs

    // C. second cleaning after comparing to PDFs
***************************************************************************************	
		 
	// bring data to continue the cleaning 
		 use "`pdf_revision'", clear
		 
	// check for missing names and tinnumber
	     
		 // tinnumber 
		 list sr name sourcefile_id if tinnumber==.
		 
		 * [REDACTED]
		 
		 list name tinnumber sourcefile sourcefile_id if tinnumber==.
		 
		 drop if sourcefile_id== 72 & companytype == "limited by shares"
		 
		 tab sourcefile sourcefile_id if tinnumber ==. // co-details-2021june28to2021july04.pdf. drop the missing 
		 drop if tinnumber ==. & sourcefile_id == 44
				 
		 // name
		 list tinnumber if name == ""
		 drop if name == ""
		 
		 // check for duplicates in tin and name 
		 duplicates list name 
		 duplicates list tinnumber
		 duplicates list name tinnumber
		 
		 duplicates tag tinnumber name, gen(dup)
		 gsort - dup name tinnumber
		 
		 tab sourcefile if dup == 1
		 tab dup
		 * comment: in all cases there is an overlap on registrations with the same dates, but in different sourcefile
		 * therefore, only keeping one for each dup == 1 it is going to be ok and we will not miss firms 
         
		 duplicates drop tinnumber name, force 
		 duplicates list name 
		 
		 * corrections 
		 replace name = name_original if name == "company limited"
		 replace name = name_original if name == "myanmar company limited"
		 replace name = name_original if name == "power company limited"
		 
		 duplicates list tinnumber // there are 33 observations repeated where tinnumber the same for two different names 
		 duplicates report tinnumber

    // D. keeping track and correcting non corresponding tinnumber vs name
***************************************************************************************	
	 
	     * keeping track and correcting non corresponding tinnumber vs name; there are 33 cases:
		 
	/* verification steps:
		 1. check in DICA website name and tinnumber: which name is the same in DICA?
		 2. keep the correct name 
		 3. flag the incorrect name and change its tinnumber   */
		 
		 sort tinnumber
		 
		 * generate a variable to keep track of miss matches between tinnumber & name
		 gen flag_tin = 0
		 label var flag_tin "Flag of missmatch of tinnumber & name"
		 
		* [REDACTED]

		 * check in how many PDF sourcefile we find missmatch
		 tab sourcefile_id if flag_tin == 1 // 20
		 * 32 observations  
		 * important: the inconsistency does not come from a single PDF file
		 tab approve_year if flag_tin // 28 in 2020 & 4 in 2021
 
    // keep or drop the 32 observations? 
	     * drop if flag_tin == 1 // 
		 
		 * comment: we do not drop them because after veryfying their registration date in DICA website it 
		 * matches with the registration date of the PDF, which means that it was probably a typo or any other error in the registration 
		 
	// cleaning before 
	     rename tinnumber dica
		 rename approve_date reg_date
		 rename approve_year reg_year 
		 
		  // check for duplicates in tin and name 
		 duplicates list name 
		 duplicates list dica
			 
		 keep name dica name_original companytype sourcefile reg_date reg_year sourcefile_short sourcefile_id
		 sort name sourcefile_id
		 
		 * generate variable to keep track 
		 gen in_dica_dailyreg = 1
		 label var in_dica_dailyreg "DICA datasource is Daily Register"
		 
    
 * save dataset 
 save "output/dica_daily_registration.dta", replace 

    /* dica_daily_registration new dataset 
	      final descriptive statistics:
	     - total firms in the dataset                      = 18,717 
		 - registrations in 2020                           = 56 %
		 - registrations in 2021                           = 43 % 
		 - registrations in 2022                           = 1 %  
		 reg_date starts ---  07mar2020  reg_date ends   ---  09jan2022 -  all observations have dica number and name  */
 
***************************************************************************************
// 3. append extra DICA to main DICA dataset 
***************************************************************************************	 
 
	// append to main DICA dataset 
 append using "output/dica_consolidated_pre_fixed_2.dta"
	 
    
    // check for duplicates 
	
	     duplicates report dica if dica !=. // 11,953 surplus 
	     duplicates report dica name if dica !=. // 11,629 surplus 
	     duplicates report name // 11,636
		 
	   
	// create duplicate flag variable
		 duplicates tag dica if dica != ., gen(dup_flag)
		 label variable dup_flag "Duplicate flag for dica (0=unique, 1+=duplicate copies)"
		
		 gsort - dup_flag dica name 
		 * comment: From when to when does the registration dates is overlapping? -- from 07mar2020 - 15jul2021
		 
	     * drop the duplicates from daily-registered-companies and keep the observations from main DICA since they have more vars.
		 drop if in_dica_dailyreg ==1 & dup_flag ==1 // (11,953 observations deleted)
	     
		 duplicates report name // 3 surplus
		 duplicates list name  
	     sort name 
		 
		 * clean case by case in name 
		 // 1: dica number incomplete (one number missing), but same name 
		 drop if dica == 25180582
		 // 2: firm also know as the other duplicated name 
		 replace name = "pyae lyan paing mining company limited" if dica == 102819101
		 // 3: dica number incomplete (one number missing), but same name 
		 drop if dica == 25277500
		 
		 * other cases 
		 * [REDACTED]	 
		 
		 duplicates list name  // clean 
		 
		 // cleaning 
         gen in_dica_fixed = 1  
		 replace in_dica_fixed = 0 if in_dica_dailyreg == 1
		 label var in_dica_fixed "DICA datasource is Fixed Dataset"
		 
		 replace in_dica_dailyreg = 0 if in_dica_dailyreg == .
		 
		 drop in_prior_dica
		 
		 gen in_dica_prior = 1 if dica ==.
		 replace in_dica_prior = 0 if in_dica_prior == .
		 label var in_dica_prior "DICA datasource is Prior DICA Dataset"
		 
		 drop dup_flag
		 sort name 
		 
		 order name dica prior_dica prior_dica1 name_original reg_date reg_year reg_date_prior1 ///
		 reg_date_prior2 reg_year1 reg_year2 in_dica_dailyreg in_dica_fixed in_dica_prior altname ///
		 isforeign isforeign_prior totalshares sharecurrency
		 
	// final counts 
		 count if in_dica_fixed    == 1
			assert r(N) == 125410   // original DICA firms
			count if in_dica_prior    == 1
			assert r(N) == 33943    // prior DICA firms
			count if in_dica_dailyreg == 1
			assert r(N) == 6733     // daily registration firms
 
 * save 
  save "output/dica_consolidated_fixed.dta", replace 
  // this is the ultimate full DICA dataset
  
    /* final descriptive statistics:
	
	     - total firms in the dataset                      = 132,144 
		 - from main dica                                  = 125,410 
		 - from prior dica                                 = 33,943 
		 - from daily registration                         = 6,733  
	     
         * From when to when does the registration dates is overlapping when appending daily registration DICA vs fixed DICA dataset? 
		 -- from 07mar2020 - 15jul2021 -- 496 days
		 
		 * Registration date overlap between daily register and fixed DICA:
			- sum reg_date if in_dica_dailyreg == 1
			- expected range: 07mar2020 to 15jul2021  */ 
  
   log close 
		
/***************************************************************************************
 End of dofile  
***************************************************************************************/

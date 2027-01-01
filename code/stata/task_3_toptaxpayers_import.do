**************************************************************************************
*   Project: Sanctions and State Capture in Myanmar Tax Administration					  
*   Program: top taxpayers (published lists) import
*   Last update: November 22, 2025
* 	Objective: import raw data of tax payers from Myanmar, clean, evaluate and harmonize 
*   Name of code: task_3_toptaxpayers_import  
***************************************************************************************
	  /* input datasets:                                             output datasets:
		 1. top_taxpayers_all_2012_2019                            
		 2. top_1000_taxpayer_companies_2013_2014                              
		 3. top_taxpayers_local_foreign_2018_2019           */
		 			
	
		 																			
		 

		 clear all		

		 
***************************************************************************************
    /*   work agenda: 

		 1. clean top_taxpayers_all_2012_2019                            
		 2. clean top_1000_taxpayer_companies_2013_2014                                 
		 3. clean top_taxpayers_awarded_2018_2019
		 4. append / merge and clean the three top taxpayers datasets 
		 5. figures / graphs */
		 
***************************************************************************************

***************************************************************************************
    // 1. clean top_taxpayers_all_2012_2019  
***************************************************************************************
		 * dataset 1:
		 * description:  
		 * (7 vars, 12,200 obs)
***************************************************************************************
 
 * import 
 import excel "data/top_taxpayers_all_2012_2019.xlsx", sheet("import") firstrow clear 
 
    // cleaning 
	     
		 * lowercase 
		 rename *, lower
				foreach var of varlist rank companyname typeofbusiness detailtypeofbusiness year type remark {
					replace `var' = lower(`var')
				}
		 * rename 		
		 rename companyname name
		 rename typeofbusiness sector
		 rename type tax_type
		 rename year fiscal_period
		 * label 
		 label var name "Firm name" 
		 label var tax_type "Type of tax"
		 label var fiscal_period "Fiscal period"
		 label var remark "MMK in million"
		 label var rank "Rank in top taxpayers 2012-2019"
		 
		 *destring rank, replace
		 
		 * keep track of original names 
		 gen name_original = name 
		 label var name_original "Orginal name of firm"
 
    // clean the observations of variables of interest
	
	     // name 
         foreach var in name {
		 	
		 * convert all types of whitespace (including non-breaking spaces) to standard spaces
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
				replace `var' = subinstr(`var', "​", "", .)    
				replace `var' = subinstr(`var', ",​", "", .) 
				replace `var' = subinstr(`var', "‌", "", .)    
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
				replace `var' = subinstr(`var', " co:", " company", .)
				replace `var' = subinstr(`var', " co: ", " company", .)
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
				replace `var' = subinstr(`var', "company,", "company", .)
				replace `var' = subinstr(`var', " company,", "company", .)
				replace `var' = subinstr(`var', " company, ", "company", .)
				replace `var' = subinstr(`var', "company, ", "company", .)
				replace `var' = subinstr(`var', "corp.,", " corporation ", .)
				* "limited" variations
				replace `var' = subinstr(`var', " ltd.", " limited", .)
				replace `var' = subinstr(`var', " ltd", " limited", .)
				replace `var' = subinstr(`var', " lt d", " limited ", .)
				replace `var' = subinstr(`var', " lt d", " limited ", .)
				replace `var' = subinstr(`var', " l td", " limited ", .)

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
				replace `var' = subinstr(`var', "()", "", .)
				* final trim and strip leading/trailing spaces/dots/commas
				replace `var' = strtrim(`var')
				replace `var' = ustrregexra(`var', "^[.,]+", "")
				replace `var' = ustrregexra(`var', "[.,]+$", "")
				replace `var' = ustrregexra(`var', "\bcompanyltd\b", "company limited", 1)
				replace `var' = subinstr(`var', "..,", "", .)
				replace `var' = subinstr(`var', ".., ", "", .)
				replace `var' = subinstr(`var', " .., ", "", .)
				 
			 }   // close the if !_rc
}   // close the foreach
		 
		 sort name 
		 
		 // sector and detailtypeofbusiness
		 
		 * replace and clean spaces
         replace sector = strtrim(subinstr(sector, "&", "and", .))
		 replace detailtypeofbusiness = strtrim(subinstr(detailtypeofbusiness, "&", "and", .))
 
         tab fiscal_period // from 2012 - 2019
		 
		 * correct and harmonize sector names
		 replace sector = strtrim(sector)
		 replace sector = stritrim(strtrim(sector))
		 replace sector = "export and import" if inlist(sector, "export", "export business", "import business", "import and export")
		 replace sector = "manufacturing" if inlist(sector, "manufacuring", "manufactruing", "lon pyan industry co.,ltd", "textile business")
		 replace sector = "land and building agency" if inlist(sector, "land agency", "gamone pwint centre rental")
		 replace sector = "other" if inlist(sector, "others", "77-cake") // [REDACTED] one individual name
		 replace sector = "distillery" if inlist(sector, "distillery industry", "shwe bayin ma distillery business", "shwe hin thar distillery business")
		 replace sector = "food and beverage" if inlist(sector, "feel restaurant", "feel", "restaurant", "myanmar beer agent", "myanmar beer trading")
		 * [REDACTED] manual sector correction for one individual taxpayer
		 replace sector = "trading" if inlist(sector, "motor cycle trading", "myo thein electronic shop", "korea movies selling", "trucks selling", "wanna aung stone trading", "stone manufacturing")
		 replace sector = "gems" if inlist(sector, "shwe li gold and jewellery", "tar li gold and jewellery")
		 replace sector = "production" if inlist(sector, "electric cales production", "canning industry")
		 replace sector = "services" if sector == "site installation"
		 replace sector = "finance" if sector == "share selling"
		 replace sector = "natural resources" if inlist(sector, "minning", "gems")

		 tab sector 
		 
	// generate new variables: 
	
		 // fiscal year 
		 gen year = real(substr(fiscal_period, -4, 4)) // this command extracts the last year of the fiscal period
		 label var year "Last year in fiscal period"
		 // data source
		 gen datasource = "top_taxpayers_all "
		 label var datasource "Data source" 
		 // ID for sectors
		 encode sector, generate(sector_id)
		 label var  sector_id "ID sector - top taxpayer list"
		 * gen obs = 1 // obs count 
		 
	     // cronstruct measures and amount of taxes paid 
       
         rename remark amount_taxpaid 
		 gen amount_taxpaid_org = amount_taxpaid
		 label var amount_taxpaid_org "Amount tax paid original before cleaning"
		 
	     * harmonize and normalize observations 
		 
		 * initial cleaning
	 	 replace amount_taxpaid = strtrim(stritrim(amount_taxpaid))
		 replace amount_taxpaid = subinstr(amount_taxpaid, "  ", " ", .) 
		 * fix typos and inconsistencies
		 replace amount_taxpaid = "between 500 and 400 million" if amount_taxpaid == "betweem 500 million and 400 million"
		 replace amount_taxpaid = "between 100 and 50 million" if amount_taxpaid == "between 100and 50"
		 replace amount_taxpaid = "between 200 and 100 million" if amount_taxpaid == "between 200and 100"
		 replace amount_taxpaid = "between 10000 and 5000 million" if amount_taxpaid == "between 10 billion and 5 billion"
		 replace amount_taxpaid = "between 2000 and 1000 million" if amount_taxpaid == "between 2 billion and 1 billion"
		 replace amount_taxpaid = "between 20000 and 10000 million" if amount_taxpaid == "between 20 billion and 10 billion"
		 replace amount_taxpaid = "between 3000 and 2000 million" if amount_taxpaid == "between 3 billion and 2 billion"
		 replace amount_taxpaid = "between 4000 and 3000 million" if amount_taxpaid == "between 4 billion and 3 billion"
		 replace amount_taxpaid = "between 5000 and 4000 million" if amount_taxpaid == "between 5 billion and 4 billion"

		 * harmonize duplicates and standardize formats
		 replace amount_taxpaid = "between 1000 and 900 million" if inlist(amount_taxpaid, "between 1 billion and  900 million", "between 1 billion and 900 million")
		 replace amount_taxpaid = "between 200 and 100 million" if inlist(amount_taxpaid, "between  200 million and 100 million", "between 200 million and 100 million", "between 200 and 100")
		 * standardize all categories to include "million/billion"
		 replace amount_taxpaid = "between 100 and 50 million" if amount_taxpaid == "between 100 and 50"
		 replace amount_taxpaid = "between 300 and 200 million" if amount_taxpaid == "between 300 and 200"
		 replace amount_taxpaid = "between 400 and 300 million" if amount_taxpaid == "between 400 and 300"
		 replace amount_taxpaid = "between 500 and 400 million" if amount_taxpaid == "between 500 and 400"
		 replace amount_taxpaid = "between 600 and 500 million" if amount_taxpaid == "between 600 and 500"
		 replace amount_taxpaid = "between 700 and 600 million" if amount_taxpaid == "between 700 and 600"
		 replace amount_taxpaid = "between 800 and 700 million" if amount_taxpaid == "between 800 and 700"
		 replace amount_taxpaid = "between 900 and 800 million" if amount_taxpaid == "between 900 and 800"

		 * fix mixed scales and add "million"
		 replace amount_taxpaid = "between 1000 and 900 million" if amount_taxpaid == "between 1000 and 900"
		 replace amount_taxpaid = "between 2000 and 1000 million" if amount_taxpaid == "between 2000 and 1000"
		 replace amount_taxpaid = "between 3000 and 2000 million" if amount_taxpaid == "between 3000 and 2000"
		 replace amount_taxpaid = "between 4000 and 3000 million" if amount_taxpaid == "between 4000 and 3000"
		 replace amount_taxpaid = "between 5000 and 4000 million" if amount_taxpaid == "between 5000 and 4000"
		 replace amount_taxpaid = "between 5000 and 1000 million" if inlist(amount_taxpaid, "between 5000 and 1000", "between 5,000 and 1,000")
		 replace amount_taxpaid = "between 10000 and 5000 million" if amount_taxpaid == "between 10000 and 5000"
		 replace amount_taxpaid = "between 20000 and 10000 million" if amount_taxpaid == "between 20000 and 10000"

		 * standardize number formats (remove commas)
		 replace amount_taxpaid = "between 10000 and 9000 million" if amount_taxpaid == "between 10,000 and 9,000"
		 replace amount_taxpaid = "between 10000 and 900 million" if amount_taxpaid == "between 10,000 and 900"
		 * standardize "under/over/above" categories
		 replace amount_taxpaid = "under 100 million" if inlist(amount_taxpaid, "under 100", "below 100 million")
		 replace amount_taxpaid = "under 50 million" if amount_taxpaid == "under 50"
		 replace amount_taxpaid = "under 1000 million" if amount_taxpaid == "under 1000"
		 replace amount_taxpaid = "under 10000 million" if amount_taxpaid == "under 10000"
		 replace amount_taxpaid = "under 2000 million" if amount_taxpaid == "under 2000"
		 replace amount_taxpaid = "under 20000 million" if amount_taxpaid == "under 20000"
		 replace amount_taxpaid = "under 3000 million" if amount_taxpaid == "under 3000"
		 replace amount_taxpaid = "under 30000 million" if amount_taxpaid == "under 30000"
		 replace amount_taxpaid = "under 4000 million" if amount_taxpaid == "under 4000"
		 replace amount_taxpaid = "under 5000 million" if amount_taxpaid == "under 5000"
		 replace amount_taxpaid = "over 17000 million" if amount_taxpaid == "over 17000" // !!
		 replace amount_taxpaid = "over 10000 million" if inlist(amount_taxpaid, "over 10,000", "above 10000 million") // !!
		 replace amount_taxpaid = "over 20000 million" if inlist(amount_taxpaid, "over 20000", "above 20000 million") // !!
		 replace amount_taxpaid = "over 40000 million" if amount_taxpaid == "above 40000 million" // !!
		 replace amount_taxpaid = "over 20000 million" if amount_taxpaid == "over 20 billion" // !!
		 
		 * fix remaining duplicate categories that need consolidation
		 replace amount_taxpaid = "between 200 and 100 million" if amount_taxpaid == "between 200 and 100 million"
		 replace amount_taxpaid = "between 300 and 200 million" if amount_taxpaid == "between 300 and 200 million"
		 replace amount_taxpaid = "between 400 and 300 million" if amount_taxpaid == "between 400 and 300 million"
		 replace amount_taxpaid = "between 500 and 400 million" if amount_taxpaid == "between 500 and 400 million"
		 replace amount_taxpaid = "between 600 and 500 million" if amount_taxpaid == "between 600 and 500 million"
		 replace amount_taxpaid = "between 700 and 600 million" if amount_taxpaid == "between 700 and 600 million"
		 replace amount_taxpaid = "between 800 and 700 million" if amount_taxpaid == "between 800 and 700 million"
		 replace amount_taxpaid = "between 900 and 800 million" if amount_taxpaid == "between 900 and 800 million"

		 * consolidate the remaining "between X and Y million" with "between X million and Y million" duplicates
		 replace amount_taxpaid = "between 300 and 200 million" if amount_taxpaid == "between 300 million and 200 million"
		 replace amount_taxpaid = "between 400 and 300 million" if amount_taxpaid == "between 400 million and 300 million"
		 replace amount_taxpaid = "between 500 and 400 million" if amount_taxpaid == "between 500 million and 400 million"
		 replace amount_taxpaid = "between 600 and 500 million" if amount_taxpaid == "between 600 million and 500 million"
		 replace amount_taxpaid = "between 700 and 600 million" if amount_taxpaid == "between 700 million and 600 million"
		 replace amount_taxpaid = "between 800 and 700 million" if amount_taxpaid == "between 800 million and 700 million"
		 replace amount_taxpaid = "between 900 and 800 million" if amount_taxpaid == "between 900 million and 800 million"

		 * final cleanup
		 replace amount_taxpaid = strtrim(stritrim(amount_taxpaid))
		 tab amount_taxpaid
		 
	     // harmonize and clean the amount_taxpaid new values 

		 * separate numeric vs string
		 gen str amt_str = amount_taxpaid
		 label var amt_str "Original reported amount_taxpaid (string)" 
		 gen double amt_num = .
		 label var amt_num "Normalized numeric amount_taxpaid (million MMK)"

		 * calculate the average values for amount_taxpaid
		 replace amt_num = real(amt_str) if regexm(amt_str, "^[0-9.]+$")
		 replace amt_num = (real(regexs(1)) + real(regexs(2)))/2 if regexm(amt_str, "between ([0-9.]+) and ([0-9.]+)") // handle "between X and Y" take midpoint
		 replace amt_num = real(regexs(1))/2 if regexm(amt_str, "under ([0-9.]+)") // handle "under X" → take X/2 (mean of the range 0 to X)
		 replace amt_num = real(regexs(1)) if regexm(amt_str, "over ([0-9.]+)") // handle "over X" → take X (minimum value) 
		 
		 // round numeric values 
		 gen amt_round = round(amt_num, 1)
		 label var amt_round "Clean numeric amount_taxpaid (million MMK) for distribution"

		 tab amt_round, sort

		 // create dummy for millions (1–9999 million MMK)
		 gen million_dummy = (amt_round > 0 & amt_round < 1000)
         label var million_dummy "Paid amount in millions (1–999 million MMK)"
		 // create dummy for billions (>= 10,000 million MMK)
		 gen billion_dummy = (amt_round >= 1000)
         label var billion_dummy "Paid amount in billions (>=1000 million MMK)"
		 replace billion_dummy = 0 if amt_round==. 
		 
		 count if amt_num==. // 1,000 observations missing 
		 tab fiscal_period if amt_num==. // 2012-2013
		 
	// cleaning
		 drop amount_taxpaid amt_str amt_num
         rename amt_round amount_taxpaid
		 order rank name sector  tax_type amount_taxpaid fiscal_period year million_dummy billion_dummy /// 
		 name_original  detailtypeofbusiness datasource sector_id
		 
         // generate tax bins 
		 gen tax_bin = ""
		 replace tax_bin = "1–50"           if inrange(amount_taxpaid, 1, 50)
		 replace tax_bin = "51–100"         if inrange(amount_taxpaid, 51, 100)
		 replace tax_bin = "101–200"        if inrange(amount_taxpaid, 101, 200)
		 replace tax_bin = "201–500"        if inrange(amount_taxpaid, 201, 500)
		 replace tax_bin = "501–1000"       if inrange(amount_taxpaid, 501, 1000)
		 replace tax_bin = "1001–2000"      if inrange(amount_taxpaid, 1001, 2000)
		 replace tax_bin = "2001–5000"      if inrange(amount_taxpaid, 2001, 5000)
		 replace tax_bin = "5001–10000"     if inrange(amount_taxpaid, 5001, 10000)
		 replace tax_bin = "10001–20000"    if inrange(amount_taxpaid, 10001, 20000)
		 replace tax_bin = "20001+"         if amount_taxpaid >= 20001 & amount_taxpaid != .
 
		 // codes for the bins 
		 gen bin_code = .
		 replace bin_code = 1  if tax_bin == "1–50"
		 replace bin_code = 2  if tax_bin == "51–100"
		 replace bin_code = 3  if tax_bin == "101–200"
		 replace bin_code = 4  if tax_bin == "201–500"
		 replace bin_code = 5  if tax_bin == "501–1000"
		 replace bin_code = 6  if tax_bin == "1001–2000"
		 replace bin_code = 7  if tax_bin == "2001–5000"
		 replace bin_code = 8  if tax_bin == "5001–10000"
		 replace bin_code = 9  if tax_bin == "10001–20000"
		 replace bin_code = 10 if tax_bin == "20001+"

		 label var tax_bin "Tax paid bins"
		 label var bin_code "Tax paid bins codes"
 
		 tab tax_bin, sort
		 tabstat amount_taxpaid, statistics(n mean sd p50 p25 p75 min max) by(tax_bin)
		
 /* categories such as: b
            tab year if amount_taxpaid_org == "below 100 million"   // only 2017 
			tab year if amount_taxpaid_org == "between 100 and 50"  // 2014 - 2016
			tab year if amount_taxpaid_org == "between 100and 50"   // 2015 
			tab year if amount_taxpaid_org == "under 100"           // 2017 
			tab year if amount_taxpaid_org == "under 100 million"   // 2017 - 2019 
         
		 comment: The category "between 100 and 50 million" (used from 2014-2016) was replaced by "under 100 million" (used from 2017-2019). 
		          To be consistent with the new category's upper limit, the value for this period is now listed as 50 million, rather than the midpoint of 75 million.
		 */
		 
	// last cleaning  
		 destring rank, replace
		 replace name = "111 gems and jewellery company limited" if name == "(1. 1. 1) gems and jewellery company limited" | name == "1 1 1 gems and jewellery company limited"
		 replace tax_type = "commercial tax" if tax_type == "commerical tax"
		 
		 sort name year 
		 order rank name sector year  
		 tab tax_type year
		 
		 *tab name if times_toptaxpayer > 8 // check on the times_toptaxpayer outlier firms that appear many times
		 *sort times_toptaxpayer name year // check for tax payer repeated 
		 sort year rank 
		 
		      // declare tempfile
			  tempfile toptaxpayers_long
			  save `toptaxpayers_long'
			  // this dataset has all the years and all the firms; in total 12,200 observations
		 
		 preserve 
		      
			  duplicates drop name, force
			  
		      // declare tempfile
			  tempfile toptaxpayers_noduplicates
			  save `toptaxpayers_noduplicates' // 4,696 observations; including false duplicates 
			  
		 restore 
		 
                                                 /* important message!
												 
												 the following section unblock when doing changes on the fuzzy matching 
												 the jarowinkler command can take a long time to run (2 hrs + maybe)*/
												            
    // fuzzy match top_taxpayers_all vs DICA dataset to assign DICA numbers to firms
***************************************************************************************	
	   
	/* 
	   
    // A. prepare master dataset - top tax payers data for fuzzy match by name
			
			duplicates drop name, force

			keep name
			rename name name_master
			gen id_master = _n
			gen prefix = substr(ustrupper(strtrim(name_master)),1,3)

			* normalize names: strip legal suffixes, punctuation, extra spaces
			gen name_clean_master = lower(name_master)
			replace name_clean_master = subinstr(name_clean_master, ".", " ", .) // remove all dots first
			replace name_clean_master = regexr(name_clean_master, "\([^)]*\)", "") // remove anything in parentheses
			* remove company suffixes
			foreach word in "company" "limited" "trading" "ltd" "incorporated" "inc" "corp" "corporation" "co" "enterprise" "enterprises" "group" {
				replace name_clean_master = regexr(name_clean_master, "(?i)\b`word'\b", "")
			}

			* remove all remaining punctuation and compress spaces
			replace name_clean_master = regexr(name_clean_master, "[[:punct:]]", "")
			replace name_clean_master = regexr(name_clean_master, "\s+", " ")
			replace name_clean_master = trim(name_clean_master) // trim spaces

				// declare tempfile
				tempfile master
				save `master', replace
				display "✅ Master dataset saved with variables: " r(varlist)


    // B. prepare using dataset - DICA dataset 

 * use DICA dataset 
 use "output/dica_consolidated_fixed.dta", clear

			keep name
			rename name name_clean
			gen id_clean = _n
			gen prefix = substr(ustrupper(strtrim(name_clean)),1,3)

			* normalize names
			gen name_clean_dica = lower(name_clean)
			replace name_clean_dica = subinstr(name_clean_dica, ".", " ", .)
			replace name_clean_dica = regexr(name_clean_dica, "\([^)]*\)", "")
			* remove company suffixes
			foreach word in "company" "limited" "trading" "ltd" "incorporated" "inc" "corp" "corporation" "co" "enterprise" "enterprises" "group" {
				replace name_clean_dica = regexr(name_clean_dica, "(?i)\b`word'\b", "")
			}

			replace name_clean_dica = regexr(name_clean_dica, "[[:punct:]]", "")
			replace name_clean_dica = regexr(name_clean_dica, "\s+", " ")	
			replace name_clean_dica = trim(name_clean_dica) // trim spaces
			
				// declare tempfile
				tempfile clean
				save `clean', replace
				display "✅ Using dataset saved with variables: " r(varlist)


    // C. fuzzy match 
 
 * use top_taxpayers_all
 use `master', clear
 
            // fuzzy! 
			joinby prefix using `clean'  
			    jarowinkler name_clean_master name_clean_dica, gen(jw_score)

			* keep only strong matches
			keep if jw_score >= 0.85
			order jw_score name_clean_master name_clean_dica
			sort id_master jw_score, stable

			// generate the maximum jw_score per id_master
			bysort id_master: egen max_jw = max(jw_score)
			gen best_match = (jw_score == max_jw) // mark the observation(s) that have that maximum score

			// flag second best group (next 5 best matches after best_match)
			bysort id_master (jw_score): gen rank = _n
			bysort id_master (jw_score): gen total_matches = _N

			// create reverse rank where 1 = best, 2 = second best, etc.
			gen rev_rank = total_matches - rank + 1	
			gen second_best_group = (rev_rank >= 2 & rev_rank <= 6) if rev_rank >= 2 // flag the next 5 best matches after the best one(s)
			// exactly 5 second best (or fewer if not enough matches)
			gen second_best_group_exact = (rev_rank >= 2 & rev_rank <= min(6, total_matches)) if rev_rank >= 2

            // label 
			label var name_clean "Name of Firm from DICA data"
			label var best_match "Best match (highest JW score)"
			label var second_best_group "Second best group (next 5 best matches)"
			label var second_best_group_exact "Second best group (up to 5 next best matches)"
			label var rev_rank "Rank where 1=best, 2=second best, etc."


 * save 
 save "output/temp_fuzzy_toptaxpayers_dica.dta", replace
    
	
	*/
***************************************************************************************			      
 
 * load the fuzzy match results
 use "output/temp_fuzzy_toptaxpayers_dica.dta", clear
         
		 drop prefix id_clean max_jw second_best_group
		 
	// save a single unique master ID list (the "true" master)
		 preserve
		      duplicates drop id_master, force
			  
			  tempfile single_idmaster
			  save `single_idmaster'
		 restore

		 * keep best and relevant matches only
		 keep if (second_best_group_exact == 1 | missing(second_best_group_exact)) & rev_rank <= 3
		 keep if best_match
		 
		 // save group of second best matches 
		 preserve     
			  keep if second_best_group_exact == 1
			  tempfile secondbest_group
			  save `secondbest_group'
		 restore 

		 * Keep only the top jw_score per master
		 bys id_master (jw_score name_clean_dica): keep if _n == _N
		      
			  tempfile fuzzy_results_best_match
			  save `fuzzy_results_best_match'

	// merge back with single master list 
 
 use `single_idmaster', clear
		 
		 keep name_master id_master
		 
		 merge 1:1 id_master using `fuzzy_results_best_match', keep(match master)

		 /* Result               Number of obs 
			-----------------------------------------
			Not matched                0
			Matched                4,434  (_merge==3)
			-----------------------------------------  
			comment: good, full match */
         drop _merge
 
 // append the second best_match to keep them for evaluation 
 append using "`secondbest_group'" 
 
         // now we have duplicates id_master
		 duplicates report id_master // surplus 
		 
	// double check we are not missing observations 
	     merge m:1 id_master using "`single_idmaster'"
			  
		 /*  Result            Number of obs
			-----------------------------------------
			Not matched                0
			Matched                4,714  (_merge==3)
			----------------------------------------- 	 
	        comment: good, full match. No missing observations. we keep all the firms */
		 
		 drop _merge
		 
	// revise manually which observations to keep	 
***************************************************************************************			 
	

	     tab jw_score, sort
		 tabstat jw_score
		 summarize jw_score
		 
		 /* note: total initial observtions              = 4,714 
		          how many matched in the 
				  
				  
				  
				  
				  
				  
				  
				  
				  
				  .match?   = up to 3,053 (65%) of the observations are a full match with a jw_score == 1.00
		          what to do with the rest?              = 1,661 (35%) need to be reviewed   */
	     
		 order jw_score  name_clean_master name_clean_dica name_master name_clean id_master rev_rank second_best_group_exact rank best_match 
		 sort name_clean_master id_master
		 
	// keep track of original name to use it for merging later after cleaning the fuzzy match results 
		 gen name_org = name_master
		 label var name_org "Firm name original in toptaxpayers_noduplicates (v2)"

		 	 
    // replace manually weak matches 
	
	     /* comment: in total there are 108 manual replacements. These are all firms that usually their jw_score was below 0.95.
		             the vast majority are misspellings that did not match via fuzzy matching;
		             likewise, a good group of firms were registered in the dataset, with their previous name and while checking in DICA datasets
					 it was confirmed that they have a new name and it was replaced with the name it appears in our DICA dataset. */
	
		  * [REDACTED]	
	
	// replace manually strong matches 
***************************************************************************************		     
		 /* comment: in total there are 841 manual replacements. 
		             these are all observations that usually their jw_score was above 0.95 
					 however, even if they had a high score, they all had to be verified online or in 
					 the DICA dataset, to confirm the right replacement is done */
	
		 // group 1
			local ids1 4 27 36 42 44 48 50 51 54 56 57 59 61 64 75 84 87 91 98 102 118 131 135 136 ///
			147 148 149 155 161 162 178 181 182 184 193 194 201 202 241 242 256 262 270 274 276 279 ///
			286 289 295 302 316 320 325 345 349 362 364 366 367 368 369 376 385 395 397 399 400 403 ///
			404 414 417 424 425 434 457 481

		 // group 2
			local ids2 506 516 518 522 524 527 538 539 545 562 571 589 592 597 610 615 616 620 623 626 ///
			629 633 640 641 654 677 709 711 712 713 714 752 764 766 767 777 794 817 820 833 838 842 848 ///
			881 892 897 900 906 908 916 919 926 935 939 941 942 947 951 958 960 961 963 964 974 982 984 ///
			1005 1011 1020 1024 1040 1048 1049 1064

		 // group 3
			local ids3 1092 1096 1097 1101 1119 1123 1126 1130 1131 1135 1136 1149 1150 1159 1164 1177 ///
			1185 1194 1198 1203 1217 1225 1226 1229 1236 1248 1259 1261 1262 1264 1271 1294 1301 1306 ///
			1321 1323 1324 1328 1331 1334 1335 1338 1343 1354 1360 1361 1362 1363 1371 1372 1376 1378 ///
			1380 1381 1382 1383 1397 1401 1403 1406 1418 1426 1433 1443 1450 1453 1455 1461 1467 1473 ///
			1478 1492 1493 1498

		 // group 4
			local ids4 1501 1510 1515 1516 1524 1525 1539 1540 1541 1542 1545 1546 1556 1559 1569 1573 ///
			1578 1591 1599 1603 1604 1607 1609 1612 1619 1622 1629 1630 1631 1634 1637 1638 1640 1645 ///
			1647 1648 1649 1651 1652 1653 1654 1661 1669 1673 1674 1688 1693 1698 1699 1710 1712 1722 ///
			1724 1727 1728 1729 1742 1746 1752 1756 1757 1765 1767 1774 1777 1778 1786 1788 1789 1794 ///
			1799 1818 1823 1832 1873 1882 1883 1884 1889 1892 1894 1897 1899 1903 1904 1906 1909 1911 ///
			1922 1924 1932 1937 1939 1947 1948 1949 1952 1954 1955 1956 1964 1973 1979 1988 1989 1990 1997

		 // group 5
			local ids5 2006 2011 2020 2041 2045 2050 2051 2057 2069 2073 2078 2080 2109 2117 2120 2123 ///
			2125 2128 2129 2133 2137 2138 2141 2144 2145 2146 2150 2151 2152 2155 2160 2165 2167 2169 ///
			2172 2173 2174 2178 2180 2181 2182 2187 2189 2194 2195 2199 2200 2201 2217 2220 2222 2232 ///
			2235 2238 2240 2241 2242 2252 2260 2264 2267 2274 2275 2278 2280 2281 2284 2286 2293 2294 ///
			2299 2301 2307 2308 2309 2310 2314 2315 2319 2327 2328 2332 2343 2351 2352 2359 2367 2378 ///
			2383 2385 2386 2388 2393 2395 2396 2397 2399 2400 2401 2406 2417 2420 2421 2433 2434 2437 ///
			2443 2445 2458 2459 2461 2470 2475 2477 2478 2480 2481 2482 2492 2493 2494 2498

		  // combine all groups into one list
			local all_ids `ids1' `ids2' `ids3' `ids4' `ids5'

					* replace values in a loop
					foreach i of local all_ids {
						replace name_master = name_clean if id_master == `i'
					}

	     keep jw_score name_master name_org name_clean id_master
		 order name_org name_master id_master jw_score name_clean
		 
		 duplicates report name_org id_master // surplus
		 duplicates drop id_master, force // clean 
		 
		      // declare tempfile
			  tempfile clean_fuzzymatch
			  save `clean_fuzzymatch'
			  // this dataset has all the clean names after integrating the fuzzy match results 
					
					
    /* final descriptive statistics:
	     
		 - total initial observations                                = 4,714 / 100 %
		 - total observation jw_score = 1.00                         = 3,053 / 65 %
		 - total weak jw_score replaced manually                     = 108   / 2 %
		 - total strong jw_score > 0.95 manually replaced            = 841   / 18 % 
		 - total observations that did not match                     = 712   / 15 %  */
    
			  
    // integrate the clean names / matches to the long top_taxpayers_all_2012_2019 dataset 
***************************************************************************************	
 
 * bring long taxpayer dataset 
 use `toptaxpayers_long', clear 		
         
		 rename name name_org // this is how the original name is labeled in the fuzzy 
		 
    // merge vs the clean names from the fuzzy match to assign DICA numbers / tinnumbers  
	     
		 merge m:1 name_org using "`clean_fuzzymatch'"

	 /*  Result               Number of obs
    -----------------------------------------
    Not matched                           439
        from master                       439  (_merge==1)
        from using                          0  (_merge==2)
    Matched                            11,761  (_merge==3)
    -----------------------------------------
    comment: to be reviewed this group that did not match! (_merge==1)   */
	
	// merge vs DICA dataset to assing DICA number 
	     
		 drop _merge 
		 
		 label var name_org "Name original from top taxpayer dataset"
		 rename name_clean name // names from DICA in both datasets 
	
	     merge m:1 name using "output/dica_consolidated_fixed.dta"
		 
	/* Result               Number of obs
    -----------------------------------------
    Not matched                       129,148
        from master                       440  (_merge==1) : from top taxpayer
        from using                    128,708  (_merge==2) : from DICA dataset 
    Matched                            11,760  (_merge==3) : from top taxpayer
    ----------------------------------------- */

	// last cleaning     
		  
		 tab _merge
		 drop if _merge == 2
		 
		 sort name_org
		 keep rank name_org sector year detailtypeofbusiness fiscal_period tax_type amount_taxpaid million_dummy billion_dummy amount_taxpaid_org tax_bin bin_code ///
		 name_original datasource sector_id name_master id_master jw_score name dica prior_dica isforeign /// 
		 prior_dica1 reg_date reg_year reg_date_prior1 reg_date_prior2 reg_year1 reg_year2 _merge
		 
		 order rank name_org name _merge
    // check manually if any of those names that did not match in merge 1, can be replaced 
		 replace name = name_org if name == ""
	     
		 * gen temp variable to check manually 
		 gen stop = ""
         replace stop = "stop" if _merge == 1

		 tab stop // 263 firms to be checked 
		 order name dica stop _merge id_master 
		 sort name 
		 drop _merge 

	// replacing names when possible 
	       * [REDACTED]

		 keep name stop id_master rank name_org sector year detailtypeofbusiness ///
		 fiscal_period tax_type amount_taxpaid amount_taxpaid_org million_dummy billion_dummy tax_bin bin_code datasource sector_id name_master jw_score
		 
		 merge m:1 name using "output/dica_consolidated_fixed.dta"
		 
		 /* Result           Number of obs
    -----------------------------------------
    Not matched                       128,831
        from master                       183  (_merge==1)
        from using                    128,648  (_merge==2)
    Matched                            12,017  (_merge==3)
    ----------------------------------------- */
		 
		 drop if _merge == 2
		 order name dica
		 
		  // tax type	 
		 * generate dummy variables to differentiate tax types  
		 * replace tax_type = "commercial tax" if tax_type == "commerical tax"
		 gen tax_commercial = 1 if tax_type == "commercial tax"
         gen tax_income = 1 if tax_type == "income tax"
		 
		 label var tax_commercial "Commercial tax"
		 label var tax_income "Income tax"
		 
		 replace tax_commercial = 0 if tax_commercial ==.
		 replace tax_income = 0 if tax_income ==.
		 
		  // how many times is a firm top taxpayer? 
		 bysort name: gen times_toptaxpayer = _N
		 label var times_toptaxpayer "How many times a firm was is a top taxpayer (2012-2019)"
		  
		 // count occurrences by name and tax type
		 bysort name: egen count_taxcommercial = total(tax_commercial)
		 bysort name: egen count_taxincome = total(tax_income)

		 label variable count_taxcommercial "Total number of commercial tax payments by firm"
		 label variable count_taxincome "Total number of income tax payments by firm"
		  
		 keep name dica prior_dica stop rank name_org sector year fiscal_period tax_commercial tax_income times_toptaxpayer detailtypeofbusiness ///
		  datasource count_taxcommercial count_taxincome sector_id totalshares isforeign ///
		  reg_year holding_name amount_taxpaid amount_taxpaid_org million_dummy billion_dummy tax_bin bin_code 
		 
		 order rank name dica prior_dica  year fiscal_period tax_commercial tax_income times_toptaxpayer 
		 sort name year
		 
		 * how many firms with no dica number, because they did not match and not because they do not have a dica number?
	     gen nodica = 1 if dica == . & stop == "stop" & prior_dica == ""
		 replace nodica = 0 if nodica ==.
		 label var nodica "Firms with no dica number"
		 
	// create a subdataset with the firms that have no dica 
		 preserve 
		     
		      keep if nodica == 1 
			  sort name 
			  egen id = group(name)
			  tab id // there are 135 different firms 
			  
					  // declare tempfile
					  tempfile nodica_firms
					  save `nodica_firms'
			  
			  * check on the characteristics of these firms 
			  duplicates drop name, force 
			  tab year tax_commercial
		      tab year tax_income
			  tab tax_commercial tax_income
			  tab year, sort 
			  tab count_taxcommercial
			  tab count_taxincome
			  tab detailtypeofbusiness, sort 
		 
		 restore 
			 
		 
		 /* companies to review since there are several individual names linked to them on their original name
		 - pc myanmar (hong kong) limited
		 - p.e.s. myanmar company limited 
		 - mitsubishi electric asia private limited
		 - australia and new zealand banking group limited
		 - myanmar japan cigarette   */
		 
		 tab year tax_commercial
		 tab year tax_income
		 
		 drop stop nodica
		 order rank name dica prior_dica fiscal_period year tax_commercial count_taxcommercial tax_income count_taxincome

 * save dataset 
  save "output/top_taxpayers_all_2012_2019.dta", replace 
 
***************************************************************************************	
    /* final descriptive statistics: 
	     
		 - total years covered (8)                            = from 2012 - 2019: in total 8 periods 
		 - type of taxes (2)                                  = commercial and income tax
		 - year 2012                                          = 200 observations; 100 commercial and 100 income tax
		 - years 2013, 2018                                   = 2013, 1,000 observations. 500 commercial, 500 income; 2018, 1,000 observations only commercial tax
		 - years 2014, 15, 16, 17, 19                         = 2,000 observations each year including both commercial and income tax  */		 
         
***************************************************************************************
    // 2. clean top_1000_taxpayer_companies_2013_2014 
***************************************************************************************
		 * dataset 2:
		 * description:  
		 * (3 vars, 1,000 obs)
***************************************************************************************

 * import 
 import excel "data/top_1000_taxpayer_companies_2013_2014.xlsx", sheet("import") firstrow clear
    // cleaning 
	     
		 * lowercase
		 rename*, lower
		 
				foreach var of varlist name sector {
					replace `var' = lower(`var')
				}
				
	     * keep track of original names 
		 gen name_original = name 
		 label var name_original "Orginal name of firm"
		 
		 	     // name 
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
				replace `var' = subinstr(`var', "​", "", .)    
				replace `var' = subinstr(`var', ",​", "", .) 
				replace `var' = subinstr(`var', "‌", "", .)    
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
				replace `var' = subinstr(`var', " co:", " company", .)
				replace `var' = subinstr(`var', " co: ", " company", .)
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
				replace `var' = subinstr(`var', "company,", "company", .)
				replace `var' = subinstr(`var', " company,", "company", .)
				replace `var' = subinstr(`var', " company, ", "company", .)
				replace `var' = subinstr(`var', "company, ", "company", .)
				replace `var' = subinstr(`var', "corp.,", " corporation ", .)
				* "limited" variations
				replace `var' = subinstr(`var', " ltd.", " limited", .)
				replace `var' = subinstr(`var', " ltd", " limited", .)
				replace `var' = subinstr(`var', " lt d", " limited ", .)
				replace `var' = subinstr(`var', " lt d", " limited ", .)
				replace `var' = subinstr(`var', " l td", " limited ", .)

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
				replace `var' = subinstr(`var', "()", "", .)
				* final trim and strip leading/trailing spaces/dots/commas
				replace `var' = strtrim(`var')
				replace `var' = ustrregexra(`var', "^[.,]+", "")
				replace `var' = ustrregexra(`var', "[.,]+$", "")
				replace `var' = ustrregexra(`var', "\bcompanyltd\b", "company limited", 1)
				replace `var' = subinstr(`var', "..,", "", .)
				replace `var' = subinstr(`var', ".., ", "", .)
				replace `var' = subinstr(`var', " .., ", "", .)
				 
			 }   // close the if !_rc
}   // close the foreach
		 
		 // sector 
		 replace sector = "construction" if sector == "construction "
		 replace sector = "industrial" if sector == "industry"
		 replace sector = "export and import" if sector == "export import"
		 replace sector = "services" if sector == "service"
		 replace sector = "industrial/production" if sector == "production"
		 
	// duplicates 
	     duplicates report name // 115 blank observations since those entries are in Burmese they could not be translated 
		 * comment: this is a considerable amount aorun 10% of the dataset 
		 
		 // generate a variable to keep track of the missing names 
		 gen missing_name = 1 if name == ""
		 replace missing_name = 0 if missing_name ==.
		 label var missing_name "Missing name (non translated Burmuse caracters)"
		 
		 gen datasource = "top-1000-taxpayer-companies-2013-2014"
		 label var datasource "Data source"
		 
		 rename number rank
		 destring rank, replace
		 

  * save dataset 
  save "output/top_1000_taxpayer_companies_2013_2014.dta", replace 
 
***************************************************************************************
    // 3. clean top_taxpayers_awarded_2018_2019
***************************************************************************************
		 * dataset 3:
		 * description:  
		 * (4 vars, 45 obs)
***************************************************************************************

 * import 
 import excel "data/top_taxpayers_awarded_2018_2019.xlsx", sheet("import") firstrow clear 
         
	// cleaning 
	     
		 rename*, lower
		 
		 foreach var of varlist taxcategories companies awardreceivers table {
					replace `var' = lower(`var')
				}
				
		 * rename 
		 rename taxcategories tax_type
		 rename companies name
		 rename awardreceivers name_person
		 rename table table_source
		 
		 label var name "Firm name"
		 label var name_person "Name of award receiver"
		 label var rank "Rank by tax type"
		 
		 * keep track of original names 
		 gen name_original = name 
		 label var name_original "Orginal name of firm"
		 
         	 	     // name 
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
				replace `var' = subinstr(`var', "​", "", .)    
				replace `var' = subinstr(`var', ",​", "", .) 
				replace `var' = subinstr(`var', "‌", "", .)    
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
				replace `var' = subinstr(`var', " co:", " company", .)
				replace `var' = subinstr(`var', " co: ", " company", .)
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
				replace `var' = subinstr(`var', "company,", "company", .)
				replace `var' = subinstr(`var', " company,", "company", .)
				replace `var' = subinstr(`var', " company, ", "company", .)
				replace `var' = subinstr(`var', "company, ", "company", .)
				replace `var' = subinstr(`var', "corp.,", " corporation ", .)
				* "limited" variations
				replace `var' = subinstr(`var', " ltd.", " limited", .)
				replace `var' = subinstr(`var', " ltd", " limited", .)
				replace `var' = subinstr(`var', " lt d", " limited ", .)
				replace `var' = subinstr(`var', " lt d", " limited ", .)
				replace `var' = subinstr(`var', " l td", " limited ", .)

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
				replace `var' = subinstr(`var', "()", "", .)
				* final trim and strip leading/trailing spaces/dots/commas
				replace `var' = strtrim(`var')
				replace `var' = ustrregexra(`var', "^[.,]+", "")
				replace `var' = ustrregexra(`var', "[.,]+$", "")
				replace `var' = ustrregexra(`var', "\bcompanyltd\b", "company limited", 1)
				replace `var' = subinstr(`var', "..,", "", .)
				replace `var' = subinstr(`var', ".., ", "", .)
				replace `var' = subinstr(`var', " .., ", "", .)
				 
			 }   // close the if !_rc
}   // close the foreach
         
		 
	// generate new variables 
		 * extract only the name part (everything before the comma)
		 gen clean_name = regexs(1) if regexm(name_person, "^(.+),")
		 replace clean_name = strtrim(clean_name)
		 	 
	     // new variable that extracts the position of the awarded person 
		  
		 gen position_award = ustrregexs(1) if ustrregexm(name_person, ",(.+)$")
		 replace position_award = strtrim(position_award)
		 label var position_award "Position of the name of the person awarded"

		 drop name_person
		 rename clean_name name_person
		 
		 label var name_person "Name of the officer from top taxpayer awarded firm"
		 	 
		 // counting how many times a firm was awarded
		 bysort name: gen times_awarded = _N
		 label var times_awarded "How many times a firm was awarded"
		 
		 // keep track of datasource
		 gen datasource = "top_taxpayers_awarded_2018_2019"
		 label var datasource "Data source"
		 
		 // keep track of local and foreign company 
		 gen local = 1 if table == "table 1: top local taxpayer companies for 2018-2019 ty" 
		 gen foreign = 1 if table == "table 2: top foreign taxpayer private companies for 2018-2019 ty"
		 replace local = 0 if local==.
		 replace foreign = 0 if foreign ==.
		 
		 label var local "Is a local firm awarded as top taxpayer 2018-19"
		 label var foreign "Is a foreign firm awarded as top taxpayer 2018-19"
		 label var datasource "Data source"
		 
		 // keep track of type of tax
		 gen commercial_tax = (tax_type == "commercial tax")
		 gen income_tax = (tax_type == "income tax") 
		 gen specific_goods_tax = (tax_type == "specific goods tax")
		 
		 label var commercial_tax "Commercial Tax Dummy - awarded"
		 label var income_tax "Income Tax Dummy - awarded" 
		 label var specific_goods_tax "Specific Goods Tax Dummy - awarded"
		 
		 // rank for awarded firms 
		 rename rank rank_award
		 label var rank_award "Rank of top taxpayer firm awarded 2018-19"
		 destring rank_award, replace 
		 
		 order rank_award name name_person position_award tax_type times_awarded local foreign
		 
		 gen name_org = name 
		 label variable name_org "Firm name original clean"
		 
	// check for duplicates 
		 duplicates list name // surplus
		 
	// merge vs top_taxpayers_all_2012_2019
		 
		 preserve 
		      keep name 
			  duplicates drop name, force 
			  
			  tempfile awarded_firms
			  save `awarded_firms'
			  
			  use "output/top_taxpayers_all_2012_2019.dta", clear 
			  duplicates drop name, force 
		 
			  merge 1:1 name using "`awarded_firms'" // there are matches, but better to do a fuzzy match vs DICA first 
		 restore 
		 
		      		// declare tempfile
					tempfile awarded_clean
					save `awarded_clean'
					
	// fuzzy match 
	     
		  // A. prepare master dataset - top taxpayers awarded for fuzzy match by name
			
			duplicates drop name, force // 38 non-duplicated observations / firms in total 

			keep name name_org				
			rename name name_master
			gen id_master = _n
			gen prefix = substr(ustrupper(strtrim(name_master)),1,3)

			* normalize names: strip legal suffixes, punctuation, extra spaces
			gen name_clean_master = lower(name_master)
			replace name_clean_master = subinstr(name_clean_master, ".", " ", .) // remove all dots first
			replace name_clean_master = regexr(name_clean_master, "\([^)]*\)", "") // remove anything in parentheses
			* remove company suffixes
			foreach word in "company" "limited" "ltd" "incorporated" "inc" "corp" "corporation" "enterprise" "enterprises" {
				replace name_clean_master = regexr(name_clean_master, "(?i)\b`word'\b", "")
			}

			* remove all remaining punctuation and compress spaces
			replace name_clean_master = regexr(name_clean_master, "[[:punct:]]", "")
			replace name_clean_master = regexr(name_clean_master, "\s+", " ")
			replace name_clean_master = trim(name_clean_master) // trim spaces

				// declare tempfile
				tempfile master_awarded
				save `master_awarded', replace
				display "✅ Master dataset saved with variables: " r(varlist)


    // B. prepare using dataset - DICA dataset 

 * use DICA dataset 
 use "output/dica_consolidated_fixed.dta", clear 

			keep name dica prior_dica prior_dica1
			duplicates drop name, force 
			rename name name_clean
			gen id_clean = _n
			gen prefix = substr(ustrupper(strtrim(name_clean)),1,3)

			* normalize names
			gen name_clean_dica = lower(name_clean)
			replace name_clean_dica = subinstr(name_clean_dica, ".", " ", .)
			replace name_clean_dica = regexr(name_clean_dica, "\([^)]*\)", "")
			* remove company suffixes
			foreach word in "company" "limited" "ltd" "incorporated" "inc" "corp" "corporation" "enterprise" "enterprises" {
				replace name_clean_dica = regexr(name_clean_dica, "(?i)\b`word'\b", "")
			}

			replace name_clean_dica = regexr(name_clean_dica, "[[:punct:]]", "")
			replace name_clean_dica = regexr(name_clean_dica, "\s+", " ")	
			replace name_clean_dica = trim(name_clean_dica) // trim spaces
			
				// declare tempfile
				tempfile clean3
				save `clean3', replace
				display "✅ Using dataset saved with variables: " r(varlist)

	// C. fuzzy match 
 
 * use top_taxpayers_all
 use `master_awarded', clear
 
            // fuzzy! 
			joinby prefix using `clean3'  
			    jarowinkler name_clean_master name_clean_dica, gen(jw_score)


			* keep only strong matches
			keep if jw_score >= 0.85
			order jw_score name_clean_master name_clean_dica
			sort id_master jw_score, stable
			
			// generate the maximum jw_score per id_master
			bysort id_master: egen max_jw = max(jw_score)
			gen best_match = (jw_score == max_jw) // mark the observation(s) that have that maximum score
			
			// flag second best group (next 5 best matches after best_match)
			bysort id_master (jw_score): gen rank = _n
			bysort id_master (jw_score): gen total_matches = _N

			// create reverse rank where 1 = best, 2 = second best, etc.
			gen rev_rank = total_matches - rank + 1	
			gen second_best_group = (rev_rank >= 2 & rev_rank <= 6) if rev_rank >= 2 // flag the next 5 best matches after the best one(s)
			// exactly 5 second best (or fewer if not enough matches)
			gen second_best_group_exact = (rev_rank >= 2 & rev_rank <= min(6, total_matches)) if rev_rank >= 2

              drop prefix id_clean max_jw second_best_group
		 
		 * keep best and relevant matches only
		 keep if (second_best_group_exact == 1 | missing(second_best_group_exact)) & rev_rank <= 3
		 keep if best_match
		 
		 replace name_master = name_clean if inlist(id_master, 3, 7, 25)
		 * comment: which need to be double checked? : id_master, 4, 18, 22, 29, 37, 38

	// search for them and replace them manually 
	     
		 replace dica = 129808918 if id_master == 29
		 replace dica = 148764948 if id_master == 22  

		 replace dica = . if inlist(id_master, 4, 18, 22, 37, 38)
		 
		 duplicates drop name_master, force 
		 
		 keep name_org name_clean_dica dica id_master
		 
	// merge back to awarded firms 
	
	     merge 1:m name_org using `awarded_clean'
		 
	/*     Result               Number of obs
    -----------------------------------------
    Not matched                             1
        from master                         0  (_merge==1)
        from using                          1  (_merge==2)
    Matched                                44  (_merge==3)
    ----------------------------------------- */
	     
		 replace dica = 112189319 if name == "co-operative bank" // the name in dica is cb bank pcl 
		 * Previously known as: CO-OPERATIVE BANK PUBLIC COMPANY LIMITED
		 
		 keep rank_award name dica name_person position_award tax_type times_awarded commercial_tax income_tax specific_goods_tax ///
		 local foreign table_source name_original datasource
		 order rank_award name dica name_person position_award tax_type times_awarded commercial_tax income_tax specific_goods_tax ///
		 local foreign table_source name_original datasource

		 gsort rank_award tax_type local foreign 
		 
 * save dataset 
  save "output/top_taxpayers_awarded_2018_2019.dta", replace 

	 
***************************************************************************************
    // 4. append / merge and clean the three top taxpayers datasets 
***************************************************************************************
 
    // compare: 
	     * dataset (1) top_taxpayers_all_2012_2019 & 
		 * dataset (2) top_1000_taxpayer_companies_2013_2014                              

 * use
 use "output/top_taxpayers_all_2012_2019.dta", clear 
    
	// clean data to be merged vs dataset 2 
         keep if year == 2014 // dataset (2) only has period 2014
		 keep if tax_income == 1 // dataset (2) only has top_taxpayers for tax income 
		 
		 sort rank
		 
		      // declare tempfile for merging vs dataset 2 
			  tempfile top1000_2014
			  save `top1000_2014'
			  
 * use 
 use "output/top_1000_taxpayer_companies_2013_2014.dta", clear 
       
    // clean data to be merged vs dataset 1
	     drop if missing_name == 1 // (116 observations deleted)

	// merge datasets 
	      
		  merge 1:m name using "`top1000_2014'" 
		  
	/* Result                  Number of obs
    -----------------------------------------
    Not matched                           756
        from master                       323  (_merge==1)
        from using                        433  (_merge==2)
    Matched                               567  (_merge==3)
    -----------------------------------------
       comment: practically speaking, the discrepancies come from the missing observations in dataset taxpayer_companies_2013_2014
	            and also from changes in com[any names in taxpayers_all_2012_2019. 
				this makes Dataset 1 sufficiently reliable to justify dismissing Dataset 2 */

    
	// combine MC firms vs awarded firms  
*************************************************************************************** 				
	// merge agenda  
	     * dataset (1) top_taxpayers_all_2012_2019 & 
		 * dataset (3) top_taxpayers_awarded_2018_2019
		 * dataset MC firms 
		 
 * use MC firms 
 use "output/mc_firms_full.dta", clear 
 
         keep name dica mc_firm_type source_dataset link_junta mc_firm militaryleaderconnection link ownedby
		 
		 preserve 
		      keep if dica == .
			  // declare tempfile
			  tempfile mc_nodica
			  save `mc_nodica'	  
		 restore 
		 
		 preserve 
		      drop if dica == . 
			  // declare tempfile
			  tempfile mc_dica
			  save `mc_dica'
		 restore 

 * use awarded firms 
 use "output/top_taxpayers_awarded_2018_2019.dta", clear
 
         keep rank_award name dica name_person position_award tax_type times_awarded commercial_tax income_tax  ///
		 specific_goods_tax local foreign datasource
		 
		 preserve 
		      keep if dica == .
			  // declare tempfile
			  tempfile award_nodica
			  save `award_nodica'	  
		 restore 
		 
		 preserve 
		      drop if dica == . 
			  // declare tempfile
			  tempfile award_dica
			  save `award_dica'
		 restore 


		 // merge 1: firms with DICA numbers (merge by dica)
 
 use `mc_dica', clear // mc firms with dica number 
	     merge 1:m dica using `award_dica'
		 gen merge_dica = _merge
		      // declare tempfile
			  tempfile merged_dica
			  save `merged_dica'

         // merge 2: firms without DICA numbers (merge by name)
		 
 use `mc_nodica', clear // mc firms with no dica number 
		 merge 1:1 name using `award_nodica'
		 gen merge_dica = _merge
			  // declare tempfile
			  tempfile merged_nodica
			  save `merged_nodica'

         // combine both merged datasets
 use `merged_dica', clear
 append using `merged_nodica'

         // label the merge results
		 label define merge_lbl 1 "MC only" 2 "Awarded only" 3 "Matched"
		 label values merge_dica merge_lbl

         * check merge results
         tab merge_dica

         * create a combined identifier to see match quality
		 gen matched = (merge_dica == 3)		 
		 label var matched "Count matches" 
		 tab matched
 
		 // create a tempfile with the list of firms MC and awarded to merge 

		 tab name merge_dica if dica == . // how many firms with no dica 
		 drop _merge 

		 order name dica rank_award tax_type mc_firm_type merge_dica
	 
		 
		      // declare tempfile
			  
			  duplicates report dica
              duplicates list dica
			  
			  tempfile mc_awarded
			  save `mc_awarded'
			  // both MC firms and awarded firms together 
    
	// merge MC and awarded firms vs toptaxpayers 2012-19
*************************************************************************************

 * use top taxpayer
 use "output/top_taxpayers_all_2012_2019.dta", clear
              
			  // create a tempfile with the firms with no dica number   
			  preserve 
				  keep if dica ==.
				  // declare tempfile 
				  tempfile nodica_top
				  save `nodica_top'
			  restore 

		 keep name dica
		 
		 duplicates drop name, force
		 drop if dica == .
		 
    // merge top taxpayers vs mc_awarded, by dica 
         merge 1:m dica using "`mc_awarded'"
		 
		 /*  Result                      Number of obs
    -----------------------------------------
    Not matched                         3,261
        from master                     3,142  (_merge==1)
        from using                        119  (_merge==2)
    Matched                                46  (_merge==3)
    -----------------------------------------
	comment: after revising the non-matched names of firms from merge2, indeed, there are no further matches 
	         therefore, the observations from merge 2 can be dropped */
		 
		 drop if _merge == 2
		 tab _merge
		 tab merge_dica
		 
		 duplicates list name // keep the duplicates in a tempfile for the future merge 
		 duplicates list dica // same as name (coming from mc_awarded)
		 
		 * tag duplicates 
		 duplicates tag name, gen(dup_tag)
		 drop _merge 

		 preserve 
		      
			  keep if dup_tag!=0
			  drop dup_tag
			  tempfile add
			  save `add'
			  
			  * [REDACTED]
		 
		 restore 
		 
		 drop if dup_tag!=0
		 drop dup_tag
		 
		 merge 1:m dica using "output/top_taxpayers_all_2012_2019.dta"
		 
		 /* Result             Number of obs
    -----------------------------------------
    Not matched                           995
        from master                         0  (_merge==1)
        from using                        995  (_merge==2)
    Matched                            11,205  (_merge==3)
    -----------------------------------------    */
         
		 drop _merge matched
		 
		 merge m:1 dica using "`unique_dica1'", nogen
		 merge m:1 dica using "`unique_dica2'", nogen
		 merge m:1 dica using "`unique_dica3'", nogen
		 
		 //append using "`add'" // add the duplicates
		 
		 sort name 

	// last cleaning to harmonize
	     
		 drop matched mc_firm
 
		 * create mcfirm dummy: 1 if MC firm, 0 otherwise and awarded firm dummy: 1 if awarded, 0 otherwise
		 gen mc_firm = (merge_dica == 1 | merge_dica == 3)
		 gen awardedfirm = (merge_dica == 2 | merge_dica == 3)
		 
		 * create a dummy for isforeign
		 replace isforeign = "no data" if isforeign == ""
		 generate isforeign_dummy = 1 if isforeign == "true"
		 replace isforeign_dummy = 0 if isforeign == "false" 
		 
		 label variable mc_firm "MC firm (MC only or Matched)"
		 label variable awardedfirm "Awarded firm (Awarded only or Matched)"
		 label var isforeign "Is foreign firm - DICA dataset"
		 label var isforeign_dummy "Is foreign firm dummy - DICA dataset"

		 tab merge_dica mc_firm, miss
		 tab merge_dica awardedfirm, miss
		 
		 foreach var in commercial_tax income_tax local foreign times_awarded specific_goods_tax {
              replace `var' = 0 if `var' == .
                       }
		 
		 drop merge_dica 
		 			 
		 count if awardedfirm==1 & mc_firm==1
		 tab name if awardedfirm==1 & mc_firm==1 // 3 firms 
		 
		 
	// clean last time the names of firms (that personal names) that did not match with the DICA dataset 
	     
		 * there are honorific mentions and suffixes that need to be extracted from names
 
	// create a new variable extracting the honorific titles 
		 
		 // create honorific 
		 // create honorific 
		 gen honorific_eng = "" 
		 replace honorific_eng = "Doctor" if regexm(name, "^dr\.?( |$)")
		 replace honorific_eng = "Mister" if regexm(name, "^u ")
		 replace honorific_eng = "Madam" if regexm(name, "^daw( |$)")
		 replace honorific_eng = "Miss" if regexm(name, "^ma\.? |^ma |^ma$")
		 replace honorific_eng = "Young man" if regexm(name, "^mg( |$)")
		 replace honorific_eng = "Young man" if regexm(name, "^maung( |$)")
		 replace honorific_eng = "Teacher" if regexm(name, "^ajja(y)?( |$)")
		 replace honorific_eng = "None" if honorific_eng == ""
		 
		 replace honorific_eng = "None" if name == "ma chan kha company limited"
		 replace honorific_eng = "None" if name == "ma har lin htet trading company limited"
		 
		 label var honorific_eng "Prefixes or honorific names in the dataset"
		 
		 /*
		 // replace name 
		 replace name = ustrtrim(regexr(name, "(^| )dr\.?( |$)", " "))
		 replace name = ustrtrim(regexr(name, "(^u )|(\bu )", " "))
		 replace name = ustrtrim(regexr(name, "(^| )daw( |$)", " "))
		 replace name = ustrtrim(regexr(name, "(^ma )|(^ma\. )|(\bma )", " "))
		 replace name = ustrtrim(regexr(name, "(^| )mg( |$)", " ")) 
		 replace name = ustrtrim(regexr(name, "(^| )maung( |$)", " "))
		 replace name = ustrtrim(regexr(name, "(^| )ajja(y)?( |$)", " "))
		 replace name = trim(itrim(name))

*/
		 
         order rank name honorific_eng dica prior_dica  fiscal_period year tax_commercial count_taxcommercial tax_income  count_taxincome  ///
					 times_toptaxpayer sector detailtypeofbusiness amount_taxpaid amount_taxpaid_org tax_bin bin_code sector_id reg_year name_org ///
					 totalshares holding_name mc_firm mc_firm_type source_dataset militaryleaderconnection link link_junta ///
					 ownedby datasource awardedfirm rank_award tax_type position_award position_award name_person ///
					 commercial_tax income_tax specific_goods_tax local foreign 
					 
  * save dataset 
  save "output/top_taxpayers_2012_2019_full.dta", replace 
 
  exit

* Section 5 (figures and descriptive analysis) is not part of this repository.

/******************************************************************************
 End of dofile
******************************************************************************/


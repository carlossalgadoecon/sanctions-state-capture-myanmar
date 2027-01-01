/***************************************************************************************
 Project:    Sanctions and State Capture in Myanmar Tax Administration
 Created:    May 2026 | Last update: May 2026
 Code:       5_1_opensanctions_import
 Purpose:    Import and clean OpenSanctions Myanmar entities. Coalesces cross-source
             name duplicates, assigns topic dummies, builds person matching variables.
 Input:      data/open-sanctions/opensanctions_myanmar_all.csv
 Output:     output/opensanctions_myanmar.dta
             665 entities — cleaned, labelled, unique on id, name-duplicates coalesced
***************************************************************************************/ 


	clear all
	set more off

	global data   "data/open-sanctions"
	global output "output"
	global temp   "temp"
	cap mkdir "$temp"
	
	* Logging
	global logs "logs"
	cap mkdir "$logs"
	log using "$logs/5_1_opensanctions_import.txt", text replace



/***************************************************************************************
 PROGRAM: clean_name_var
 Applied to name, name_clean, aliases. Normalises unicode, removes special characters,
 standardises company terms, inverts LASTNAME, FIRSTNAME format.
***************************************************************************************/ 
  
	capture program drop clean_name_var
	program define clean_name_var
		args var
		capture confirm string variable `var'
		if _rc exit

		* unicode normalisation + whitespace
		replace `var' = ustrnormalize(`var', "nfc")
		replace `var' = ustrregexra(`var', "\s", " ")
		replace `var' = lower(`var')

		* remove zero-width and non-breaking spaces
		replace `var' = subinstr(`var', char(8203), "", .)
		replace `var' = subinstr(`var', char(8204), "", .)
		replace `var' = subinstr(`var', char(160),  " ", .)

		* remove special characters
		replace `var' = ustrregexra(`var', "[@#\$%*]", "")
		replace `var' = subinstr(`var', char(34), "", .)
		replace `var' = subinstr(`var', "'", "", .)
		replace `var' = subinstr(`var', "??", "", .)
		replace `var' = subinstr(`var', "^1", "", .)

		* accented characters
		replace `var' = subinstr(`var', "ä", "a", .)
		replace `var' = subinstr(`var', "ü", "u", .)
		replace `var' = subinstr(`var', "ö", "o", .)
		replace `var' = subinstr(`var', "á", "a", .)
		replace `var' = subinstr(`var', "é", "e", .)
		replace `var' = subinstr(`var', "í", "i", .)
		replace `var' = subinstr(`var', "ó", "o", .)
		replace `var' = subinstr(`var', "ú", "u", .)
		replace `var' = subinstr(`var', "ñ", "n", .)

		* punctuation
		replace `var' = subinstr(`var', "(", " (", .)
		replace `var' = subinstr(`var', ")", ") ", .)
		replace `var' = subinstr(`var', " ,", ",", .)
		replace `var' = subinstr(`var', "()", "", .)
		replace `var' = subinstr(`var', " .", "", .)

		* & → and
		replace `var' = subinstr(`var', " & ", " and ", .)
		replace `var' = subinstr(`var', "& ",  " and ", .)
		replace `var' = subinstr(`var', " &",  " and ", .)
		replace `var' = subinstr(`var', "&",   " and ", .)

		* company term standardisation
		replace `var' = subinstr(`var', " co.,ltd",        " company limited", .)
		replace `var' = subinstr(`var', " co., ltd",       " company limited", .)
		replace `var' = subinstr(`var', " co, ltd",        " company limited", .)
		replace `var' = subinstr(`var', " co. ltd",        " company limited", .)
		replace `var' = subinstr(`var', " co.ltd",         " company limited", .)
		replace `var' = subinstr(`var', " co,ltd",         " company limited", .)
		replace `var' = subinstr(`var', "company, limited", " company limited", .)
		replace `var' = subinstr(`var', "companyltd",      " company limited", .)
		replace `var' = ustrregexra(`var', "\bcompanyltd\b", "company limited", 1)
		replace `var' = subinstr(`var', " company*",       " company", .)
		replace `var' = subinstr(`var', " limited*",       " limited", .)
		replace `var' = subinstr(`var', " co.",            " company", .)
		replace `var' = subinstr(`var', " co,",            " company", .)
		replace `var' = subinstr(`var', " co ",            " company ", .)
		replace `var' = subinstr(`var', " ltd.",           " limited", .)
		replace `var' = subinstr(`var', " ltd",            " limited", .)
		replace `var' = subinstr(`var', " lt d",           " limited", .)
		replace `var' = subinstr(`var', " l td",           " limited", .)
		replace `var' = ustrregexra(`var', "\binc\b",      "incorporated")
		replace `var' = subinstr(`var', " pte ",           " private ", .)
		replace `var' = subinstr(`var', " pvt ",           " private ", .)
		replace `var' = subinstr(`var', "pte.",            " private", .)
		replace `var' = subinstr(`var', " int'l ",         " international ", .)
		replace `var' = ustrregexra(`var', "\bint\b",      "international")
		replace `var' = subinstr(`var', " corp.",          " corporation", .)
		replace `var' = subinstr(`var', " corp,",          " corporation", .)

		* LASTNAME, FIRSTNAME inversion (e.g. "oo, saw min min" → "saw min min oo")
		replace `var' = ustrregexra(`var', "^([a-z]+), ([a-z].+)$", "$2 $1")

		* final normalisation
		replace `var' = strtrim(stritrim(`var'))
		replace `var' = ustrregexra(`var', "^[.,]+", "")
		replace `var' = ustrregexra(`var', "[.,]+$", "")
		replace `var' = subinstr(`var', "  ", " ", .)
		replace `var' = subinstr(`var', "  ", " ", .)
	end


/***************************************************************************************
 PROGRAM: process_dataset
 Core cleaning applied to each source dataset. Handles: NaN replacement, string
 lowercasing, name cleaning, birth date parsing, date conversion, identifier
 extraction (DICA number, passport, NRC), topic dummies, position-based flags,
 and person matching variables (os_id_merge, os_person_uid, os_nationality_iso3).
***************************************************************************************/

capture program drop process_dataset
program define process_dataset
    args src_flag

    * replace Python NaN strings
    foreach v of varlist _all {
        capture confirm string variable `v'
        if !_rc replace `v' = "" if `v' == "nan" | `v' == "NaN"
    }

    * preserve originals before cleaning
    gen name_original    = name
    gen aliases_original = aliases
    capture confirm variable nationality
    if !_rc gen nationality_original = nationality
    else {
        capture confirm variable countries
        if !_rc gen nationality_original = countries
        else gen nationality_original = ""
    }

    * lowercase
    foreach v in name aliases dataset {
        capture replace `v' = lower(`v') if !missing(`v')
    }
    foreach v in topics nationality country_code position {
        capture replace `v' = lower(`v') if !missing(`v')
    }
    capture confirm variable countries
    if !_rc {
        rename countries country_code
        replace country_code = lower(country_code) if !missing(country_code)
    }

    /* topics: myanmar_all has a topics column; if absent (all_countries) build from program_ids */
    capture confirm variable topics
    if _rc {
        capture confirm variable program_ids
        if !_rc {
            gen topics = lower(program_ids) if !missing(program_ids)
            replace topics = "" if missing(topics)
        }
        else gen topics = ""
    }
    cap drop program_ids

    /* position: clean newlines and whitespace */
    capture confirm variable position
    if _rc gen position = ""
    else {
        replace position = subinstr(position, "\n",  " ", .)
        replace position = subinstr(position, char(10), " ", .)
        replace position = strtrim(stritrim(position)) if !missing(position)
    }

    /* addresses: clean separators and Myanmar abbreviations */
    capture confirm variable addresses
    if _rc gen addresses = ""
    else {
        replace addresses = lower(addresses) if !missing(addresses)
        replace addresses = subinstr(addresses, char(10), ";", .)
        replace addresses = subinstr(addresses, "\n", ";", .)
        replace addresses = ustrregexra(addresses, ";+", ";")
        replace addresses = subinstr(addresses, " & ", " and ", .)
        replace addresses = subinstr(addresses, "&", " and ", .)
        replace addresses = subinstr(addresses, " tsp",  " township", .)
        replace addresses = subinstr(addresses, " tsp.", " township", .)
        replace addresses = subinstr(addresses, " st.",  " street", .)
        replace addresses = subinstr(addresses, " rd.",  " road", .)
        replace addresses = subinstr(addresses, " no.",  " no ", .)
        replace addresses = strtrim(stritrim(addresses))
        replace addresses = ustrregexra(addresses, " +", " ")
        replace addresses = "" if addresses == "nan" | addresses == "NaN"
    }

    * apply name cleaning
    clean_name_var name
    clean_name_var aliases
    replace aliases = subinstr(aliases, "; ;", ";", .)
    replace aliases = strtrim(aliases)

    /* name_clean: cleaned name minus honorifics, ranks, retired suffix — used as DICA merge key.
       Myanmar honorifics (u/daw/ko) stripped only if result retains >= 2 words.
       Western titles (dr, gen, col, mr, ms etc.) stripped directly.
       If over-stripping produces < 3 chars the original is restored. */
    capture confirm variable name_clean
    if _rc gen name_clean = name
    clean_name_var name_clean
    gen _nc_temp = name_clean
    replace name_clean = ustrregexra(name_clean, ///
        "^(dr\.?\s+|gen\.?\s+|lt\.?\s*gen\.?\s+|maj\.?\s*gen\.?\s+|" + ///
        "brig\.?\s*gen\.?\s+|col\.?\s+|capt\.?\s+|mr\.?\s+|ms\.?\s+|mrs\.?\s+)", "")
    replace name_clean = ustrregexra(name_clean, "^u ", "") ///
        if ustrwordcount(ustrregexra(name_clean, "^u ", "")) >= 2
    replace name_clean = ustrregexra(name_clean, "^daw ", "") ///
        if ustrwordcount(ustrregexra(name_clean, "^daw ", "")) >= 2
    replace name_clean = ustrregexra(name_clean, "^ko ", "") ///
        if ustrwordcount(ustrregexra(name_clean, "^ko ", "")) >= 2
    replace name_clean = ustrregexra(name_clean, "\s+(rtd|ret|retired)\.?$", "")
    replace name_clean = strtrim(name_clean)
    replace name_clean = _nc_temp if length(name_clean) < 3
    drop _nc_temp

    /* birth date: raw string → birth_year (integer) + birth_date (Stata date when full YYYY-MM-DD) */
    capture confirm variable birth_date
    if !_rc {
        rename birth_date birth_date_raw
        gen birth_year = real(ustrregexs(0)) if ustrregexm(birth_date_raw, "[0-9]{4}")
        gen _bd_str    = ustrregexs(0)       if ustrregexm(birth_date_raw, "[0-9]{4}-[0-9]{2}-[0-9]{2}")
        gen birth_date = date(_bd_str, "YMD") if !missing(_bd_str)
        format birth_date %td
        drop _bd_str
    }

    * date variables: ISO8601 timestamps → Stata dates
    gen first_seen_date = date(substr(first_seen, 1, 10), "YMD")
    gen last_seen_date  = date(substr(last_seen,  1, 10), "YMD")
    format first_seen_date last_seen_date %td
    drop first_seen last_seen

    capture confirm variable access_date
    if !_rc {
        gen access_date_d = date(access_date, "YMD")
        format access_date_d %td
        drop access_date
    }
    else gen access_date_d = .

    * last_change: not present in the current Myanmar extract
    cap drop last_change

    /* identifiers: preserve original string, then extract DICA number (9 digits)
       and passport number (1-2 letter prefix + 6-9 digits) */
    capture confirm variable identifiers
    if !_rc {
        gen identifiers_original = identifiers
        drop identifiers
    }
    else gen identifiers_original = ""

    gen dica_number     = ustrregexs(0) if ustrregexm(identifiers_original, "\b[0-9]{9}\b")
    gen passport_number = ustrregexs(0) if ustrregexm(lower(identifiers_original), "\b[a-z]{1,2}[0-9]{6,9}\b")
    /* PERSON MATCHING VARIABLES 
       os_id_merge:       last 3 digits of Myanmar NRC — matches id_merge in DICA
                          (DICA stores only the last 3 digits of the NRC).
                          Strategy: take the first identifier (before ";"), reverse the
                          string, extract the last digit run of 4+ chars, take its last 3.
       os_person_uid:     name_clean + "_" + os_id_merge — Tier 1 match key.
       os_nationality_iso3: ISO2 → ISO3 conversion for matching officer_nationality.   */

    /* THREE-VARIABLE IDENTIFIER SPLIT
       id_passport = first passport token ([a-z]{1,2}[0-9]{6,9})
       id_national = first non-passport token (NRC or equivalent)
       os_id_merge = last 3 digits of id_national — matches id_merge in DICA */

    gen id_passport = ""
    gen id_national = ""
    gen _ids_temp   = lower(identifiers_original)
    gen _found_pass = 0
    gen _found_nat  = 0
    forvalues k = 1/8 {
        gen _seg`k'     = strtrim(substr(_ids_temp, 1, cond(strpos(_ids_temp,";")>0, strpos(_ids_temp,";")-1, length(_ids_temp))))
        gen _is_pass`k' = ustrregexm(_seg`k', "^[a-z]{1,2}[0-9]{6,9}$")
        replace id_passport = _seg`k' if _found_pass==0 & _is_pass`k'==1 & _seg`k'!=""
        replace _found_pass = 1        if _found_pass==0 & _is_pass`k'==1 & _seg`k'!=""
        replace id_national = _seg`k' if _found_nat==0  & _is_pass`k'==0 & _seg`k'!=""
        replace _found_nat  = 1        if _found_nat==0  & _is_pass`k'==0 & _seg`k'!=""
        replace _ids_temp   = strtrim(substr(_ids_temp, cond(strpos(_ids_temp,";")>0, strpos(_ids_temp,";")+1, length(_ids_temp)+1), .))
        drop _seg`k' _is_pass`k'
    }
    drop _ids_temp _found_pass _found_nat

    gen _id_nospace = ustrregexra(id_national, " ", "")
    gen _digits_rev = ustrreverse(_id_nospace)
    gen _digits2    = ustrreverse(ustrregexs(0)) if ustrregexm(_digits_rev, "[0-9]{4,}")
    gen _digits     = ustrregexs(0) if ustrregexm(_id_nospace, "[0-9]{4,}")
    gen _best       = _digits2 if !missing(_digits2)
    replace _best   = _digits  if missing(_best)
    gen os_id_merge = substr(_best, -3, 3) if !missing(_best) & length(_best) >= 3
    drop _id_nospace _digits _digits_rev _digits2 _best
    label var id_passport "First passport identifier extracted from identifiers_original"
    label var id_national "First national ID (NRC) extracted from identifiers_original"
    label var os_id_merge "Last 3 digits of id_national — matches id_merge in mc_levels_final"

    gen identifier_flag = 0
    replace identifier_flag = 1 if id_national != "" & !missing(id_national)
    replace identifier_flag = 2 if id_passport != "" & !missing(id_passport)
    replace identifier_flag = 3 if identifier_flag==1 & id_passport!="" & !missing(id_passport)
    label var identifier_flag "0=none 1=ID only 2=IDs"

    gen os_nationality_iso3 = ""
    replace os_nationality_iso3 = "MMR" if nationality == "mm"
    replace os_nationality_iso3 = "THA" if nationality == "th"
    replace os_nationality_iso3 = "CHN" if nationality == "cn"
    replace os_nationality_iso3 = "SGP" if nationality == "sg"
    replace os_nationality_iso3 = "KOR" if nationality == "kr"
    replace os_nationality_iso3 = "JPN" if nationality == "jp"
    replace os_nationality_iso3 = "IND" if nationality == "in"
    replace os_nationality_iso3 = "KHM" if nationality == "kh"
    replace os_nationality_iso3 = "PRK" if nationality == "kp"
    replace os_nationality_iso3 = "USA" if nationality == "us"
    replace os_nationality_iso3 = "GBR" if nationality == "gb"
    replace os_nationality_iso3 = "AUS" if nationality == "au"
    replace os_nationality_iso3 = "FRA" if nationality == "fr"
    replace os_nationality_iso3 = "DEU" if nationality == "de"
    replace os_nationality_iso3 = "RUS" if nationality == "ru"
    label var os_nationality_iso3 "Nationality ISO3 — matches officer_nationality in mc_levels_final"

    gen os_name_word_count = ustrwordcount(name_clean)
    label var os_name_word_count "Word count of name_clean (1-2 words = ambiguous for matching)"

    gen os_person_uid = name_clean + "_" + os_id_merge if !missing(os_id_merge) & os_id_merge != ""
    label var os_person_uid "Tier 1 match key: name_clean + os_id_merge"

    /* POSITION-BASED FLAGS 
       Some OS persons have topics = "sanction" only, with no mil/pep tag.
       os_position_mil and os_position_pep are detected from the free-text position field
       and used below to upgrade os_mil and os_pep for those persons.
       os_tatmadaw is a stricter subset of os_position_mil (confirmed Tatmadaw members). */

    gen os_position_mil = 0
    replace os_position_mil = 1 if strpos(position, "tatmadaw")                   > 0
    replace os_position_mil = 1 if strpos(position, "myanmar armed forces")       > 0
    replace os_position_mil = 1 if strpos(position, "armed forces of myanmar")    > 0
    replace os_position_mil = 1 if strpos(position, "light infantry")             > 0
    replace os_position_mil = 1 if strpos(position, "light infantry division")    > 0
    replace os_position_mil = 1 if strpos(position, "infantry battalion")         > 0
    replace os_position_mil = 1 if strpos(position, "border guard")               > 0
    replace os_position_mil = 1 if strpos(position, "bureau of special operations") > 0
    replace os_position_mil = 1 if strpos(position, "regional military")          > 0
    replace os_position_mil = 1 if strpos(position, "commander-in-chief")         > 0
    replace os_position_mil = 1 if strpos(position, "commander of the")           > 0
    replace os_position_mil = 1 if strpos(position, "myanmar navy")               > 0
    replace os_position_mil = 1 if strpos(position, "myanmar air force")          > 0
    replace os_position_mil = 1 if strpos(position, "myanmar army")               > 0
    label var os_position_mil "1 = military position detected from position field"

    gen os_tatmadaw = 0
    replace os_tatmadaw = 1 if strpos(position, "tatmadaw")                   > 0
    replace os_tatmadaw = 1 if strpos(position, "myanmar armed forces")       > 0
    replace os_tatmadaw = 1 if strpos(position, "armed forces of myanmar")    > 0
    replace os_tatmadaw = 1 if strpos(position, "member of the myanmar armed") > 0
    label var os_tatmadaw "1 = confirmed Tatmadaw member from position field"

    gen os_position_pep = 0
    replace os_position_pep = 1 if strpos(position, "minister")                    > 0
    replace os_position_pep = 1 if strpos(position, "president")                   > 0
    replace os_position_pep = 1 if strpos(position, "prime minister")              > 0
    replace os_position_pep = 1 if strpos(position, "speaker")                     > 0
    replace os_position_pep = 1 if strpos(position, "ambassador")                  > 0
    replace os_position_pep = 1 if strpos(position, "chief minister")              > 0
    replace os_position_pep = 1 if strpos(position, "member of the house")         > 0
    replace os_position_pep = 1 if strpos(position, "state administration council") > 0
    replace os_position_pep = 1 if strpos(position, "union election commission")   > 0
    replace os_position_pep = 1 if strpos(position, "governor")                    > 0
    replace os_position_pep = 1 if strpos(position, "attorney general")            > 0
    replace os_position_pep = 1 if strpos(position, "chief justice")               > 0
    replace os_position_pep = 1 if strpos(position, "permanent representative")    > 0
    replace os_position_pep = 1 if strpos(position, "conseil d") > 0 & strpos(position, "administration") > 0
    label var os_position_pep "1 = PEP position detected from position field"

    * multi-country flag
    local _cvar = ""
    capture confirm variable nationality
    if !_rc local _cvar "nationality"
    capture confirm variable country_code
    if !_rc local _cvar "country_code"
    if "`_cvar'" != "" {
        gen multi_country     = (strpos(`_cvar', ";") > 0)
        gen country_secondary = substr(`_cvar', strpos(`_cvar', ";")+1, .) if multi_country == 1
    }
    else {
        gen multi_country     = 0
        gen country_secondary = ""
    }
	
	 

    /*  TOPIC DUMMIES 
       v3 topics field contains semantic tags only: "sanction", "role.pep", "role.pol",
       "debarment", "poi", "mil", "corp.disqual", "role.rca", "export.control" etc.
       Program codes (ca-sema, eu-mmr etc.) are in the dataset column, not topics.
       os_myanmar_sanction and os_n_myanmar_lists are built from the dataset column below.

       os_sanction uses a regex to match the standalone "sanction" tag exactly, avoiding
       false negatives for entities whose topics also contain "sanction.counter". */

    gen os_sanction = 0
    replace os_sanction = 1 if ustrregexm(topics, "(^|; )sanction(;|$)") == 1
    replace os_sanction = 1 if strpos(topics, "sanction.linked") > 0
    gen os_sanction_cnt  = (strpos(topics, "sanction.counter")  > 0)

    /* os_mil: "mil" tag absent in this extract — detect from name or position instead */
    gen os_mil = 0
    replace os_mil = 1 if strpos(topics, "mil")                        > 0
    replace os_mil = 1 if strpos(lower(name), "light infantry division") > 0
    replace os_mil = 1 if strpos(lower(name), "armed forces")           > 0
    replace os_mil = 1 if strpos(lower(name), "military")               > 0

    gen os_pep       = (strpos(topics, "pep")      > 0)
    gen os_politician = (strpos(topics, "role.pol") > 0)

    * upgrade os_mil and os_pep using position evidence (see position flags above)
    replace os_mil = 1 if os_position_mil == 1
    replace os_pep = 1 if os_position_pep == 1

    gen os_debarment   = (strpos(topics, "debarment")    > 0)
    gen os_export_ctrl = (strpos(topics, "export.control") > 0)
    gen os_narcotics   = (strpos(topics, "narcotics")     > 0)
    gen os_terrorism   = (strpos(topics, "terrorism")     > 0)
    gen os_poi         = (strpos(topics, "poi")           > 0)
    gen os_rca         = (strpos(topics, "role.rca")      > 0)
    gen os_corp_disqual = (strpos(topics, "corp.disqual") > 0)

    /* MYANMAR SANCTIONS PROGRAMS (from dataset column) 
       os_myanmar_sanction = 1 if listed on any of the six Myanmar-specific programs.
       os_n_myanmar_lists  = count of programs (0-6); higher = more broadly targeted.
       Programs: Canada SEMA | UK FCDO | EU FSF | US OFAC SDN | Australia DFAT | SECO */

    gen os_myanmar_sanction = 0
    replace os_myanmar_sanction = 1 if strpos(dataset, "ca_dfatd_sema_sanctions") > 0
    replace os_myanmar_sanction = 1 if strpos(dataset, "gb_fcdo_sanctions")       > 0
    replace os_myanmar_sanction = 1 if strpos(dataset, "eu_fsf")                  > 0
    replace os_myanmar_sanction = 1 if strpos(dataset, "us_ofac_sdn")             > 0
    replace os_myanmar_sanction = 1 if strpos(dataset, "au_dfat_sanctions")       > 0
    replace os_myanmar_sanction = 1 if strpos(dataset, "seco_sanctions")          > 0

    gen os_n_myanmar_lists = 0
    replace os_n_myanmar_lists = os_n_myanmar_lists + 1 if strpos(dataset, "ca_dfatd_sema_sanctions") > 0
    replace os_n_myanmar_lists = os_n_myanmar_lists + 1 if strpos(dataset, "gb_fcdo_sanctions")       > 0
    replace os_n_myanmar_lists = os_n_myanmar_lists + 1 if strpos(dataset, "eu_fsf")                  > 0
    replace os_n_myanmar_lists = os_n_myanmar_lists + 1 if strpos(dataset, "us_ofac_sdn")             > 0
    replace os_n_myanmar_lists = os_n_myanmar_lists + 1 if strpos(dataset, "au_dfat_sanctions")       > 0
    replace os_n_myanmar_lists = os_n_myanmar_lists + 1 if strpos(dataset, "seco_sanctions")          > 0

    * schema dummies
    gen os_is_person  = (schema == "person" | schema == "Person")
    gen os_is_company = inlist(schema, "company", "legalentity", "organization", "publicbody", "Company", "LegalEntity", ///
                                       "Organization", "PublicBody")
    replace schema = lower(schema)

    * drop unneeded columns
    cap drop phones emails sanctions countries target
    capture confirm variable citizenship
    if !_rc {
        capture confirm variable nationality
        if !_rc replace nationality = citizenship if missing(nationality) | nationality == ""
        cap drop citizenship
    }
    capture confirm variable country
    if !_rc {
        capture confirm variable country_code
        if _rc rename country country_code
        else {
            replace country_code = country if missing(country_code) | country_code == ""
            drop country
        }
    }

end


/***************************************************************************************
 IMPORT: opensanctions_myanmar_all.csv 
 Produced by get_opensanctions_myanmar_v3.py from entities.ftm.json (May 2026).
 Contains 802 entities after schema filter: Person, Company, LegalEntity, Organization, PublicBody. topics correctly 
 extracted from properties field.
***************************************************************************************/

import delimited "$data/opensanctions_myanmar_all.csv", ///
    varnames(1) encoding(utf-8) bindquote(strict) maxquotedrows(unlimited) clear

* Force mostly-missing columns back to string (Stata reads them as numeric)
foreach v in name name_clean aliases topics birth_date nationality country ///
             citizenship position program_ids identifiers addresses dataset ///
             first_seen last_seen last_change source_url access_date mm_match_via {
    capture confirm numeric variable `v'
    if !_rc {
        tostring `v', replace force
        replace `v' = "" if `v' == "."
    }
}

* drop non-entity schemas and non-target records
drop if !inlist(schema, "Person","Company","LegalEntity","Organization","PublicBody")
capture confirm numeric variable target
if !_rc {
    drop if target == 0
}
else {
    capture confirm string variable target
    if !_rc drop if lower(target) == "false"
}

process_dataset 2

* deduplicate on id
duplicates drop id, force

* Manual name corrections: OS name differs from DICA registered name
* Burma Brewery was renamed Myanmar Brewery — standardize to current DICA name
replace name       = "myanmar brewery limited" if name       == "burma brewery limited"
replace name_clean = "myanmar brewery limited" if name_clean == "burma brewery limited"


/***************************************************************************************
 NAME-BASED COALESCING
 23 duplicate name_clean groups identified across 802 entities, falling into:

 MERGE: same person, two OpenSanctions source IDs. e.g. Wikidata PEP entry + NK- sanctions entry for the same individual.
   Fix: coalesce all fields, keep the richer row (NRC > birth date > position > nationality), drop the weaker. 
   No information is lost — flags are unioned before dropping.

 KEEP BOTH : different people, birth years differ by > 2 years. e.g. * [REDACTED].

 KEEP BOTH : different Wikidata persons sharing a common name. e.g. * [REDACTED].
***************************************************************************************/

* Step 1: flag duplicates and initialise dup_type
duplicates tag name_clean, gen(_name_dup)
gen dup_type = 0
label var dup_type "0=unique 1=coalesced 2=kept(diff person) 3=expanded(alt NRC) "

* Step 2: identify weak rows (debarment-only, no birth date, no nationality)
gen _is_weak = (_name_dup > 0) & ///
    (substr(id, 1, 6) == "usgsa-" | substr(id, 1, 8) == "ca-sema-") & ///
    (birth_date_raw == "" | missing(birth_date_raw)) & ///
    (nationality == "" | missing(nationality)) & ///
    topics == "debarment"

* Step 3: detect genuinely different people (birth years differ > 2 years)
bysort name_clean: egen _yr_max = max(birth_year)
bysort name_clean: egen _yr_min = min(birth_year)
gen _diff_person = (_yr_max - _yr_min > 2) & !missing(_yr_max) & !missing(_yr_min)

* Step 4: coalesce os_* dummies (take max so both source's flags survive)
foreach v of varlist os_sanction os_myanmar_sanction os_n_myanmar_lists ///
                     os_mil os_pep os_politician ///
                     os_debarment os_export_ctrl os_narcotics os_terrorism ///
                     os_poi os_rca os_sanction_cnt os_position_mil ///
                     os_tatmadaw os_position_pep {
    capture confirm variable `v'
    if !_rc {
        bysort name_clean: egen _vmax = max(`v')
        replace `v' = _vmax if _name_dup > 0 & _diff_person == 0 & _is_weak == 0
        drop _vmax
    }
}

* Step 5: coalesce string fields (fill empty from partner row)
foreach v of varlist birth_date_raw nationality aliases country_code ///
                     identifiers_original os_id_merge os_person_uid position {
    capture confirm string variable `v'
    if !_rc {
        bysort name_clean: replace `v' = `v'[_n-1] ///
            if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
               (`v' == "" | missing(`v')) & (`v'[_n-1] != "" & !missing(`v'[_n-1]))
        bysort name_clean: replace `v' = `v'[_n+1] ///
            if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
               (`v' == "" | missing(`v')) & (`v'[_n+1] != "" & !missing(`v'[_n+1]))
    }
}

* coalesce numeric fields (fill missing from partner row)
foreach v of varlist birth_year birth_date passport_number dica_number {
    capture confirm numeric variable `v'
    if !_rc {
        bysort name_clean: replace `v' = `v'[_n-1] ///
            if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
               missing(`v') & !missing(`v'[_n-1])
        bysort name_clean: replace `v' = `v'[_n+1] ///
            if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
               missing(`v') & !missing(`v'[_n+1])
    }
}

* coalesce dates: keep earliest first_seen and latest last_seen across paired rows
bysort name_clean: egen _first_seen_min = min(first_seen_date)
bysort name_clean: egen _last_seen_max  = max(last_seen_date)
replace first_seen_date = _first_seen_min if _name_dup > 0 & _diff_person == 0 & _is_weak == 0
replace last_seen_date  = _last_seen_max  if _name_dup > 0 & _diff_person == 0 & _is_weak == 0
format first_seen_date last_seen_date %td
drop _first_seen_min _last_seen_max

* Step 5b: promote os_debarment from weak rows to their partner before dropping
bysort name_clean: egen _has_weak = max(_is_weak)
replace os_debarment = 1 if _has_weak == 1 & _is_weak == 0 & _name_dup > 0

* Step 6: mark rows to drop (dup_type = 3)
replace dup_type = 3 if _is_weak == 1 & _diff_person == 0

* keep the row with the most information (NRC > birth date > position > nationality)
gen _has_nrc    = (os_id_merge != "" & !missing(os_id_merge))
gen _has_birth  = (!missing(birth_date_raw) & birth_date_raw != "")
gen _has_pos    = (!missing(position) & position != "")
gen _has_nat    = (!missing(nationality) & nationality != "")
gen _info_score = _has_nrc*8 + _has_birth*4 + _has_pos*2 + _has_nat*1
bysort name_clean: egen _max_score = max(_info_score)
replace dup_type = 3 if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
    _info_score < _max_score & dup_type == 0

* tie-break: prefer NK- IDs over ca-sema- / us-cia- (richer sanctions detail)
replace dup_type = 3 if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
    _info_score == _max_score & dup_type == 0 & ///
    (substr(id, 1, 8) == "ca-sema-" | substr(id, 1, 7) == "us-cia-")

* last resort: keep first row alphabetically by id
bysort name_clean (_info_score id): gen _row_seq = _n
replace dup_type = 3 if _name_dup > 0 & _diff_person == 0 & _is_weak == 0 & ///
    dup_type == 0 & _row_seq > 1

* Step 7: mark surviving duplicates
replace dup_type = 1 if _name_dup > 0 & _diff_person == 0 & dup_type == 0
replace dup_type = 2 if _name_dup > 0 & _diff_person == 1 & dup_type == 0

** Duplicate classification before dropping:
tab dup_type

* Step 8: drop weaker rows and clean up temp variables
drop if dup_type == 3
drop _name_dup _is_weak _has_weak _yr_max _yr_min _diff_person ///
     _has_birth _has_nrc _has_pos _has_nat _info_score _max_score _row_seq

/* NOTE: fin.bank entities (financial institution registries)
   OpenSanctions aggregates non-sanctions databases including the US IRS FFI list
   (ext_us_irs_ffi) and SWIFT BIC registry (iso9362_bic). Myanmar banks registered
   in these sources appear with topics="fin.bank" and all-zero analytical flags —
   they are not sanctioned. 41 such entities survive the filter below because their
   topics field is non-empty. This is correct: several of them (Bangkok Bank, MUFG,
   Sumitomo etc.) are matched in 5_2 via their separate sanctioned OS entry, which
   carries os_sanction=1. The fin.bank-only rows are harmless and do not affect
   the firm matching results. */

* drop placeholder entities (no topics AND no analytical dummies set)
drop if (topics == "" | missing(topics)) & ///
        os_sanction == 0 & os_pep == 0 & os_poi == 0 & os_mil == 0 & ///
        os_debarment == 0 & os_terrorism == 0 & os_narcotics == 0


/***************************************************************************************
 VARIABLE LABELS AND ORDER
***************************************************************************************/

	label var id                    "OpenSanctions unique entity ID"
	capture label var dup_type      "0=unique 1=coalesced 2=kept(diff person) 3=expanded(alt NRC)"
	label var schema                "Entity type (person, company, legalentity, organization)"
	label var name                  "Primary name — cleaned and lowercased"
	label var name_original         "Original name before cleaning"
	label var name_clean            "Name for DICA matching — no honorifics, lowercased"
	label var aliases               "Alternative names — semicolon-separated, cleaned"
	label var aliases_original      "Original aliases before cleaning"
	label var topics                "Topic tags — semicolon-separated"
	label var nationality           "Nationality ISO2 code(s) — lowercase (persons only)"
	capture label var country_code  "Country code ISO2 — country of registration/operation"
	label var nationality_original  "Original nationality/country field before cleaning"
	label var multi_country         "1 = entity has multiple nationalities"
	label var country_secondary     "Secondary nationality codes (when multi_country==1)"
	label var os_sanction           "1 = sanctioned entity (any list)"
	label var os_sanction_cnt       "1 = counter-sanctioned entity"
	label var os_mil                "1 = military-linked (name or position detection)"
	label var os_pep                "1 = politically exposed person"
	label var os_politician         "1 = politician (Wikidata/PEP)"
	label var os_debarment          "1 = debarred from procurement"
	label var os_export_ctrl        "1 = export-controlled entity"
	label var os_narcotics          "1 = narcotics-linked"
	label var os_terrorism          "1 = terrorism-linked"
	label var os_poi                "1 = person of interest"
	label var os_rca                "1 = close associate or family member"
	label var os_corp_disqual       "1 = corporate disqualification (UK Companies House or equivalent)"
	capture label var os_myanmar_sanction "1 = listed on at least one Myanmar-specific sanction program"
	label var os_n_myanmar_lists    "Count of Myanmar-specific sanction programs listing this entity (0-6)"
	label var os_is_person          "1 = entity is a Person"
	label var os_is_company         "1 = entity is a Company/Organization"
	label var birth_date_raw        "Birth date — raw string (may be partial or multiple)"
	label var birth_year            "Birth year — first 4-digit year extracted"
	label var birth_date            "Birth date — Stata date (only when full YYYY-MM-DD available)"
	label var identifiers_original  "Original identifier string"
	label var dica_number           "9-digit DICA registration number (extracted from identifiers)"
	label var passport_number       "Passport number (extracted from identifiers)"
	label var os_id_merge           "Last 3 digits of Myanmar NRC — matches id_merge in mc_levels_final"

	label var os_person_uid         "Tier 1 match key: name_clean + os_id_merge"
	label var os_nationality_iso3   "Nationality ISO3 — matches officer_nationality in mc_levels_final"
	label var os_name_word_count    "Word count of name_clean (1-2 words = ambiguous for matching)"
	capture label var os_position_mil "1 = military position detected from position field"
	capture label var os_tatmadaw     "1 = confirmed Tatmadaw member from position field"
	capture label var os_position_pep "1 = PEP position detected from position field"
	label var position              "militaryl or military position (free text)"
	label var addresses             "Physical addresses — semicolon-separated, cleaned"
	label var dataset               "OpenSanctions source datasets (semicolon-separated)"
	label var first_seen_date       "Earliest date first recorded across all source lists"
	label var last_seen_date        "Latest date last seen across all source lists"
	label var access_date_d         "Date this extract was downloaded from OpenSanctions"
	label var source_url            "OpenSanctions dataset URL"
	capture label var mm_match_via  "How entity was identified as Myanmar-linked"

	order id dup_type schema ///
		name name_original name_clean ///
		aliases aliases_original ///
		nationality nationality_original ///
		country_code multi_country country_secondary ///
		topics ///
		os_sanction os_myanmar_sanction os_n_myanmar_lists ///
		os_mil os_pep os_politician os_debarment os_export_ctrl os_corp_disqual ///
		os_narcotics os_terrorism os_poi os_rca os_sanction_cnt ///
		os_is_person os_is_company ///
		birth_date birth_year birth_date_raw ///
		identifiers_original id_national id_passport dica_number identifier_flag ///
		os_id_merge os_person_uid os_nationality_iso3 os_name_word_count ///
		os_position_mil os_tatmadaw os_position_pep ///
		position addresses dataset first_seen_date last_seen_date ///
		access_date_d source_url
		capture order mm_match_via, last

	sort schema name_clean
	drop sanctions

/***************************************************************************************
 SUMMARY
***************************************************************************************/

** Total unique Myanmar entities:
count
** Schema breakdown:
tab schema, missing
** Sanctioned (any list):
count if os_sanction == 1
** On Myanmar-specific sanctions program:
count if os_myanmar_sanction == 1
** Military-linked:
count if os_mil == 1
** Corporately disqualified:
count if os_corp_disqual == 1
** PEP:
count if os_pep == 1
** Politician:
count if os_politician == 1
** Firms with DICA number:
count if !missing(dica_number)
** Persons with national ID (NRC) — id_national=1:
count if os_is_person == 1 & id_national != ""
** Persons with NRC suffix (os_id_merge) for Tier 1 matching:
count if os_is_person == 1 & !missing(os_id_merge) & os_id_merge != ""
** Persons with person_uid key ready for Tier 1 merge:
count if os_is_person == 1 & !missing(os_person_uid)
** Persons with nationality for Tier 2 matching:
count if os_is_person == 1 & os_nationality_iso3 != ""
** Persons with passport number:
count if os_is_person == 1 & !missing(passport_number)
** Persons with military position (os_position_mil):
count if os_is_person == 1 & os_position_mil == 1
** of which confirmed Tatmadaw:
count if os_is_person == 1 & os_tatmadaw == 1
** Persons with PEP position (os_position_pep):
count if os_is_person == 1 & os_position_pep == 1
** Total with os_mil = 1 after position upgrade:
count if os_is_person == 1 & os_mil == 1
** Total with os_pep = 1 after position upgrade:
count if os_is_person == 1 & os_pep == 1
** Name word count distribution (persons):
tab os_name_word_count if os_is_person == 1, missing
** Myanmar sanction list count — all entities:
tab os_n_myanmar_lists, missing
** Myanmar sanction list count — sanctioned persons only:
tab os_n_myanmar_lists if os_is_person == 1 & os_myanmar_sanction == 1, missing


/***************************************************************************************
 ID_NATIONAL_AMBIGUOUS — flag and expand
***************************************************************************************/

gen _ids_np = ustrregexra(lower(identifiers_original), "[a-z]{1,2}[0-9]{6,9}", "")
gen _tok1  = strtrim(substr(_ids_np, 1, cond(strpos(_ids_np,";")-1>0, strpos(_ids_np,";")-1, length(_ids_np))))
gen _rest  = strtrim(substr(_ids_np, cond(strpos(_ids_np,";")>0, strpos(_ids_np,";")+1, length(_ids_np)+1), .))
gen _tok2  = strtrim(substr(_rest,   1, cond(strpos(_rest,";")-1>0,  strpos(_rest,";")-1,  length(_rest))))
gen _rest2 = strtrim(substr(_rest,   cond(strpos(_rest,";")>0, strpos(_rest,";")+1, length(_rest)+1), .))
gen _tok3  = strtrim(substr(_rest2,  1, cond(strpos(_rest2,";")-1>0, strpos(_rest2,";")-1, length(_rest2))))
gen _nd1   = ustrregexm(_tok1, "[0-9]{4,}")
gen _nd2   = ustrregexm(_tok2, "[0-9]{4,}")
gen _nd3   = ustrregexm(_tok3, "[0-9]{4,}")
gen id_national_ambiguous = (_nd1 + _nd2 + _nd3 > 1)
drop _ids_np _tok1 _tok2 _tok3 _rest _rest2 _nd1 _nd2 _nd3
label var id_national_ambiguous "1 = multiple distinct NRCs, last-3 digits uncertain"

* Manual corrections: same NRC in different formats (false positives)
* [REDACTED]

* Expand genuinely ambiguous persons — one row per candidate NRC (dup_type=3)
* Save main dataset first, work on ambiguous subset, reload main and append
tempfile main_data ambig_base extra_rows
save `main_data', replace

* Extract the ambiguous persons subset
keep if id_national_ambiguous == 1
save `ambig_base', replace

* For each token position (2nd, 3rd, 4th non-passport identifier), create extra rows
* Token is computed fresh from identifiers_original each time — no cross-dataset references
local extra_saved 0
forvalues pos = 2/4 {
    use `ambig_base', clear
    * strip passports then walk to the Nth token
    gen _ids = ustrregexra(lower(identifiers_original), "[a-z]{1,2}[0-9]{6,9}", "")
    gen _r   = _ids
    * skip the first (pos-1) tokens by advancing past semicolons
    forvalues skip = 1/`pos' {
        if `skip' < `pos' {
            replace _r = strtrim(substr(_r, cond(strpos(_r,";")>0, strpos(_r,";")+1, length(_r)+1), .))
        }
    }
    * extract first token from remaining string
    gen _tok = strtrim(substr(_r, 1, cond(strpos(_r,";")-1>0, strpos(_r,";")-1, length(_r))))
    drop _ids _r
    * keep only rows where this token exists and contains 4+ digits
    keep if _tok != "" & ustrregexm(_tok, "[0-9]{4,}") == 1
    if _N == 0 {
        drop _tok
        continue
    }
    replace id_national = _tok
    gen _ns  = ustrregexra(_tok, " ", "")
    gen _rev = ustrreverse(_ns)
    gen _d2  = ustrreverse(ustrregexs(0)) if ustrregexm(_rev, "[0-9]{4,}")
    gen _d   = ustrregexs(0) if ustrregexm(_ns, "[0-9]{4,}")
    replace os_id_merge   = substr(cond(!missing(_d2), _d2, _d), -3, 3)
    replace os_person_uid = name_clean + "_" + os_id_merge if os_id_merge != ""
    replace dup_type      = 3
    drop _tok _ns _rev _d2 _d
    if `extra_saved' == 0 {
        save `extra_rows', replace
        local extra_saved 1
    }
    else {
        append using `extra_rows'
        save `extra_rows', replace
    }
}

* Reload main dataset and append extra rows
use `main_data', clear
if `extra_saved' == 1 append using `extra_rows'

label define dup_lbl 0 "unique" 1 "coalesced" 2 "kept(diff person)" 3 "expanded(alt NRC)", replace
capture label values dup_type dup_lbl
* last clean
replace multi_country = 1 if country_code != "mm" & country_code != ""
* [REDACTED] drop one duplicated individual record

drop nationality_original country_secondary
sort name_clean

order name name_clean name_original schema dup_type id os_person_uid os_id_merge os_sanction os_myanmar_sanction ///
      os_mil os_tatmadaw os_pep os_politician os_poi os_rca os_debarment os_export_ctrl os_corp_disqual  os_narcotics os_terrorism os_sanction_cnt ///
      os_is_person os_is_company nationality os_nationality_iso3 country_code multi_country birth_date birth_year birth_date_raw ///
      id_national id_passport passport_number dica_number identifier_flag id_national_ambiguous ///
      os_name_word_count os_position_mil os_position_pep position addresses aliases aliases_original ///
      topics dataset source_url mm_match_via first_seen_date last_seen_date access_date_d

/***************************************************************************************
 SAVE
***************************************************************************************/

* 1. Full dataset
save "$output/opensanctions_myanmar.dta", replace

* 2. Persons only
preserve
keep if schema == "person"
drop addresses dica_number aliases_original mm_match_via
save "$output/opensanctions_myanmar_persons.dta", replace
restore

* 3. Firms and organisations only
preserve
keep if inlist(schema, "company", "legalentity", "organization", "publicbody")
drop birth_date birth_year birth_date_raw os_id_merge os_person_uid ///
     os_nationality_iso3 os_name_word_count os_position_mil os_tatmadaw ///
     os_position_pep position id_national id_passport ///
     passport_number identifier_flag aliases_original mm_match_via
save "$output/opensanctions_myanmar_firms.dta", replace
restore

log close

/***************************************************************************************
 End of dofile
***************************************************************************************/

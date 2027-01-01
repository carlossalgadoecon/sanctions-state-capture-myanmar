/************************************************************************************* 
 Project:    Sanctions and State Capture in Myanmar Tax Administration
 Created:    April 2025 | Last update: April 2026
 Code:    2_3_dica_holding_registry
 Purpose: Clean holding company names and assign DICA numbers via fuzzy
          matching and manual assignments. Updates and re-saves
          dica_consolidated_fixed.dta.
		  
 Input:   output/dica_consolidated_fixed.dta
 Output:  output/dica_consolidated_fixed.dta  (updated)
***************************************************************************************/


clear all
set more off

global output "output"
global data   "Registry Data"

* Logging
global logs "logs"
cap mkdir "$logs"
log using "$logs/2_3_dica_holding_registry.txt", text replace

// clean the holding names and registries 
***************************************************************************************	

use "output/dica_consolidated_pre_fixed_1.dta", clear 


keep name dica holding_name holding_reg	
replace holding_name = ustrtrim(holding_name) 
keep if holding_name != ""

drop if inlist(holding_name, "0", "(", "1", "2", "100", "10000000", "2680/2014-2015") | ///
inlist(holding_name, "1100", "120", "150", "1900", "30", "5", "none", "not applicable") | ///
inlist(holding_name, "50", "500", "100000000", "520", "5000000", "70000000", "800") | ///
inlist(holding_name, "na", "no", "n.a.", "n. a")

sort holding_name
duplicates drop holding_name holding_reg, force
duplicates drop holding_name, force  

// replace some holding_name
replace holding_name = "shwe moe pyae aung company limited" if holding_reg == "shwe moe pyae aung company limited"
replace holding_reg = "1065/2017-2018 (npw)" if holding_name == "shwe moe pyae aung company limited"

replace holding_name = "kyauk sein cherry company limited" if holding_reg == "kyauk sein cherry company limited"
replace holding_reg = "3819/2017-2018 (ygn)" if holding_name == "kyauk sein cherry company limited"

// check for duplicates 
duplicates report holding_name holding_reg // no duplicates 
duplicates report holding_name
duplicates report holding_reg

// check for the true dica / holding_reg

gen nine_digits = 0
gen cleaned_var = regexr(holding_reg, "[^0-9]", "")
replace nine_digits = 1 if length(cleaned_var) == 9
gen pure_nine_digits = regexm(holding_reg, "^[0-9]{9}$")
tab pure_nine_digits // 403  

/*	 
// A. prepare master dataset for fuzzy match by name

keep holding_name holding_reg pure_nine_digits
rename holding_name name_master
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

keep name dica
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

drop if rev_rank > 5 // reduce the sample 
gsort id_master - jw_score

* save 
save "output/temp_fuzzy_holding.dta", replace

*/

// clean new data after the fuzzy match 
***************************************************************************************

* use this dataset that has been saved after the fuzy match above 
use "output/temp_fuzzy_holding.dta", clear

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
drop _merge
duplicates report id_master
append using "`secondbest_group'"
merge m:1 id_master using "`single_idmaster'"
drop _merge

tab jw_score, sort
tabstat jw_score
summarize jw_score

order jw_score  name_clean_master name_clean_dica name_master name_clean id_master rev_rank second_best_group_exact rank best_match 
sort name_clean_master id_master

// keep track of original name to use it for merging later after cleaning the fuzzy match results 
gen name_org = name_master
label var name_org "Firm name original in toptaxpayers_noduplicates (v2)"

// generate an orginal registration to keep track 
gen holding_reg_org = holding_reg
label var holding_reg_org "Original holding registration"

gen name_master_org = name_master
label var name_master_org "Original name holding"


// replace manually the matches by name to assign dica number 

tostring dica, replace
rename holding_reg holding_reg_alt
gen holding_reg =""

// replace ids 

// group 1
local ids1 4 10 11 15 16 17 21 29 33 35 38 39 41 42 44 45 47 52 54 55 ///
58 61 68 70 72 73 74 75 76 77 81 82 83 86 87 88 89 91 92 93 ///
94 96 97 98 99 101 102 105 106 107 108 112 113 14 117 119 120 122 123 124 ///
125 128 128 130 131 132 134 136 137 142 143 144 145 146 148 149 155 156 156 157 ///
158 159 161 162 163 164 165 166 167 168 169 170 173 174 177 179 180 182 184 187

// group 2
local ids2 188 189 190 191 192 193 194 195 196 197 198 199 200 201 202 203 204 205 208 209 ///
210 214 215 216 218 219 220 221 223 222 224 225 226 227 228 229 230 235 236 237 ///
238 239 241 242 245 247 248 249 250 251 254 255 257 259 263 266 267 268 270 271 ///
272 274 275 278 279 280 281 282 285 286 286 287 288 289 294 295 300 304 308 312 ///
315 317 320 322 323 324 326 327 328 330 329 331 332 336 337 338 339 340 341 342

// group 3
local ids3 343 344 346 350 351 353 354 355 357 361 362 367 371 372 373 375 380 385 390 391 ///
393 398 400 403 407 408 411 412 413 414 415 416 419 429 431 432 433 434 435 436 ///
437 440 444 445 446 452 454 455 458 461 464 465 467 469 473 474 475 477 481 482 ///
483 484 485 490 495 496 503 504 506 507 508 509 513 515 528 533 540 541 542 544 ///
545 550 546 547 548 549 551 552 553 558 559 560 563 565 569 570 575 577 586 587

// group 4
local ids4 588 589 590 592 595 596 602 605 606 607 608 609 611 614 615 617 619 621 622 623 ///
624 625 627 628 630 633 640 642 644 646 648 651 655 658 661 662 663 664 665 667 ///
674 675 676 677 678 679 680 692 693 694 696 700 701 706 707 708 710 717 716 718 ///
719 720 721 730 731 734 735 741 742 743 745 748 752 755 756 759 760 763 764 766 ///
770 768 771 774 775 776 778 780 781 782 783 789 732 795 796 798 799 800 801 802

// group 5
local ids5 803 804 806 808 809 810 814 769 815 816 820 821 822 824 826 828 830 831 832 833 ///
834 835 836 837 838 841 842 843 844 846 847 848 849 851 852 854 855 856 857 858 ///
859 867 868 869 870 875 877 881 882 883 884 885 886 887 888 890 891 892 893 894 ///
895 896 897 898 900 902 903 904 907 908 912 918 922 925 926 936 937 939 943 944 ///
945 946 947 950 951 952 961 962 963 968 969 971 972 977 978 978 980 985 993 996

// group 6
local ids6 1001 1003 1004 1006 1007 1008 1009 1010 1012 1016 1017 1019 1022 1023 1025 1026 1027 1028 1029 1031 ///
1031 1032 1033 1035 1038 1039 1041 1046 1047 1050 1051 1054 1055 1057 1059 1061 1064 1056 1066 1071 ///
1075 1076 1077 1082 1084 1089 1090 1093 1097 1098 1099 1100 1101 1108 1111 1113 1114 1120 1121 1123 ///
1125 1126 1127 1129 1132 1133 1134 1140 1148 1150 1154 1155 1156 1159 1163 1164 1165 1170 1171 1174 ///
1177 1179 1180 1181 1182 1186 1188 1189 1191 1193 1194 1195 1197 1198 1199 1200 1203 1204 1205 1212

// group 7
local ids7 1211 1213 1214 1215 1221 1222 1225 1226 1227 1228 1229 1231 1234 1236 1237 1238 1239 1240 1241 1245 ///
1248 1253 1254 1255 1256 1257 1258 1259 1264 1265 1270 1271 1272 1283 1284 6 1286 1287 1288 1289 ///
1290 1291 1293 1298 1299 1300 1301 1302 1303 1305 1304 1306 1309 1314 1318 1319 1320 1321 1322 1323 ///
1324 1329 1330 1331 1332 1333 1334 1335 1336 1339 1340 1341 1342 1343 1344 1345 1348 1352 1350 1351 ///
1358 1360 1362 1365 1367 1368 1368 1369 1371 1372 1373 1376 1377 1378 1380 1384 1386 1387 1388 1389

// group 8
local ids8 1390 1391 1392 1394 1395 1396 1397 1398 1399 1401 1402 1404 1405 1407 1411 1412 1417 1418 1419 1430 ///
1432 1434 1436 1437 1438 1439 1440 1441 1442 1444 1445 1446 1448 1449 1451 1453 1455 1456 1457 1458 ///
1460 1461 1464 1465 1473 1478 1480 1484 1486 1489 1490 1491 1492 1493 1494 1495 1496 1497 1500 1501 ///
1502 1507 1509 1511 1512 1513 1516 1517 1519 1521 1522 1524 1525 1526 1527 1528 1531 1532 1534 1535 ///
1536 1537 1538 1539 1541 1544 1548 1549 1550 1551 1557 1558 1559 1560 1562 1563 1564 1565 1566 1567

// group 9
local ids9 1568 1569 1570 1572 1574 1575 1577 1576 1578 1579 1580 1581 1582 1583 1584 1585 1586 1588 1589 1590 ///
1591 1592 1594 1595 1596 1597 1598 1599 1602 1603 1604 1605 1606 1607 1608 1609 1610 1611 1612 1613 ///
1614 1615 1616 1617 1618 1619 1620 1621 1622 1625 1626 1628 1629 1630 1631 1633 1634 1635 1636 1638 ///
1639 1640 1642 1643 1644 1645 1646 1647 1650 1651 1653 1654 1655 1656 1663 1664 1665 1666 1668 1627 ///
1671 1672 1674 1675 1676 1677 1678 1679 1681 1682 1683 1684 1685 1686 1688 1689 1690 1691 1692 1694

// group 10
local ids10 1695 1706 1707 1711 1712 1715 1716 1717 1720 1721 1723 1724 1725 1726 1728 1730 1731 1733 1733 1734 ///
1735 1736 1737 1738 1739 1741 1743 1745 1747 1749 1754 1757 1758 1765 1766 1767 1768 1769 1770 1772 ///
1777 1778 1782 1784 1786 1788 1790 1698 1794 1795 1802 1806 1808 1809 1811 1812 1813 1814 1815 1816 ///
1818 1820 1828 1831 1833 1834 1837 1838 1843 1844 1845 1847 1849 1850 1851 1852 1858 1860 1862 1863 ///
1864 1865 1866 1868 1869 1874 1875 1876 1877 1880 1881 1882 1883 1884 1885 1889 1890 1891 1894 1896

// group 11
local ids11 1900 1904 1905 1916 1919 1920 1921 1922 1923 1925 1926 1933 1936 1939 1940 1941 1946 1947 1948 1951 ///
1952 1953 1954 1955 1956 1957 1961 1965 1970 1972 1973 1974 1975 1977 1978 1979 1980 1986 1987 1988 ///
1992 1994 1995 1996 1997 2002 2003 2006 2009 2011 2013 2018 2019 2021 2025 2024 2029 2030 2032 2035 ///
2038 2039 2040 2041 2042 2043 2044 2045 2046 2047 2048 2049 2051 2052 2053 2054 2056 2063 2064 2065 ///
2066 2067 2070 2074 2076 2078 2080 2085 2086 2090 2092 2093 2097 2101 2110 2112 2115 2116 2118 2119

// group 12
local ids12 2121 2122 2125 2127 2129 2133 2149 2150 2151 2153 2159 2160 2163 2165 2166 2167 2168 2169 2170 2171 ///
2172 2173 2174 2175 1 2176 2177 2181 2182 2183 2184 2185 2186 2187 2188 2189 2190 2192 2193 2194 ///
2195 2196 2197 2198 2199 2200 2203 2205 2209 2210 2211 2212 2217 2219 2221 2222 2230 2231 2232 2240 ///
2247 2249 2250 2251 2252 2254 2258 2259 2260 2269 2272 2273 2275 2277 2278 2281 2282 2283 2286 2287 ///
2290 2293 2295 2296 2304 2306 2307 2309 2310 2312 2314 2316 2317 2319 2320 2327 2328 2332 2333 2334

// group 13
local ids13 2334 2335 2336 2338 2340 2344 2346 2347 2348 2349 2351 2356 2359 2358 2360 2361 2362 2364 2368 2369 ///
2370 2374 2378 2379 2381 2383 2384 2385 2387 2391 2400 2404 2405 2406 2412 2417 2418 2419 2420 2421 ///
2422 2423 2424 2425 2426 2427 2432 2434 2435 2438 2439 2440 2441 2442 2443 2444 2446 2447 2448 2449 ///
2450 2451 2453 2454 2455 2457 2458 2459 2460 2462 2463 2466 2469 2472 2479 2480 2481 2482 2483 2486 ///
2488 2490 2491 2492 2493 2494 2495 2499 2504 2506 2507 2505 2513 2514 2515 2516 2517 2521 2522 2523

// group 14
local ids14 2525 2525 2526 2527 2528 2529 2530 2531 2532 2536 2537 2545 2554 2555 2558 2560 2561 2566 2568 2569 ///
2570 2574 2575 2576 2577 2578 2579 2580 2581 2582 2583 2584 2587 2603 2604 2606 2607 2609 2610 2615 ///
2616 2621 2629 2630 2639 2641 2601 2602 2642 2644 2649 2658 2659 2660 2666 2667 2668 2669 2670 2671 ///
2675 2676 2677 2681 2682 2684 2686 2687 2689 2690 2691 2693 2698 2701 2702 2708 2709 2715 2716 2717 ///
2720 2721 2722 2723 2724 2725 2726 2727 2728 2730 2731 2732 2733 2736 2737 2742 2745 2746 2747 2748

// group 15
local ids15 2749 2750 2751 2752 2753 2754 2755 275


* combine all groups into one list
local all_ids `ids1' `ids2' `ids3' `ids4' `ids5' `ids6' `ids7' `ids8' `ids9' `ids10' `ids11' `ids12' `ids13' `ids14' `ids15'

* replace values in a loop

foreach i of local all_ids {
replace holding_reg = dica if id_master == `i'
}

// clean to create a dataset to merge back to dica dataset 

replace holding_reg = holding_reg_org if pure_nine_digits==1
duplicates drop name_master, force

keep name_master holding_reg_org holding_reg

rename name_master holding_name 
rename holding_reg holding_reg_new

drop if missing(holding_reg_new)   
drop if holding_reg_new == "."

keep holding_name holding_reg_new
order holding_name holding_reg_new

gen holding_name_merge = substr(holding_name, 1, 200)
drop holding_name
rename holding_name_merge holding_name

// declare tempfile 
tempfile holding_reg_new
save `holding_reg_new'


// merge new holding reg names to main dica dataset 

use "output/dica_consolidated_pre_fixed_1.dta", clear 


gen holding_name_merge = substr(holding_name, 1, 200)
drop holding_name
rename holding_name_merge holding_name

merge m:1 holding_name using "`holding_reg_new'"

* clean the names that did not match manually
replace holding_name = "kyauk sein cherry company limited" if holding_reg == "KYAUK SEIN CHERRY COMPANY LTD"
replace holding_reg = "3819/2017-2018 (ygn)" if holding_name == "kyauk sein cherry company limited"
replace holding_reg_new = "107936785" if holding_name == "kyauk sein cherry company limited"
replace holding_name = "shwe moe pyae aung company limited" if holding_reg == "SHWE MOE PYAE AUNG COMPANY LIMITED"
replace holding_reg = "1065/2017-2018 (npw)" if holding_name == "shwe moe pyae aung company limited"
replace holding_reg_new = "105395086" if holding_name == "shwe moe pyae aung company limited"

* translation
replace holding_name = "htoo mrat myanmar" if holding_name == "ထူးၿမတ်ၿမန်မာ"
replace holding_name = "" if holding_name == "မရွိပါ"
replace holding_name = "myanmar economic corporation limited" if holding_name == "မြန်မာ့စီးပွားရေးဦးပိုင်လီမိတက်"
replace holding_name = "yangon city development committee" if holding_name == "ရန်ကုန်မြို့တော်စည်ပင်သာယာရေးကော်မတီ"
replace holding_name = "shwe taung paw group company" if holding_name == "ရေႊေတာင်ပေၚအုပ်စုကုမၸဏီ"
replace holding_name = "hein htet oo company" if holding_name == "ဟိန်းထက်ဦးကုမၸဏီ"
* [REDACTED]

sort name 
drop _merge

order name dica prior_dica prior_dica1 name_original companytype companytype_prior status status_prior1 ///
status_prior2 reg_date reg_date_prior1 reg_date_prior2 reg_year reg_year1 reg_year2 altname isforeign ///
isforeign_prior totalshares two_prior_dicas in_prior_dica sharecurrency holding_name holding_reg_new holding_reg ///
holding_jurisdiction address_principal address_jurisdiction address_alternative country_principal country_jurisdiction  ///
country_alternative issmall issmall_prior totalshares_prior addr_type_encoded1 addr_type_encoded2 addr_type_encoded3 multiple_address

replace holding_reg = "104141218" if holding_name == "zig trading company limited"

rename holding_reg holding_reg_org
rename holding_reg_new holding_reg

label var holding_reg_org "Holding registration original"
label var holding_reg "Holding registration clean (DICA)"
label var holding_name "Holding company name"


replace name = ustrnormalize(name, "nfc")    
replace name = ustrtrim(name)                
replace name = ustrregexra(name, "\s+", " ")  
drop if name == ""
duplicates drop name, force
sort name 

replace holding_jurisdiction = "" if holding_reg == "" & holding_reg_org == ""
* [REDACTED]
inlist(holding_name, "1100", "120", "150", "1900", "30", "5", "none", "not applicable") | ///
inlist(holding_name, "50", "500", "100000000", "520", "5000000", "70000000", "800") | ///
inlist(holding_name, "na", "no", "n.a.", "n. a")



destring holding_reg, replace
format holding_reg %12.0g

* extra cleaning
replace holding_name = itrim(trim(holding_name))
replace holding_name = strtrim(holding_name)
replace holding_name = itrim(holding_name)                // collapse internal spaces
replace holding_name = ustrregexra(holding_name, "\s+", " ")  // normalize whitespace
replace holding_name = ustrregexra(holding_name, ",\s*$", "")  // trailing commas
replace holding_name = ustrregexra(holding_name, "\.\s*$", "")  // trailing dots (optional)

preserve 

keep name holding_name holding_reg holding_jurisdiction
replace holding_name = "" if holding_name == "nil"
drop if ustrregexm(holding_name, "^\s*$")

* manual assignation on holding names that were not found in the fuzy matching 
* [REDACTED]

* correcting holding names

* [REDACTED]

* correcting holding names - false positives 
* [REDACTED]

* revise further 
tab holding_name if holding_jurisdiction == "MMR" & holding_reg == .

* [REDACTED]
 


* cleaning jurisdiction (sometimes missing)
bysort holding_name (holding_jurisdiction):  replace holding_jurisdiction = holding_jurisdiction[_n+1] if missing(holding_jurisdiction)

tempfile holding_clean
save `holding_clean'

restore 

rename holding_name holding_name_old
rename  holding_reg holding_reg_old
rename holding_jurisdiction holding_jurisdiction_old

merge 1:1 name using `holding_clean'

drop holding_name_old holding_reg_old holding_jurisdiction_old _merge 

* revision for duplicates 
duplicates report holding_name holding_reg
duplicates report holding_reg

* Final verification before save
count                                                       // expect 125,411
count if !missing(holding_reg)                             // firms with holding_reg resolved
count if !missing(holding_name) & missing(holding_reg)     // firms with holding_name but no holding_reg (unresolved)
count if !missing(holding_jurisdiction)                    // firms with holding_jurisdiction
tab holding_jurisdiction if !missing(holding_reg), sort    // jurisdiction distribution


*tab holding_jurisdiction if holding_reg != "", sort
*tab holding_jurisdiction if holding_reg_org != "", sort

* save fixed dica dataset 
save "output/dica_consolidated_pre_fixed_2.dta", replace	

log close 

/************************************************************************************* 
 End do file
**************************************************************************************/

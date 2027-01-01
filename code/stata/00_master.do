/******************************************************************************
 Project : Sanctions and State Capture in Myanmar Tax Administration
 Do-file : 00_master.do
 Purpose : Run the public-data components of the data build
 Usage   : Place the input files in data/, docs/ and Registry Data/ (see the
           README), set the project folder below, then run this do-file.
           No data are included in this repository.
******************************************************************************/

clear all
set more off
version 16

/****** Project folder ******/

* by default, the folder from which Stata is run; replace with your own path
global root "`c(pwd)'"
cd "${root}"

cap mkdir "output"
cap mkdir "logs"

/****** Packages ******/

foreach p in jarowinkler egenmore isocodes {
    capture which `p'
    if _rc ssc install `p'
}

/****** Pipeline ******/

* 1. DICA company registry: import, consolidation, holdings, Daily Register
do "code/stata/2_0_master_dica.do"

* 2. OpenSanctions: Myanmar entities (persons and firms)
do "code/stata/5_1_opensanctions_import.do"

* 3. Published top-taxpayer lists, matched to the DICA registry
*    (uses output/mc_firms_full.dta, built in a stage not included here)
do "code/stata/task_3_toptaxpayers_import.do"

/* End of dofile */

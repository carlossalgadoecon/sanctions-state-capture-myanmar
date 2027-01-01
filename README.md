# Sanctions and State Capture in Myanmar Tax Administration: Data Build (Selected Code)

**Stata code I wrote as research assistant for the academic paper *Sanctions and State Capture in Myanmar Tax Administration* (Ninon Moreau-Kastler and Matthew Collin, International Tax Observatory; work in progress), 2025–2026.**

The code is the first stage of the paper's empirical work on taxation in Myanmar: it builds a firm-level dataset that links the national company registry to information on firm ownership, political connections and sanctions. This repository contains the components of the data build that use **public sources**: the company registry of the Directorate of Investment and Company Administration (DICA), the OpenSanctions database, and the lists of top taxpayers published each year.

> **Code only.** No data, outputs or results are included, and the code cannot be run without the input files. Other stages of the project's data build are not public. All personal information has been removed from the code; where a manual correction referred to an individual, it is marked `[REDACTED]`.

## The full data build

This repository is one part of a longer pipeline I developed over 2025–2026: **31 do-files and about 20,500 lines of Stata**, plus Python scripts for web scraping, PDF extraction and API downloads, organised in six stages run from a single master file.

| Stage | Content | In this repository |
|---|---|---|
| 1 | Import and cleaning of restricted-access data | No |
| 2 | DICA company registry: import, consolidation, holdings, Daily Register | **Yes** |
| 3 | Public investigations on military-linked families, directors and firms | No |
| 4 | Ownership network: firms linked to connected owners, directly and through holding companies, at several levels | No |
| 5 | OpenSanctions import and merge with the ownership network | **Partly** (import) |
| 6 | Analytical datasets and descriptive statistics | No |
| + | Published top-taxpayer lists, matched to the registry | **Yes** |

The stages not included use restricted data or produce project results, and are not public. The complete code can be shared on request, subject to the project team's approval.

## What the code does

| File | Lines | Content |
|---|---:|---|
| `00_master.do` | | Sets the project folder, installs the packages and runs the pipeline |
| `2_0_master_dica.do` | 72 | Runs the DICA pipeline in order |
| `2_1_dica_raw_import.do` | 296 | Imports the consolidated DICA registry (CSV), cleans all string variables, renames and converts dates |
| `2_2_dica_fixed.do` | 1,189 | Builds a firm-level dataset: firms known only by a prior registration number, holding companies and their jurisdictions (ISO codes), sector dummies, addresses and cleaned firm names |
| `2_3_dica_holding_registry.do` | 507 | Cleans holding company names and assigns their registration numbers through fuzzy matching (Jaro-Winkler) and about 1,400 manual checks |
| `2_4_dica_extra_import.do` | 723 | Imports the firms of the DICA Daily Register (2020–2022), extracted from PDFs; checks the extraction against the original PDFs; corrects mismatches between registration numbers and names; appends them to the main registry |
| `5_1_opensanctions_import.do` | 915 | Imports the Myanmar entities of OpenSanctions; coalesces duplicates across sanction sources; creates topic dummies (sanctions, politically exposed persons, debarment); builds matching variables for persons; saves separate datasets for persons and for firms |
| `task_3_toptaxpayers_import.do` | 1,730 | Cleans and harmonises three published lists of top taxpayers (2012–2019, 2013–2014 and 2018–2019) and matches the firms to the DICA registry by fuzzy matching |

In total, about **5,400 lines of Stata**.

## Techniques

- **Cleaning large administrative text data:** standardising firm names (legal forms, punctuation, spelling variants), dates and sectors across registry versions.
- **Entity resolution:** fuzzy matching of firm names with Jaro-Winkler distances, with thresholds, best-match selection and manual verification of uncertain matches.
- **Deduplication:** consolidating entities that appear in several sources (OpenSanctions) or several registry versions (DICA), with explicit rules for which record to keep.
- **Data quality checks:** `duplicates` and `assert` checks, comparison of PDF-extracted data against the original documents, and log files for each step.

## Inputs (not included)

| Source | Files expected | Where |
|---|---|---|
| DICA company registry | `Registry Data/consolidated_company_addend_september.csv` | [DICA](https://www.dica.gov.mm/) |
| DICA Daily Register | `data/dica_daily_registered_companies.xlsx`, `docs/DICA-registrations/` | [DICA daily registered companies](https://www.dica.gov.mm/details-of-daily-registered-companies) |
| World Bank income groups | `data/worldbank_income.dta` | World Bank |
| OpenSanctions | `data/open-sanctions/opensanctions_myanmar_all.csv` | [OpenSanctions](https://www.opensanctions.org/) |
| Published top-taxpayer lists | `data/top_taxpayers_all_2012_2019.xlsx` and two other lists | Published annual lists |

## How to run

Stata 16 or later. With the input files in place:

```stata
cd "path/to/sanctions-state-capture-myanmar"
do "code/stata/00_master.do"
```

The master file installs the packages it needs (`jarowinkler`, `egenmore`, `isocodes`).

## Author

**Carlos Salgado García**, pre-doctoral researcher at the International Tax Observatory, Paris School of Economics (2024–2026).
[Website](https://carlossalgadoecon.github.io) · [Effective Tax Rates in Africa](https://github.com/carlossalgadoecon/atlas-etr-africa) · [Beneficial Ownership Registries](https://github.com/carlossalgadoecon/bo-registries)

## License

MIT License.

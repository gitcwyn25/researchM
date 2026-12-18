# Replication package

**Article:** *The Economic Complexity of Uzbekistan's Exports and Directions for Its Structural Modernization: A Product Space Analysis*

**Author:** Sunnatilla Tursunov, University of World Economy and Diplomacy, Tashkent, Uzbekistan (ORCID [0009-0004-5215-9483](https://orcid.org/0009-0004-5215-9483))

**Version:** 1.0 (December 2026)

**DOI:** [10.5281/zenodo.25071516](https://doi.org/10.5281/zenodo.25071516)

## Overview

This package contains the Stata 17 code that reproduces every table and figure in the article from the raw trade data. The code builds a country–product–year panel for 146 countries and 1,242 HS 4-digit products for 1995–2024. It then estimates the entry models and builds Uzbekistan's opportunity map. The whole pipeline is run by one file, `stata/00_master.do`, and takes about 25 minutes on a desktop PC.

## Data availability and provenance

All raw data come from the Growth Lab at Harvard University's Atlas of Economic Complexity. They are published on Harvard Dataverse under a **CC0 1.0** public-domain dedication. The raw files are not included here because of their size (about 460 MB), but they are free to download. Dataverse shows a short guestbook form before each download.

| File | Size | Dataset |
|---|---|---|
| `hs92_country_product_year_4.csv` | ~431 MB | International Trade Data (HS, 92), [doi:10.7910/DVN/T4CHWJ](https://doi.org/10.7910/DVN/T4CHWJ), version 18.0 |
| `hs92_country_year.csv` | ~0.4 MB | same dataset |
| `hs92_country_country_year.csv` | ~29 MB | same dataset |
| `product_hs92.csv` | ~0.8 MB | Classifications Data, [doi:10.7910/DVN/3BAL1O](https://doi.org/10.7910/DVN/3BAL1O), version 12.0 |
| `location_country.csv` | ~10 KB | same classifications dataset |

The results in the article use the versions listed above, which were current in December 2026. The Growth Lab revises its data with each release, so later versions may give slightly different numbers.

**Derived data included in this package** (folder `data/work/`):

| File | Content |
|---|---|
| `uzb_opportunities.csv` | All 870 candidate products for Uzbekistan in 2024 with density, PCI, COG, sector and opportunity group (Section 5.4 and Fig. 5) |
| `uzb_facts.csv` | Yearly facts for Uzbekistan, 1995–2024: total, gold and unspecified (HS 9999) exports and shares, diversity, products at risk of entry and new entries |
| `ps_nodes.csv`, `ps_edges_1996.csv` | Nodes and edges (proximity ≥ 0.5) of the 1996 product space, for drawing a network map |

## Computational requirements

- **Software:** Stata 17 (any edition). The user-written packages `ftools`, `require`, `reghdfe`, `estout` and `binscatter` are installed from SSC automatically by `00_master.do` on the first run, which needs an internet connection.
- **Memory and disk:** 16 GB RAM is recommended. Intermediate files need about 1.5 GB of free disk space.
- **Runtime** on the author's Windows PC (logs of 10–11 December 2026): import 2 min, build 4 min, descriptives 1 min, regressions 15 min, opportunities under 1 min.

## Instructions

1. Download the five CSV files above into `data/raw/`.
2. Start Stata 17, set `ROOT` to the folder that contains this README, and run the master file:

   ```stata
   global ROOT "C:/path/to/this/folder"
   do "$ROOT/stata/00_master.do"
   ```

3. Tables are written to `manuscript/tables/` (LaTeX), figures to `manuscript/figs/` (PDF and PNG), and one log per step to `stata/logs/`.

To run only some steps, list them before calling the master file, for example `global STEPS "03_descriptives"`. All research parameters, such as the entry horizon, RCA thresholds and reform year, are set in section 2 of `00_master.do`.

The tables, figures and logs from the author's run are included, so the outputs can be compared without rerunning the code.

## Programs

| File | What it does |
|---|---|
| `stata/00_master.do` | Sets paths and parameters, installs packages, runs steps 01–05 |
| `stata/01_import.do` | Imports the raw CSV files into Stata format |
| `stata/02_build.do` | Builds the panel, the entry variable, density and the fixed 1996 product space |
| `stata/03_descriptives.do` | Figures 1–4, Table 2, stylised facts and the numbers quoted in Section 3 |
| `stata/04_regressions.do` | Tables 3–5 (entry models, reform period, robustness) |
| `stata/05_opportunities.do` | Figure 5, Table 6 and the opportunity list |

## List of tables and figures

| Exhibit | Program | Output file |
|---|---|---|
| Table 1 | none (variable definitions written in the text) | — |
| Table 2 | `03_descriptives.do` | `tab2_descriptives.tex` |
| Table 3 | `04_regressions.do` | `tab3_entry.tex` |
| Table 4 | `04_regressions.do` | `tab4_reform.tex` |
| Table 5 | `04_regressions.do` | `tab5_robustness.tex` |
| Table 6 | `05_opportunities.do` | `tab6_opportunities.tex` |
| Figure 1 | `03_descriptives.do` | `fig1_eci_ca5.pdf` |
| Figure 2 | `03_descriptives.do` | `fig2a_uzb_complexity.pdf`, `fig2b_uzb_sectors.pdf` |
| Figure 3 | `03_descriptives.do` | `fig3_strategy_space.pdf` |
| Figure 4 | `03_descriptives.do` | `fig4_binscatter.pdf` |
| Figure 5 | `05_opportunities.do` | `fig5_opportunities.pdf` |
| Numbers in Section 3 | `03_descriptives.do` | end of `stata/logs/03_descriptives.log` |

## Use of AI tools

The Stata code was written with the assistance of the generative AI model Claude Opus 5.5 (Anthropic), used through the Claude Code application. The author ran all code in Stata 17 and reviewed its output.

## Licence

The code and the outputs in this package are released under the MIT License (see `LICENSE`). The raw data belong to the Growth Lab at Harvard University and are released under CC0 1.0.

## References

The Growth Lab at Harvard University (2026). International Trade Data (HS, 92). Harvard Dataverse. https://doi.org/10.7910/DVN/T4CHWJ

The Growth Lab at Harvard University (2026). Classifications Data. Harvard Dataverse. https://doi.org/10.7910/DVN/3BAL1O

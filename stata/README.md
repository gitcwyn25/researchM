# Stata 17 code: Economic complexity of Uzbekistan's exports

Code for the article *The Economic Complexity of Uzbekistan's Exports and Directions for Its Structural Modernization: A Product Space Analysis* (Sunnatilla Tursunov).

## 1. Get the data (free, CC0 licence)

Put these five CSV files in `D:\Desktop\Article\data\raw\`. Harvard Dataverse shows a short guestbook form before each download.

| File | Size | Dataset |
|---|---|---|
| `hs92_country_product_year_4.csv` | ~431 MB | International Trade Data (HS, 92), doi:10.7910/DVN/T4CHWJ |
| `hs92_country_year.csv` | ~0.4 MB | same dataset |
| `hs92_country_country_year.csv` | ~29 MB | same dataset (used only for the export destinations in Section 3) |
| `product_hs92.csv` | ~0.8 MB | Classifications Data, doi:10.7910/DVN/3BAL1O |
| `location_country.csv` | ~10 KB | same classifications dataset |

Dataset pages:
- https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/T4CHWJ
- https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/3BAL1O

## 2. Run

Open Stata 17 and run:

```stata
do "D:/Desktop/Article/stata/00_master.do"
```

The master file installs `ftools`, `require`, `reghdfe`, `estout` and `binscatter` from SSC (needs internet the first time), sets every research parameter, and runs the five steps below. Each step writes a log to `stata/logs/`.

**Memory:** the panel has roughly 5–6 million country–product–year rows; 16 GB RAM is recommended (8 GB may work if other programs are closed). Steps 01–02 take the longest (several minutes each).

## 3. What each file does

| Step | File | Output | Used in |
|---|---|---|---|
| 0 | `00_master.do` | paths, parameters, packages | — |
| 1 | `01_import.do` | `data/work/*.dta` | — |
| 2 | `02_build.do` | `data/work/panel.dta`, `panel_uzb.dta`, product-space edge/node lists | Section 4 |
| 3 | `03_descriptives.do` | Figs 1–4, Table 2, `uzb_facts.csv` | RQ1, Section 5.1–5.3 |
| 4 | `04_regressions.do` | Tables 3, 4, 5 | H1, H2, H3, robustness |
| 5 | `05_opportunities.do` | Fig 5, Table 6, `uzb_opportunities.csv` | RQ4 |

Tables go to `manuscript/tables/*.tex` (booktabs `tabular`), figures to `manuscript/figs/*.pdf` (+ `.png`).

## 4. Key definitions (match the manuscript, Section 4)

- **Entry:** RCA < 0.5 at *t*−1 and *t*, and RCA ≥ 1 at *t*+5. Horizons of 3 and 10 years are also built.
- **Density:** 1 − Atlas `distance`. Robustness: density from a product space fixed in 1996 that excludes Uzbekistan (computed in Mata in `02_build.do`).
- **Post:** windows starting in 2017 or later. With a 5-year horizon the last start year is 2019, so post-reform evidence rests on 2017–2019 (and 2017–2021 with the 3-year horizon, Table 4 col. 4).
- **Fixed effects:** country×year (absorbs income, exchange rate, reforms), product or HS2, product×year (absorbs world demand and PCI).
- **Standard errors:** clustered by country–product (global models) or product (Uzbekistan-only models).

Change parameters (horizon, thresholds, reform year, base year) only in section 2 of `00_master.do`.

## 5. Things to check on the first run

1. `02_build.do` prints the correlation between Atlas density and the fixed-space density. It should be high (roughly above 0.8). If it is low, check the sort order and the balanced panel.
2. `03_descriptives.do` lists Uzbekistan's ECI rank by year. The 2024 rank should be close to the Atlas website (70th of 145). The website uses a slightly different data vintage, so a small gap is normal.
3. Look at the share of gold in `uzb_facts.csv`. If it is large, report the "excluding gold" robustness row prominently.

## 6. Including results in the manuscript

```latex
\begin{table}[width=\linewidth,cols=5,pos=h]
\caption{Relatedness, complexity and the emergence of new exports.}\label{tbl:entry}
\input{tables/tab3_entry.tex}
\end{table}

\begin{figure}
\centering
\includegraphics[width=.8\linewidth]{figs/fig1_eci_ca5.pdf}
\caption{Economic Complexity Index of the Central Asian economies, 1995--2024.}\label{fig:eci}
\end{figure}
```

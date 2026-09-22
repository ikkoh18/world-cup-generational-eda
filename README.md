# World Cup Generations Analysis

Data analysis comparing the performance of football player generations across four World Cups (2014–2026), controlling for age and position.

## Context

Data science portfolio project developed as part of **COM SCI X 450.2 — Exploratory Data Analysis and Data Visualization in R** at UCLA Extension. Compares the Messi/Ronaldo/Neymar generation (Old Era) with the Mbappé/Haaland/Vinícius Jr. generation (New Era), investigating whether there is a real generational shift in performance or whether observed differences are explained by age and position.

## Research questions

- Is there a statistically significant performance difference between the Old Era (2014/2018 World Cups) and the New Era (2022/2026 World Cups), controlling for age and position?
- What is the relationship between market value and on-field production (goals/assists)?
- How does performance vary by position and age band (position-specific age-performance patterns)?

## Dataset

- **~2,929 rows, 15 variables**
- Sources: Standard Stats tables from [fbref.com](https://fbref.com) and Transfermarkt market valuations, via the Kaggle dataset [`davidcariboo/player-scores`](https://www.kaggle.com/datasets/davidcariboo/player-scores)
- Sources merged through a four-stage name-matching cascade
- ~21.9% of rows are missing market value or club — the methodological decision was to **document the missing data transparently rather than impute it or use workarounds** that would introduce false information

## Methodology

- **`generation`**: categorical variable based on *tournament era*, not player age — Old Era = 2014/2018 World Cups; New Era = 2022/2026 World Cups
- **`age_band`**: Young (≤23), Prime (24–29), Veteran (30+)
- **`goals_assists_per90`**: normalized offensive production metric
- **Regression (Model 1)**: confirms the New Era outperforms the Old Era controlling for age and position (adjusted R² = 0.145)
- **Regression (Model 2)**: estimates market value drivers per goal/assist/age
- **K-means (k=4)**: identifies four squad/player profiles

No synthetic or invented data was used at any stage of the analysis.

## Tech stack

- **Base R** (no tidyverse), following patterns established in course lecture materials
- Packages: `ggplot2`, `readxl`, `lattice`, `sf`, `spData`, `countrycode`, `openxlsx`, `vcd`, `plotrix`, `car`/`carData`
- Python/matplotlib for generating chart images embedded in reports

## Repository structure

```
.
├── data/               # raw and processed datasets
├── scripts/            # R analysis scripts
├── figures/            # generated charts and figures (Figs. 1-8 + appendix)
├── report/             # final report (PowerPoint)
└── README.md
```

> Adjust this tree to match your actual folder layout before committing.

## Key findings

- The New Era outperforms the Old Era even after controlling for age and position
- Age and market value have a measurable relationship with offensive production, but don't explain all the variance
- Clustering reveals four distinct player/squad profiles across generations

## Status

Project complete. Final report delivered as PowerPoint (`worldcupgenerationsreport_final_com_interpretacoes.pptx`), with interpretive text inserted below each chart.

## Author

Roberto Ikkoh — Computer Engineering, Universidade Presbiteriana Mackenzie / Data Science Certificate, UCLA Extension

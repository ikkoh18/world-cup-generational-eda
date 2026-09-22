# Step 3 — Cleaning & Transformation

This document explains, in plain language, the cleaning steps applied to `dataset_final.csv` (the output of the merge process, documented separately in `MERGE_EXPLAINED.md`) before moving into exploratory data analysis.

---

## `birth_year = 1900` (sentinel value)

One player (Michael Uchebo, Nigeria, WC-2014) had `birth_year = 1900`, matching the same sentinel pattern used by the source when the real birth date is unknown (the same issue that caused his `age` to be missing in the first place). Since 1900 is not a plausible birth year for a player competing in 2014, it was replaced with `NA`, and `age` was left as `NA` for this row as well, rather than keeping a false value.

A full scan (checking every `birth_year` between 1900 and 1970, a range no realistic World Cup player could fall into) confirmed this affects only **1 row** in the entire dataset (2,929 total) — not a systemic pattern, so no further correction was needed.

---

## Standardizing `position`

fbref stores combined position codes for players who play more than one role (e.g. `"DFMF"`, `"MFFW"`), with the **first code representing the primary position** and the second a secondary one. `"DFMF"` (primarily a defender, also plays midfield) and `"MFDF"` (primarily a midfielder, also plays defense) are genuinely different player profiles, not the same thing written in reverse order — this was confirmed by spot-checking known players in each combined category.

**Limitation worth noting:** fbref only tracks 3 broad outfield categories — `DF` covers both center-backs and full-backs (*laterais*), `MF` covers both defensive midfielders (*volantes*) and attacking/playmaking midfielders, and `FW` covers both wingers and center-forwards. This dataset cannot distinguish those sub-roles; a richer position-tracking source would be needed for that level of detail.

A new column, `position_main`, was created by taking the first two characters of `position`, collapsing all 9 original codes down to 4 clean categories:

| Original codes | → `position_main` |
|---|---|
| `DF` | `DF` |
| `DFMF`, `DFFW` | `DF` |
| `MF` | `MF` |
| `MFDF`, `MFFW` | `MF` |
| `FW` | `FW` |
| `FWMF` | `FW` |
| `GK` | `GK` |

---

## Standardizing `squad`

The `squad` column carried a 2–3 letter country-code prefix from the source (e.g. `"sct Scotland"`, `"uz Uzbekistan"`, `"cd Congo DR"`). A new column, `squad_clean`, strips this prefix using a pattern match (2–3 lowercase letters followed by a space, at the start of the string), leaving just the country name (`"Scotland"`, `"Uzbekistan"`, `"Congo DR"`).

---

## Deduplicating `club`

Checking all 447 unique club names (sorted alphabetically and fully reviewed by hand) surfaced **7 genuine duplicates** — the same club recorded under two different spellings or naming conventions across the fbref/Transfermarkt sources:

| Variant A | Variant B | Reason |
|---|---|---|
| Dinamo Moscow | Dynamo Moscow | Spelling (i/y) |
| FC Krasnodar | FK Krasnodar | Club abbreviation (FC/FK) |
| FC Rostov | FK Rostov | Club abbreviation (FC/FK) |
| Al-Jazira Club | Al-Jazira (Abu Dhabi) | With/without location suffix |
| Club Africain | Club Africain Tunis | With/without country suffix |
| Lokomotiv Moscow | Lokomotiv Moskau | English vs. German spelling |
| Al Ahly FC | El Ahly Cairo | Different transliteration of the Arabic name |

These were merged into a single canonical name each via a new column, `club_clean`, reducing the unique club count from 447 to 440.

**Cases that looked like duplicates but were kept separate**, because they represent genuinely different squads (first team vs. youth/reserve team), not the same entity written differently:

- `Arsenal FC` / `Arsenal FC U21`
- `Borussia Dortmund` / `Borussia Dortmund II`
- `Fulham FC` / `Fulham FC U21`
- `Hertha BSC` / `Hertha BSC U19`
- `KAA Gent` / `KAA Gent U21`
- `Montpellier HSC` / `Montpellier HSC B`
- `Villarreal CF` / `Villarreal CF B`
- `Real Madrid` / `Real Madrid Castilla`

One additional non-error value worth flagging: `"Without Club"` is a legitimate Transfermarkt category for players not currently registered to any club (e.g. free agents), not a data-quality issue — it was left as-is.

---

## Missingness in `club` / `market_value_eur`

This was investigated in depth during the merge process (see `MERGE_EXPLAINED.md`) and is not re-solved here. The decision made was to **leave these 640 rows (~21.9%) as documented `NA`s** rather than impute or drop them — they remain fully usable for any analysis that doesn't require market value or club (e.g. goals, assists, age), and are simply excluded at the point of any analysis that does.

---

## Columns Added in This Step

| New column | Derived from | Purpose |
|---|---|---|
| `position_main` | `position` | Standardized 4-category position (DF/MF/FW/GK) |
| `squad_clean` | `squad` | Country name without the source's abbreviation prefix |
| `club_clean` | `club` | Club name with the 7 known duplicate spellings merged |

`birth_year` and `age` were corrected in place (no new column) for the single sentinel-value row.

---

## What's Next

With cleaning complete, the dataset moves into:

- **Step 4 (Univariate EDA):** distributions of age, goals, assists, minutes, and market value.
- **Step 6 (Feature Engineering):** creation of the `generation` variable (the core age-cutoff variable for the whole project) and `goals_assists_per90`, both still pending.

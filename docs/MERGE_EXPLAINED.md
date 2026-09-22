# How the Merge Works

This document explains, in plain language, how `merge_data_2.R` combines four World Cup datasets (fbref) with player market value data (Transfermarkt) into one final dataset.

---

## The Problem We're Solving

We have two kinds of data, sitting in different files, that don't know about each other:

- **fbref files** (2014, 2018, 2022, 2026): goals, assists, minutes played, cards — one file per World Cup.
- **Transfermarkt files**: market value and club history for ~50,000 professional players worldwide.

Neither source has a shared ID number. The only thing they have in common is the player's **name**. So the whole merge process is really about answering one question, over and over: *"Is this player in fbref the same person as this player in Transfermarkt?"*

---

## Step 1 — Stack the Four World Cups Into One Table

Before: four separate files, one per tournament.

After `bind_rows()`: one table where each player appears once per tournament they played in. A `tournament_id` column (e.g. `"WC-2014"`) is added to every row, so we always know which tournament a row came from once everything is stacked together.

**Example:** Messi played in 2014, 2018, 2022, and 2026 — so after this step, he appears as **four separate rows**, one per tournament. This is intentional: it's what lets us later compare "Messi at age 27" with "Messi at age 35."

---

## Step 2 — Figure Out "Who Is This Player" in Transfermarkt

**Name normalization** (`stri_trans_general`) strips accents so `"Mbappé"` and `"Mbappe"` are treated as the same text. We then match on **normalized name + birth year**: for every row in the fbref data, we search Transfermarkt for someone with the same name and year. If found, we keep their Transfermarkt ID (`player_id_tm`). If not, it's left `NA`.

This exact-name match alone left **417 rows** unmatched.

---

## Step 2.5 — Recover Players Lost to Reversed Name Order

Some names are written in a different word order between sources (e.g. "Kim Min-jae" in fbref vs. "Min-jae Kim" in Transfermarkt — common with Korean and some other naming conventions).

**The code does not "detect" that a name is reversed** — it has no way of knowing. For every player who failed the first match, it mechanically reverses the word order of their name and tries again. If the reversed version now matches something, the player is recovered; if not, they stay unmatched, with no harm done (this only ever runs on players who already failed, so it can never break a correct match).

This step recovered **67 rows**, bringing unmatched rows down to 350.

---

## Step 2.6 — Recover Players via Surname + Birth Year + Country

A second wave of failures comes from nicknames and short forms — "Dani Carvajal" in fbref vs. "Daniel Carvajal" in Transfermarkt, or Spanish/Portuguese double surnames where one source uses the full form and the other doesn't.

Instead of comparing the full name, this step compares just the **last word** of the name (the primary surname), cross-checked against birth year **and** national team's country — the extra country check exists because short surnames alone can match multiple different people, and we only accept a match when it is unambiguous (surname + year + country matches exactly one person in Transfermarkt).

This step recovered additional rows, bringing the total missing `market_value_eur` down from 701 to 640.

---

## Step 2.7 — Manual Overrides for Pure Nicknames

Some players go by a nickname with **no shared text at all** with their registered name — "Memphis" (Memphis Depay), "Juanfran" (Juan Francisco Torres), "Fred" (Frederico Chaves Guedes), "Rayan" (Rayan Vitor Simplício Rocha), and similar cases. No automated string-matching technique can catch these safely, because guessing risks matching the wrong person entirely.

For these, the correct Transfermarkt `player_id` was looked up manually (name + birth year + club history cross-checked to confirm identity) and entered directly into a small lookup table:

```r
manual_overrides <- tribble(
  ~Player,                   ~Born, ~player_id_tm_manual
  , "Memphis",                1994,  167850
  , "Juanfran",                1985,  16635
  , "Fred",                    1983,  31005
  , "Gabriel Magalhães",       1997,  435338
  , "Giorgian de Arrascaeta",  1994,  248410
  , "Fabián Ruiz Peña",        1996,  350219
  , "Rayan",                   2006,  1012564
)
```

This is intentionally small and manual — it only covers a handful of high-profile players identified by inspecting the highest-impact unmatched rows (sorted by goals + assists), not an attempt to resolve every remaining case. Chasing full coverage here has steeply diminishing returns: each additional manual lookup recovers one player while carrying real risk of misidentifying someone with a common nickname.

---

## Step 3 — Fetch Market Value + Club at the Date Closest to Each Tournament

Now that a player's identity is known (`player_id_tm`), we look up their market value history in `player_valuations.csv`, which has **many rows per player** — one for every date their value was re-evaluated, along with their club at that time.

For each player-tournament row, we calculate how many days apart each valuation date is from the tournament date, and keep only the closest one. This gives market value and club **as they were around that specific World Cup**, not today.

---

## A Rejected Idea: Falling Back to "Current" Value/Club

An earlier version of this pipeline tried filling remaining gaps with the player's *current* market value and club (from `players.csv`, which has no date attached) whenever no dated valuation existed at all.

**This was reverted for `club` specifically**, because club is a categorical fact, not an approximation — filling a 2014 row with a player's *2026* club would have been factually wrong, not just imprecise (e.g. it would show a player who played for Barcelona in 2014 as playing for whatever club they're at today). Market value can be treated as a rough approximation and flagged as such; a wrong club cannot. The final pipeline **does not** use this fallback for either column, to avoid introducing an inconsistency worse than a missing value.

---

## Step 4 — Select Final Columns

The final step drops all "helper" columns that only existed to make the matching work (normalized names, date differences, etc.) and keeps the columns actually used for analysis: `player_name, position, squad, club, age, birth_year, tournament_id, matches_played, starts, minutes, goals, assists, yellow_cards, red_cards, market_value_eur`.

---

## Known Limitation (Final State)

After all recovery steps, **640 of 2,929 rows (~21.9%)** are missing `market_value_eur` and `club`. These fall into two categories, both documented rather than force-fixed:

1. **Identity never matched** — the player's name could not be linked to a Transfermarkt record with confidence (remaining nicknames, spelling variants, or genuinely obscure players).
2. **Identity matched, but no valuation exists** — the player was correctly identified, but Transfermarkt has no recorded market value at any date for them (common for players from less-covered leagues or with limited top-flight exposure). Confirmed example: Giorgian de Arrascaeta — correctly matched (`player_id_tm = 248410`), but has no valuation on record near the 2018/2022 tournament dates.

No further automated or manual recovery is planned; the remaining missingness is treated as a genuine, documented limitation of the source data rather than something to eliminate at any cost.

---

## Next Steps (Post-Merge)

With the merged dataset finalized, the project moves into the remaining EDA syllabus steps. Cleaning (Step 3) is documented separately in `CLEANING_EXPLAINED.md`.

- **Step 4 (Univariate EDA):** distributions of age, goals, assists, minutes, and market value.
- **Step 5 (Bivariate/Multivariate EDA):** goals + assists per 90 minutes by age bracket, split by era (2014/2018 vs. 2022/2026); squad-level aggregate market value vs. squad-level aggregate output (for the "do big nations produce more talent" question).
- **Step 6 (Feature Engineering):** `goals_assists_per90`, the `generation` category, squad-level aggregates.
- **Step 7 (Descriptive Modeling):** regression of goals + assists per 90 minutes on age, generation, and position; squad-level correlation between market value and output.

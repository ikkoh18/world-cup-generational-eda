library(tidyverse)
library(stringi)

# ============================================
# STEP 1 — Load the 4 World Cups (fbref)
# ============================================

col_names_no_club <- c("Rk","Player","Pos","Squad","Age","Born","MP","Starts","Min","Nineties",
                       "Gls","Ast","GA","GPK","PK","PKatt","CrdY","CrdR",
                       "Gls_90","Ast_90","GA_90","GPK_90","GA_PK_90","Matches","fbref_id")

col_names_with_club <- c("Rk","Player","Pos","Squad","Age","Club","Born","MP","Starts","Min","Nineties",
                         "Gls","Ast","GA","GPK","PK","PKatt","CrdY","CrdR",
                         "Gls_90","Ast_90","GA_90","GPK_90","GA_PK_90","Matches","fbref_id")

wc2014 <- read_csv("data/raw/2014_WC.txt", skip = 2, col_names = col_names_no_club) %>%
  mutate(tournament_id = "WC-2014")
wc2018 <- read_csv("data/raw/2018_WC.txt", skip = 2, col_names = col_names_no_club) %>%
  mutate(tournament_id = "WC-2018")
wc2022 <- read_csv("data/raw/2022_WC.txt", skip = 2, col_names = col_names_with_club) %>%
  mutate(tournament_id = "WC-2022")
wc2026 <- read_csv("data/raw/2026_WC.txt", skip = 2, col_names = col_names_with_club) %>%
  mutate(tournament_id = "WC-2026")

dataset_fbref <- bind_rows(wc2014, wc2018, wc2022, wc2026)

cat("Total rows after stacking:", nrow(dataset_fbref), "\n")

# ============================================
# STEP 2 — Load Transfermarkt and find player_id by name + birth year
# ============================================

transfermarkt_players <- read_csv("data/raw/players.csv")
valuations <- read_csv("data/raw/player_valuations.csv")

dataset_fbref <- dataset_fbref %>%
  mutate(normalized_name = stri_trans_general(Player, "Latin-ASCII"))

transfermarkt_lookup <- transfermarkt_players %>%
  mutate(
    birth_date_tm = as.Date(date_of_birth),
    birth_year_tm = year(birth_date_tm),
    normalized_name = stri_trans_general(name, "Latin-ASCII")
  ) %>%
  select(player_id_tm = player_id, normalized_name, birth_date_tm, birth_year_tm)

dataset_with_id <- dataset_fbref %>%
  left_join(
    transfermarkt_lookup,
    by = c("normalized_name", "Born" = "birth_year_tm"),
    relationship = "many-to-many"
  )

cat("Total rows after matching player_id:", nrow(dataset_with_id), "\n")

duplicates <- dataset_with_id %>%
  count(Player, tournament_id, name = "n_matches") %>%
  filter(n_matches > 1)

cat("Still-ambiguous players (same name + same birth year):", nrow(duplicates), "\n")

# ============================================
# STEP 3 — Fetch market value + club at the date closest to each tournament
# ============================================

tournament_dates <- tibble(
  tournament_id = c("WC-2014", "WC-2018", "WC-2022", "WC-2026"),
  tournament_date = as.Date(c("2014-06-12", "2018-06-14", "2022-11-20", "2026-06-11"))
)

dataset_with_id <- dataset_with_id %>%
  left_join(tournament_dates, by = "tournament_id")

valuations_prep <- valuations %>%
  select(player_id_tm = player_id, val_date = date, market_value_in_eur, club_from_valuation = current_club_name)

dataset_final <- dataset_with_id %>%
  left_join(valuations_prep, by = "player_id_tm", relationship = "many-to-many") %>%
  mutate(days_diff = abs(as.numeric(val_date - tournament_date))) %>%
  group_by(Player, tournament_id) %>%
  slice_min(days_diff, n = 1, with_ties = FALSE) %>%
  ungroup()

# ============================================
# STEP 4 — Select final columns
# ============================================

dataset_final_reduced <- dataset_final %>%
  select(
    player_name = Player,
    position = Pos,
    squad = Squad,
    club = club_from_valuation,
    age = Age,
    birth_year = Born,
    tournament_id,
    matches_played = MP,
    starts = Starts,
    minutes = Min,
    goals = Gls,
    assists = Ast,
    yellow_cards = CrdY,
    red_cards = CrdR,
    market_value_eur = market_value_in_eur
  )

ncol(dataset_final_reduced)

# ============================================
# STEP 5 — Export to processed folder
# ============================================

write_csv(dataset_final_reduced, "data/processed/dataset_final.csv")
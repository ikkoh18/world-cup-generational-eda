
library(tidyverse)

## Load the final merged dataset (fbref  + Transfermarkt)

df <- read.csv("data/processed/dataset_final.csv")

head(df)
str(df)
summary(df)
names(df)

# Data Acquisition & Audit (merge_explained.md)
install.packages("naniar")
library(naniar)
vis_miss(df)

## Data Cleaning and Transformation-------------------------------------------------------------------

df %>% filter(is.na(age)) %>% select(player_name, squad, tournament_id, birth_year)
df %>% filter(is.na(age)) %>% count(between(birth_year, 1900, 1970))

df %>% 
  filter(between(birth_year, 1900, 1970)) %>% 
  count()
# n
# 1 

# Transforming this birth year in NA 
df <- df %>%
  mutate(
    birth_year = ifelse(birth_year == 1900, NA, birth_year),
    age = ifelse(is.na(birth_year), NA, age)
  )

# Normalize position
unique(df$position)

df %>%
  filter(position %in% c("DFMF", "MFDF")) %>%
  distinct(player_name, position) %>%
  arrange(position, player_name) %>%
  View()

# fbref only classifies outfield players into 3 broad categories — 
# no distinction is made between sub-roles within each:
#   DF (Defender)   -> includes both center-backs AND full-backs 
#   MF (Midfielder) -> includes both defensive midfielders AND 
#                      attacking/playmaking midfielders
#   FW (Forward)    -> includes both wingers and center-forwards
#   GK (Goalkeeper) -> goalkeepers only
# Some players are tagged with a combined code (e.g. "DFMF", "MFFW"), 
# where the FIRST code listed is their primary position and the 
# second is a secondary position they also play.

# Normalize positions ("DF" "MF" "FW" "GK")
# Removing the  "FWMF" "MFDF" "DFMF" MFFW" "DFFW", it's only the first 2 letters that are their first positions
df <- df %>%
  mutate(position_main = str_sub(position, 1, 2))

unique(df$position_main)
count(df, position, position_main)

# Normalize squad 
# Removing abreviations in the begining
unique(df$squad)

df <- df %>%
  mutate(squad_clean = str_remove(squad, "^[a-z]{2,3}\\s"))

# Verifying
unique(df$squad_clean)

# Check and remove duplicates in Clubs
df %>%
  distinct(club) %>%
  arrange(club) %>%
  View()

# Duplicates: Linhas 146 e 149, Linhas 170 e 190, Linhas 180 e 192, Linhas 43 e 44, Linhas 127 e 128,
# Linhas 270 e 271, Linha 33 e 32 

df <- df %>%
  mutate(club_clean = case_when(
    club == "Dynamo Moscow" ~ "Dinamo Moscow",
    club == "FK Krasnodar" ~ "FC Krasnodar",
    club == "FK Rostov" ~ "FC Rostov",
    club == "Al-Jazira (Abu Dhabi)" ~ "Al-Jazira Club",
    club == "Club Africain Tunis" ~ "Club Africain",
    club == "Lokomotiv Moskau" ~ "Lokomotiv Moscow",
    club == "El Ahly Cairo" ~ "Al Ahly FC",
    TRUE ~ club
  ))

n_distinct(df$club)         # before  
n_distinct(df$club_clean)   # after

# Transforming to factor the variables "position_main" and "tournament_id" 
df <- df %>%
  mutate(
    position_main = factor(position_main, levels = c("GK", "DF", "MF", "FW")),
    tournament_id = factor(tournament_id, levels = c("WC-2014", "WC-2018", "WC-2022", "WC-2026"))
  )

levels(df$position_main)
levels(df$tournament_id)

# "market_value" going to millions
df <- df %>%
  mutate(market_value_millions = market_value_eur / 1e6)

head(df)

# Saving the df_cleaned 

df_clean <- df %>%
  select(-position, -squad, -club, -market_value_eur) %>%
  rename(
    position = position_main,
    squad = squad_clean,
    club = club_clean,
    market_value_eur = market_value_millions
  )

write_csv(df_clean, "data/processed/dataset_clean.csv")

## Univariate Exploration-------------------------------------------------------

df <- read_csv("data/processed/dataset_clean.csv")
str(df)

n_distinct(df$goals)
n_distinct(df$age)
n_distinct(df$market_value_eur)

n_distinct(df$squad_clean)
n_distinct(df$position_main)

# Histogram age
ggplot(df, aes(x = age)) +
  geom_histogram(binwidth = 1, fill = "steelblue", color = "white") +
  labs(
    title = "Distribution of Player Age",
    x = "Age",
    y = "Number of Players"
  ) +
  theme_minimal()

## Most of the players have between 21 and 33 years old. The distribution is
## symmetric. We have 1 outlier that is 45. This concentration is important because
## we can define the clusters of the ages

# Histogram market_value_millions
ggplot(df, aes(x = market_value_eur)) +
  geom_histogram(bins = 30, fill = "darkgreen", color = "white") +
  labs(
    title = "Distribution of Player Market Value",
    x = "Market Value (€ millions)",
    y = "Number of Players"
  ) +
  theme_minimal()

## The distribution is right-skewed, with most of the players having relatively
## low market values and a small number of players having very high market values.
## This indicates that high market values are relatively uncommon and that the
## distribution is heavily concentrated at the lower end of the range.

# Barplot goals
ggplot(df, aes(x = factor(goals))) +
  geom_bar(fill = "orange") +
  labs(
    title = "Distribution of Goals Scored per Tournament",
    x = "Goals",
    y = "Number of Players"
  ) +
  theme_minimal()

## Right-skewed, the large majority of the players scored 0 to 1 goal, with very
## few players scoring 4 or more. This raises the question of whether goal production is
## is concentrated among forward players specifically,
## a relationship investigated further in the bivariate analysis


# Barplot position
ggplot(df, aes(x = position)) +
  geom_bar(fill = "purple") +
  labs(
    title = "Number of Players by Position",
    x = "Position",
    y = "Number of Players"
  ) +
  theme_minimal()

## DF and MF have the most number of players, because they cluster Left and Right
## backs and Center backs. The MF have CM, CDM, CAM. Thats why they have more players
## GK have the less because most of the teams only have 3 goalkeepers.

# Barplot top 15 squads
top_squads <- df %>%
  count(squad, sort = TRUE) %>%
  slice_head(n = 15)

ggplot(top_squads, aes(x = reorder(squad, n), y = n)) +
  geom_col(fill = "steelblue") +
  coord_flip() +
  labs(
    title = "Top 15 National Squads by Number of Players in Dataset",
    x = "Squad",
    y = "Number of Players"
  ) +
  theme_minimal()

## This is likely related to the number of World Cup editions represented in the 
## dataset and the number of players recorded for each squad.
## squads that qualified for all four World Cups (e.g., Argentina, Brazil, France, England)
## naturally accumulate more rows than squads that only qualified once or twice

# Histogram Minutes
ggplot(df, aes(x = minutes)) +
  geom_histogram(
    bins = 30,
    fill = "steelblue",
    color = "white"
  ) +
  stat_bin(
    bins = 30,
    geom = "text",
    aes(label = round(after_stat(x), 0)),
    vjust = -0.3,
    size = 3
  ) +
  labs(
    title = "Distribution of Minutes Played",
    x = "Minutes Played",
    y = "Number of Players"
  ) +
  theme_minimal()

## Right-skewed with most of the values between 0 and 400. We have some peaks in 
## ~85, ~280 and ~364. We need to investigate why this happens.
## Rather than an anomaly, this reflects the tournament's own match structure: regular 
## starters eliminated at the same stage naturally accumulate the same total minutes.

# Barplot assists
ggplot(df, aes(x = factor(assists))) +
  geom_bar(fill = "orange") +
  labs(
    title = "Distribution of Assists per Tournament",
    x = "Assists",
    y = "Number of Players"
  ) +
  theme_minimal()

## Right-skewed with most of the players with 0 and 1 assists, and the tails goes
## to 2,3,4 and than jumps to seven that is an outlier

# Barplot Yellow cards
ggplot(df, aes(x = factor(yellow_cards))) +
  geom_bar(fill = "gold") +
  labs(
    title = "Distribution of Yellow Cards per Tournament",
    x = "Yellow Cards",
    y = "Number of Players"
  ) +
  theme_minimal()

## Right-skewed with most of the players with 0, and some have 1 and 2 yellow cards

# Barplot Number of Player by WC
ggplot(df, aes(x = tournament_id)) +
  geom_bar(fill = "steelblue") +
  labs(
    title = "Number of Players by World Cup Tournament",
    x = "Tournament",
    y = "Number of Players"
  ) +
  theme_minimal()

## The 2014 and 2018 WC have the same number of players.
## The WC-2022 have a little bit more and than 2026 have a peak, probably because they 
## added more teams.

# Barplot matchs_played
ggplot(df, aes(x = factor(matches_played))) +
  geom_bar(fill = "darkorange") +
  labs(
    title = "Distribution of Matches Played per Tournament",
    x = "Matches Played",
    y = "Number of Players"
  ) +
  theme_minimal()

## Right-skewed, most of the players played between 1 to 5 matches, but it has 
## a peak in 3 matches played, we need to investigate WHY.

# Bivariate & Multivariate Analysis-------------------------------------------------------------

# Select only the relevant numeric variables
numeric_vars <- df %>%
  select(age, goals, assists, minutes, matches_played, starts, 
         yellow_cards, red_cards, market_value_eur)

# Calculate the correlation matrix
# "pairwise.complete.obs" ignores NA pairwise, without dropping the entire row
cor_matrix <- cor(numeric_vars, use = "pairwise.complete.obs")

# Convert the matrix (wide format) into long format, which ggplot requires
cor_df <- as.data.frame(as.table(cor_matrix))
names(cor_df) <- c("Var1", "Var2", "Correlation")

# Plot the heatmap
ggplot(cor_df, aes(x = Var1, y = Var2, fill = Correlation)) +
  geom_tile(color = "white") +
  geom_text(aes(label = round(Correlation, 2)), size = 3) +
  scale_fill_gradient2(low = "blue", mid = "white", high = "red", midpoint = 0) +
  labs(
    title = "Correlation Heatmap of Numeric Variables",
    x = "", y = ""
  ) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))


# Scatterplot AGExGOALS
ggplot(df, aes(x = age, y = goals)) +
  geom_point(alpha = 0.3, color = "steelblue") +
  geom_smooth(method = "lm", color = "red", se = TRUE) +
  labs(
    title = "Goals vs. Age",
    x = "Age",
    y = "Goals"
  ) +
  theme_minimal()

## The trend line is nearly flat across the full age range (17-45), confirming
## the near-zero correlation seen in the heatmap. Age alone does not
## meaningfully predict goal output when all positions and tournaments are
## pooled together — this supports the need to control for position and
## generation separately (RQ1, RQ4), rather than relying on a simple
## age-goals relationship.


# Scatterplot AGExASSISTS
ggplot(df, aes(x = age, y = assists)) +
  geom_point(alpha = 0.3, color = "steelblue") +
  geom_smooth(method = "lm", color = "red", se = TRUE) +
  labs(
    title = "Assists vs. Age",
    x = "Age",
    y = "Assists"
  ) +
  theme_minimal()

## Like goals, the trend line is essentially flat, indicating no meaningful
## linear relationship between age and assists. The single outlier at 7
## assists (Michael Olise, age ~24) stands out visually but does not pull the
## trend line meaningfully, given the sample size. This reinforces that age
## in isolation is not a strong predictor of attacking output.

# Scatterplot MINUTESxGOALS
ggplot(df, aes(x = minutes, y = goals)) +
  geom_point(alpha = 0.3, color = "steelblue") +
  geom_smooth(method = "lm", color = "red", se = TRUE) +
  labs(
    title = "Minutes vs. Goals",
    x = "Minutes",
    y = "Goals"
  ) +
  theme_minimal()

## There is a slight positive trend — players with more minutes tend to score
## marginally more goals — but the relationship is weak and the spread is
## wide at every minute level. Many players with 400+ minutes still recorded
## 0 goals, while some players with under 200 minutes scored 2-3. This
## suggests minutes played alone is a poor predictor of output; efficiency
## (goals per minute) may be more informative than volume, which motivates
## the goals_assists_per90 variable planned for Step 6.


# Scatterplot GOALSxMARKETVALUE
ggplot(df, aes(x = goals, y = market_value_eur)) +
  geom_point(alpha = 0.3, color = "steelblue") +
  geom_smooth(method = "lm", color = "red", se = TRUE) +
  labs(
    title = "Goals vs. MarketValue",
    x = "Goals",
    y = "MarketValue"
  ) +
  theme_minimal()

## There is a positive, moderate relationship (r ~ 0.39 per the correlation
## heatmap) — players with more goals tend to have higher market value on
## average. However, the relationship is far from deterministic: several
## 0-goal players are valued above 100M, while some scorers remain under
## 10M. This partially supports RQ2 but confirms that market value is not
## driven by goals alone — other factors (age, potential, club, position)
## clearly weigh in too.

# Scatterplot Assists x Marketvalue
ggplot(df, aes(x = assists, y = market_value_eur)) +
  geom_point(alpha = 0.3, color = "steelblue") +
  geom_smooth(method = "lm", color = "red", se = TRUE) +
  labs(
    title = "Assists vs. MarketValue",
    x = "Assists",
    y = "MarketValue"
  ) +
  theme_minimal()

## Similar to goals, there is a positive, moderate relationship between
## assists and market value, with a comparably wide confidence band. The
## pattern closely mirrors the goals-market value relationship, suggesting
## these two output metrics carry similar (and limited) explanatory weight
## for valuation on their own.

# Boxplot Goals x Position
boxplot(goals ~ position, data = df,
        main = "Goals by Position",
        xlab = "Position",
        ylab = "Goals",
        col = "orange")

## As hypothesized in the Step 4 interpretation, FW are the only
## position with a visible box (median near 1, Q3 at 1, extending to 10 in
## outliers), while DF, GK, and MF all collapse to a flat line at 0. Notably,
## MF still shows high-value outliers up to 8 goals despite a flat box —
## suggesting a small number of attacking midfielders contribute significant
## scoring even though the position as a whole rarely does. This confirms
## goal production is structurally concentrated in forwards (RQ4).

# Boxplot marketvalue x position
boxplot(market_value_eur ~ position, data = df,
        main = "Market Value by Position",
        xlab = "Position",
        ylab = "Market Value (€ millions)",
        col = "steelblue")

## FW and MF have the highest medians (~10M) and the highest
## outlier ceiling (up to 200M), while GK has both the lowest median (~7M)
## and a notably lower outlier ceiling (~70M) — the market caps goalkeeper
## valuations well below outfield positions. DF sits between GK and
## FW/MF. This suggests the market rewards attacking positions more than
## defensive ones, only partially aligned with the goals-by-position pattern
## (RQ2, RQ4).

# Boxplot goals by tournament, restricted to players who actually scored
# This avoids the box collapsing to zero from the majority who scored 0
df %>%
  filter(goals > 0) %>%
  boxplot(goals ~ tournament_id, data = ., 
          main = "Goals by Tournament (Scorers Only)",
          xlab = "Tournament", ylab = "Goals", col = "orange")

## As confirmed numerically, WC-2018 stands out with a flattened box (Q1 =
## median = Q3 = 1), meaning over 75% of scorers that tournament scored
## exactly once — a genuinely more even distribution of goals among scorers.
## The other three tournaments show a visible box extending to Q3 = 2,
## indicating a meaningful share of players who scored multiple times. This
## is not a data quality issue (sample sizes are comparable, ~110-179
## scorers per tournament) but reflects real tournament-level variation in
## how concentrated scoring was among top performers.

# Proportion of players who scored at least one goal, per tournament
scorer_rate <- df %>%
  group_by(tournament_id) %>%
  summarise(pct_scored = mean(goals > 0, na.rm = TRUE) * 100)

barplot(scorer_rate$pct_scored, names.arg = scorer_rate$tournament_id,
        main = "Percentage of Players Who Scored, by Tournament",
        ylab = "% of Players", col = "steelblue")

## Contrary to what might be expected from a "more attacking modern game"
## narrative, the percentage of players who scored at least one goal has
## slightly DECREASED across editions: from ~19% in 2014 down to ~17% in
## 2022/2026. Scoring is not becoming more widespread among the player pool
## over time — if anything, output appears marginally more concentrated
## among fewer scorers in recent tournaments. This is a relevant counterpoint
## to any assumption that the newer generation scores "more broadly" than
## the older one (RQ1).


# Boxplot: market value distribution across the 4 World Cup editions
boxplot(market_value_eur ~ tournament_id, data = df,
        main = "Market Value by Tournament",
        xlab = "Tournament",
        ylab = "Market Value (€ millions)",
        col = "steelblue")

## Unlike the flat goals-by-tournament boxes, market value shows a clear,
## visible box in all four editions, with a modest upward trend in both the
## median and the box width from 2014 to 2026. This likely reflects broader
## football market inflation over time (rising transfer fees and valuations
## industry-wide) rather than a change in on-field output, since the
## scoring-percentage trend (Figure above) moved in the opposite direction.
## This is an important caveat for RQ2 and RQ3: market value comparisons
## across tournaments should account for this general inflation, not just
## player performance.

# Check which player(s) are age 40 or older — flagged as a potential outlier in Step 4
df %>% filter(age >= 40) %>% select(player_name, age, squad, tournament_id)

# Check which player recorded 7 assists — flagged as an outlier in the assists distribution
df %>% filter(assists == 7) %>% select(player_name, tournament_id, assists, goals)

# Feature Engineering------------------------------------------------------------

# "generation" = tournament ERA, not raw age. This is what actually separates
# the Messi/Ronaldo/Neymar cohort from the Mbappé/Haaland/Vinícius cohort —
# WHEN they played, not how old any given player happens to be.
df <- df %>%
  mutate(generation = case_when(
    tournament_id %in% c("WC-2014", "WC-2018") ~ "Old Era",
    tournament_id %in% c("WC-2022", "WC-2026") ~ "New Era"
  ))

# Confirm the split makes sense
count(df, generation, tournament_id)

# "age_band" = career stage, used to compare players at the SAME stage
# across eras (e.g. "young players in the Old Era" vs "young players in
# the New Era"). Adjust the cutoffs below (23 and 30) if your research
# suggests different values.
df <- df %>%
  mutate(age_band = case_when(
    age <= 23 ~ "Young (<=23)",
    age >= 30 ~ "Veteran (30+)",
    TRUE ~ "Prime (24-29)"
  ))

# Confirm the distribution across both new variables
count(df, generation, age_band)

# Normalize output by playing time, so a player with few minutes and 1 goal
# isn't compared unfairly to one with many minutes and 1 goal. "per90" means
# "per 90 minutes played" — one full match equivalent.
df <- df %>%
  mutate(goals_assists_per90 = (goals + assists) / (minutes / 90))

# Spot-check with a known player
df %>%
  filter(player_name == "Lionel Messi") %>%
  select(player_name, tournament_id, goals, assists, minutes, goals_assists_per90)

# Sum market value and output across all players of the same squad,
# to test RQ3 (do wealthier squads produce more output?)
squad_summary <- df %>%
  group_by(squad, tournament_id) %>%
  summarise(
    total_market_value = sum(market_value_eur, na.rm = TRUE),
    total_goals_assists = sum(goals + assists, na.rm = TRUE),
    n_players = n(),
    .groups = "drop"
  )

# Preview the result
head(squad_summary)

# Boxplot: goals_assists_per90 by age_band, split by generation
# This directly tests the central research question.
# Restricted to players with at least 90 minutes played (1 full match
# equivalent) — below that, the per90 rate is unreliable, since it
# extrapolates a very short sample into a full-match projection.
df %>%
  filter(minutes >= 90) %>%
  boxplot(goals_assists_per90 ~ age_band + generation, data = .,
          main = "Output per 90 by Age Band and Generation (min. 90 minutes)",
          xlab = "Age Band × Generation",
          ylab = "Goals + Assists per 90",
          col = c("steelblue", "orange"))

ggplot(squad_summary, aes(x = total_market_value, y = total_goals_assists)) +
  geom_point(alpha = 0.6, color = "steelblue") +
  geom_smooth(method = "lm", color = "red", se = TRUE) +
  labs(title = "Squad Total Output vs. Squad Total Market Value",
       x = "Total Squad Market Value (€ millions)",
       y = "Total Goals + Assists") +
  theme_minimal()

# Mean output per 90, by age band and generation — easier to read than boxplot
# when the goal is comparing group averages directly
df %>%
  filter(minutes >= 90) %>%
  group_by(generation, age_band) %>%
  summarise(mean_output = mean(goals_assists_per90, na.rm = TRUE), .groups = "drop")

# Correlation between squad-level total market value and squad-level total
cor(squad_summary$total_market_value, squad_summary$total_goals_assists, use = "complete.obs")

## r = 0.72 — a STRONG positive correlation, notably higher than the
## individual-player correlation we found earlier (goals x market_value
## ~ 0.39). This makes sense statistically: at the individual level, a lot
## of noise exists (an expensive player having a bad tournament, a cheap
## player overperforming, defenders priced high but structurally unlikely
## to score). When output and value are SUMMED across an entire squad,
## that individual-level noise cancels out, and the relationship between
## squad wealth and squad output becomes much clearer

# Descriptive Modeling
# Same minimum-minutes filter used in Step 6, for the same reason:
# unreliable per90 rates from very short appearances would distort the model
model_data <- df %>%
  filter(minutes >= 90)

model1 <- lm(goals_assists_per90 ~ generation + age_band + position, data = model_data)

summary(model1)

# Standardize variables before clustering — value (millions) and output
# (goals+assists, tens) are on very different scales, and without scaling,
# market value would dominate the distance calculation
squad_scaled <- squad_summary %>%
  filter(!is.na(total_market_value), !is.na(total_goals_assists)) %>%
  mutate(
    value_scaled = scale(total_market_value)[,1],
    output_scaled = scale(total_goals_assists)[,1]
  )

# Run k-means with k=4 clusters
set.seed(123)  # ensures reproducible results, since k-means has a random starting point
kmeans_result <- kmeans(squad_scaled[, c("value_scaled", "output_scaled")], centers = 4)

# Attach the cluster assignment back to the squad data
squad_scaled$cluster <- as.factor(kmeans_result$cluster)

# Preview, sorted by cluster
squad_scaled %>%
  select(squad, tournament_id, total_market_value, total_goals_assists, cluster) %>%
  arrange(cluster)

# Visualize the clusters
ggplot(squad_scaled, aes(x = total_market_value, y = total_goals_assists, color = cluster)) +
  geom_point(size = 2, alpha = 0.7) +
  labs(
    title = "Squad Clusters by Market Value and Output",
    x = "Total Squad Market Value (€ millions)",
    y = "Total Goals + Assists",
    color = "Cluster"
  ) +
  theme_minimal()

# Same minimum-minutes filter as Model 1, for the same reason
model_data <- df %>%
  filter(minutes >= 90)

model2 <- lm(market_value_eur ~ goals + assists + age + position, data = model_data)

summary(model2)

squad_scaled %>%
  filter(cluster %in% c(1, 2)) %>%
  select(squad, tournament_id, total_market_value, total_goals_assists, cluster) %>%
  arrange(cluster, desc(total_goals_assists)) %>%
  View()
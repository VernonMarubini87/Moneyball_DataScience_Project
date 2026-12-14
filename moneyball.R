# =====================================================================================
# Moneyball: replacing three players for the 2002 Oakland Athletics on a budget
#
# In 2001 Oakland lost Jason Giambi (giambja01), Johnny Damon (damonjo01) and
# Olmedo Saenz (saenzol01). The task: find three replacement players who together
#   1. cost no more than $15 million in salary,
#   2. have at least as many at-bats (AB) as the three lost players, and
#   3. have a mean on-base percentage (OBP) at least as high as the lost players'.
#
# Data: Lahman Baseball Database (data/Batting.csv from 1985, data/Salaries.csv).
# Run from the project folder:  Rscript moneyball.R
# =====================================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
})

dir.create("results", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)

# ---- 1. Load data (relative paths, so the script runs on any machine) ---------------
# read.csv turns the "2B"/"3B" columns into valid R names X2B/X3B.
batting  <- read.csv("data/Batting.csv")
salaries <- read.csv("data/Salaries.csv")
people   <- read.csv("data/People.csv") %>% mutate(name = paste(nameFirst, nameLast))

# ---- 2. One row per player per season -----------------------------------------------
# A player traded mid-season has one row per team ("stint"). Merging those rows with
# salaries as they are would split their season, so add the stints together first.
batting <- batting %>%
  filter(yearID >= 1985) %>%                     # salary data starts in 1985
  group_by(playerID, yearID) %>%
  summarise(across(c(AB, H, X2B, X3B, HR, BB, HBP, SF), ~ sum(.x, na.rm = TRUE)),
            .groups = "drop")

salaries <- salaries %>%
  group_by(playerID, yearID) %>%
  summarise(salary = sum(salary), .groups = "drop")

# ---- 3. Moneyball statistics --------------------------------------------------------
batting <- batting %>%
  mutate(
    X1B = H - X2B - X3B - HR,                    # singles aren't in the data: derive them
    BA  = H / AB,                                # batting average
    OBP = (H + BB + HBP) / (AB + BB + HBP + SF), # on-base percentage
    SLG = (X1B + 2 * X2B + 3 * X3B + 4 * HR) / AB # slugging average
  )

combo <- inner_join(batting, salaries, by = c("playerID", "yearID"))

# ---- 4. The players Oakland lost ----------------------------------------------------
lost_ids <- c("giambja01", "damonjo01", "saenzol01")
lost <- combo %>%
  filter(yearID == 2001, playerID %in% lost_ids) %>%
  left_join(select(people, playerID, name), by = "playerID") %>%
  select(name, playerID, AB, OBP, SLG, salary)

target_AB  <- sum(lost$AB)
target_OBP <- mean(lost$OBP)
budget     <- 15e6

cat("Lost players (2001):\n"); print(lost)
cat(sprintf("\nTargets: combined AB >= %d, mean OBP >= %.3f, combined salary <= $%s\n",
            target_AB, target_OBP, format(budget, big.mark = ",", scientific = FALSE)))

# ---- 5. Candidate replacements ------------------------------------------------------
# 2001 players, excluding the lost three, with a meaningful number of at-bats.
candidates <- combo %>%
  filter(yearID == 2001, !playerID %in% lost_ids, AB >= 300, salary <= budget) %>%
  select(playerID, AB, OBP, SLG, salary)

# To keep the search fast, consider the 60 highest-OBP candidates (about 34,000 trios).
pool <- candidates %>% arrange(desc(OBP)) %>% slice_head(n = 60)

# ---- 6. Check every trio against all three constraints ------------------------------
trios <- combn(nrow(pool), 3)
evaluate <- function(idx) {
  p <- pool[idx, ]
  c(total_AB = sum(p$AB), mean_OBP = mean(p$OBP), total_salary = sum(p$salary))
}
scores <- t(apply(trios, 2, evaluate))
valid  <- which(scores[, "total_AB"] >= target_AB &
                scores[, "mean_OBP"] >= target_OBP &
                scores[, "total_salary"] <= budget)
cat(sprintf("\n%d of %d trios meet all three constraints.\n", length(valid), ncol(trios)))

describe <- function(i, label) {
  p <- pool[trios[, i], ] %>% left_join(select(people, playerID, name), by = "playerID")
  data.frame(option = label, name = p$name, playerID = p$playerID, AB = p$AB,
             OBP = round(p$OBP, 3), salary = p$salary,
             trio_AB = unname(scores[i, "total_AB"]),
             trio_mean_OBP = round(unname(scores[i, "mean_OBP"]), 3),
             trio_salary = unname(scores[i, "total_salary"]), row.names = NULL)
}

best_obp  <- valid[which.max(scores[valid, "mean_OBP"])]
cheapest  <- valid[which.min(scores[valid, "total_salary"])]
answer <- rbind(describe(best_obp, "Highest mean OBP"),
                describe(cheapest, "Cheapest"))
cat("\nRecommended trios:\n"); print(answer, row.names = FALSE)
write.csv(answer, "results/replacement_options.csv", row.names = FALSE)
write.csv(lost, "results/lost_players.csv", row.names = FALSE)

# ---- 7. Chart: where the picks sit in the 2001 market -------------------------------
picks <- answer %>% distinct(playerID, option)
plot_data <- combo %>%
  filter(yearID == 2001, AB >= 300) %>%
  mutate(group = case_when(
    playerID %in% lost_ids ~ "Lost player",
    playerID %in% picks$playerID[picks$option == "Highest mean OBP"] ~ "Pick: highest OBP",
    playerID %in% picks$playerID ~ "Pick: cheapest",
    TRUE ~ "Other 2001 players"))

p <- ggplot(plot_data, aes(OBP, salary / 1e6, colour = group)) +
  geom_point(data = filter(plot_data, group == "Other 2001 players"), alpha = 0.35) +
  geom_point(data = filter(plot_data, group != "Other 2001 players"), size = 3) +
  scale_colour_manual(values = c("Other 2001 players" = "grey60", "Lost player" = "#c0392b",
                                 "Pick: highest OBP" = "#2b8a7e", "Pick: cheapest" = "#d9822b")) +
  labs(title = "2001: on-base percentage vs salary (players with 300+ at-bats)",
       x = "On-base percentage (OBP)", y = "Salary ($ millions)", colour = NULL) +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
ggsave("figures/obp_vs_salary_2001.png", p, width = 8, height = 5, dpi = 120)

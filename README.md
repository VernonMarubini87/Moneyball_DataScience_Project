# ⚾ Moneyball in R: Replacing Three Players on a Budget

Recreates the Oakland Athletics' 2002 "Moneyball" problem in R. Oakland lost three players after the 2001 season and needed to replace them cheaply, using **on-base percentage (OBP)**, a statistic the market undervalued at the time.

## The problem

| Lost player | At-bats | OBP | 2001 salary |
|---|---|---|---|
| Jason Giambi | 520 | .477 | $4.1m |
| Johnny Damon | 644 | .324 | $7.1m |
| Olmedo Sáenz | 305 | .291 | $0.3m |

Find **three 2001 players** who together:

1. cost **no more than $15 million**,
2. have **at least 1,469 at-bats**, the lost players' combined total, and
3. have a **mean OBP of at least .364**, the lost players' average.

## Approach

1. **Calculate the statistics:** batting average, OBP and slugging. Singles aren't in the data, so they're derived as hits − doubles − triples − home runs.
2. **Combine traded players' rows:** a player traded mid-season has one row per team, so these are added up into one row per player per season before joining with salaries.
3. **Search every trio:** all 34,220 trios from the 60 highest-OBP candidates (2001, 300+ at-bats, excluding the lost players) are checked against all three constraints together. **12,369 trios qualify.**

## Results

| Option | Players | Combined at-bats | Mean OBP | Total salary |
|---|---|---|---|---|
| **Highest OBP** | Barry Bonds (.515), Lance Berkman (.430), Albert Pujols (.403) | 1,643 | **.449** | $10.8m |
| **Cheapest** | Albert Pujols (.403), Doug Mientkiewicz (.387), Juan Pierre (.378) | 1,750 | .389 | **$0.63m** |

- **Albert Pujols appears in both:** in his rookie season he had a .403 OBP on a $200,000 salary, exactly the kind of undervalued player Moneyball looks for.
- **The cheapest trio beats the lost players' OBP for about 5% of their combined $11.5m salary.**
- **A real front office would also weigh** defence, position and whether a player could actually be signed or traded for. Salaries also come from 2001 contracts: a star like Bonds would have cost far more to sign. So this analysis shows the method, not a shopping list.

![OBP vs salary](figures/obp_vs_salary_2001.png)

## Bugs fixed from the first version

| Problem | Fix |
|---|---|
| `X1B` (singles) doesn't exist in the data, so slugging came out as NA | Derived as `H - X2B - X3B - HR` |
| `read_csv` names the columns `2B`/`3B`, so `X2B`/`X3B` also failed | `read.csv`, which creates valid names |
| Hard-coded `C:/Users/User/Desktop/` paths | Relative `data/` paths |
| Traded players had their season split across several rows | Stints combined per player-season |
| Only a per-player salary filter (< $8m); the real constraints were never checked | Every trio tested against all three constraints |
| `saenzol01` labelled as "Ray Olmedo" | It's **Olmedo Sáenz** |
| The README never named the replacement players | Results table above |

## Run it

```r
# from the project folder
install.packages(c("dplyr", "ggplot2"))
source("moneyball.R")   # or: Rscript moneyball.R
```

Outputs go to `results/` (lost players and recommended trios) and `figures/`.

**Data:** [Lahman Baseball Database](https://sabr.org/lahman-database/) (CC BY-SA 3.0), included in `data/` (batting from 1985, salaries, player names).

**Author:** Vernon Marubini · [Portfolio](https://vernonmarubini87.github.io) · [LinkedIn](https://www.linkedin.com/in/vernon-marubini-04321a20/)

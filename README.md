# footballcharts — R Client for the Football Charts API & Probability Toolkit

[![R-universe](https://ddevetak.r-universe.dev/badges/footballcharts)](https://ddevetak.r-universe.dev/footballcharts)

Zero-dependency R client for the **[Football Charts REST API](https://www.football-charts.com/developers?ref=r-pkg)** across **98 men's, lower-division, and women's football (soccer) leagues in 44 countries**:
- League tables (`classic`, `luck` / `xPTS`, `goals`), finished match results with half-time scores, UTC kickoff times, and first-goal minutes;
- Per-match **xG (64 leagues), shots, passes, corners, fouls, cards, market-average closing odds (17 columns), and 10-second live scores** on paid keys;
- **1-line drop-in `football-data.co.uk` schema reader** (`fc_read_football_data("E0", "2024-2025")`) supporting all 36 `football-data.co.uk` division codes (`E0`, `D1`, `SP1`, `I1`, `F1`, `BRA`, `JPN`, ...) plus all 62 additional Football Charts leagues;
- Calibrated upcoming fixture probabilities (`dc_v2` published model + `dc_base` baseline) and 10,000-simulation Monte Carlo season projections;
- Local statistical toolkit matching the [Football Charts Calculator](https://www.football-charts.com/tools/dixon-coles-calculator): `fc_dixon_coles_matrix()`, `fc_poisson_binomial_pmf()`, `fc_devig_power()`, and `fc_devig_shin()`.

Built for R sports analysts, `ggplot2` visualizers, and modelers migrating from archived/blocked scrapers (`worldfootballR`, FBref) or `football-data.co.uk` CSVs.

## Installation

Pre-built binaries from [R-universe](https://ddevetak.r-universe.dev/footballcharts) (zero C/C++ compilation, zero external package dependencies):

```r
install.packages("footballcharts", repos = c("https://ddevetak.r-universe.dev", "https://cloud.r-project.org"))
```

Or directly from GitHub:

```r
remotes::install_github("ddevetak/footballcharts-r")
```

## Quick Start

Every free endpoint works without a key (25 requests/day per IP). Register a free key in one line for 200 requests/day across all 98 leagues (current + previous season):

```r
library(footballcharts)

# Optional: register a free API key (saved for this R session)
# fc_register_key("you@example.com", use = "model")
# Or set an existing key (add FC_API_KEY=fc_... or FOOTBALLCHARTS_API_KEY=fc_... to ~/.Renviron):
# fc_set_key("fc_...")

# 1. List all 98 leagues (with football-data.co.uk division codes)
leagues <- fc_leagues()
head(leagues[, c("league", "fd_code", "country", "name", "seasons")])

# 2. Expected-points ("luck") standings table
pl_table <- fc_table("premier", view = "luck")

# 3. Finished matches (paid keys automatically include xG, stats & 17 closing-odds columns)
results <- fc_results("E0", season = "2025-2026")

# 4. 1-line drop-in replacement for football-data.co.uk CSVs
fd <- fc_read_football_data("E0", season = "2024-2025")
head(fd[, c("Div", "Date", "HomeTeam", "AwayTeam", "FTHG", "FTAG", "FTR", "AvgH", "AvgD", "AvgA", "HomeXG")])

# 5. Upcoming fixtures with calibrated model probabilities
fixtures <- fc_fixtures("premier")
head(fixtures[, c("match_date", "home_team", "away_team", "model", "p_home", "p_draw", "p_away", "p_over_25")])

# 6. Local Dixon-Coles matrix & fair-odds de-vigging
M <- fc_dixon_coles_matrix(lambda = 1.15, mu = 1.55, rho = -0.06)
fc_devig_power(c(3.54, 3.46, 2.03))
fc_devig_shin(c(3.54, 3.46, 2.03))
```

## Migrating from `worldfootballR`, FBref, or `football-data.co.uk`

Following the archival of `worldfootballR` (September 2025), FBref data/Cloudflare changes (2026), and Pinnacle removal from `football-data.co.uk`:

| Former Workflow | `footballcharts` Equivalent |
| :--- | :--- |
| `worldfootballR::fb_match_results(country = "ENG", ...)` | `fc_results("ENG-Premier League", season = "2025-2026")` |
| `worldfootballR::fb_season_team_stats(..., "standard")` | `fc_table("premier", view = "luck")` |
| `read.csv("https://www.football-data.co.uk/mmz4281/2425/E0.csv")` | `fc_read_football_data("E0", season = "2024-2025")` |
| Per-match `xG` (64 leagues), shots & 17 closing-odds columns | `fc_results("E0", season = "2024-2025")` *(Personal / Commercial key)* |
| Pre-match calibrated probabilities | `fc_fixtures("premier")` |
| Open CC BY 4.0 goal-minute CSV (Zenodo) | `fc_open_dataset()` |

## Attribution & License

Code is MIT-licensed. When publishing charts or notebooks built on Football Charts data, credit **"Data by football-charts.com"** and link `attr(df, "source_url")`. Statistics and calibrated probabilities — never betting advice.

library(footballcharts)

ns <- asNamespace("footballcharts")

# 1. Key env management (FC_API_KEY + FOOTBALLCHARTS_API_KEY fallback)
Sys.unsetenv("FC_API_KEY")
Sys.unsetenv("FOOTBALLCHARTS_API_KEY")
stopifnot(identical(fc_get_key(), ""))
Sys.setenv(FOOTBALLCHARTS_API_KEY = "fc_fallback_key")
stopifnot(identical(fc_get_key(), "fc_fallback_key"))
fc_set_key("fc_unit_test_1234567890")
stopifnot(identical(fc_get_key(), "fc_unit_test_1234567890"))
Sys.unsetenv("FC_API_KEY")
Sys.unsetenv("FOOTBALLCHARTS_API_KEY")
stopifnot(identical(fc_get_key(), ""))

# 2. League alias & football-data.co.uk division code resolution
stopifnot(identical(fc_resolve_league("E0"), "premier"))
stopifnot(identical(fc_resolve_league("e1"), "cha"))
stopifnot(identical(fc_resolve_league("D1"), "germany1"))
stopifnot(identical(fc_resolve_league("SP1"), "spain1"))
stopifnot(identical(fc_resolve_league("SC0"), "scot-premier"))
stopifnot(identical(fc_resolve_league("BRA"), "brazil1"))
stopifnot(identical(fc_resolve_league("ENG-Premier League"), "premier"))
stopifnot(identical(fc_resolve_league("germany3"), "germany3"))

# 3. Default base URL & URL builder
u <- ns$.fc_build_url("/leagues/premier/results/", list(season = "2026-2027", team = NULL))
stopifnot(identical(u, "https://api.football-charts.com/api/v1/leagues/premier/results/?season=2026-2027"))

# 4. Results with stats + 17 closing-odds columns + football-data.co.uk drop-in
sample_json <- '{
  "league": "premier",
  "season": "2026-2027",
  "source_url": "https://www.football-charts.com/leagues/england/premier-league?ref=api",
  "matches": [
    {
      "id": 101,
      "date": "2026-08-21",
      "time": "19:00:00",
      "kickoff_utc": "2026-08-21T19:00:00Z",
      "homeTeam": "Arsenal",
      "awayTeam": "Chelsea",
      "score": "2:1",
      "ht_result": "1:0",
      "first_goal_time": 14,
      "goalless": false,
      "stage": "league",
      "stats": {
        "home": {"xg": 2.18, "shots": 16, "shots_on_target": 6, "possession_pct": 58, "passes": 512, "corners": 7, "fouls": 9, "yellow_cards": 1, "red_cards": 0, "offsides": 2, "saves": 2},
        "away": {"xg": 0.91, "shots": 8, "shots_on_target": 3, "possession_pct": 42, "passes": 369, "corners": 3, "fouls": 12, "yellow_cards": 3, "red_cards": 1, "offsides": 1, "saves": 4}
      },
      "closing_odds": {
        "timing": "close",
        "ft_1x2": {"home": 1.85, "draw": 3.60, "away": 4.20},
        "ft_ou_2_5": {"over": 1.72, "under": 2.10},
        "ft_ou_3_5": {"over": 2.80, "under": 1.42},
        "ft_bts": {"yes": 1.75, "no": 2.05},
        "ht_1x2": {"home": 2.40, "draw": 2.25, "away": 4.50},
        "ht_ou_0_5": {"over": 1.32, "under": 3.25},
        "ht_ou_1_5": {"over": 2.65, "under": 1.48}
      }
    },
    {
      "id": 102,
      "date": "2026-08-22",
      "time": "14:00:00",
      "kickoff_utc": "2026-08-22T14:00:00Z",
      "homeTeam": "Everton",
      "awayTeam": "Fulham",
      "score": "0:0",
      "ht_result": "0:0",
      "first_goal_time": null,
      "goalless": true,
      "stage": "league"
    }
  ]
}'

parsed <- ns$.fc_parse_json(sample_json)
df_res <- ns$.fc_tidy_results(parsed)
stopifnot(nrow(df_res) == 2L)
stopifnot(identical(df_res$home_team[1], "Arsenal"))
stopifnot(abs(df_res$home_xg[1] - 2.18) < 1e-6)
stopifnot(identical(df_res$home_shots[1], 16L))
stopifnot(identical(df_res$away_red_cards[1], 1L))
stopifnot(abs(df_res$odds_ft_1x2_home[1] - 1.85) < 1e-6)
stopifnot(abs(df_res$odds_ft_ou_2_5_over[1] - 1.72) < 1e-6)
stopifnot(identical(df_res$odds_timing[1], "close"))
stopifnot(is.na(df_res$odds_ft_1x2_home[2]))
stopifnot(grepl("football-charts.com", attr(df_res, "source_url")))

df_fd <- ns$.fc_tidy_football_data(parsed, include_fc_extras = TRUE)
stopifnot(identical(df_fd$Div, c("E0", "E0")))
stopifnot(identical(df_fd$FTR, c("H", "D")))
stopifnot(identical(df_fd$HTR, c("H", "D")))
stopifnot(identical(df_fd$Time, c("19:00", "14:00")))
stopifnot(identical(df_fd$HS[1], 16L))
stopifnot(identical(df_fd$AR[1], 1L))
stopifnot(abs(df_fd$AvgH[1] - 1.85) < 1e-6)
stopifnot(abs(df_fd[["Avg>2.5"]][1] - 1.72) < 1e-6)
stopifnot(abs(df_fd$HomeXG[1] - 2.18) < 1e-6)

df_fd_strict <- ns$.fc_tidy_football_data(parsed, include_fc_extras = FALSE)
stopifnot(ncol(df_fd_strict) == 28L)
stopifnot(!("HomeXG" %in% names(df_fd_strict)))

# 5. Fixtures (prefers published dc_v2 over dc_base, keeps dc_base_* columns)
fix_json <- '{
  "league": "premier",
  "source_url": "https://www.football-charts.com/leagues/england/premier-league?ref=api",
  "matches": [{
    "slug": "england/premier-league/2026-11-21-arsenal-vs-chelsea",
    "match_date": "2026-11-21",
    "time": "15:00",
    "home_team": "Arsenal",
    "away_team": "Chelsea",
    "url": "https://www.football-charts.com/predictions/england/premier-league/2026-11-21-arsenal-vs-chelsea?ref=api",
    "model_predictions": {
      "dc_v2": {"model": "dc_ml_v1", "raw": {
        "home": 0.52, "draw": 0.25, "away": 0.23, "over_2.5": 0.55,
        "btts_yes": 0.50, "ht_over_1.5": 0.34,
        "expected_home_goals": 1.70, "expected_away_goals": 1.10
      }},
      "dc_base": {"model": "dc_v2.0", "raw": {
        "home": 0.56, "draw": 0.24, "away": 0.20, "over_2.5": 0.61,
        "btts_yes": 0.58, "ht_over_1.5": 0.37,
        "expected_home_goals": 1.88, "expected_away_goals": 1.09
      }}
    }
  }]
}'
df_fix <- ns$.fc_tidy_fixtures(ns$.fc_parse_json(fix_json))
stopifnot(nrow(df_fix) == 1L)
stopifnot(identical(df_fix$model[1], "dc_ml_v1"))
stopifnot(abs(df_fix$p_home[1] - 0.52) < 1e-6)
stopifnot(abs(df_fix$p_over_25[1] - 0.55) < 1e-6)
stopifnot(abs(df_fix$dc_base_p_home[1] - 0.56) < 1e-6)

# 6. Live scores tidying
live_json <- '{
  "matches": [{
    "league": "premier",
    "kickoff_utc": "2026-12-06T16:30:00Z",
    "home_team": "Tottenham",
    "away_team": "Arsenal",
    "status": "1H",
    "minute": 34,
    "minute_extra": 0,
    "score": {"home": 1, "away": 1},
    "half_time": {"home": null, "away": null},
    "model_predictions_prematch": {"home": 0.275, "draw": 0.266, "away": 0.458},
    "slug": "england/premier-league/2026-12-06-tottenham-vs-arsenal",
    "url": "https://www.football-charts.com/predictions/england/premier-league/2026-12-06-tottenham-vs-arsenal"
  }]
}'
df_live <- ns$.fc_tidy_live(ns$.fc_parse_json(live_json))
stopifnot(nrow(df_live) == 1L)
stopifnot(identical(df_live$minute[1], 34L))
stopifnot(identical(df_live$home_score[1], 1L))
stopifnot(abs(df_live$p_away[1] - 0.458) < 1e-6)

# 7. Projection tidying
proj_json <- '{
  "source_url": "https://www.football-charts.com/leagues/england/premier-league/projection?ref=api",
  "projection": {
    "league": "premier",
    "season": "2026-2027",
    "teams": {
      "Chelsea": {"played": 11, "pts_now": 20, "mean_pts": 68.4, "p10_pts": 59, "p90_pts": 78, "title": 0.04, "top4": 0.52, "bottom3": 0.0},
      "Arsenal": {"played": 11, "pts_now": 27, "mean_pts": 83.2, "p10_pts": 75, "p90_pts": 91, "title": 0.72, "top4": 0.99, "bottom3": 0.0}
    }
  }
}'
df_proj <- ns$.fc_tidy_projection(ns$.fc_parse_json(proj_json))
stopifnot(identical(df_proj$team, c("Arsenal", "Chelsea")))

# 8. Local mathematical & de-vig functions
M <- fc_dixon_coles_matrix(1.1523, 1.5522, rho = -0.060448, max_goals = 12L)
stopifnot(abs(sum(M) - 1.0) < 1e-12)
stopifnot(abs(M[2L, 2L] - 0.126898) < 1e-3)

pb <- fc_poisson_binomial_pmf(c(0.5, 0.5))
stopifnot(abs(sum(pb) - 1.0) < 1e-12)
stopifnot(abs(pb[["1"]] - 0.5) < 1e-12)

pw <- fc_devig_power(c(3.54, 3.46, 2.03))
stopifnot(abs(sum(pw$probs) - 1.0) < 1e-9)
sh <- fc_devig_shin(c(3.54, 3.46, 2.03))
stopifnot(abs(sum(sh$probs) - 1.0) < 1e-9)

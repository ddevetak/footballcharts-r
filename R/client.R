# Tidy R client for the Football Charts API (https://www.football-charts.com/developers)

.fc_env <- new.env(parent = emptyenv())
.fc_env$base_url <- "https://api.football-charts.com/api/v1"

# 36 football-data.co.uk division / extra codes -> Football Charts league keys
.fc_fd_to_fc <- c(
  E0 = "premier", E1 = "cha", E2 = "eng1", E3 = "eng2", EC = "national",
  SC0 = "scot-premier", SC1 = "scot-champ", SC2 = "scot1", SC3 = "scot2",
  D1 = "germany1", D2 = "germany2",
  I1 = "italy1", I2 = "italy2",
  SP1 = "spain1", SP2 = "spain2",
  F1 = "france1", F2 = "france2",
  N1 = "holland1", B1 = "belgium1", P1 = "portugal1", T1 = "turkey1", G1 = "greece1",
  AUT = "austria1", BRA = "brazil1", CHN = "china", DNK = "denmark1",
  FIN = "finland1", IRL = "ireland1", JPN = "japan1", NOR = "norway",
  POL = "poland1", ROU = "romania1", RUS = "russia", SWE = "sweden1",
  SWZ = "swiss1", USA = "usa1"
)

.fc_fc_to_fd <- stats::setNames(names(.fc_fd_to_fc), unname(.fc_fd_to_fc))

.fc_league_aliases <- c(
  "eng-premier league" = "premier",
  "premier league" = "premier",
  "eng-championship" = "cha",
  "esp-la liga" = "spain1",
  "la liga" = "spain1",
  "ita-serie a" = "italy1",
  "serie a" = "italy1",
  "ger-bundesliga" = "germany1",
  "bundesliga" = "germany1",
  "fra-ligue 1" = "france1",
  "ligue 1" = "france1",
  "ned-eredivisie" = "holland1",
  "eredivisie" = "holland1",
  "por-primeira liga" = "portugal1",
  "primeira liga" = "portugal1",
  "usa-major league soccer" = "usa1",
  "major league soccer" = "usa1",
  "eng-women's super league" = "wengland1",
  "women's super league" = "wengland1"
)

fc_resolve_league <- function(league) {
  if (!is.character(league) || length(league) != 1L || !nzchar(trimws(league))) {
    stop("`league` must be a non-empty character string.", call. = FALSE)
  }
  raw <- trimws(league)
  up <- toupper(raw)
  if (up %in% names(.fc_fd_to_fc)) {
    return(unname(.fc_fd_to_fc[[up]]))
  }
  low <- tolower(raw)
  if (low %in% names(.fc_league_aliases)) {
    return(unname(.fc_league_aliases[[low]]))
  }
  low
}

fc_set_key <- function(key) {
  if (!is.character(key) || length(key) != 1L || !nzchar(trimws(key))) {
    stop("`key` must be a non-empty character string starting with 'fc_'.", call. = FALSE)
  }
  Sys.setenv(FC_API_KEY = trimws(key))
  invisible(trimws(key))
}

fc_get_key <- function() {
  k <- trimws(Sys.getenv("FC_API_KEY", unset = ""))
  if (!nzchar(k)) {
    k <- trimws(Sys.getenv("FOOTBALLCHARTS_API_KEY", unset = ""))
  }
  k
}

.fc_build_url <- function(path, query = list()) {
  base <- Sys.getenv("FC_API_BASE_URL", unset = .fc_env$base_url)
  base <- sub("/+$", "", base)
  path <- ifelse(startsWith(path, "/"), path, paste0("/", path))
  keep <- !vapply(query, function(x) is.null(x) || (length(x) == 1L && !nzchar(as.character(x))), logical(1))
  query <- query[keep]
  if (length(query) == 0L) return(paste0(base, path))
  qs <- paste(
    vapply(names(query), function(k) {
      paste0(URLencode(k, reserved = TRUE), "=", URLencode(as.character(query[[k]]), reserved = TRUE))
    }, character(1)),
    collapse = "&"
  )
  paste0(base, path, "?", qs)
}

.fc_http_get <- function(url, api_key = fc_get_key(), accept = "application/json") {
  curl_bin <- Sys.which("curl")
  ua <- "footballcharts/0.3.0 (+https://www.football-charts.com/developers?ref=r-pkg)"

  if (nzchar(curl_bin)) {
    hdr_args <- c("-sS", "-L", "-w", "\n__HTTP_STATUS__:%{http_code}", "-H", paste0("Accept: ", accept), "-H", paste0("User-Agent: ", ua))
    if (nzchar(api_key)) {
      hdr_args <- c(hdr_args, "-H", paste0("Authorization: Bearer ", api_key))
    }
    raw <- suppressWarnings(system2(curl_bin, c(hdr_args, shQuote(url)), stdout = TRUE, stderr = TRUE))
    joined <- paste(raw, collapse = "\n")
    m <- regexpr("\n?__HTTP_STATUS__:([0-9]{3})$", joined)
    if (m > 0L) {
      status <- as.integer(sub(".*__HTTP_STATUS__:([0-9]{3})$", "\\1", joined))
      body <- substr(joined, 1L, m - 1L)
      return(list(status = status, body = body))
    }
  }

  hdrs <- c(Accept = accept, "User-Agent" = ua)
  if (nzchar(api_key)) hdrs["Authorization"] <- paste("Bearer", api_key)
  con <- url(url, headers = hdrs)
  on.exit(close(con), add = TRUE)
  lines <- suppressWarnings(readLines(con, warn = FALSE, encoding = "UTF-8"))
  list(status = 200L, body = paste(lines, collapse = "\n"))
}

.fc_get_json <- function(path, query = list(), api_key = fc_get_key()) {
  u <- .fc_build_url(path, query = query)
  res <- .fc_http_get(u, api_key = api_key, accept = "application/json")
  parsed <- tryCatch(.fc_parse_json(res$body), error = function(e) NULL)
  if (res$status >= 400L) {
    msg <- if (!is.null(parsed$error$message)) parsed$error$message else paste("HTTP", res$status)
    stop(sprintf("Football Charts API error (%d): %s", res$status, msg), call. = FALSE)
  }
  if (is.null(parsed)) {
    stop("Could not parse JSON response from Football Charts API.", call. = FALSE)
  }
  parsed
}

.fc_scalar <- function(x, default = NA) {
  if (is.null(x) || length(x) == 0L) default else x
}

.fc_rows_to_df <- function(rows, cols, check.names = TRUE) {
  if (length(rows) == 0L) {
    empty <- lapply(cols, function(tp) switch(tp, chr = character(0), int = integer(0), num = numeric(0), lgl = logical(0)))
    return(as.data.frame(empty, stringsAsFactors = FALSE, check.names = check.names))
  }
  out <- lapply(names(cols), function(nm) {
    tp <- cols[[nm]]
    switch(
      tp,
      chr = vapply(rows, function(r) as.character(.fc_scalar(r[[nm]], NA_character_)), character(1)),
      int = vapply(rows, function(r) as.integer(.fc_scalar(r[[nm]], NA_integer_)), integer(1)),
      num = vapply(rows, function(r) as.numeric(.fc_scalar(r[[nm]], NA_real_)), numeric(1)),
      lgl = vapply(rows, function(r) as.logical(.fc_scalar(r[[nm]], NA)), logical(1))
    )
  })
  names(out) <- names(cols)
  as.data.frame(out, stringsAsFactors = FALSE, check.names = check.names)
}

.fc_split_score_pair <- function(s) {
  if (is.null(s) || length(s) == 0L || is.na(s) || !nzchar(trimws(as.character(s)))) {
    return(c(NA_integer_, NA_integer_))
  }
  parts <- strsplit(trimws(as.character(s)), "[:\\-]")[[1]]
  if (length(parts) != 2L) return(c(NA_integer_, NA_integer_))
  vals <- suppressWarnings(as.integer(trimws(parts)))
  if (any(is.na(vals))) c(NA_integer_, NA_integer_) else vals
}

.fc_result_letter <- function(h, a) {
  if (is.na(h) || is.na(a)) return(NA_character_)
  if (h > a) "H" else if (a > h) "A" else "D"
}

.fc_hhmm <- function(time_val, kickoff_utc) {
  t_str <- if (is.null(time_val) || is.na(time_val)) "" else trimws(as.character(time_val))
  if (nchar(t_str) >= 5L && substr(t_str, 3L, 3L) == ":") {
    return(substr(t_str, 1L, 5L))
  }
  ko <- if (is.null(kickoff_utc) || is.na(kickoff_utc)) "" else trimws(as.character(kickoff_utc))
  pos <- regexpr("T", ko, fixed = TRUE)
  if (pos > 0L) {
    part <- substr(ko, pos + 1L, nchar(ko))
    if (nchar(part) >= 5L && substr(part, 3L, 3L) == ":") {
      return(substr(part, 1L, 5L))
    }
  }
  NA_character_
}

fc_register_key <- function(email, use = c("model", "research", "product", "trying"), save = TRUE) {
  use <- match.arg(use)
  curl_bin <- Sys.which("curl")
  if (!nzchar(curl_bin)) {
    stop("Registering via R requires system 'curl', or register in 10 seconds at https://www.football-charts.com/developers?ref=r-pkg#key", call. = FALSE)
  }
  u <- .fc_build_url("/keys/register/")
  payload <- sprintf('{"email":"%s","use":"%s","label":"r-pkg"}', gsub('"', "", trimws(email)), use)
  raw <- system2(
    curl_bin,
    c("-sS", "-X", "POST", "-H", "Content-Type: application/json", "-d", shQuote(payload), shQuote(u)),
    stdout = TRUE
  )
  parsed <- .fc_parse_json(paste(raw, collapse = "\n"))
  if (!is.null(parsed$error)) {
    stop(sprintf("Registration failed: %s", parsed$error$message), call. = FALSE)
  }
  if (isTRUE(save) && !is.null(parsed$key)) {
    fc_set_key(parsed$key)
  }
  parsed
}

fc_key_status <- function(api_key = fc_get_key()) {
  if (!nzchar(api_key)) {
    stop("No API key supplied. Set one with fc_set_key('fc_...') or register free at https://www.football-charts.com/developers?ref=r-pkg#key", call. = FALSE)
  }
  .fc_get_json("/keys/status/", api_key = api_key)
}

.fc_tidy_leagues <- function(payload) {
  rows <- lapply(payload$leagues, function(l) {
    seasons <- if (is.null(l$seasons)) "" else paste(unlist(l$seasons), collapse = ",")
    fd_code <- if (!is.null(l$league) && l$league %in% names(.fc_fc_to_fd)) unname(.fc_fc_to_fd[[l$league]]) else NA_character_
    list(
      league = l$league,
      fd_code = fd_code,
      name = l$name,
      country = l$country,
      seasons = seasons,
      url = l$url
    )
  })
  df <- .fc_rows_to_df(rows, list(league = "chr", fd_code = "chr", name = "chr", country = "chr", seasons = "chr", url = "chr"))
  attr(df, "source_url") <- payload$source_url
  df
}

fc_leagues <- function(api_key = fc_get_key()) {
  .fc_tidy_leagues(.fc_get_json("/leagues/", api_key = api_key))
}

.fc_tidy_table <- function(payload) {
  cols <- list(
    position = "int", team = "chr", played = "int", won = "int", drawn = "int", lost = "int",
    goals_for = "int", goals_against = "int", goal_difference = "int", points = "int",
    expected_points = "num", luck_difference = "num", expected_position = "int",
    avg_goals_scored = "num", avg_goals_conceded = "num", last_5_form = "chr"
  )
  df <- .fc_rows_to_df(payload$table, cols)
  df$league <- as.character(.fc_scalar(payload$league, NA_character_))
  df$season <- as.character(.fc_scalar(payload$season, NA_character_))
  attr(df, "source_url") <- payload$source_url
  df
}

fc_table <- function(league, season = NULL, view = c("classic", "luck", "goals"), api_key = fc_get_key()) {
  view <- match.arg(view)
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/table/", URLencode(lg, reserved = TRUE)),
    query = list(season = season, view = view),
    api_key = api_key
  )
  .fc_tidy_table(payload)
}

fc_standings <- function(league, season = NULL, view = c("classic", "luck", "goals"), api_key = fc_get_key()) {
  fc_table(league = league, season = season, view = view, api_key = api_key)
}

.fc_tidy_results <- function(payload) {
  rows <- lapply(payload$matches, function(m) {
    sh <- m$stats$home
    sa <- m$stats$away
    co <- m$closing_odds
    list(
      id = m$id,
      date = m$date,
      time = m$time,
      kickoff_utc = m$kickoff_utc,
      home_team = m$homeTeam,
      away_team = m$awayTeam,
      score = m$score,
      ht_result = m$ht_result,
      first_goal_time = if (is.null(m$first_goal_time)) NA_character_ else as.character(m$first_goal_time),
      goalless = m$goalless,
      stage = m$stage,
      home_xg = sh$xg,
      away_xg = sa$xg,
      home_shots = sh$shots,
      away_shots = sa$shots,
      home_shots_on_target = sh$shots_on_target,
      away_shots_on_target = sa$shots_on_target,
      home_possession_pct = sh$possession_pct,
      away_possession_pct = sa$possession_pct,
      home_passes = sh$passes,
      away_passes = sa$passes,
      home_corners = sh$corners,
      away_corners = sa$corners,
      home_fouls = sh$fouls,
      away_fouls = sa$fouls,
      home_yellow_cards = sh$yellow_cards,
      away_yellow_cards = sa$yellow_cards,
      home_red_cards = sh$red_cards,
      away_red_cards = sa$red_cards,
      home_offsides = sh$offsides,
      away_offsides = sa$offsides,
      home_saves = sh$saves,
      away_saves = sa$saves,
      odds_ft_1x2_home = co$ft_1x2$home,
      odds_ft_1x2_draw = co$ft_1x2$draw,
      odds_ft_1x2_away = co$ft_1x2$away,
      odds_ft_ou_2_5_over = co$ft_ou_2_5$over,
      odds_ft_ou_2_5_under = co$ft_ou_2_5$under,
      odds_ft_ou_3_5_over = co$ft_ou_3_5$over,
      odds_ft_ou_3_5_under = co$ft_ou_3_5$under,
      odds_ft_bts_yes = co$ft_bts$yes,
      odds_ft_bts_no = co$ft_bts$no,
      odds_ht_1x2_home = co$ht_1x2$home,
      odds_ht_1x2_draw = co$ht_1x2$draw,
      odds_ht_1x2_away = co$ht_1x2$away,
      odds_ht_ou_0_5_over = co$ht_ou_0_5$over,
      odds_ht_ou_0_5_under = co$ht_ou_0_5$under,
      odds_ht_ou_1_5_over = co$ht_ou_1_5$over,
      odds_ht_ou_1_5_under = co$ht_ou_1_5$under,
      odds_timing = co$timing
    )
  })
  cols <- list(
    id = "int", date = "chr", time = "chr", kickoff_utc = "chr",
    home_team = "chr", away_team = "chr", score = "chr", ht_result = "chr",
    first_goal_time = "chr", goalless = "lgl", stage = "chr",
    home_xg = "num", away_xg = "num", home_shots = "int", away_shots = "int",
    home_shots_on_target = "int", away_shots_on_target = "int",
    home_possession_pct = "num", away_possession_pct = "num",
    home_passes = "int", away_passes = "int", home_corners = "int", away_corners = "int",
    home_fouls = "int", away_fouls = "int",
    home_yellow_cards = "int", away_yellow_cards = "int",
    home_red_cards = "int", away_red_cards = "int",
    home_offsides = "int", away_offsides = "int",
    home_saves = "int", away_saves = "int",
    odds_ft_1x2_home = "num", odds_ft_1x2_draw = "num", odds_ft_1x2_away = "num",
    odds_ft_ou_2_5_over = "num", odds_ft_ou_2_5_under = "num",
    odds_ft_ou_3_5_over = "num", odds_ft_ou_3_5_under = "num",
    odds_ft_bts_yes = "num", odds_ft_bts_no = "num",
    odds_ht_1x2_home = "num", odds_ht_1x2_draw = "num", odds_ht_1x2_away = "num",
    odds_ht_ou_0_5_over = "num", odds_ht_ou_0_5_under = "num",
    odds_ht_ou_1_5_over = "num", odds_ht_ou_1_5_under = "num",
    odds_timing = "chr"
  )
  df <- .fc_rows_to_df(rows, cols)
  df$league <- as.character(.fc_scalar(payload$league, NA_character_))
  df$season <- as.character(.fc_scalar(payload$season, NA_character_))
  attr(df, "source_url") <- payload$source_url
  df
}

fc_results <- function(league, season = NULL, team = NULL, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/results/", URLencode(lg, reserved = TRUE)),
    query = list(season = season, team = team),
    api_key = api_key
  )
  .fc_tidy_results(payload)
}

.fc_tidy_football_data <- function(payload, include_fc_extras = TRUE) {
  lg <- as.character(.fc_scalar(payload$league, NA_character_))
  sn <- as.character(.fc_scalar(payload$season, NA_character_))
  div_code <- if (!is.na(lg) && lg %in% names(.fc_fc_to_fd)) unname(.fc_fc_to_fd[[lg]]) else lg

  rows <- lapply(payload$matches, function(m) {
    ft <- .fc_split_score_pair(m$score)
    ht <- .fc_split_score_pair(m$ht_result)
    sh <- m$stats$home
    sa <- m$stats$away
    co <- m$closing_odds
    base_row <- list(
      Div = div_code,
      Date = if (is.null(m$date)) NA_character_ else substr(as.character(m$date), 1L, 10L),
      Time = .fc_hhmm(m$time, m$kickoff_utc),
      HomeTeam = m$homeTeam,
      AwayTeam = m$awayTeam,
      FTHG = ft[1L],
      FTAG = ft[2L],
      FTR = .fc_result_letter(ft[1L], ft[2L]),
      HTHG = ht[1L],
      HTAG = ht[2L],
      HTR = .fc_result_letter(ht[1L], ht[2L]),
      HS = sh$shots,
      AS = sa$shots,
      HST = sh$shots_on_target,
      AST = sa$shots_on_target,
      HF = sh$fouls,
      AF = sa$fouls,
      HC = sh$corners,
      AC = sa$corners,
      HY = sh$yellow_cards,
      AY = sa$yellow_cards,
      HR = sh$red_cards,
      AR = sa$red_cards,
      AvgH = co$ft_1x2$home,
      AvgD = co$ft_1x2$draw,
      AvgA = co$ft_1x2$away,
      "Avg>2.5" = co$ft_ou_2_5$over,
      "Avg<2.5" = co$ft_ou_2_5$under
    )
    if (isTRUE(include_fc_extras)) {
      base_row[["Avg>3.5"]] <- co$ft_ou_3_5$over
      base_row[["Avg<3.5"]] <- co$ft_ou_3_5$under
      base_row[["AvgBTSYes"]] <- co$ft_bts$yes
      base_row[["AvgBTSNo"]] <- co$ft_bts$no
      base_row[["AvgHTH"]] <- co$ht_1x2$home
      base_row[["AvgHTD"]] <- co$ht_1x2$draw
      base_row[["AvgHTA"]] <- co$ht_1x2$away
      base_row[["OddsTiming"]] <- co$timing
      base_row[["HomeXG"]] <- sh$xg
      base_row[["AwayXG"]] <- sa$xg
      base_row[["Season"]] <- sn
      base_row[["League"]] <- lg
      base_row[["MatchID"]] <- m$id
    }
    base_row
  })

  cols <- list(
    Div = "chr", Date = "chr", Time = "chr", HomeTeam = "chr", AwayTeam = "chr",
    FTHG = "int", FTAG = "int", FTR = "chr", HTHG = "int", HTAG = "int", HTR = "chr",
    HS = "int", AS = "int", HST = "int", AST = "int", HF = "int", AF = "int",
    HC = "int", AC = "int", HY = "int", AY = "int", HR = "int", AR = "int",
    AvgH = "num", AvgD = "num", AvgA = "num", "Avg>2.5" = "num", "Avg<2.5" = "num"
  )
  if (isTRUE(include_fc_extras)) {
    cols <- c(cols, list(
      "Avg>3.5" = "num", "Avg<3.5" = "num", AvgBTSYes = "num", AvgBTSNo = "num",
      AvgHTH = "num", AvgHTD = "num", AvgHTA = "num", OddsTiming = "chr",
      HomeXG = "num", AwayXG = "num", Season = "chr", League = "chr", MatchID = "int"
    ))
  }
  df <- .fc_rows_to_df(rows, cols, check.names = FALSE)
  attr(df, "source_url") <- payload$source_url
  df
}

fc_read_football_data <- function(league, season = NULL, include_fc_extras = TRUE, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/results/", URLencode(lg, reserved = TRUE)),
    query = list(season = season),
    api_key = api_key
  )
  .fc_tidy_football_data(payload, include_fc_extras = include_fc_extras)
}

.fc_tidy_fixtures <- function(payload) {
  rows <- lapply(payload$matches, function(m) {
    mp <- m$model_predictions
    main_block <- if (!is.null(mp$dc_v2)) mp$dc_v2 else mp$dc_base
    raw <- if (!is.null(main_block$raw)) main_block$raw else m$dc_v2$markets
    base_raw <- if (!is.null(mp$dc_base$raw)) mp$dc_base$raw else NULL
    list(
      slug = m$slug,
      match_date = m$match_date,
      time = m$time,
      home_team = m$home_team,
      away_team = m$away_team,
      model = main_block$model,
      lambda_home_xg = raw$expected_home_goals,
      mu_away_xg = raw$expected_away_goals,
      p_home = raw$home,
      p_draw = raw$draw,
      p_away = raw$away,
      p_over_25 = raw[["over_2.5"]],
      p_btts_yes = raw$btts_yes,
      p_ht_over_15 = raw[["ht_over_1.5"]],
      dc_base_p_home = if (is.null(base_raw)) NA_real_ else base_raw$home,
      dc_base_p_draw = if (is.null(base_raw)) NA_real_ else base_raw$draw,
      dc_base_p_away = if (is.null(base_raw)) NA_real_ else base_raw$away,
      url = m$url
    )
  })
  cols <- list(
    slug = "chr", match_date = "chr", time = "chr", home_team = "chr", away_team = "chr",
    model = "chr", lambda_home_xg = "num", mu_away_xg = "num",
    p_home = "num", p_draw = "num", p_away = "num",
    p_over_25 = "num", p_btts_yes = "num", p_ht_over_15 = "num",
    dc_base_p_home = "num", dc_base_p_draw = "num", dc_base_p_away = "num",
    url = "chr"
  )
  df <- .fc_rows_to_df(rows, cols)
  df$league <- as.character(.fc_scalar(payload$league, NA_character_))
  attr(df, "source_url") <- payload$source_url
  df
}

fc_fixtures <- function(league, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/fixtures/", URLencode(lg, reserved = TRUE)),
    api_key = api_key
  )
  .fc_tidy_fixtures(payload)
}

.fc_tidy_live <- function(payload) {
  rows <- lapply(payload$matches, function(m) {
    sc <- m$score
    ht <- m$half_time
    pre <- m$model_predictions_prematch
    list(
      league = m$league,
      kickoff_utc = m$kickoff_utc,
      home_team = m$home_team,
      away_team = m$away_team,
      status = m$status,
      minute = m$minute,
      minute_extra = m$minute_extra,
      home_score = sc$home,
      away_score = sc$away,
      ht_home_score = ht$home,
      ht_away_score = ht$away,
      p_home = pre$home,
      p_draw = pre$draw,
      p_away = pre$away,
      slug = m$slug,
      url = m$url
    )
  })
  cols <- list(
    league = "chr", kickoff_utc = "chr", home_team = "chr", away_team = "chr",
    status = "chr", minute = "int", minute_extra = "int",
    home_score = "int", away_score = "int", ht_home_score = "int", ht_away_score = "int",
    p_home = "num", p_draw = "num", p_away = "num", slug = "chr", url = "chr"
  )
  df <- .fc_rows_to_df(rows, cols)
  attr(df, "source_url") <- "https://www.football-charts.com/today"
  df
}

fc_live <- function(league = NULL, api_key = fc_get_key()) {
  lg <- if (is.null(league)) NULL else fc_resolve_league(league)
  payload <- .fc_get_json("/live/", query = list(league = lg), api_key = api_key)
  .fc_tidy_live(payload)
}

.fc_tidy_projection <- function(payload) {
  proj <- payload$projection
  teams <- proj$teams
  nms <- names(teams)
  rows <- lapply(nms, function(tm) {
    t <- teams[[tm]]
    list(
      team = tm,
      played = t$played,
      pts_now = t$pts_now,
      mean_pts = t$mean_pts,
      p10_pts = t$p10_pts,
      p90_pts = t$p90_pts,
      p_title = t$title,
      p_top4 = t$top4,
      p_bottom3 = t$bottom3
    )
  })
  cols <- list(
    team = "chr", played = "int", pts_now = "int", mean_pts = "num",
    p10_pts = "num", p90_pts = "num", p_title = "num", p_top4 = "num", p_bottom3 = "num"
  )
  df <- .fc_rows_to_df(rows, cols)
  if (nrow(df) > 0L) df <- df[order(-df$mean_pts), , drop = FALSE]
  rownames(df) <- NULL
  df$league <- as.character(.fc_scalar(proj$league, NA_character_))
  df$season <- as.character(.fc_scalar(proj$season, NA_character_))
  attr(df, "source_url") <- payload$source_url
  df
}

fc_projection <- function(league, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/projection/", URLencode(lg, reserved = TRUE)),
    api_key = api_key
  )
  .fc_tidy_projection(payload)
}

fc_goal_timing <- function(league, season = NULL, team = NULL, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/goal-timing/", URLencode(lg, reserved = TRUE)),
    query = list(season = season, team = team),
    api_key = api_key
  )
  bins <- unlist(payload$time_bins)
  rows <- list()
  for (item in payload$data) {
    goals <- unlist(item$goals)
    for (i in seq_along(bins)) {
      rows[[length(rows) + 1L]] <- list(
        team = item$team,
        time_bin = bins[i],
        goals = if (i <= length(goals)) goals[i] else NA_integer_,
        total_goals = item$total
      )
    }
  }
  df <- .fc_rows_to_df(rows, list(team = "chr", time_bin = "chr", goals = "int", total_goals = "int"))
  df$league <- as.character(.fc_scalar(payload$league, NA_character_))
  df$season <- as.character(.fc_scalar(payload$season, NA_character_))
  attr(df, "source_url") <- payload$source_url
  df
}

fc_teams <- function(league, season = NULL, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  payload <- .fc_get_json(
    sprintf("/leagues/%s/teams/", URLencode(lg, reserved = TRUE)),
    query = list(season = season),
    api_key = api_key
  )
  df <- .fc_rows_to_df(
    payload$teams,
    list(team = "chr", slug = "chr", position = "int", points = "int", played = "int")
  )
  attr(df, "source_url") <- payload$source_url
  df
}

fc_team <- function(league, team, season = NULL, api_key = fc_get_key()) {
  lg <- fc_resolve_league(league)
  .fc_get_json(
    sprintf("/leagues/%s/teams/%s/", URLencode(lg, reserved = TRUE), URLencode(team, reserved = TRUE)),
    query = list(season = season),
    api_key = api_key
  )
}

fc_track_record <- function(days = 90L, signals_only = TRUE, api_key = fc_get_key()) {
  .fc_get_json(
    "/track-record/",
    query = list(days = as.integer(days), signals_only = if (isTRUE(signals_only)) 1L else 0L),
    api_key = api_key
  )
}

fc_open_dataset <- function(
  url = "https://zenodo.org/records/23348754/files/football_charts_matches_v2026.10.csv?download=1"
) {
  read.csv(url, stringsAsFactors = FALSE)
}

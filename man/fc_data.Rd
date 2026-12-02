\name{fc_data}
\alias{fc_leagues}
\alias{fc_resolve_league}
\alias{fc_table}
\alias{fc_standings}
\alias{fc_results}
\alias{fc_read_football_data}
\alias{fc_fixtures}
\alias{fc_live}
\alias{fc_projection}
\alias{fc_goal_timing}
\alias{fc_teams}
\alias{fc_team}
\alias{fc_track_record}
\alias{fc_open_dataset}
\title{Fetch Football Standings, Match Results, xG, Closing Odds, Live Scores, and Projections}
\description{
Retrieve tidy \code{data.frame} objects across 98 men's, lower-division, and women's football leagues
from the Football Charts API (\url{https://www.football-charts.com/developers?ref=r-pkg}) or the open
CC BY 4.0 Zenodo archive. Supports Football Charts league keys, \code{football-data.co.uk} division
codes (\code{"E0"}, \code{"D1"}, \code{"SP1"}, \code{"BRA"}, ...), and common league aliases.
}
\usage{
fc_leagues(api_key = fc_get_key())

fc_resolve_league(league)

fc_table(league, season = NULL, view = c("classic", "luck", "goals"), api_key = fc_get_key())

fc_standings(league, season = NULL, view = c("classic", "luck", "goals"), api_key = fc_get_key())

fc_results(league, season = NULL, team = NULL, api_key = fc_get_key())

fc_read_football_data(league, season = NULL, include_fc_extras = TRUE, api_key = fc_get_key())

fc_fixtures(league, api_key = fc_get_key())

fc_live(league = NULL, api_key = fc_get_key())

fc_projection(league, api_key = fc_get_key())

fc_goal_timing(league, season = NULL, team = NULL, api_key = fc_get_key())

fc_teams(league, season = NULL, api_key = fc_get_key())

fc_team(league, team, season = NULL, api_key = fc_get_key())

fc_track_record(days = 90L, signals_only = TRUE, api_key = fc_get_key())

fc_open_dataset(
  url = "https://zenodo.org/records/23348754/files/football_charts_matches_v2026.10.csv?download=1"
)
}
\arguments{
  \item{league}{Football Charts league key (e.g. \code{"premier"}, \code{"cha"}, \code{"germany3"}), \code{football-data.co.uk} code (e.g. \code{"E0"}, \code{"D1"}, \code{"SP1"}), or common alias (e.g. \code{"ENG-Premier League"}). For \code{fc_live()}, \code{NULL} returns all matches in play.}
  \item{season}{Optional season string (\code{"2026-2027"} for autumn-spring leagues, \code{"2026"} for calendar-year leagues). Defaults to latest season.}
  \item{view}{Table view: \code{"classic"}, \code{"luck"} (expected points), or \code{"goals"}.}
  \item{team}{Optional team filter or team slug (from \code{fc_teams()}).}
  \item{include_fc_extras}{Logical; if \code{TRUE} (default), appends additional odds markets (\code{Avg>3.5}, \code{AvgBTSYes}, half-time 1X2, \code{OddsTiming}) and \code{HomeXG}/\code{AwayXG}/\code{Season}/\code{League}/\code{MatchID} to \code{fc_read_football_data()}.}
  \item{days}{Window in days for settled predictions in \code{fc_track_record()}.}
  \item{signals_only}{Logical; if \code{TRUE}, restricts to published leans.}
  \item{api_key}{Optional \code{fc_...} API key string.}
  \item{url}{CSV URL of the open CC BY 4.0 Zenodo dataset.}
}
\value{
A \code{data.frame} with attribute \code{"source_url"} (for \code{fc_leagues}, \code{fc_table}, \code{fc_results},
\code{fc_read_football_data}, \code{fc_fixtures}, \code{fc_live}, \code{fc_projection}, \code{fc_goal_timing},
\code{fc_teams}, \code{fc_open_dataset}), a character league key (for \code{fc_resolve_league}), or a
named \code{list} (for \code{fc_team} and \code{fc_track_record}).
}
\examples{
fc_resolve_league("E0")
fc_resolve_league("D1")
\dontrun{
leagues <- fc_leagues()
pl_luck <- fc_table("premier", view = "luck")
pl_results <- fc_results("E0", season = "2025-2026")
fd_df <- fc_read_football_data("E0", season = "2024-2025")
pl_fixtures <- fc_fixtures("premier")
live_df <- fc_live()
}
}

\name{fc_auth}
\alias{fc_set_key}
\alias{fc_get_key}
\alias{fc_register_key}
\alias{fc_key_status}
\title{Configure and Inspect Football Charts API Keys}
\description{
Store, read, register, or inspect the tier and daily quota of a Football Charts API key (\code{fc_...}).
Without a key, up to 25 REST requests per day are served anonymously per IP. A free key raises
that to 200 requests per day across all 98 leagues (current and previous season), and Personal /
All-Seasons Pass keys unlock 5,000 requests per day, all seasons back to 2020, and per-match xG and shot stats.
}
\usage{
fc_set_key(key)

fc_get_key()

fc_register_key(email, use = c("model", "research", "product", "trying"), save = TRUE)

fc_key_status(api_key = fc_get_key())
}
\arguments{
  \item{key}{Character string beginning with \code{"fc_"}.}
  \item{email}{Email address to register a free API key.}
  \item{use}{Intended use case: \code{"model"}, \code{"research"}, \code{"product"}, or \code{"trying"}.}
  \item{save}{Logical; if \code{TRUE}, stores the returned key in \code{FC_API_KEY} for the current R session.}
  \item{api_key}{API key string (defaults to \code{fc_get_key()}).}
}
\value{
\code{fc_set_key()} invisibly returns the trimmed key. \code{fc_get_key()} returns a character string.
\code{fc_register_key()} and \code{fc_key_status()} return named lists describing key tier and quota.
}
\examples{
fc_set_key("fc_demo_example_key")
fc_get_key()
Sys.unsetenv("FC_API_KEY")
}

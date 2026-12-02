\name{fc_models}
\alias{fc_dixon_coles_matrix}
\alias{fc_poisson_binomial_pmf}
\alias{fc_devig_power}
\alias{fc_devig_shin}
\title{Dixon-Coles Score Matrix, Shot-xG Convolution, and Bookmaker Margin Removal}
\description{
Local implementations matching the Football Charts interactive calculator
(\url{https://www.football-charts.com/tools/dixon-coles-calculator}):
Dixon & Coles (1997) bivariate score probability matrix, exact \eqn{O(n^2)}
Poisson-Binomial shot-xG convolution, and Power/Shin overround removal.
}
\usage{
fc_dixon_coles_matrix(lambda, mu, rho = -0.06, max_goals = 10L)

fc_poisson_binomial_pmf(shot_xg)

fc_devig_power(odds)

fc_devig_shin(odds)
}
\arguments{
  \item{lambda}{Numeric home expected goals (\code{> 0}).}
  \item{mu}{Numeric away expected goals (\code{> 0}).}
  \item{rho}{Numeric Dixon-Coles low-score correlation parameter (default \code{-0.06}).}
  \item{max_goals}{Integer maximum goals per team to tabulate (default \code{10L}).}
  \item{shot_xg}{Numeric vector of individual shot xG probabilities in \code{(0, 1)}.}
  \item{odds}{Numeric vector of decimal bookmaker odds (\code{> 1}).}
}
\value{
A numeric probability matrix summing to 1 for \code{fc_dixon_coles_matrix()},
a named probability vector for \code{fc_poisson_binomial_pmf()}, and a list with
\code{probs}, \code{fair_odds}, parameter (\code{k} or \code{z}), and \code{margin}
for \code{fc_devig_power()} and \code{fc_devig_shin()}.
}
\examples{
M <- fc_dixon_coles_matrix(1.15, 1.55, rho = -0.06)
sum(M[row(M) > col(M)])

fc_poisson_binomial_pmf(c(0.65, 0.50, 0.35))
fc_devig_power(c(3.54, 3.46, 2.03))
fc_devig_shin(c(3.54, 3.46, 2.03))
}

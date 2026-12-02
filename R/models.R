# Local statistical & fair-odds probability toolkit
# Matches https://www.football-charts.com/tools/dixon-coles-calculator

fc_dixon_coles_matrix <- function(lambda, mu, rho = -0.06, max_goals = 10L) {
  g <- 0:as.integer(max_goals)
  M <- outer(stats::dpois(g, lambda), stats::dpois(g, mu))
  M[1L, 1L] <- M[1L, 1L] * max(0, 1 - lambda * mu * rho)
  M[2L, 1L] <- M[2L, 1L] * max(0, 1 + mu * rho)
  M[1L, 2L] <- M[1L, 2L] * max(0, 1 + lambda * rho)
  M[2L, 2L] <- M[2L, 2L] * max(0, 1 - rho)
  rownames(M) <- paste0("home_", g)
  colnames(M) <- paste0("away_", g)
  M / sum(M)
}

fc_poisson_binomial_pmf <- function(shot_xg) {
  shot_xg <- shot_xg[is.finite(shot_xg) & shot_xg > 0 & shot_xg < 1]
  n <- length(shot_xg)
  dp <- c(1, rep(0, n))
  for (i in seq_along(shot_xg)) {
    p <- shot_xg[i]
    dp[2:(i + 1L)] <- dp[2:(i + 1L)] * (1 - p) + dp[1:i] * p
    dp[1L] <- dp[1L] * (1 - p)
  }
  names(dp) <- as.character(0:n)
  dp
}

fc_devig_power <- function(odds) {
  stopifnot(all(is.finite(odds)), all(odds > 1))
  q <- 1 / odds
  fn <- function(k) sum(q^k) - 1
  root <- stats::uniroot(fn, interval = c(0.05, 25), tol = 1e-10)
  k <- root$root
  probs <- (q^k) / sum(q^k)
  list(probs = probs, fair_odds = 1 / probs, k = k, margin = sum(q) - 1)
}

fc_devig_shin <- function(odds) {
  stopifnot(all(is.finite(odds)), all(odds > 1))
  q <- 1 / odds
  S <- sum(q)
  if (S <= 1.000001) {
    probs <- q / S
    return(list(probs = probs, fair_odds = 1 / probs, z = 0, margin = S - 1))
  }
  shin_p <- function(z) (sqrt(z^2 + 4 * (1 - z) * (q^2) / S) - z) / (2 * (1 - z))
  fn <- function(z) sum(shin_p(z)) - 1
  root <- stats::uniroot(fn, interval = c(0, 0.95), tol = 1e-10)
  z <- root$root
  probs <- shin_p(z)
  probs <- probs / sum(probs)
  list(probs = probs, fair_odds = 1 / probs, z = z, margin = S - 1)
}

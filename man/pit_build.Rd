\name{pit_build}
\alias{pit_build}
\title{Build Point-in-Time Correct Features}
\usage{
pit_build(
  spine,
  view,
  at,
  features,
  by = NULL,
  safety_lag = 0,
  strict = TRUE
)
}
\arguments{
  \item{spine}{A data frame with one row per historical prediction or label.}
  \item{view}{A \code{pit_view()} object or a named list of views. With multiple views, \code{features} is a named list of feature lists and output columns are prefixed.}
  \item{at}{Bare prediction-time column in \code{spine}, or one string.}
  \item{features}{A named list of \code{pit_*()} feature specifications.}
  \item{by}{Bare entity-key column(s) in \code{spine}, \code{c(...)} for composite keys, or string(s). Defaults to the source key name(s).}
  \item{safety_lag}{A non-negative fixed duration subtracted before applying the known-time cutoff.}
  \item{strict}{If \code{TRUE}, fail on missing or non-finite keys and clocks. If \code{FALSE}, exclude invalid source rows and give invalid spine rows empty features.}
}
\value{
A \code{pit_result}, which is a data-frame subclass containing every spine row
in original order plus the requested feature columns.
}
\description{
Builds historical features while enforcing event-time, availability-time, and
optional lookback-window cutoffs independently for every spine row.
}
\details{
An event row is eligible only when the entity key matches,
\code{event_time <= at}, \code{known_time <= at - safety_lag}, and, for a
bounded window, \code{event_time > at - window}. For \code{POSIXct}, one day
means exactly 86,400 elapsed seconds. \code{Date} clocks require whole-day
windows and safety lags. Subsetting a \code{pit_result} returns an ordinary
data frame and deliberately removes its plan and audit because those
diagnostics describe the complete, unmodified build result.
}
\examples{
events <- data.frame(
  id = c("A", "A"),
  event_at = as.Date(c("2026-01-01", "2026-01-02")),
  known_at = as.Date(c("2026-01-01", "2026-01-04")),
  amount = c(10, 20)
)
spine <- data.frame(
  id = "A",
  prediction_at = as.Date("2026-01-03")
)
view <- pit_view(events, id, event_at, known_at)
pit_build(
  spine,
  view,
  prediction_at,
  features = list(total = pit_sum(amount), rows = pit_count())
)
}

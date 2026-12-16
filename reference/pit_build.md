# Build Point-in-Time Correct Features

Builds historical features while enforcing event-time,
availability-time, and optional lookback-window cutoffs independently
for every spine row.

## Usage

``` r
pit_build(
  spine,
  view,
  at,
  features,
  by = NULL,
  safety_lag = 0,
  strict = TRUE
)
```

## Arguments

- spine:

  A data frame with one row per historical prediction or label.

- view:

  A
  [`pit_view()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_view.md)
  object.

- at:

  Bare prediction-time column in `spine`, or one string.

- features:

  A named list of `pit_*()` feature specifications.

- by:

  Bare entity-key column in `spine`, or one string. Defaults to the
  source key name.

- safety_lag:

  A non-negative fixed duration subtracted before applying the
  known-time cutoff.

- strict:

  If `TRUE`, fail on missing or non-finite keys and clocks. If `FALSE`,
  exclude invalid source rows and give invalid spine rows empty
  features.

## Value

A `pit_result`, which is a data-frame subclass containing every spine
row in original order plus the requested feature columns.

## Details

An event row is eligible only when the entity key matches,
`event_time <= at`, `known_time <= at - safety_lag`, and, for a bounded
window, `event_time > at - window`. For `POSIXct`, one day means exactly
86,400 elapsed seconds. `Date` clocks require whole-day windows and
safety lags. Subsetting a `pit_result` returns an ordinary data frame
and deliberately removes its plan and audit because those diagnostics
describe the complete, unmodified build result.

## Examples

``` r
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
#>   id prediction_at total rows
#> 1  A    2026-01-03    10    1
#> 
#> <knownAt> 1 spine row(s); use pit_audit() for diagnostics.
```

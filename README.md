# knownAt

`knownAt` builds leakage-resistant historical features for machine-learning
training data. It keeps two clocks separate:

* **event time** - when a fact happened;
* **known time** - when that fact became available to the modelling system.

A feature row is eligible for a prediction made at time `t` only when:

```
entity keys match
event_time <= t
known_time <= t - safety_lag
event_time > t - window       # when a window is supplied
```

The bounded interval is therefore `(t - window, t]`. Durations are fixed:
one day means exactly 86,400 seconds for `POSIXct` data.

## Why two clocks matter

A transaction may happen on Monday but arrive in the warehouse on Thursday.
A model prediction made on Tuesday must not use it, even though its event date
is Monday. Joining on event time alone silently leaks information from the
future.

## Install the source archive

```r
install.packages(
  "knownAt_0.1.0.tar.gz",
  repos = NULL,
  type = "source"
)
```

Version 0.1 requires R 4.1 or newer and has no required runtime package
dependencies.

## Quick start

```r
library(knownAt)

transactions <- data.frame(
  customer_id = c("A", "A", "A", "B"),
  occurred_at = as.POSIXct(c(
    "2026-01-01 09:00:00", "2026-01-03 09:00:00",
    "2026-01-04 09:00:00", "2026-01-02 09:00:00"
  ), tz = "UTC"),
  loaded_at = as.POSIXct(c(
    "2026-01-01 09:05:00", "2026-01-05 09:00:00",
    "2026-01-04 09:05:00", "2026-01-02 09:05:00"
  ), tz = "UTC"),
  amount = c(10, 1000, 30, 7)
)

labels <- data.frame(
  customer_id = c("A", "A", "B"),
  prediction_time = as.POSIXct(c(
    "2026-01-04 12:00:00", "2026-01-06 12:00:00",
    "2026-01-03 12:00:00"
  ), tz = "UTC")
)

tx <- pit_view(
  transactions,
  key = customer_id,
  event_time = occurred_at,
  known_time = loaded_at
)

training <- pit_build(
  labels,
  view = tx,
  at = prediction_time,
  features = list(
    spend_30d = pit_sum(amount, "30 days"),
    orders_7d = pit_count("7 days"),
    last_amount = pit_last(amount)
  )
)

training
pit_audit(training)
pit_explain(training)
```

The `1000` transaction is excluded from the first label row because it was not
known until January 5. It becomes eligible for the second label row.

## Version 0.1 scope

Version 0.1 deliberately supports one event view, one entity key, in-memory
`data.frame`-compatible inputs, immutable fact rows, and fixed duration windows
in seconds, minutes, hours, days, or weeks. A `data.table` is accepted without
being modified by reference; the result is returned as a data-frame subclass.

The plan and audit describe the complete build result. Subsetting a
`pit_result` therefore returns an ordinary data frame and removes those
diagnostic attributes; rebuild after downstream transformations when new
diagnostics are required.

Corrections/revisions, multiple views, compound entity keys, calendar-month
windows, SQL compilation, DuckDB, and online serving are planned extensions,
not implied by the 0.1 API.

## Development

```r
devtools::test()
devtools::check()
```

The delivered implementation passed a base-R integration run plus 35 test
blocks and 134 expectations in R 4.3.0. A native `R CMD check --as-cran` is
still required on standard R installations before submission.

Before publishing, ensure `R CMD check --as-cran` passes cleanly.

# Version 0.1 Semantics and Limits

## Eligibility

For source row `f`, spine row `s`, optional window `w`, and safety lag
`l`, version 0.1 uses:

    f$key == s$key
    f$event_time <= s$at
    f$known_time <= s$at - l
    f$event_time > s$at - w       # only when w is supplied

The upper boundary is closed and the lower window boundary is open. An
event exactly at prediction time is eligible if it is also known by the
availability cutoff. An event exactly at `at - window` is excluded.

## Fixed duration windows

Accepted units are seconds, minutes, hours, days, and weeks. Months and
years are rejected because their elapsed length depends on the calendar.
For `POSIXct`, one day is 86,400 seconds and is not a
daylight-saving-aware civil day. For `Date`, every window and lag must
be a whole number of days.

## Empty and missing values

| Operation | No eligible rows | Default missing-value behavior |
|----|---:|----|
| [`pit_count()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md) | `0L` | counts physical rows |
| [`pit_sum()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md) | `0` | removes missing values |
| [`pit_mean()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md) | `NA_real_` | removes missing values |
| [`pit_min()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md) | `NA_real_` | removes missing values |
| [`pit_max()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md) | `NA_real_` | removes missing values |
| [`pit_last()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md) | typed `NA` | keeps the latest missing value |

Set `na_rm = FALSE` for numeric aggregations when any eligible missing
value should make the result missing. Set `na_rm = TRUE` for
[`pit_last()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_features.md)
to select the latest non-missing value.

## Latest-value ties

Latest rows are ordered by event time, then known time, then `tie_by` or
the view’s declared `row_id`. If the greatest tuple is still tied,
[`pit_build()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_build.md)
raises a `knownat_tie_error`. It never lets input row order silently
decide the result.

## Invalid rows and strict mode

With `strict = TRUE`, missing/non-finite keys or clocks stop the build.
With `strict = FALSE`, invalid source rows are excluded and invalid
spine rows are retained with empty feature outputs. A missing
availability clock is never treated as if the row were known.

Rows with `known_time < event_time` are allowed. They can represent
scheduled or precomputed facts and remain protected by the independent
event-time cutoff.

## Result provenance

The attached plan and audit describe the complete result returned by
[`pit_build()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_build.md).
Subsetting a `pit_result` returns an ordinary data frame and removes
those attributes so that diagnostics cannot silently become stale.

## Deliberate version 0.1 limits

Version 0.1 assumes immutable physical event rows. It does not collapse
corrections or revisions of one logical event. It also limits each build
to one event view and one entity key. Multiple views, compound keys,
revision-aware bitemporal histories, calendar windows, database
execution, and feature serving are future work.

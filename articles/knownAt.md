# Point-in-Time Feature Engineering with knownAt

## The problem

Historical model training must reproduce what the production system
could have known at each prediction time. Event time alone is
insufficient when rows arrive late.

Assume a payment happened on January 2 but entered the warehouse on
January 4. A prediction made on January 3 must not use that payment.
`knownAt` represents the two facts separately:

- `event_time`: when the payment happened;
- `known_time`: when the feature pipeline could first consume it.

For prediction time `at`, a row is eligible only when both clocks pass:

    event_time <= at
    known_time <= at - safety_lag

For a bounded window, it must also satisfy `event_time > at - window`,
giving the interval `(at - window, at]`.

## A complete example

``` r

library(knownAt)

events <- data.frame(
  customer_id = rep("A", 5),
  transaction_id = 1:5,
  occurred_at = as.POSIXct(c(
    "2026-01-01 00:00:00",
    "2026-01-02 00:00:00",
    "2026-01-03 00:00:00",
    "2026-01-05 00:00:00",
    "2026-01-04 00:00:00"
  ), tz = "UTC"),
  loaded_at = as.POSIXct(c(
    "2026-01-01 00:00:00",
    "2026-01-04 00:00:00",
    "2026-01-03 00:00:00",
    "2026-01-02 00:00:00",
    "2026-01-04 00:00:00"
  ), tz = "UTC"),
  amount = c(10, 20, 30, 40, NA_real_),
  channel = c("web", "store", "phone", "agent", NA_character_)
)

spine <- data.frame(
  customer_id = rep("A", 3),
  prediction_at = as.POSIXct(c(
    "2026-01-03 00:00:00",
    "2026-01-04 00:00:00",
    "2026-01-05 00:00:00"
  ), tz = "UTC")
)

transactions <- pit_view(
  events,
  key = customer_id,
  event_time = occurred_at,
  known_time = loaded_at,
  row_id = transaction_id,
  name = "transactions"
)

training <- pit_build(
  spine,
  view = transactions,
  at = prediction_at,
  features = list(
    transaction_count = pit_count(),
    spend = pit_sum(amount),
    average_spend = pit_mean(amount),
    min_spend = pit_min(amount),
    max_spend = pit_max(amount),
    last_channel = pit_last(channel),
    last_observed_channel = pit_last(channel, na_rm = TRUE)
  )
)

training
#>   customer_id prediction_at transaction_count spend average_spend min_spend
#> 1           A    2026-01-03                 2    40            20        10
#> 2           A    2026-01-04                 4    60            20        10
#> 3           A    2026-01-05                 5   100            25        10
#>   max_spend last_channel last_observed_channel
#> 1        30        phone                 phone
#> 2        30         <NA>                 phone
#> 3        40        agent                 agent
#> 
#> <knownAt> 3 spine row(s); use pit_audit() for diagnostics.
```

At January 3, the January 2 payment is excluded because it is not known
until January 4. The January 5 payment is also excluded even though it
is already known, because the event itself has not happened yet.

## Windows and safety lag

``` r

pit_build(
  spine[2, , drop = FALSE],
  transactions,
  prediction_at,
  features = list(
    count_2d = pit_count("2 days"),
    spend_2d = pit_sum(amount, "2 days")
  ),
  safety_lag = "1 hour"
)
#>   customer_id prediction_at count_2d spend_2d
#> 2           A    2026-01-04        1       30
#> 
#> <knownAt> 1 spine row(s); use pit_audit() for diagnostics.
```

A safety lag is useful when source timestamps are coarse or when
ingestion and consumption cannot be ordered precisely. It moves only the
known-time cutoff; the event-time upper boundary remains the prediction
time.

## Diagnostics and provenance

``` r

pit_audit(training)
#> <pit_audit> validation and eligibility diagnostics
#>  check                          status violations
#>  event_time_cutoff              pass   0         
#>  known_time_cutoff              pass   0         
#>  spine_row_preservation         pass   0         
#>  invalid_source_rows            pass   0         
#>  invalid_spine_rows             pass   0         
#>  possible_duplicate_source_rows pass   0         
#>  preknown_source_rows           info   1         
#>  unmatched_spine_keys           pass   0         
#>  detail                                                                       
#>  Every used row satisfied event_time <= prediction time.                      
#>  Every used row satisfied known_time <= prediction time - safety lag.         
#>  Input spine rows: 3; output rows: 3.                                         
#>  Rows with missing/non-finite keys or clocks are invalid.                     
#>  Invalid spine rows are retained only when strict = FALSE.                    
#>  Exact duplicate physical rows are not silently deduplicated.                 
#>  Rows known before their event time remain protected by the event-time cutoff.
#>  Spine rows with no matching source key receive empty feature values.         
#> 
#> Build counts:
#>  metric                      value
#>  source_rows                  5   
#>  valid_source_rows            5   
#>  spine_rows                   3   
#>  output_rows                  3   
#>  candidate_pairs             15   
#>  excluded_not_known_pairs     2   
#>  excluded_future_event_pairs  2   
#> 
#> Feature coverage:
#>  feature               eligible_source_pairs empty_spine_rows
#>  transaction_count     11                    0               
#>  spend                 11                    0               
#>  average_spend         11                    0               
#>  min_spend             11                    0               
#>  max_spend             11                    0               
#>  last_channel          11                    0               
#>  last_observed_channel 11                    0
pit_explain(training)
#> <pit_plan> point-in-time feature build
#>   view:          transactions (5 source row(s))
#>   key:           customer_id -> customer_id
#>   clocks:        occurred_at, loaded_at -> prediction_at
#>   safety lag:    0 seconds
#>   window rule:   (at - window, at]
#>   features:
#>                feature operation  column    window
#>      transaction_count     count  <rows> unbounded
#>                  spend       sum  amount unbounded
#>          average_spend      mean  amount unbounded
#>              min_spend       min  amount unbounded
#>              max_spend       max  amount unbounded
#>           last_channel      last channel unbounded
#>  last_observed_channel      last channel unbounded
```

The audit records invalid inputs, possible physical duplicates,
unmatched entities, candidate pairs, and the numbers excluded by the two
time cutoffs. The plan records the exact keys, clocks, interval
convention, lag, and feature definitions. These diagnostics describe the
build performed by `knownAt`; they do not prove that later preprocessing
or model evaluation is leakage-free.

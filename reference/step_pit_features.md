# Add dual-clock point-in-time features in a tidymodels recipe

\`step_pit_features()\` adds historical features built with
\[pit_build()\] to a recipes workflow. The event view is fixed when the
step is created; at bake time each row of the new data is treated as a
prediction spine row, so a feature only uses facts that had occurred and
were known at that row's prediction time. Training and test data go
through exactly the same dual-clock rule, which is the point: the recipe
cannot leak late-arriving records into training features.

## Usage

``` r
step_pit_features(
  recipe,
  view,
  at,
  by = NULL,
  features,
  safety_lag = 0,
  strict = TRUE,
  role = "predictor",
  trained = FALSE,
  skip = FALSE,
  id = recipes::rand_id("pit_features")
)
```

## Arguments

- recipe:

  A recipe object. The step is added to the sequence of operations for
  this recipe.

- view:

  A \`pit_view\` created by \[pit_view()\] holding the event history.

- at:

  Bare name or string naming the prediction-time column in the recipe
  data.

- by:

  Bare name or string naming the entity-key column in the recipe data.
  \`NULL\` uses the view's key column name.

- features:

  Named list of feature specifications from \[pit_sum()\],
  \[pit_mean()\], \[pit_count()\], \[pit_min()\], \[pit_max()\] and
  \[pit_last()\].

- safety_lag:

  Optional availability safety lag passed to \[pit_build()\].

- strict:

  Passed to \[pit_build()\].

- role:

  Role for the new feature columns.

- trained:

  Logical indicating whether the step has been trained.

- skip:

  Logical. Should the step be skipped when the recipe is baked by
  \[recipes::bake()\]? While all operations are baked when
  \[recipes::prep()\] is run, some operations may not be able to be
  conducted on new data (e.g. processing the outcome variable(s)). Care
  should be taken when using \`skip = TRUE\` as it may affect the
  computations for subsequent operations.

- id:

  A character string that is unique to this step to identify it.

## Value

An updated recipe with the new step added.

## Examples

``` r
if (requireNamespace("recipes", quietly = TRUE)) {
  events <- data.frame(
    id = c(1, 1, 1),
    event_time = as.POSIXct(c("2026-01-01", "2026-01-05", "2026-01-20"),
                            tz = "UTC"),
    known_time = as.POSIXct(c("2026-01-02", "2026-01-12", "2026-01-21"),
                            tz = "UTC"),
    amount = c(10, 20, 30)
  )
  view <- pit_view(events, key = id, event_time = event_time,
                   known_time = known_time)
  spine <- data.frame(
    id = 1,
    at = as.POSIXct("2026-01-10", tz = "UTC"),
    y = 1
  )
  rec <- recipes::recipe(y ~ ., data = spine) |>
    step_pit_features(view, at = at,
                      features = list(total = pit_sum("amount")))
  recipes::bake(recipes::prep(rec), new_data = NULL)
}
#> # A tibble: 1 × 4
#>      id at                      y total
#>   <dbl> <dttm>              <dbl> <dbl>
#> 1     1 2026-01-10 00:00:00     1    10
```

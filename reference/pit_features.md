# Define Historical Feature Specifications

Creates immutable aggregation specifications. Bounded windows use the
interval `(at - window, at]`. Count and sum return zero when no rows are
eligible; mean, minimum, maximum, first, and last return a typed missing
value.

## Usage

``` r
pit_sum(column, window = NULL, na_rm = TRUE)

pit_mean(column, window = NULL, na_rm = TRUE)

pit_count(window = NULL)

pit_min(column, window = NULL, na_rm = TRUE)

pit_max(column, window = NULL, na_rm = TRUE)

pit_first(column, window = NULL, na_rm = FALSE, tie_by = NULL)

pit_last(column, window = NULL, na_rm = FALSE, tie_by = NULL)
```

## Arguments

- column:

  Bare source-column name or one column-name string.

- window:

  Optional positive fixed duration. Supply seconds, a `difftime`, or a
  string using seconds, minutes, hours, days, or weeks. `NULL` uses all
  eligible history.

- na_rm:

  Whether missing source values are removed.

- tie_by:

  Optional source column that totally orders earliest- or latest-row
  clock ties. A `row_id` declared in
  [`pit_view()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_view.md)
  is used when omitted.

## Value

A `pit_feature` specification for
[`pit_build()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_build.md).

## Details

Numeric operations initially accept one-dimensional numeric and logical
columns. Earliest- and latest-value features accept one-dimensional
atomic columns except raw vectors, and fail on an unresolved clock tie
rather than depending on source row order. Matrix, array, list, and raw
columns are not supported. Months and years are intentionally not
accepted because they are calendar periods rather than fixed durations.

## Examples

``` r
pit_sum(amount, "30 days")
#> <pit_feature> sum of `amount` over 30 days
pit_count("7 days")
#> <pit_feature> count of rows over 1 week
pit_first(channel, tie_by = transaction_id)
#> <pit_feature> first of `channel` over unbounded
pit_last(channel, tie_by = transaction_id)
#> <pit_feature> last of `channel` over unbounded
```

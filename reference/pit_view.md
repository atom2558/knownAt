# Declare an Event Table and Its Two Clocks

Declares the entity key, event clock, availability clock, and optional
row identifier of an in-memory event table.

## Usage

``` r
pit_view(data, key, event_time, known_time, row_id = NULL, name = NULL)
```

## Arguments

- data:

  A data frame or data-frame subclass containing immutable event rows.

- key:

  Bare entity-key column name or one column-name string.

- event_time:

  Bare `Date` or `POSIXct` column describing when the event occurred.

- known_time:

  Bare `Date` or `POSIXct` column describing when the row became
  available.

- row_id:

  Optional bare column or string containing a non-missing physical-row
  identifier unique within entity.

- name:

  Optional short name for plans and diagnostics.

## Value

A `pit_view` object.

## Examples

``` r
events <- data.frame(
  id = "A",
  event_at = as.Date("2026-01-01"),
  known_at = as.Date("2026-01-02"),
  value = 10
)
pit_view(events, id, event_at, known_at)
#> <pit_view> events
#>   rows:       1
#>   key:        id
#>   event time: event_at
#>   known time: known_at
```

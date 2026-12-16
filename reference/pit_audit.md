# Inspect Validation and Eligibility Diagnostics

Reports source validation and the cutoffs enforced during a knownAt
build. It is an eligibility diagnostic, not proof that every part of an
arbitrary model pipeline is leakage-free.

## Usage

``` r
pit_audit(x, ...)
```

## Arguments

- x:

  A `pit_view` or result returned by
  [`pit_build()`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_build.md).

- ...:

  Reserved for future methods.

## Value

A `pit_audit` object with a check table and supporting counts.

## Examples

``` r
events <- data.frame(
  id = "A",
  event_at = as.Date("2026-01-01"),
  known_at = as.Date("2026-01-02")
)
pit_audit(pit_view(events, id, event_at, known_at))
#> <pit_audit> validation and eligibility diagnostics
#>  check                          status violations
#>  valid_keys_and_clocks          pass   0         
#>  possible_duplicate_source_rows pass   0         
#>  row_id_contract                pass   0         
#>  preknown_source_rows           pass   0         
#>  detail                                                      
#>  Keys and both clocks should be present and finite.          
#>  Exact duplicate rows remain separate facts in version 0.1.  
#>  No row_id was declared; pit_last() may need tie_by.         
#>  Pre-known future events are excluded until their event time.
```

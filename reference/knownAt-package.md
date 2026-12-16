# Point-in-Time Correct Feature Engineering

Builds historical machine-learning features using only event rows that
had occurred and were available at each prediction time.

## Details

Version 0.1 supports one entity key, one in-memory immutable-fact event
view, fixed-duration windows, and the eligibility rule
`event_time <= at`, `known_time <= at - safety_lag`, and
`event_time > at - window` for bounded windows.

## See also

[`pit_view`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_view.md),
[`pit_build`](https://umeshtharukaofficial.github.io/knownAt/reference/pit_build.md)

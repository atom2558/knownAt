# Changelog

## knownAt 0.1.0

- Adds point-in-time feature construction for one entity key and one
  in-memory event view.
- Supports `sum`, `mean`, `count`, `min`, `max`, and deterministic
  `last` features over fixed-duration lookback windows.
- Enforces both event-time and known-time eligibility.
- Adds strict input validation, a configurable availability safety lag,
  and structured build diagnostics.
- Accepts `Date` and `POSIXct` clocks and preserves every input spine
  row in its original order.
- Rejects ambiguous duplicate names and unsupported matrix, array, list,
  and raw feature columns.
- Removes build provenance when a result is subset, preventing stale
  audit metadata from following a transformed result.

# knownAt 0.1: Research and Technical Design Report

**Status:** Implemented version 0.1 research baseline  
**Research date:** 15 August 2026  
**Package:** `knownAt` 0.1.0  
**Positioning:** Native R point-in-time feature construction with explicit event
and availability clocks

## Executive summary

Machine-learning training data should reproduce what a production system could
have known at every historical prediction time. Filtering only on when an event
happened is insufficient when observations arrive late, are backfilled, or are
made consumable after pipeline delay. This failure mode can cause data leakage,
inflate offline evaluation, and create training-serving disagreement.

`knownAt` addresses this problem for in-memory R workflows. For each prediction
row, version 0.1 accepts a table of immutable event rows and applies two temporal
cutoffs:

1. `event_time <= at`: the event had occurred;
2. `known_time <= at - safety_lag`: the value was available to the feature
   consumer.

For a fixed lookback window `w`, it additionally requires
`event_time > at - w`, producing the interval `(at - w, at]`. The package then
computes count, sum, mean, minimum, maximum, and deterministic latest-value
features while preserving every prediction-spine row and its order.

A targeted review of official R documentation found strong primitives and
adjacent packages, but no dedicated backend-independent R package combining
per-row event and availability clocks, historical/window feature
materialization against a prediction-time spine, and structured leakage
eligibility diagnostics. This is evidence of an ecosystem gap, not proof of
universal absence. Point-in-time joins are established technology; the proposed
contribution is an R-native correctness contract and audit layer.

## 1. Research question and method

The review asked:

> Does the current R ecosystem provide a focused, backend-independent tool that
> builds historical aggregate features using both event time and row-level
> availability time, while reporting the eligibility rules it enforced?

The search examined the live CRAN package index, official documentation for
R join/window packages, current package manuals for leakage and feature
computation, official database and feature-store documentation, and primary
research on temporal data and leakage. Search terms included combinations of
"point-in-time", "feature store", "historical features", "availability time",
"created timestamp", "bitemporal", and "data leakage" with R/CRAN terms.

The search was performed on 15 August 2026. Package availability and competing
features can change, so the search should be repeated immediately before a CRAN
release. The live CRAN name index did not contain `knownAt` at research time.

## 2. Problem definition

Consider a transaction that occurred on Monday, reached a warehouse on
Thursday, and is joined to a model label whose prediction time is Tuesday. An
event-time-only query sees a Monday event and may incorrectly include it. The
production model could not have used the row on Tuesday because it did not
exist at the feature-consumption boundary until Thursday.

This gives two distinct correctness requirements:

- **Event-time correctness** prevents future events from appearing in an
  earlier training row.
- **Availability-time correctness** prevents late-arriving or backfilled values
  from rewriting what was knowable in the past.

For fact row `f`, spine row `s`, safety lag `l`, and optional fixed window `w`,
`knownAt` defines:

```text
eligible(f, s) =
  f.key == s.key
  AND f.event_time <= s.at
  AND f.known_time <= s.at - l
  AND f.event_time > s.at - w       [when w is bounded]
```

`known_time` must represent the earliest instant a production feature consumer
could use the value. A later export time or analysis download time is not an
adequate substitute unless it genuinely represents availability.

## 3. Conceptual foundations

Temporal database research distinguishes valid time from transaction time.
`knownAt` is bitemporal-inspired: `event_time` resembles the instant at which a
fact is valid, while `known_time` resembles the start of system availability.
Version 0.1 is not a full bitemporal database because it models point instants,
not full valid-time and transaction-time periods or revision histories.

Streaming research similarly separates event time from processing time and
explains why network, scheduling, and pipeline delays produce late and
out-of-order data. The same distinction matters in offline feature generation.

Data-mining leakage research defines leakage broadly as information used during
model development that would not legitimately be available at prediction. The
two-clock rule operationalizes one important class of that problem; it does not
replace disciplined separation of training and evaluation or audits of target
construction.

## 4. Ecosystem review

| Tool | Current capability | Gap relative to knownAt 0.1 |
|---|---|---|
| `dplyr::join_by()` | Equality, inequality, rolling, and overlap joins | A join primitive; users must manually compose the two clocks, window aggregates, row preservation, and diagnostics |
| `data.table` | Fast non-equi/rolling joins and rolling functions | Powerful execution primitives without a dedicated availability-time feature contract or audit object |
| R Polars `join_asof()` | Sorted nearest-key join with direction, grouping, and tolerance | One as-of-key operation, not per-label dual-clock aggregate materialization |
| `slider` | Index-aware rolling calculations | Does not retrieve historical rows across an event table and label spine using availability time |
| `leakr` | Detects contamination, temporal leakage, and duplication | Audits data; does not construct point-in-time historical features |
| `featdelta` | Defines features, computes missing keys, and upserts results | Incremental key-based computation rather than label-time retrieval with two clocks |
| DuckDB `ASOF JOIN` | Attaches a nearest preceding row in SQL | Useful future backend, but not an R feature contract; range aggregates and audits remain explicit work |
| Snowflake Feature Store | Managed backfill and point-in-time-correct features | Platform-bound service rather than standalone in-memory native R tooling |
| Feast | Historical feature retrieval with TTL and optional created-time filtering | Closest semantic precedent, implemented as a feature-store system rather than a focused native R package |

### 4.1 dplyr

`join_by()` natively supports inequality and rolling predicates. It can express
important pieces of a point-in-time join, but computed boundaries must be
precomputed and the user remains responsible for both clock predicates,
lookback aggregation, tie rules, and audit evidence.

### 4.2 data.table and Polars

`data.table` and R Polars provide high-performance non-equi/as-of primitives.
They are likely future execution engines for `knownAt`; their existence argues
against writing a low-level join engine first. The distinct package value is a
portable semantic plan that can compile to such engines without changing
results.

### 4.3 leakage tooling

`leakr` validates common leakage patterns and produces reports. Its role is
adjacent and complementary. `knownAt` is constructive: it materializes features
under a fail-closed eligibility contract and records which records were excluded
by each cutoff.

### 4.4 feature-store precedent

Feast documents historical point-in-time retrieval from an entity data frame.
Current documentation notes that event-time filtering alone can still return a
value backfilled after the entity timestamp. Its
`filter_by_created_timestamp=TRUE` option adds a
`created_timestamp <= entity_timestamp` condition. This closely validates the
row-level two-clock semantics proposed here.

Microsoft Azure documents point-in-time joins with `source_delay`, recognizing
that an event at time `t` may not be consumable until `t + x`. `knownAt` supports
a global safety lag but also uses row-level known times, allowing heterogeneous
arrival delay.

## 5. Defensible novelty claim

The following wording is appropriate:

> A targeted review of official R documentation on 15 August 2026 found join
> and rolling-window primitives plus adjacent leakage tools, but no dedicated
> backend-independent R package combining per-row event and availability
> clocks, historical aggregate materialization against a prediction-time spine,
> and structured eligibility diagnostics.

The following claims should not be made:

- that point-in-time joins are newly invented;
- that Python feature stores lack availability-time support;
- that `knownAt` proves an arbitrary modelling pipeline is leakage-free;
- that no unpublished or private implementation exists anywhere.

## 6. Version 0.1 product requirements

### 6.1 Included

- One in-memory event view per build.
- One entity key, with compatible factor/character and integer/numeric pairs.
- `Date` or `POSIXct` clocks, never mixed within a build.
- Row-level event and availability clocks.
- Optional non-negative availability safety lag.
- Fixed windows in seconds, minutes, hours, days, or weeks.
- Count, sum, mean, minimum, maximum, and latest-value aggregations.
- Explicit missing/empty behavior.
- Strict validation by default.
- Deterministic latest-value tie resolution.
- Preservation of all spine rows, duplicates, types, and order.
- A build plan and structured audit object attached to the result.
- Base R implementation accepting data-frame subclasses without mutating them.

### 6.2 Excluded

- Corrections or multiple versions of one logical event.
- Compound entity keys.
- Multiple event views in one call.
- Calendar months and years.
- SQL, DuckDB, Arrow, Spark, or distributed execution.
- Online serving, scheduling, registries, and feature-store user interfaces.
- Automatic proof that labels, preprocessing, or model evaluation are
  leakage-free.

The narrow scope is deliberate. It gives version 0.1 a contract that can be
manually verified and used as a reference engine for optimized future backends.

## 7. Public API

```r
transactions <- pit_view(
  events,
  key = customer_id,
  event_time = occurred_at,
  known_time = loaded_at,
  row_id = transaction_id
)

training <- pit_build(
  labels,
  view = transactions,
  at = prediction_at,
  features = list(
    spend_30d = pit_sum(amount, "30 days"),
    orders_7d = pit_count("7 days"),
    average_30d = pit_mean(amount, "30 days"),
    minimum_30d = pit_min(amount, "30 days"),
    maximum_30d = pit_max(amount, "30 days"),
    last_channel = pit_last(channel)
  ),
  safety_lag = "5 minutes"
)

pit_audit(training)
pit_explain(training)
```

Feature constructors store declarations rather than immediately computing.
This separates feature intent from the historical spine on which it is
materialized and creates a plan that future database backends can compile.

## 8. Exact semantic decisions

### 8.1 Window boundary

Bounded windows use `(at - window, at]`. Exact prediction-time events are
included if they meet the known-time cutoff; events exactly at the lower
boundary are excluded. A half-open partition prevents the same boundary event
from being counted in adjacent non-overlapping windows.

### 8.2 Fixed time

For `POSIXct`, a day is exactly 86,400 elapsed seconds. It is not a calendar-day
operation across daylight-saving transitions. For `Date`, all windows and lags
must be whole days. Months and years are rejected rather than assigned an
ambiguous duration.

### 8.3 Empty and missing groups

| Feature | Empty result | Default NA behavior |
|---|---:|---|
| count | `0L` | counts rows |
| sum | `0` | removes missing values |
| mean | `NA_real_` | removes missing values |
| min | `NA_real_` | removes missing values |
| max | `NA_real_` | removes missing values |
| last | typed `NA` | returns latest value even if missing |

`pit_last(..., na_rm=TRUE)` chooses the latest non-missing value.

### 8.4 Latest-value ties

Latest candidates are ordered by event time, known time, then an explicit
`tie_by` column or the view's declared `row_id`. If the greatest ordering tuple
is still not unique, the package raises `knownat_tie_error`. Input row order is
never a hidden tie breaker.

### 8.5 Immutable facts

Every physical source row is treated as one fact. Exact duplicate rows are
reported but not silently removed. If a data source contains revisions of the
same logical event, version 0.1 will count them separately. Revision-aware
selection requires an event identity and bitemporal version contract planned
for a later release.

## 9. Implementation design

The package uses five lightweight S3 structures:

- `pit_view`: copied event data plus the key and clock contract;
- `pit_feature`: one aggregation declaration;
- `pit_result`: a data-frame subclass with plan and audit attributes;
- `pit_plan`: normalized build semantics and feature order;
- `pit_audit`: checks, build counts, and per-feature coverage.

The reference engine performs the following steps:

1. Validate column selection, clock classes, feature names, feature input types,
   durations, and key compatibility.
2. In strict mode, reject missing/non-finite keys or clocks; otherwise exclude
   invalid event rows and retain invalid spine rows with empty outputs.
3. Canonicalize entity keys and group source row indices.
4. For each spine row, select its entity candidates.
5. Apply the known-time cutoff, then the event-time cutoff.
6. Apply each feature's lower window boundary.
7. Aggregate values, resolving latest-value ties explicitly.
8. Append outputs without reordering or dropping the spine.
9. Attach normalized plan and diagnostic counts.

Because the plan and audit describe the complete build, subsetting a
`pit_result` deliberately returns an ordinary data frame and removes both
attributes. This prevents a row or column subset from carrying stale evidence
about the original result.

The transparent nested-loop/reference approach prioritizes correctness. Its
worst-case cumulative-history complexity can approach `O(QN)`, where `Q` is the
number of spine rows and `N` is the number of source rows for an entity. It is
suitable for small and medium in-memory validation workloads, not claimed as a
large-scale production engine.

## 10. Audit design

For a successful build, the audit contains:

- event-time cutoff enforced;
- known-time cutoff enforced;
- spine row count preserved;
- invalid source and spine row counts;
- possible exact source duplicates;
- source rows known before event time;
- unmatched spine keys;
- total candidate pairs;
- pairs excluded because they were not yet known;
- pairs excluded because their event was in the future;
- eligible source-pair and empty-row counts per feature.

The audit deliberately calls itself a validation and eligibility diagnostic. It
cannot verify target leakage introduced before `pit_build()`, preprocessing
fitted on the complete data, evaluation contamination, or feature semantics
that misuse information already present in a source value.

## 11. Validation strategy

The test suite is organized around manually calculable examples and invariants.

### 11.1 Canonical fixture

A five-row fixture combines an on-time fact, a late-known fact, an ordinary
fact, a future event known early, and a missing latest value. Expected count,
sum, mean, min, max, and last results are checked at three prediction times,
with a bounded window and safety lag.

### 11.2 Boundary and type tests

- upper boundary included;
- lower boundary excluded;
- Date windows require whole days;
- Date/POSIXct mixing rejected;
- timezone display changes do not change instants;
- missing and non-finite clocks fail closed;
- unsupported duration units rejected;
- numeric aggregations reject nonnumeric values;
- zero-row source and spine inputs remain valid.

### 11.3 Determinism tests

- latest-value ties fail without a total tie breaker;
- `tie_by` and `row_id` produce stable results;
- random source-row permutations leave outputs unchanged;
- duplicate spine rows are preserved;
- inputs remain identical after a build.

### 11.4 Leakage invariants

1. Adding a row known after the cutoff cannot alter an earlier feature.
2. Adding a future event cannot alter an earlier feature, even when already
   known.
3. Adding facts for another entity cannot alter the target entity.
4. Enlarging a count window cannot reduce the count.
5. Output row count and spine order always equal the input spine.

Future optimization engines should be compared against this reference engine
on randomized fixtures before release.

### 11.5 Implementation verification for this deliverable

The delivered source was executed in an isolated R 4.3.0 WebAssembly runtime.
A base-R integration script exercised the canonical example, two-clock
exclusions, fixed-window boundaries, safety lag, deterministic tie handling,
Date and POSIXct behavior, strict and non-strict modes, typed latest-value
outputs, audit/plan attachment, result-subset invalidation, duplicate-name and
matrix/raw-column rejection, DESCRIPTION reading, Rd parsing, and NAMESPACE
parsing. It passed.

The package's six `testthat` files were also executed with a dependency-free
compatibility harness in the same R runtime: 35 test blocks and 134
expectations passed. The conditional `data.table` no-mutation test was skipped
because `data.table` was unavailable in that isolated runtime. A native
`R CMD check --as-cran` was not available in the build environment and remains
a required release step on standard R installations.

## 12. Risks and mitigations

| Risk | Mitigation in 0.1 |
|---|---|
| User supplies warehouse export time instead of true availability time | Define `known_time` precisely and document the production-consumption boundary |
| Timestamp precision hides ordering | Fail closed on missing clocks and provide `safety_lag` |
| Source revisions double count | State immutable-fact assumption and report exact duplicates |
| Latest-row tie depends on file order | Require a total `tie_by`/`row_id` or raise an error |
| DST/calendar ambiguity | Fixed elapsed durations only; whole days for `Date` |
| Users infer universal leakage safety | Audit wording explicitly limits its claim |
| Large workloads are slow | Position base implementation as reference; plan data.table/DuckDB backends |

## 13. Roadmap

### 0.2: scale and composition

- compound entity keys;
- multiple views in one build;
- faster data.table execution with oracle equivalence tests;
- optional DuckDB/DBI compilation and an explainable SQL plan;
- richer per-row provenance samples.

### 0.3: revisions and bitemporal histories

- logical event identity;
- version or transaction-time intervals;
- latest-known revision selection before event-window aggregation;
- deletion/tombstone semantics;
- correction-focused audit checks.

### 1.0 criteria

- reference and optimized engines agree across extensive randomized fixtures;
- stable extension contract for backends;
- benchmarked memory/runtime envelopes;
- at least two independent real-world pilots;
- documented migration and lifecycle policy;
- clean CRAN checks on supported R releases and operating systems.

## 14. Research opportunities

The package creates several publishable evaluation questions:

- How often do event-time-only joins inflate offline performance in public
  delayed-reporting datasets?
- How sensitive are model rankings to heterogeneous availability delay versus a
  single global delay assumption?
- Can a declarative dual-clock plan be compiled consistently across base R,
  data.table, DuckDB, and warehouse SQL dialects?
- What minimum provenance is needed for an audit to independently reproduce a
  sampled feature value?
- Which randomized temporal invariants best detect backend correctness bugs?

## References

Akidau, T., et al. (2015). The Dataflow Model: A practical approach to
balancing correctness, latency, and cost in massive-scale, unbounded,
out-of-order data processing. *Proceedings of the VLDB Endowment, 8*(12),
1792-1803. https://www.vldb.org/pvldb/vol8/p1792-Akidau.pdf

CRAN. Available packages by name. Accessed 15 August 2026.
https://cran.r-project.org/web/packages/available_packages_by_name.html

DuckDB. As-of joins. Accessed 15 August 2026.
https://duckdb.org/docs/current/guides/sql_features/asof_join

Feast. Point-in-time joins. Accessed 15 August 2026.
https://github.com/feast-dev/feast/blob/master/docs/getting-started/concepts/point-in-time-joins.md

Kaufman, S., Rosset, S., Perlich, C., and Stitelman, O. (2012). Leakage in data
mining: Formulation, detection, and avoidance. *ACM Transactions on Knowledge
Discovery from Data, 6*(4), Article 15. https://doi.org/10.1145/2382577.2382579

Liu, R., et al. (2023). Optimizing data pipelines for machine learning in
feature stores. *Proceedings of the VLDB Endowment, 16*(13), 4230-4239.
https://doi.org/10.14778/3625054.3625060

Microsoft. Offline feature retrieval using a point-in-time join. Accessed 15
August 2026.
https://learn.microsoft.com/en-us/azure/machine-learning/offline-retrieval-point-in-time-join-concepts?view=azureml-api-2

Polars for R. `DataFrame$join_asof()`. Accessed 15 August 2026.
https://pola-rs.github.io/r-polars/man/dataframe__join_asof.html

Snodgrass, R., and Ahn, I. (1985). A taxonomy of time databases. *ACM SIGMOD
Record, 14*(4), 236-246. https://doi.org/10.1145/971699.318921

Snowflake. Snowflake Feature Store. Accessed 15 August 2026.
https://docs.snowflake.com/en/developer-guide/snowflake-ml/feature-store/overview

The R data.table project. Joins and rolling functions. Accessed 15 August 2026.
https://r-datatable.com/articles/datatable-joins.html
https://rdatatable.gitlab.io/data.table/reference/froll.html

The R slider project. Index-aware rolling windows. Accessed 15 August 2026.
https://slider.r-lib.org/

The tidyverse. `dplyr::join_by()`. Accessed 15 August 2026.
https://dplyr.tidyverse.org/reference/join_by.html

CRAN package `leakr`. Accessed 15 August 2026.
https://cran.r-project.org/package=leakr

CRAN package `featdelta`. Accessed 15 August 2026.
https://cran.r-project.org/package=featdelta

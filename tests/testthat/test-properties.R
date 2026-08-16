test_that("future-known and future-event injection cannot change earlier features", {
  base <- canonical_events()[1:3, ]
  spine <- canonical_spine()[1, , drop = FALSE]
  build_total <- function(events) {
    out <- pit_build(
      spine,
      canonical_view(events),
      prediction_at,
      features = list(total = pit_sum(amount), rows = pit_count())
    )
    data.frame(total = out$total, rows = out$rows)
  }
  expected <- build_total(base)

  late <- base[1, ]
  late$row_id <- 99L
  late$amount <- 999
  late$known_at <- utc_time("2026-02-01 00:00:00")
  expect_equal(build_total(rbind(base, late)), expected)

  future <- base[1, ]
  future$row_id <- 100L
  future$amount <- 999
  future$event_at <- utc_time("2026-02-01 00:00:00")
  future$known_at <- utc_time("2026-01-01 00:00:00")
  expect_equal(build_total(rbind(base, future)), expected)
})

test_that("fact order cannot change results when latest rows are totally ordered", {
  set.seed(20260815)
  events <- canonical_events()
  spine <- canonical_spine()
  build <- function(x) pit_build(
    spine,
    canonical_view(x),
    prediction_at,
    features = list(
      rows = pit_count(),
      total = pit_sum(amount),
      latest = pit_last(channel)
    )
  )
  initial <- build(events)
  expected <- data.frame(
    id = initial$id,
    prediction_at = initial$prediction_at,
    rows = initial$rows,
    total = initial$total,
    latest = initial$latest
  )
  for (i in 1:20) {
    permuted <- events[sample(seq_len(nrow(events))), , drop = FALSE]
    actual <- build(permuted)
    actual <- data.frame(
      id = actual$id,
      prediction_at = actual$prediction_at,
      rows = actual$rows,
      total = actual$total,
      latest = actual$latest
    )
    expect_equal(actual, expected)
  }
})

test_that("larger windows cannot reduce row counts", {
  out <- pit_build(
    canonical_spine(),
    canonical_view(),
    prediction_at,
    features = list(
      one_day = pit_count("1 day"),
      three_days = pit_count("3 days"),
      all_history = pit_count()
    )
  )
  expect_true(all(out$one_day <= out$three_days))
  expect_true(all(out$three_days <= out$all_history))
})

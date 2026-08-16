test_that("latest-value ties fail without a total tie breaker", {
  events <- data.frame(
    id = c("A", "A"),
    event_at = rep(utc_time("2026-01-01 00:00:00"), 2),
    known_at = rep(utc_time("2026-01-01 01:00:00"), 2),
    value = c("x", "y")
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-02 00:00:00")
  )
  expect_error(
    pit_build(
      spine,
      pit_view(events, id, event_at, known_at),
      prediction_at,
      features = list(latest = pit_last(value))
    ),
    class = "knownat_tie_error"
  )
})

test_that("tie_by makes latest value deterministic under permutation", {
  events <- data.frame(
    id = c("A", "A"),
    event_at = rep(utc_time("2026-01-01 00:00:00"), 2),
    known_at = rep(utc_time("2026-01-01 01:00:00"), 2),
    sequence = c(1, 2),
    value = c("x", "y")
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-02 00:00:00")
  )
  build <- function(x) pit_build(
    spine,
    pit_view(x, id, event_at, known_at),
    prediction_at,
    features = list(latest = pit_last(value, tie_by = sequence))
  )
  expect_equal(build(events)$latest, "y")
  expect_equal(build(events[2:1, ])$latest, "y")
})

test_that("row_id is the default latest-value tie breaker", {
  events <- data.frame(
    id = c("A", "A"),
    row_id = c(1, 2),
    event_at = rep(utc_time("2026-01-01 00:00:00"), 2),
    known_at = rep(utc_time("2026-01-01 01:00:00"), 2),
    value = c("x", "y")
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-02 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at, row_id = row_id),
    prediction_at,
    features = list(latest = pit_last(value))
  )
  expect_equal(out$latest, "y")
})

test_that("NA behavior is explicit", {
  events <- data.frame(
    id = c("A", "A"),
    row_id = 1:2,
    event_at = utc_time(c("2026-01-01 00:00:00", "2026-01-02 00:00:00")),
    known_at = utc_time(c("2026-01-01 00:00:00", "2026-01-02 00:00:00")),
    value = c(2, NA_real_)
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-03 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at, row_id = row_id),
    prediction_at,
    features = list(
      sum_remove = pit_sum(value),
      sum_keep = pit_sum(value, na_rm = FALSE),
      last_keep = pit_last(value),
      last_remove = pit_last(value, na_rm = TRUE)
    )
  )
  expect_equal(out$sum_remove, 2)
  expect_true(is.na(out$sum_keep))
  expect_true(is.na(out$last_keep))
  expect_equal(out$last_remove, 2)
})


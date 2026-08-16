test_that("compatible key representations and explicit by columns work", {
  events <- data.frame(
    id = factor(c("A", "B")),
    event_at = utc_time(c("2026-01-01 00:00:00", "2026-01-01 00:00:00")),
    known_at = utc_time(c("2026-01-01 00:00:00", "2026-01-01 00:00:00")),
    amount = c(2, 100)
  )
  spine <- data.frame(
    entity_id = "A",
    prediction_at = utc_time("2026-01-02 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    by = entity_id,
    features = list(total = pit_sum(amount))
  )
  expect_equal(out$total, 2)

  events$id <- c(1L, 2L)
  spine$entity_id <- 1
  numeric_out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    by = entity_id,
    features = list(total = pit_sum(amount))
  )
  expect_equal(numeric_out$total, 2)
})

test_that("invalid spine rows receive documented empty values in non-strict mode", {
  spine <- canonical_spine()[1:2, , drop = FALSE]
  spine$prediction_at[[2L]] <- NA
  expect_warning(
    out <- pit_build(
      spine,
      canonical_view(),
      prediction_at,
      features = list(
        rows = pit_count(),
        total = pit_sum(amount),
        average = pit_mean(amount)
      ),
      strict = FALSE
    ),
    class = "knownat_validation_warning"
  )
  expect_equal(out$rows[[2L]], 0L)
  expect_equal(out$total[[2L]], 0)
  expect_true(is.na(out$average[[2L]]))
})

test_that("all-missing numeric groups have explicit aggregation results", {
  events <- data.frame(
    id = c("A", "A"),
    event_at = utc_time(c("2026-01-01 00:00:00", "2026-01-02 00:00:00")),
    known_at = utc_time(c("2026-01-01 00:00:00", "2026-01-02 00:00:00")),
    value = c(NA_real_, NA_real_)
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-03 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    features = list(
      rows = pit_count(),
      total = pit_sum(value),
      average = pit_mean(value),
      smallest = pit_min(value),
      largest = pit_max(value)
    )
  )
  expect_equal(out$rows, 2L)
  expect_equal(out$total, 0)
  expect_true(all(is.na(c(out$average, out$smallest, out$largest))))
})

test_that("latest values preserve factor, Date, and POSIXct types", {
  events <- data.frame(
    id = "A",
    event_at = utc_time("2026-01-01 00:00:00"),
    known_at = utc_time("2026-01-01 00:00:00"),
    category = factor("gold", levels = c("gold", "silver")),
    signup_date = as.Date("2025-12-31"),
    observed_at = utc_time("2025-12-31 12:00:00")
  )
  spine <- data.frame(
    id = c("A", "B"),
    prediction_at = rep(utc_time("2026-01-02 00:00:00"), 2)
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    features = list(
      category = pit_last(category),
      signup_date = pit_last(signup_date),
      observed_at = pit_last(observed_at)
    )
  )
  expect_s3_class(out$category, "factor")
  expect_s3_class(out$signup_date, "Date")
  expect_s3_class(out$observed_at, "POSIXct")
  expect_equal(as.character(out$category), c("gold", NA_character_))
  expect_equal(out$signup_date[[1L]], as.Date("2025-12-31"))
  expect_true(is.na(out$signup_date[[2L]]))
  expect_equal(out$observed_at[[1L]], utc_time("2025-12-31 12:00:00"))
  expect_true(is.na(out$observed_at[[2L]]))
})

test_that("events are isolated by entity key", {
  events <- data.frame(
    id = c("A", "B"),
    event_at = rep(utc_time("2026-01-01 00:00:00"), 2),
    known_at = rep(utc_time("2026-01-01 00:00:00"), 2),
    amount = c(3, 900)
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-02 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    features = list(total = pit_sum(amount), rows = pit_count())
  )
  expect_equal(out$total, 3)
  expect_equal(out$rows, 1L)
})

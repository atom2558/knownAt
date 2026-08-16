test_that("late-known rows and future-event rows are independently excluded", {
  events <- data.frame(
    id = c("A", "A", "A"),
    event_at = utc_time(c(
      "2026-01-01 00:00:00",
      "2026-01-01 00:00:00",
      "2026-01-05 00:00:00"
    )),
    known_at = utc_time(c(
      "2026-01-01 00:00:00",
      "2026-01-05 00:00:00",
      "2026-01-01 00:00:00"
    )),
    amount = c(1, 100, 1000)
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-03 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    features = list(total = pit_sum(amount), rows = pit_count())
  )
  expect_equal(out$total, 1)
  expect_equal(out$rows, 1L)
})

test_that("events exactly at prediction time are included", {
  events <- data.frame(
    id = "A",
    event_at = utc_time("2026-01-03 00:00:00"),
    known_at = utc_time("2026-01-03 00:00:00"),
    amount = 9
  )
  spine <- data.frame(
    id = "A",
    prediction_at = utc_time("2026-01-03 00:00:00")
  )
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    features = list(total = pit_sum(amount, "1 day"))
  )
  expect_equal(out$total, 9)
})

test_that("Date clocks accept only whole-day durations", {
  events <- data.frame(
    id = "A",
    event_at = as.Date("2026-01-01"),
    known_at = as.Date("2026-01-01"),
    amount = 1
  )
  spine <- data.frame(id = "A", prediction_at = as.Date("2026-01-02"))
  view <- pit_view(events, id, event_at, known_at)

  expect_silent(pit_build(
    spine, view, prediction_at,
    features = list(total = pit_sum(amount, "1 day"))
  ))
  expect_error(
    pit_build(
      spine, view, prediction_at,
      features = list(total = pit_sum(amount, "12 hours"))
    ),
    class = "knownat_window_error"
  )
})

test_that("the same POSIXct instant is timezone representation invariant", {
  events <- data.frame(
    id = "A",
    event_at = as.POSIXct("2026-01-01 00:00:00", tz = "UTC"),
    known_at = as.POSIXct("2026-01-01 00:00:00", tz = "UTC"),
    amount = 5
  )
  instant <- as.POSIXct("2026-01-01 00:00:00", tz = "UTC")
  attr(instant, "tzone") <- "Asia/Colombo"
  spine <- data.frame(id = "A", prediction_at = instant)
  out <- pit_build(
    spine,
    pit_view(events, id, event_at, known_at),
    prediction_at,
    features = list(total = pit_sum(amount))
  )
  expect_equal(out$total, 5)
})

test_that("Date and POSIXct clocks cannot be mixed", {
  events <- data.frame(
    id = "A",
    event_at = as.Date("2026-01-01"),
    known_at = as.Date("2026-01-01")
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
      features = list(rows = pit_count())
    ),
    class = "knownat_time_error"
  )
})


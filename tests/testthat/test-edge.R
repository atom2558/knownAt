test_that("Date event times and empty spine/view", {
  events <- data.frame(id = 1L, event_time = as.Date("2026-01-01"),
                       known_time = as.Date("2026-01-02"), amount = 10)
  view <- pit_view(events, key = id, event_time = event_time, known_time = known_time)
  spine <- data.frame(id = integer(0), at = as.Date(character(0)))
  out <- pit_build(spine, view, at = at, features = list(total = pit_sum(amount)))
  expect_equal(nrow(out), 0L)
  empty_view <- pit_view(events[0, ], key = id, event_time = event_time, known_time = known_time)
  spine2 <- data.frame(id = 1L, at = as.Date("2026-01-10"))
  out2 <- pit_build(spine2, empty_view, at = at,
                    features = list(total = pit_sum(amount), n = pit_count()))
  expect_equal(out2$total, 0)
  expect_equal(out2$n, 0L)
})

test_that("timezone-aware timestamps across DST", {
  events <- data.frame(
    id = 1L,
    event_time = as.POSIXct(c("2026-03-07 12:00", "2026-03-09 12:00"), tz = "America/New_York"),
    known_time = as.POSIXct(c("2026-03-07 13:00", "2026-03-20 12:00"), tz = "America/New_York"),
    amount = c(10, 50)
  )
  spine <- data.frame(id = 1L, at = as.POSIXct("2026-03-10 12:00", tz = "America/New_York"))
  view <- pit_view(events, key = id, event_time = event_time, known_time = known_time)
  out <- pit_build(spine, view, at = at, features = list(total = pit_sum(amount)))
  expect_equal(out$total, 10)
})

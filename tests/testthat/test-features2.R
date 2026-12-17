test_that("median sd distinct recency", {
  events <- data.frame(
    id = 1L, channel = c("a", "b", "a"),
    event_time = as.Date(c("2026-01-01", "2026-01-03", "2026-01-05")),
    known_time = as.Date(c("2026-01-01", "2026-01-03", "2026-01-12")),
    amount = c(10, 20, 30)
  )
  spine <- data.frame(id = 1L, at = as.Date("2026-01-10"))
  view <- pit_view(events, key = id, event_time = event_time, known_time = known_time)
  out <- pit_build(spine, view, at = at, features = list(
    med = pit_median(amount), s = pit_sd(amount),
    d = pit_distinct(channel), r = pit_recency()))
  expect_equal(out$med, 15)
  expect_equal(out$d, 2L)
  expect_equal(out$r, 7)
})

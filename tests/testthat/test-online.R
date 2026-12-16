test_that("pit_predict_one matches batch build", {
  events <- data.frame(
    id = 1L,
    event_time = as.Date(c("2026-01-01", "2026-01-05")),
    known_time = as.Date(c("2026-01-02", "2026-01-12")),
    amount = c(10, 20)
  )
  view <- pit_view(events, key = id, event_time = event_time,
                   known_time = known_time)
  out <- pit_predict_one(view, list(id = 1L), at = as.Date("2026-01-10"),
                         features = list(total = pit_sum(amount),
                                         n = pit_count()))
  expect_equal(out$total, 10)
  expect_equal(out$n, 1L)
})

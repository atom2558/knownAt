test_that("revisions keep latest known version per row_id", {
  events <- data.frame(
    id = 1L,
    row_id = c("r1", "r1", "r2"),
    event_time = as.Date("2026-01-01"),
    known_time = as.Date(c("2026-01-02", "2026-01-08", "2026-01-02")),
    amount = c(10, 99, 5)
  )
  spine <- data.frame(id = 1L,
                      at = as.Date(c("2026-01-05", "2026-01-10")))
  view <- pit_view(events, key = id, event_time = event_time,
                   known_time = known_time, row_id = row_id,
                   revisions = TRUE)
  out <- pit_build(spine, view, at = at,
                   features = list(total = pit_sum(amount),
                                   n = pit_count()))
  expect_equal(out$total, c(15, 104))
  expect_equal(out$n, c(2L, 2L))
})

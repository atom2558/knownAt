test_that("composite keys and multiple views work", {
  events <- data.frame(
    customer = c("A", "A", "A"), product = c("x", "y", "x"),
    occurred = as.POSIXct(c("2026-01-01", "2026-01-02", "2026-01-03"), tz = "UTC"),
    loaded = as.POSIXct(c("2026-01-01", "2026-01-02", "2026-01-10"), tz = "UTC"),
    amount = c(10, 100, 30)
  )
  spine <- data.frame(
    customer = "A", product = "x",
    at = as.POSIXct("2026-01-05", tz = "UTC")
  )
  view <- pit_view(events, key = c(customer, product),
                   event_time = occurred, known_time = loaded)
  out <- pit_build(spine, view, at = at,
                   features = list(total = pit_sum(amount)))
  expect_equal(out$total, 10)

  tickets <- data.frame(
    customer = "A",
    occurred = as.POSIXct("2026-01-02", tz = "UTC"),
    loaded = as.POSIXct("2026-01-02", tz = "UTC")
  )
  tx <- pit_view(events, key = customer, event_time = occurred,
                 known_time = loaded)
  tk <- pit_view(tickets, key = customer, event_time = occurred,
                 known_time = loaded)
  out2 <- pit_build(
    spine, list(tx = tx, tickets = tk), at = at,
    features = list(tx = list(total = pit_sum(amount)),
                    tickets = list(n = pit_count()))
  )
  expect_equal(out2$tx_total, 110)
  expect_equal(out2$tickets_n, 1)
  expect_named(pit_audit(out2)$views, c("tx", "tickets"))
})

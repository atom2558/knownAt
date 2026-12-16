test_that("step_pit_features bakes dual-clock features without leakage", {
  skip_if_not_installed("recipes")
  events <- data.frame(
    id = c(1, 1, 1),
    event_time = as.POSIXct(
      c("2026-01-01", "2026-01-05", "2026-01-20"), tz = "UTC"
    ),
    known_time = as.POSIXct(
      c("2026-01-02", "2026-01-12", "2026-01-21"), tz = "UTC"
    ),
    amount = c(10, 20, 30)
  )
  view <- pit_view(events, key = id, event_time = event_time,
                   known_time = known_time)
  spine <- data.frame(
    id = 1, at = as.POSIXct("2026-01-10", tz = "UTC"), y = 1
  )
  rec <- recipes::recipe(y ~ ., data = spine) |>
    step_pit_features(
      view, at = at,
      features = list(total = pit_sum("amount"), n = pit_count())
    )
  baked <- recipes::bake(recipes::prep(rec), new_data = NULL)
  # The 2026-01-05 event was only known on 2026-01-12, so it must not
  # appear in features for a 2026-01-10 prediction.
  expect_equal(baked$total, 10)
  expect_equal(baked$n, 1L)

  later <- data.frame(
    id = 1, at = as.POSIXct("2026-01-25", tz = "UTC"), y = 2
  )
  baked_later <- recipes::bake(recipes::prep(rec), new_data = later)
  expect_equal(baked_later$total, 60)
  expect_equal(baked_later$n, 3L)
})

test_that("step_pit_features validates inputs", {
  skip_if_not_installed("recipes")
  spine <- data.frame(
    id = 1, at = as.POSIXct("2026-01-10", tz = "UTC"), y = 1
  )
  expect_error(
    recipes::recipe(y ~ ., data = spine) |>
      step_pit_features(list(), at = at,
                        features = list(total = pit_count())),
    "pit_view"
  )
})

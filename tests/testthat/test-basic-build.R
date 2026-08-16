test_that("all six aggregations follow the two-clock contract", {
  out <- pit_build(
    canonical_spine(),
    canonical_view(),
    at = prediction_at,
    features = list(
      rows = pit_count(),
      total = pit_sum(amount),
      average = pit_mean(amount),
      smallest = pit_min(amount),
      largest = pit_max(amount),
      last_keep_na = pit_last(channel),
      last_drop_na = pit_last(channel, na_rm = TRUE)
    )
  )

  expect_s3_class(out, "pit_result")
  expect_equal(out$rows, c(2L, 4L, 5L))
  expect_equal(out$total, c(40, 60, 100))
  expect_equal(out$average, c(20, 20, 25))
  expect_equal(out$smallest, c(10, 10, 10))
  expect_equal(out$largest, c(30, 30, 40))
  expect_equal(out$last_keep_na, c("phone", NA, "agent"))
  expect_equal(out$last_drop_na, c("phone", "phone", "agent"))
})

test_that("a bounded window has an open lower and closed upper boundary", {
  spine <- canonical_spine()[2, , drop = FALSE]
  out <- pit_build(
    spine,
    canonical_view(),
    prediction_at,
    features = list(
      rows = pit_count("2 days"),
      total = pit_sum(amount, "2 days"),
      latest = pit_last(amount, "2 days"),
      latest_nonmissing = pit_last(amount, "2 days", na_rm = TRUE)
    )
  )

  expect_equal(out$rows, 2L)
  expect_equal(out$total, 30)
  expect_true(is.na(out$latest))
  expect_equal(out$latest_nonmissing, 30)
})

test_that("safety lag delays availability", {
  spine <- canonical_spine()[2, , drop = FALSE]
  out <- pit_build(
    spine,
    canonical_view(),
    prediction_at,
    features = list(rows = pit_count(), total = pit_sum(amount)),
    safety_lag = "1 day"
  )
  expect_equal(out$rows, 2L)
  expect_equal(out$total, 40)
})

test_that("unmatched and duplicate spine rows are retained", {
  spine <- rbind(
    canonical_spine()[1, , drop = FALSE],
    canonical_spine()[1, , drop = FALSE],
    data.frame(id = "Z", prediction_at = utc_time("2026-01-03 00:00:00"))
  )
  out <- pit_build(
    spine,
    canonical_view(),
    prediction_at,
    features = list(rows = pit_count(), total = pit_sum(amount))
  )
  expect_equal(nrow(out), nrow(spine))
  expect_identical(out$id, spine$id)
  expect_identical(out$prediction_at, spine$prediction_at)
  expect_equal(out$rows, c(2L, 2L, 0L))
  expect_equal(out$total, c(40, 40, 0))
})

test_that("the build exposes a plan and structured audit", {
  out <- pit_build(
    canonical_spine(),
    canonical_view(),
    prediction_at,
    features = list(rows = pit_count())
  )
  audit <- pit_audit(out)
  plan <- attr(out, "knownat_plan")
  expect_s3_class(audit, "pit_audit")
  expect_s3_class(plan, "pit_plan")
  expect_true(all(c("check", "status", "violations", "detail") %in% names(audit$checks)))
  expect_equal(audit$build$spine_rows, nrow(canonical_spine()))
  expect_equal(plan$interval, "(at - window, at]")
})

test_that("subsetting invalidates result-level provenance", {
  out <- pit_build(
    canonical_spine(),
    canonical_view(),
    prediction_at,
    features = list(rows = pit_count())
  )
  subset <- out[1, , drop = FALSE]
  expect_s3_class(subset, "data.frame")
  expect_false(inherits(subset, "pit_result"))
  expect_null(attr(subset, "knownat_plan", exact = TRUE))
  expect_null(attr(subset, "knownat_audit", exact = TRUE))
  expect_error(pit_audit(subset), class = "knownat_validation_error")
})

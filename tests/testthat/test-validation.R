test_that("feature lists require valid unique names without collisions", {
  spine <- canonical_spine()
  view <- canonical_view()
  expect_error(
    pit_build(spine, view, prediction_at, list(pit_count())),
    class = "knownat_name_error"
  )
  expect_error(
    pit_build(
      spine, view, prediction_at,
      list(rows = pit_count(), rows = pit_count())
    ),
    class = "knownat_name_error"
  )
  expect_error(
    pit_build(
      spine, view, prediction_at,
      list(id = pit_count())
    ),
    class = "knownat_name_error"
  )
})

test_that("duplicate and blank data-frame names fail before column resolution", {
  events <- canonical_events()
  names(events)[[2L]] <- names(events)[[1L]]
  expect_error(
    pit_view(events, id, event_at, known_at),
    class = "knownat_name_error"
  )

  spine <- canonical_spine()
  names(spine)[[2L]] <- ""
  expect_error(
    pit_build(
      spine, canonical_view(), id,
      features = list(rows = pit_count())
    ),
    class = "knownat_name_error"
  )
})

test_that("matrix and raw columns are rejected when selected", {
  events <- canonical_events()
  events$amount_matrix <- I(cbind(events$amount, events$amount))
  expect_error(
    pit_build(
      canonical_spine(), canonical_view(events), prediction_at,
      features = list(total = pit_sum(amount_matrix))
    ),
    class = "knownat_validation_error"
  )

  events$raw_value <- as.raw(seq_len(nrow(events)))
  expect_error(
    pit_build(
      canonical_spine(), canonical_view(events), prediction_at,
      features = list(latest = pit_last(raw_value))
    ),
    class = "knownat_validation_error"
  )

  key_matrix <- canonical_events()
  key_matrix$id <- I(cbind(key_matrix$id, key_matrix$id))
  expect_error(
    pit_view(key_matrix, id, event_at, known_at),
    class = "knownat_validation_error"
  )
})

test_that("missing keys and clocks fail closed by default", {
  events <- canonical_events()
  events$known_at[[1]] <- NA
  view <- canonical_view(events)
  expect_error(
    pit_build(
      canonical_spine(), view, prediction_at,
      features = list(rows = pit_count())
    ),
    class = "knownat_validation_error"
  )
  expect_warning(
    out <- pit_build(
      canonical_spine(), view, prediction_at,
      features = list(rows = pit_count()),
      strict = FALSE
    ),
    class = "knownat_validation_warning"
  )
  expect_equal(nrow(out), nrow(canonical_spine()))
})

test_that("declared row identifiers must be unique within entity", {
  events <- canonical_events()
  events$row_id[[2]] <- events$row_id[[1]]
  expect_error(
    pit_build(
      canonical_spine(), canonical_view(events), prediction_at,
      features = list(rows = pit_count())
    ),
    class = "knownat_validation_error"
  )
})

test_that("numeric aggregations reject nonnumeric columns", {
  expect_error(
    pit_build(
      canonical_spine(), canonical_view(), prediction_at,
      features = list(total = pit_sum(channel))
    ),
    class = "knownat_validation_error"
  )
})

test_that("unsupported and calendar durations are rejected", {
  expect_error(pit_count("1 month"), class = "knownat_window_error")
  expect_error(pit_count(0), class = "knownat_window_error")
  expect_error(pit_count(-1), class = "knownat_window_error")
  expect_error(pit_count(Inf), class = "knownat_window_error")
})

test_that("source and spine keys must have compatible types", {
  spine <- canonical_spine()
  spine$id <- 1:3
  expect_error(
    pit_build(
      spine, canonical_view(), prediction_at,
      features = list(rows = pit_count())
    ),
    class = "knownat_validation_error"
  )
})

test_that("non-finite Date entity keys fail closed", {
  events <- canonical_events()
  events$id <- structure(rep(Inf, nrow(events)), class = "Date")
  spine <- canonical_spine()
  spine$id <- structure(rep(Inf, nrow(spine)), class = "Date")
  expect_error(
    pit_build(
      spine,
      pit_view(events, id, event_at, known_at),
      prediction_at,
      features = list(rows = pit_count())
    ),
    class = "knownat_validation_error"
  )
})

test_that("inputs are not modified", {
  events <- canonical_events()
  spine <- canonical_spine()
  events_before <- events
  spine_before <- spine
  invisible(pit_build(
    spine,
    canonical_view(events),
    prediction_at,
    features = list(rows = pit_count())
  ))
  expect_identical(events, events_before)
  expect_identical(spine, spine_before)
})

test_that("data.table inputs are not modified by reference", {
  skip_if_not_installed("data.table")
  events <- data.table::as.data.table(canonical_events())
  spine <- data.table::as.data.table(canonical_spine())
  events_before <- data.table::copy(events)
  spine_before <- data.table::copy(spine)
  invisible(pit_build(
    spine,
    canonical_view(events),
    prediction_at,
    features = list(rows = pit_count())
  ))
  expect_identical(events, events_before)
  expect_identical(spine, spine_before)
})

test_that("empty source and spine tables are supported", {
  events <- canonical_events()[0, ]
  spine <- canonical_spine()
  out <- pit_build(
    spine,
    canonical_view(events),
    prediction_at,
    features = list(rows = pit_count(), total = pit_sum(amount))
  )
  expect_equal(out$rows, rep(0L, nrow(spine)))
  expect_equal(out$total, rep(0, nrow(spine)))

  empty_spine <- canonical_spine()[0, ]
  empty_out <- pit_build(
    empty_spine,
    canonical_view(),
    prediction_at,
    features = list(rows = pit_count())
  )
  expect_equal(nrow(empty_out), 0L)
})

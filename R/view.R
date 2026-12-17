#' Declare an event table and its two clocks
#'
#' @param data A data frame or data-frame subclass containing immutable event
#'   rows.
#' @param key Bare entity-key column name, one column-name string, or
#'   `c(...)` of names/strings for a composite entity key.
#' @param event_time Bare `Date` or `POSIXct` column describing when each event
#'   occurred.
#' @param known_time Bare `Date` or `POSIXct` column describing when each row
#'   became available to the feature pipeline.
#' @param row_id Optional bare column name or string containing a non-missing,
#'   unique physical-row identifier. It is used as the default deterministic
#'   tie breaker for [pit_last()].
#' @param name Optional short name used in plans and diagnostics.
#' @return A `pit_view` object.
#' @export
pit_view <- function(data, key, event_time, known_time, row_id = NULL,
                     name = NULL, revisions = FALSE) {
  assert_data_frame(data, "data")
  env <- parent.frame()
  data_copy <- as.data.frame(data, stringsAsFactors = FALSE, optional = TRUE)
  assert_column_names(data_copy, "data")

  key_name <- resolve_key_columns(substitute(key), data_copy, "key", env)
  event_name <- resolve_data_column(
    substitute(event_time), data_copy, "event_time", env
  )
  known_name <- resolve_data_column(
    substitute(known_time), data_copy, "known_time", env
  )
  row_expr <- substitute(row_id)
  row_name <- if (is.null(row_expr)) {
    NULL
  } else {
    resolve_data_column(row_expr, data_copy, "row_id", env)
  }

  selected <- c(key_name, event_name, known_name, row_name)
  if (anyDuplicated(selected)) {
    knownat_abort(
      "`key`, `event_time`, `known_time`, and `row_id` must select different columns.",
      class = "knownat_name_error"
    )
  }

  for (col in key_name) {
    assert_vector_column(
      data_copy[[col]], sprintf("`key` column `%s`", col), nrow(data_copy)
    )
  }
  assert_vector_column(
    data_copy[[event_name]],
    sprintf("`event_time` column `%s`", event_name),
    nrow(data_copy)
  )
  assert_vector_column(
    data_copy[[known_name]],
    sprintf("`known_time` column `%s`", known_name),
    nrow(data_copy)
  )

  event_kind <- time_kind(data_copy[[event_name]])
  known_kind <- time_kind(data_copy[[known_name]])
  if (is.null(event_kind) || is.null(known_kind) ||
      !identical(event_kind, known_kind)) {
    knownat_abort(
      "`event_time` and `known_time` must both be Date or both be POSIXct.",
      class = "knownat_time_error"
    )
  }
  if (any(vapply(key_name, function(col) {
    is.null(key_kind(data_copy[[col]]))
  }, logical(1)))) {
    knownat_abort(
      "`key` must be atomic character, factor, numeric, logical, Date, or POSIXct column(s)."
    )
  }
  if (!is.null(row_name)) {
    assert_vector_column(
      data_copy[[row_name]],
      sprintf("`row_id` column `%s`", row_name),
      nrow(data_copy)
    )
    if (is.null(key_kind(data_copy[[row_name]]))) {
      knownat_abort(
        "`row_id` must be character, factor, numeric, logical, Date, or POSIXct."
      )
    }
  }

  if (isTRUE(revisions) && is.null(row_name)) {
    knownat_abort("`revisions = TRUE` requires `row_id`.")
  }
  if (is.null(name)) {
    proposed <- paste(deparse(substitute(data)), collapse = "")
    name <- if (nzchar(proposed) && nchar(proposed) <= 60L) proposed else "events"
  }
  assert_nonempty_string(name, "name")

  structure(
    list(
      data = data_copy,
      key = key_name,
      event_time = event_name,
      known_time = known_name,
      row_id = row_name,
      name = name,
      revisions = isTRUE(revisions),
      time_kind = event_kind
    ),
    class = "pit_view"
  )
}

#' @export
print.pit_view <- function(x, ...) {
  cat(sprintf("<pit_view> %s\n", x$name))
  cat(sprintf("  rows:       %s\n", format(nrow(x$data), big.mark = ",")))
  cat(sprintf("  key:        %s\n", paste(x$key, collapse = ", ")))
  cat(sprintf("  event time: %s\n", x$event_time))
  cat(sprintf("  known time: %s\n", x$known_time))
  if (!is.null(x$row_id)) {
    cat(sprintf("  row id:     %s\n", x$row_id))
  }
  invisible(x)
}

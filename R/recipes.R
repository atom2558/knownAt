#' Add dual-clock point-in-time features in a tidymodels recipe
#'
#' `step_pit_features()` adds historical features built with [pit_build()]
#' to a recipes workflow. The event view is fixed when the step is created;
#' at bake time each row of the new data is treated as a prediction spine
#' row, so a feature only uses facts that had occurred and were known at
#' that row's prediction time. Training and test data go through exactly
#' the same dual-clock rule, which is the point: the recipe cannot leak
#' late-arriving records into training features.
#'
#' @param recipe A recipe object. The step is added to the sequence of
#'   operations for this recipe.
#' @param view A `pit_view` created by [pit_view()] holding the event
#'   history.
#' @param at Bare name or string naming the prediction-time column in the
#'   recipe data.
#' @param by Bare name or string naming the entity-key column in the recipe
#'   data. `NULL` uses the view's key column name.
#' @param features Named list of feature specifications from [pit_sum()],
#'   [pit_mean()], [pit_count()], [pit_min()], [pit_max()] and [pit_last()].
#' @param safety_lag Optional availability safety lag passed to
#'   [pit_build()].
#' @param strict Passed to [pit_build()].
#' @param role Role for the new feature columns.
#' @param trained Logical indicating whether the step has been trained.
#' @param skip Logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]? While all operations are baked when
#'   [recipes::prep()] is run, some operations may not be able to be
#'   conducted on new data (e.g. processing the outcome variable(s)).
#'   Care should be taken when using `skip = TRUE` as it may affect the
#'   computations for subsequent operations.
#' @param id A character string that is unique to this step to identify it.
#' @return An updated recipe with the new step added.
#' @examples
#' if (requireNamespace("recipes", quietly = TRUE)) {
#'   events <- data.frame(
#'     id = c(1, 1, 1),
#'     event_time = as.POSIXct(c("2026-01-01", "2026-01-05", "2026-01-20"),
#'                             tz = "UTC"),
#'     known_time = as.POSIXct(c("2026-01-02", "2026-01-12", "2026-01-21"),
#'                             tz = "UTC"),
#'     amount = c(10, 20, 30)
#'   )
#'   view <- pit_view(events, key = id, event_time = event_time,
#'                    known_time = known_time)
#'   spine <- data.frame(
#'     id = 1,
#'     at = as.POSIXct("2026-01-10", tz = "UTC"),
#'     y = 1
#'   )
#'   rec <- recipes::recipe(y ~ ., data = spine) |>
#'     step_pit_features(view, at = at,
#'                       features = list(total = pit_sum("amount")))
#'   recipes::bake(recipes::prep(rec), new_data = NULL)
#' }
#' @export
step_pit_features <- function(recipe, view, at, by = NULL, features,
                              safety_lag = 0, strict = TRUE,
                              role = "predictor", trained = FALSE,
                              skip = FALSE,
                              id = recipes::rand_id("pit_features")) {
  if (!inherits(view, "pit_view")) {
    knownat_abort("`view` must be created by pit_view().")
  }
  at_name <- capture_feature_column(substitute(at), "at")
  by_name <- if (is.null(substitute(by)) ||
                 identical(substitute(by), quote(NULL))) {
    NULL
  } else {
    capture_feature_column(substitute(by), "by")
  }
  validate_feature_specs(features, view, character())

  recipes::add_step(
    recipe,
    structure(
      list(
        view = view,
        at = at_name,
        by = by_name,
        features = features,
        safety_lag = safety_lag,
        strict = strict,
        role = role,
        trained = trained,
        skip = skip,
        id = id
      ),
      class = c("step_pit_features", "step")
    )
  )
}

prep.step_pit_features <- function(x, training, info = NULL, ...) {
  needed <- c(x$at, x$by %||% x$view$key)
  missing_cols <- setdiff(needed, names(training))
  if (length(missing_cols)) {
    knownat_abort(sprintf(
      "step_pit_features() needs column(s) %s in the recipe data.",
      paste0("`", missing_cols, "`", collapse = ", ")
    ))
  }
  clash <- intersect(names(x$features), names(training))
  if (length(clash)) {
    knownat_abort(sprintf(
      "Feature name(s) %s already exist in the recipe data.",
      paste0("`", clash, "`", collapse = ", ")
    ))
  }
  x$trained <- TRUE
  x
}

bake.step_pit_features <- function(object, new_data, ...) {
  result <- if (is.null(object$by)) {
    pit_build(
      as.data.frame(new_data), object$view, at = object$at,
      features = object$features, safety_lag = object$safety_lag,
      strict = object$strict
    )
  } else {
    pit_build(
      as.data.frame(new_data), object$view, at = object$at,
      by = object$by, features = object$features,
      safety_lag = object$safety_lag, strict = object$strict
    )
  }
  tibble::as_tibble(as.data.frame(result))
}

print.step_pit_features <- function(x, width = max(20, options()$width - 35),
                                    ...) {
  title <- "Dual-clock point-in-time features"
  print_step(
    names(x$features), x, x$trained, title, width,
    case_weights = FALSE
  )
  invisible(x)
}

tidy.step_pit_features <- function(x, ...) {
  tibble::tibble(
    feature = names(x$features),
    op = vapply(x$features, function(f) f$op, character(1)),
    column = vapply(
      x$features,
      function(f) if (is.null(f$column)) NA_character_ else f$column,
      character(1)
    ),
    window_seconds = vapply(
      x$features,
      function(f) {
        if (is.null(f$window_seconds)) NA_real_ else f$window_seconds
      },
      numeric(1)
    ),
    id = x$id
  )
}

# recipes exports print_step for step authors; fall back gracefully if the
# installed recipes version does not.
print_step <- function(...) {
  fn <- getExportedValue("recipes", "print_step")
  fn(...)
}

`%||%` <- function(a, b) if (is.null(a)) b else a

# recipes is a Suggests dependency, so its S3 methods are registered when
# the package loads rather than imported in NAMESPACE.
.onLoad <- function(libname, pkgname) {
  register_recipes_methods <- function(...) {
    registerS3method("prep", "step_pit_features",
                     prep.step_pit_features, envir = asNamespace("recipes"))
    registerS3method("bake", "step_pit_features",
                     bake.step_pit_features, envir = asNamespace("recipes"))
    registerS3method("tidy", "step_pit_features",
                     tidy.step_pit_features, envir = asNamespace("recipes"))
  }
  if (requireNamespace("recipes", quietly = TRUE)) {
    register_recipes_methods()
  } else {
    setHook(packageEvent("recipes", "onLoad"), register_recipes_methods)
  }
  registerS3method("print", "step_pit_features", print.step_pit_features,
                   envir = asNamespace("base"))
}

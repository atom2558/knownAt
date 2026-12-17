#' Online single-row prediction-time features
#'
#' @param view A `pit_view`.
#' @param key_values Named list of entity key values.
#' @param at Prediction time (Date or POSIXct, length 1).
#' @param features Named list of feature specifications.
#' @param safety_lag Safety lag, as in [pit_build()].
#' @param strict Strict validation, as in [pit_build()].
#' @return Named list of feature values.
#' @export
pit_predict_one <- function(view, key_values, at, features,
                            safety_lag = 0, strict = TRUE) {
  spine <- as.data.frame(key_values, stringsAsFactors = FALSE)
  spine$.at <- at
  out <- pit_build(spine, view, at = .at, features = features,
                   safety_lag = safety_lag, strict = strict)
  as.list(out[1, names(features), drop = FALSE])
}

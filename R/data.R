#' Late-arriving transactions (example data)
#'
#' Simulated transactions where some records become known days after they
#' occur, for demonstrating dual-clock feature engineering.
#'
#' @format A data frame with 200 rows and 4 columns:
#' \describe{
#'   \item{customer}{Customer identifier.}
#'   \item{event_time}{Date the transaction occurred.}
#'   \item{known_time}{Date the transaction became known to the system.}
#'   \item{amount}{Transaction amount.}
#' }
#' @source Simulated with a fixed seed; see `data-raw/late_arriving.R`.
"late_arriving"

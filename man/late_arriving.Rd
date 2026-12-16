\docType{data}
\name{late_arriving}
\alias{late_arriving}
\title{Late-arriving transactions (example data)}
\format{
A data frame with 200 rows and 4 columns:
\describe{
\item{customer}{Customer identifier.}
\item{event_time}{Date the transaction occurred.}
\item{known_time}{Date the transaction became known to the system.}
\item{amount}{Transaction amount.}
}
}
\source{
Simulated with a fixed seed; see \code{data-raw/late_arriving.R}.
}
\description{
Simulated transactions where some records become known days after they
occur, for demonstrating dual-clock feature engineering.
}
\keyword{datasets}

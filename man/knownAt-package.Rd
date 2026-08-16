\name{knownAt-package}
\alias{knownAt}
\alias{knownAt-package}
\docType{package}
\title{Point-in-Time Correct Feature Engineering}
\description{
Builds historical machine-learning features using only event rows that had
occurred and were available at each prediction time.
}
\details{
Version 0.1 supports one entity key, one in-memory immutable-fact event view,
fixed-duration windows, and the eligibility rule
\code{event_time <= at}, \code{known_time <= at - safety_lag}, and
\code{event_time > at - window} for bounded windows.
}
\seealso{\code{\link{pit_view}}, \code{\link{pit_build}}}
\keyword{package}


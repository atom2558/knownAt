\name{pit_audit}
\alias{pit_audit}
\title{Inspect Validation and Eligibility Diagnostics}
\usage{
pit_audit(x, ...)
}
\arguments{
  \item{x}{A \code{pit_view} or result returned by \code{pit_build()}.}
  \item{...}{Reserved for future methods.}
}
\value{A \code{pit_audit} object with a check table and supporting counts.}
\description{
Reports source validation and the cutoffs enforced during a knownAt build. It
is an eligibility diagnostic, not proof that every part of an arbitrary model
pipeline is leakage-free.
}
\examples{
events <- data.frame(
  id = "A",
  event_at = as.Date("2026-01-01"),
  known_at = as.Date("2026-01-02")
)
view <- pit_view(events, id, event_at, known_at)
pit_audit(view)
spine <- data.frame(id = "A", at = as.Date("2026-01-10"))
result <- pit_build(spine, view, at = at,
                    features = list(n = pit_count()))
pit_audit(result)
}


\name{pit_view}
\alias{pit_view}
\title{Declare an Event Table and Its Two Clocks}
\usage{
pit_view(data, key, event_time, known_time, row_id = NULL, name = NULL,
  revisions = FALSE)
}
\arguments{
\item{data}{A data frame or data-frame subclass containing immutable event rows.}

\item{key}{Bare entity-key column name, one string, or \code{c(...)} for a composite key.}

\item{event_time}{Bare \code{Date} or \code{POSIXct} column describing when the event occurred.}

\item{known_time}{Bare \code{Date} or \code{POSIXct} column describing when the row became available.}

\item{row_id}{Optional bare column or string containing a non-missing physical-row identifier unique within entity.}

\item{name}{Optional short name for plans and diagnostics.}

\item{revisions}{Logical; if \code{TRUE}, rows sharing a \code{row_id} are
treated as revisions of one physical row and only the latest known version
is kept. Default \code{FALSE}.}
}
\value{
A \code{pit_view} object.
}
\description{
Declares the entity key, event clock, availability clock, and optional row
identifier of an in-memory event table.
}
\examples{
events <- data.frame(
  id = "A",
  event_at = as.Date("2026-01-01"),
  known_at = as.Date("2026-01-02"),
  value = 10
)
pit_view(events, id, event_at, known_at)
}

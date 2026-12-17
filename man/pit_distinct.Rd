\name{pit_distinct}
\alias{pit_distinct}
\title{Historical feature specification}
\usage{
pit_distinct(column, window = NULL, na_rm = TRUE)
}
\arguments{
\item{column}{Bare source-column name or a single column-name string.}
\item{window}{Optional fixed lookback duration.}
\item{na_rm}{Whether missing values are removed.}
}
\value{
A feature specification for \code{\link[=pit_build]{pit_build()}}.
}
\description{
Historical feature specification
}

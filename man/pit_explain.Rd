\name{pit_explain}
\alias{pit_explain}
\title{Explain a Point-in-Time Build Plan}
\usage{
pit_explain(x)
}
\arguments{
  \item{x}{A result returned by \code{pit_build()} or a \code{pit_plan}.}
}
\value{The \code{pit_plan}, invisibly.}
\description{
Prints the source and spine clocks, key mapping, safety lag, interval boundary,
and ordered feature definitions used by a build.
}


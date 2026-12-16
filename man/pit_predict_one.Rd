\name{pit_predict_one}
\alias{pit_predict_one}
\title{Online single-row prediction-time features}
\usage{
pit_predict_one(view, key_values, at, features, safety_lag = 0, strict = TRUE)
}
\arguments{
\item{view}{A \code{pit_view}.}
\item{key_values}{Named list of entity key values.}
\item{at}{Prediction time (Date or POSIXct, length 1).}
\item{features}{Named list of feature specifications.}
\item{safety_lag}{Safety lag, as in \code{\link[=pit_build]{pit_build()}}.}
\item{strict}{Strict validation, as in \code{\link[=pit_build]{pit_build()}}.}
}
\value{
Named list of feature values.
}
\description{
Online single-row prediction-time features
}

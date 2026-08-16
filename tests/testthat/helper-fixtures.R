utc_time <- function(x) {
  as.POSIXct(x, tz = "UTC")
}

canonical_events <- function() {
  data.frame(
    id = rep("A", 5),
    row_id = 1:5,
    event_at = utc_time(c(
      "2026-01-01 00:00:00",
      "2026-01-02 00:00:00",
      "2026-01-03 00:00:00",
      "2026-01-05 00:00:00",
      "2026-01-04 00:00:00"
    )),
    known_at = utc_time(c(
      "2026-01-01 00:00:00",
      "2026-01-04 00:00:00",
      "2026-01-03 00:00:00",
      "2026-01-02 00:00:00",
      "2026-01-04 00:00:00"
    )),
    amount = c(10, 20, 30, 40, NA_real_),
    channel = c("web", "store", "phone", "agent", NA_character_)
  )
}

canonical_view <- function(events = canonical_events()) {
  pit_view(events, id, event_at, known_at, row_id = row_id, name = "events")
}

canonical_spine <- function() {
  data.frame(
    id = rep("A", 3),
    prediction_at = utc_time(c(
      "2026-01-03 00:00:00",
      "2026-01-04 00:00:00",
      "2026-01-05 00:00:00"
    ))
  )
}


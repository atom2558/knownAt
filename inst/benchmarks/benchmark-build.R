# Benchmark pit_build() on simulated late-arriving data.
# Run from the package root: Rscript inst/benchmarks/benchmark-build.R
for (f in list.files("R", full.names = TRUE)) source(f)
set.seed(42)
bench <- function(n_ent, ev_per, spine_per) {
  n <- n_ent * ev_per
  ev <- data.frame(
    id = rep(seq_len(n_ent), each = ev_per),
    event_time = as.POSIXct("2026-01-01", tz = "UTC") +
      runif(n, 0, 365 * 86400),
    amount = rnorm(n, 100, 20)
  )
  ev$known_time <- ev$event_time + runif(n, 0, 7 * 86400)
  sp <- data.frame(
    id = rep(seq_len(n_ent), each = spine_per),
    at = as.POSIXct("2026-01-01", tz = "UTC") +
      runif(n_ent * spine_per, 30 * 86400, 365 * 86400)
  )
  view <- pit_view(ev, key = id, event_time = event_time,
                   known_time = known_time)
  t <- system.time(pit_build(sp, view, at = at, features = list(
    total_30d = pit_sum("amount", window = "30 days"),
    mean_90d = pit_mean("amount", window = "90 days"),
    n_30d = pit_count(window = "30 days"),
    last_amt = pit_last("amount")
  )))
  cat(sprintf("entities=%d events=%d spine=%d elapsed=%.2fs\n",
              n_ent, n, nrow(sp), t[["elapsed"]]))
}
bench(100, 100, 10)
bench(1000, 100, 10)
bench(1000, 1000, 10)
bench(1000, 1000, 100)

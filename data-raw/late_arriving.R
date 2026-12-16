# Example dataset: late-arriving transactions (fixed seed)
set.seed(42)
n_customers <- 20L
n_events <- 200L
event_time <- as.Date("2026-01-01") + sample(0:89, n_events, replace = TRUE)
delay <- sample(c(0L, 1L, 3L, 7L, 14L), n_events, replace = TRUE,
                prob = c(0.5, 0.2, 0.15, 0.1, 0.05))
late_arriving <- data.frame(
  customer = sample(seq_len(n_customers), n_events, replace = TRUE),
  event_time = event_time,
  known_time = event_time + delay,
  amount = round(rnorm(n_events, 50, 20), 2)
)
late_arriving <- late_arriving[order(late_arriving$event_time), ]
rownames(late_arriving) <- NULL
save(late_arriving, file = "data/late_arriving.rda", compress = "xz")

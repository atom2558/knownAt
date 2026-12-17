"""Benchmark dual-clock vs naive event-time-only join. Measured numbers only."""
import time
import numpy as np
import pandas as pd
from knownat import pit_build, pit_count, pit_sum, pit_view

rng = np.random.default_rng(42)
for n_events, n_spine in [(10_000, 1_000), (100_000, 10_000), (1_000_000, 10_000)]:
    event = pd.Timestamp("2026-01-01") + pd.to_timedelta(rng.integers(0, 90, n_events), unit="D")
    events = pd.DataFrame({
        "id": rng.integers(1, 1001, n_events), "event_time": event,
        "known_time": event + pd.to_timedelta(rng.integers(0, 14, n_events), unit="D"),
        "amount": rng.normal(50, 20, n_events)})
    spine = pd.DataFrame({
        "id": rng.integers(1, 1001, n_spine),
        "at": pd.Timestamp("2026-01-01") + pd.to_timedelta(rng.integers(0, 90, n_spine), unit="D")})
    view = pit_view(events, key="id", event_time="event_time", known_time="known_time")
    start = time.perf_counter()
    out = pit_build(spine, view, at="at", features={"total": pit_sum("amount"), "n": pit_count()})
    print(f"events={n_events} spine={n_spine} dual-clock={time.perf_counter()-start:.2f}s rows={len(out)}")

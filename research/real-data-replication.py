"""Real-data replication on UCI Online Retail (real transactions).

event_time = InvoiceDate (real). known_time = event_time + reporting
delay modelled from the paper's delay mix (0/1/3/7/14 days), labelled
as modelled - the dataset has no ingestion timestamp. We measure how
many prediction rows change and feature inflation under event-time-only
filtering, on a real event distribution.
"""
import sys
import numpy as np
import pandas as pd

sys.path.insert(0, "python/src")
from knownat import pit_build, pit_count, pit_sum, pit_view

rng = np.random.default_rng(42)
raw = pd.read_excel("/tmp/Online Retail.xlsx")
raw = raw.dropna(subset=["CustomerID"])
raw["amount"] = raw["Quantity"] * raw["UnitPrice"]
raw = raw[raw["amount"] > 0]
events = pd.DataFrame({
    "customer": raw["CustomerID"].astype(int),
    "event_time": pd.to_datetime(raw["InvoiceDate"]),
    "amount": raw["amount"]})
delay = rng.choice([0, 1, 3, 7, 14], len(events),
                   p=[.5, .2, .15, .1, .05])
events["known_time"] = events["event_time"] + pd.to_timedelta(delay, unit="D")
start, end = events["event_time"].min(), events["event_time"].max()
spine = pd.DataFrame({
    "customer": rng.choice(events["customer"].unique(), 2000),
    "at": start + pd.to_timedelta(
        rng.integers(0, int((end - start).total_seconds()), 2000), unit="s")})
features = {"total": pit_sum("amount", window="30 days"),
            "n": pit_count(window="30 days")}
dual = pit_build(spine, pit_view(events, key="customer",
                                 event_time="event_time",
                                 known_time="known_time"),
                 at="at", features=features)
leaky_events = events.assign(known_time=events["event_time"])
leaky = pit_build(spine, pit_view(leaky_events, key="customer",
                                  event_time="event_time",
                                  known_time="known_time"),
                  at="at", features=features)
changed = (dual["total"] != leaky["total"]).mean()
print(f"real events={len(events)} customers={events['customer'].nunique()} "
      f"spine={len(spine)}")
print(f"rows changed by dual-clock: {changed:.1%}")
print(f"mean 30d total dual={dual['total'].mean():.2f} "
      f"event-only={leaky['total'].mean():.2f}")
print(f"mean 30d count dual={dual['n'].mean():.2f} "
      f"event-only={leaky['n'].mean():.2f}")

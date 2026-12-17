"""Data quality checks for dual-clock views."""

from __future__ import annotations

import pandas as pd


def data_quality(events: pd.DataFrame, event_time: str,
                 known_time: str) -> dict:
    """Report known-before-event share and delay distribution."""
    event = pd.to_datetime(events[event_time])
    known = pd.to_datetime(events[known_time])
    delay_days = (known - event).dt.total_seconds() / 86400
    return {
        "rows": int(len(events)),
        "known_before_event": int((known < event).sum()),
        "known_before_event_share": float((known < event).mean())
        if len(events) else 0.0,
        "median_delay_days": float(delay_days.median())
        if len(events) else 0.0,
        "max_delay_days": float(delay_days.max()) if len(events) else 0.0,
        "missing_event_time": int(event.isna().sum()),
        "missing_known_time": int(known.isna().sum()),
    }

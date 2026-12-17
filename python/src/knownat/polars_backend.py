"""Polars backend: convert Polars frames, build with dual-clock rules."""

from __future__ import annotations

from typing import Any, Mapping, Optional

from .core import PitFeature, pit_build, pit_view


def pit_build_polars(spine: Any, events: Any, key: Any, event_time: str,
                     known_time: str, at: str,
                     features: Mapping[str, PitFeature],
                     by: Any = None, safety_lag: Any = 0,
                     strict: bool = True, row_id: Optional[str] = None,
                     revisions: bool = False):
    """Build features from Polars DataFrames, return a Polars DataFrame."""
    import polars as pl
    view = pit_view(__import__("pandas").DataFrame(events.to_dict(as_series=False)), key=key, event_time=event_time,
                    known_time=known_time, row_id=row_id,
                    revisions=revisions)
    out = pit_build(__import__("pandas").DataFrame(spine.to_dict(as_series=False)), view, at=at, features=features,
                    by=by, safety_lag=safety_lag, strict=strict)
    return pl.DataFrame(out.to_dict(orient="list"))

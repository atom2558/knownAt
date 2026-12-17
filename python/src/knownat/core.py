"""Dual-clock point-in-time feature engineering.

Python port of the knownAt R package. A source row contributes to a
prediction row only when the fact had occurred (event_time <= at) and was
known (known_time <= at - safety_lag) at prediction time.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any, Mapping, Optional, Sequence

import numpy as np
import pandas as pd


class KnownAtError(ValueError):
    pass


def _parse_window(window: Any) -> Optional[float]:
    if window is None:
        return None
    if isinstance(window, (int, float)):
        seconds = float(window)
    elif isinstance(window, pd.Timedelta):
        seconds = window.total_seconds()
    elif isinstance(window, str):
        seconds = pd.Timedelta(window).total_seconds()
    else:
        raise KnownAtError(f"Unsupported window type: {type(window).__name__}")
    if seconds <= 0:
        raise KnownAtError("window must be positive")
    return seconds


@dataclass(frozen=True)
class PitFeature:
    op: str
    column: Optional[str] = None
    window_seconds: Optional[float] = None
    na_rm: bool = True
    tie_by: Optional[str] = None
    calendar_months: Optional[int] = None


def _feature(op, column, window, na_rm=True, tie_by=None):
    months = _parse_calendar(window)
    return PitFeature(op, column,
                      None if months else _parse_window(window),
                      na_rm, tie_by, months)


def _parse_calendar(window):
    """'1 calendar month' / '3 calendar months' / '1 calendar year'."""
    if isinstance(window, str) and "calendar" in window:
        parts = window.split()
        n = int(parts[0])
        unit = parts[-1].rstrip("s")
        if unit == "month":
            return n
        if unit == "year":
            return 12 * n
        raise KnownAtError(f"Unsupported calendar window {window!r}")
    return None


def pit_sum(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("sum", column, window, na_rm)


def pit_mean(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("mean", column, window, na_rm)


def pit_count(window: Any = None) -> PitFeature:
    return _feature("count", None, window)


def pit_min(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("min", column, window, na_rm)


def pit_max(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("max", column, window, na_rm)


def pit_median(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("median", column, window, na_rm)


def pit_sd(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("sd", column, window, na_rm)


def pit_distinct(column: str, window: Any = None, na_rm: bool = True) -> PitFeature:
    return _feature("distinct", column, window, na_rm)


def pit_recency(window: Any = None) -> PitFeature:
    return _feature("recency", None, window)


def pit_last(column: str, window: Any = None,
             tie_by: Optional[str] = None) -> PitFeature:
    return _feature("last", column, window, True, tie_by)


def pit_first(column: str, window: Any = None,
              tie_by: Optional[str] = None) -> PitFeature:
    return _feature("first", column, window, True, tie_by)


@dataclass
class PitView:
    data: pd.DataFrame
    key: Any  # str or list[str] for composite entity keys
    event_time: str
    known_time: str
    row_id: Optional[str] = None
    name: str = "view"
    revisions: bool = False


def _key_list(key: Any) -> list:
    return [key] if isinstance(key, str) else list(key)


def pit_view(data: pd.DataFrame, key: Any, event_time: str, known_time: str,
             row_id: Optional[str] = None,
             name: Optional[str] = None,
             revisions: bool = False) -> PitView:
    """Declare an event table. With ``revisions=True``, rows sharing a
    ``row_id`` are versions of one fact; at each prediction time only the
    latest version known by then contributes."""
    for col in _key_list(key):
        if col not in data.columns:
            raise KnownAtError(f"`key` column {col!r} not found in data")
    for col, arg in [(event_time, "event_time"), (known_time, "known_time")]:
        if col not in data.columns:
            raise KnownAtError(f"`{arg}` column {col!r} not found in data")
    if row_id is not None and row_id not in data.columns:
        raise KnownAtError(f"`row_id` column {row_id!r} not found in data")
    if revisions and row_id is None:
        raise KnownAtError("revisions=True requires row_id")
    return PitView(data.copy(), key, event_time, known_time, row_id,
                   name or "view", revisions)


class PitResult(pd.DataFrame):
    _metadata = ["audit", "plan"]

    @property
    def _constructor(self):
        return PitResult


def _to_seconds(series: pd.Series) -> np.ndarray:
    values = pd.to_datetime(series)
    ns = values.to_numpy(dtype="datetime64[ns]").astype("int64")
    out = ns.astype("float64") / 1e9
    out[values.isna().to_numpy()] = np.nan
    return out


def _aggregate(values: np.ndarray, op: str, na_rm: bool) -> float:
    if len(values) == 0:
        return 0.0 if op == "sum" else np.nan
    if not na_rm and np.isnan(values).any():
        return np.nan
    clean = values[~np.isnan(values)]
    if len(clean) == 0:
        return 0.0 if op == "sum" else np.nan
    if op == "sum":
        return float(clean.sum())
    if op == "mean":
        return float(clean.mean())
    if op == "min":
        return float(clean.min())
    if op == "max":
        return float(clean.max())
    if op == "median":
        return float(np.median(clean))
    if op == "sd":
        return float(clean.std(ddof=1)) if len(clean) > 1 else np.nan
    raise KnownAtError(f"Unknown aggregation {op!r}")


def _pit_build_one(spine: pd.DataFrame, view: PitView, at: str,
              features: Mapping[str, PitFeature],
              by: Optional[str] = None,
              safety_lag: Any = 0,
              strict: bool = True) -> PitResult:
    if not features:
        raise KnownAtError("features must be a non-empty mapping")
    by = by or view.key
    by_cols = _key_list(by)
    if len(by_cols) != len(_key_list(view.key)):
        raise KnownAtError("`by` must have the same number of columns as the view key")
    if at not in spine.columns:
        raise KnownAtError(f"`at` column {at!r} not found in spine")
    for col in by_cols:
        if col not in spine.columns:
            raise KnownAtError(f"`by` column {col!r} not found in spine")
    clash = set(features) & set(spine.columns)
    if clash:
        raise KnownAtError(f"Feature names clash with spine columns: {clash}")
    lag = _parse_window(safety_lag) if safety_lag else 0.0
    if lag is None:
        lag = 0.0

    source = view.data
    event_s = _to_seconds(source[view.event_time])
    known_s = _to_seconds(source[view.known_time])
    valid_source = (
        source[_key_list(view.key)].notna().all(axis=1).to_numpy()
        & np.isfinite(event_s) & np.isfinite(known_s)
    )
    if strict and not valid_source.all():
        raise KnownAtError("Source has missing keys or clocks (strict=True)")

    groups: dict[Any, np.ndarray] = {}
    keys = list(map(tuple, source[_key_list(view.key)].to_numpy()))
    for idx in np.flatnonzero(valid_source):
        groups.setdefault(keys[idx], []).append(idx)
    groups = {k: np.asarray(v) for k, v in groups.items()}

    at_s = _to_seconds(spine[at])
    spine_keys = list(map(tuple, spine[by_cols].to_numpy()))
    valid_spine = spine[by_cols].notna().all(axis=1).to_numpy() & np.isfinite(at_s)
    if strict and not valid_spine.all():
        raise KnownAtError("Spine has missing keys or clocks (strict=True)")

    out: dict[str, list] = {name: [] for name in features}
    stats = {name: {"eligible": 0, "empty": 0} for name in features}
    candidate = not_known = future = unmatched = 0

    for i in range(len(spine)):
        if not valid_spine[i]:
            for name, feat in features.items():
                out[name].append(0 if feat.op == "count" else
                                 0.0 if feat.op == "sum" else np.nan)
                stats[name]["empty"] += 1
            continue
        idx = groups.get(spine_keys[i])
        if idx is None:
            unmatched += 1
            idx = np.empty(0, dtype=int)
        candidate += len(idx)
        known_ok = known_s[idx] <= at_s[i] - lag
        not_known += int((~known_ok).sum())
        base = idx[known_ok]
        event_ok = event_s[base] <= at_s[i]
        future += int((~event_ok).sum())
        base = base[event_ok]
        if view.revisions and len(base):
            row_ids = source[view.row_id].to_numpy()
            latest: dict = {}
            for idx in base:
                rid = row_ids[idx]
                if rid not in latest or known_s[idx] > known_s[latest[rid]]:
                    latest[rid] = idx
                elif known_s[idx] == known_s[latest[rid]]:
                    raise KnownAtError(
                        f"Ambiguous revision tie for row_id {rid!r} "
                        f"at spine row {i}")
            base = np.asarray(sorted(latest.values()))

        for name, feat in features.items():
            sel = base
            if feat.calendar_months:
                lower = (pd.Timestamp(at_s[i], unit="s")
                         - pd.DateOffset(months=feat.calendar_months))
                sel = sel[event_s[sel] > lower.timestamp()]
            elif feat.window_seconds is not None:
                sel = sel[event_s[sel] > at_s[i] - feat.window_seconds]
            stats[name]["eligible"] += len(sel)
            if len(sel) == 0:
                stats[name]["empty"] += 1
            if feat.op == "count":
                out[name].append(len(sel))
            elif feat.op == "distinct":
                vals = source[feat.column].to_numpy()[sel]
                if feat.na_rm:
                    vals = vals[~pd.isna(vals)]
                out[name].append(len(set(vals.tolist())))
            elif feat.op == "recency":
                out[name].append(
                    (at_s[i] - event_s[sel].max()) / 86400.0
                    if len(sel) else np.nan)
            elif feat.op in ("first", "last"):
                if len(sel) == 0:
                    out[name].append(np.nan)
                else:
                    is_first = feat.op == "first"
                    order = np.lexsort((known_s[sel], event_s[sel]))
                    top = sel[order[0] if is_first else order[-1]]
                    tied = sel[(event_s[sel] == event_s[top])
                               & (known_s[sel] == known_s[top])]
                    if len(tied) > 1:
                        tie_col = feat.tie_by or view.row_id
                        if tie_col is None:
                            raise KnownAtError(
                                f"Ambiguous pit_{feat.op} tie for feature "
                                f"{name!r} at spine row {i}; supply tie_by "
                                "or row_id"
                            )
                        tie_values = source[tie_col].to_numpy()[tied]
                        pick = (np.argmin(tie_values) if is_first
                                else np.argmax(tie_values))
                        top = tied[pick]
                    out[name].append(source[feat.column].to_numpy()[top])
            else:
                values = pd.to_numeric(
                    source[feat.column].iloc[sel], errors="coerce"
                ).to_numpy(dtype="float64")
                out[name].append(_aggregate(values, feat.op, feat.na_rm))

    result = PitResult(spine.copy())
    for name in features:
        result[name] = out[name]
    result.audit = {
        "source_rows": len(source),
        "valid_source_rows": int(valid_source.sum()),
        "invalid_source_rows": int((~valid_source).sum()),
        "duplicate_source_rows": int(source.duplicated().sum()),
        "preknown_source_rows": int((known_s < event_s).sum()),
        "spine_rows": len(spine),
        "invalid_spine_rows": int((~valid_spine).sum()),
        "output_rows": len(result),
        "unmatched_spine_rows": unmatched,
        "candidate_pairs": candidate,
        "excluded_not_known_pairs": not_known,
        "excluded_future_event_pairs": future,
        "features": stats,
        "strict": strict,
    }
    result.plan = {
        "view": view.name, "at": at, "by": by,
        "features": list(features), "safety_lag_seconds": lag,
    }
    return result


def pit_build(spine: pd.DataFrame, view: Any, at: str,
              features: Mapping[str, Any],
              by: Any = None,
              safety_lag: Any = 0,
              strict: bool = True) -> PitResult:
    """Build dual-clock features from one view or several views.

    Single view: ``view`` is a PitView and ``features`` maps feature names
    to PitFeature specs. ``by``/view keys may be a column name or a list of
    column names for composite entity keys.

    Multiple views: ``view`` is a mapping of view name to PitView and
    ``features`` maps each view name to its own feature mapping. Output
    columns are prefixed ``<view>_<feature>`` and the audit carries a
    per-view breakdown under ``audit["views"]``. ``by`` may be a mapping of
    view name to spine key column(s); otherwise each view key name is used.
    """
    if isinstance(view, PitView):
        return _pit_build_one(spine, view, at, features, by=by,
                              safety_lag=safety_lag, strict=strict)
    if not isinstance(view, Mapping) or not view:
        raise KnownAtError("view must be a PitView or a non-empty mapping of views")
    unknown = set(features) - set(view)
    if unknown:
        raise KnownAtError(f"features given for unknown views: {sorted(unknown)}")
    result = PitResult(spine.copy())
    audits: dict[str, Any] = {}
    plans: dict[str, Any] = {}
    for view_name, one_view in view.items():
        view_features = features.get(view_name)
        if not view_features:
            raise KnownAtError(f"No features given for view {view_name!r}")
        view_by = by.get(view_name) if isinstance(by, Mapping) else by
        prefixed = {f"{view_name}_{name}": feat
                    for name, feat in view_features.items()}
        built = _pit_build_one(result, one_view, at, prefixed, by=view_by,
                               safety_lag=safety_lag, strict=strict)
        result = built
        audits[view_name] = built.audit
        plans[view_name] = built.plan
    result.audit = {"views": audits, "spine_rows": len(spine),
                    "output_rows": len(result), "strict": strict}
    result.plan = {"views": plans, "at": at, "safety_lag_seconds":
                   _parse_window(safety_lag) if safety_lag else 0.0}
    return result


def pit_predict_one(view: Any, key_values: Mapping[str, Any], at: Any,
                    features: Mapping[str, PitFeature],
                    safety_lag: Any = 0, strict: bool = True) -> dict:
    """Online single-row prediction-time features.

    ``key_values`` maps entity key column names to values; ``at`` is the
    prediction timestamp. Returns a dict of feature values using exactly
    the same dual-clock eligibility as :func:`pit_build`.
    """
    spine = pd.DataFrame([{**key_values, "_at": pd.Timestamp(at)}])
    out = pit_build(spine, view, at="_at", features=features,
                    safety_lag=safety_lag, strict=strict)
    return {name: out[name].iloc[0] for name in features}

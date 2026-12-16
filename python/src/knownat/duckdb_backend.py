"""DuckDB backend: dual-clock features computed in SQL.

Tables stay in DuckDB, so million-row event tables never load into pandas.
Eligibility is identical to the in-memory build: event_time <= at,
known_time <= at - safety_lag, and event_time > at - window when a
window is supplied.
"""

from __future__ import annotations

from typing import Any, Mapping, Optional

from .core import KnownAtError, PitFeature, _key_list, _parse_window


def _ident(name: str) -> str:
    return '"' + name.replace('"', '""') + '"'


def _feature_sql(name: str, feat: PitFeature, at: str, lag: float) -> str:
    window = ""
    if feat.window_seconds is not None:
        window = (f" AND e.event_time > s.{_ident(at)} "
                  f"- INTERVAL {int(feat.window_seconds)} SECOND")
    cond = f"CASE WHEN e.event_time IS NOT NULL{window} THEN "
    col = f"e.{_ident(feat.column)}" if feat.column else None
    if feat.op == "count":
        expr = f"COUNT(CASE WHEN e.event_time IS NOT NULL{window} THEN 1 END)"
    elif feat.op == "sum":
        expr = f"COALESCE(SUM({cond}{col} END), 0)"
    elif feat.op in ("mean", "min", "max"):
        fn = {"mean": "AVG", "min": "MIN", "max": "MAX"}[feat.op]
        expr = f"{fn}({cond}{col} END)"
    elif feat.op == "last":
        expr = f"arg_max({col}, CASE WHEN e.event_time IS NOT NULL{window} THEN e.event_time END)"
    elif feat.op == "first":
        expr = f"arg_min({col}, CASE WHEN e.event_time IS NOT NULL{window} THEN e.event_time END)"
    else:
        raise KnownAtError(f"Unknown aggregation {feat.op!r}")
    return f"{expr} AS {_ident(name)}"


def pit_build_duckdb(con: Any, spine_table: str, view_table: str,
                     key: Any, event_time: str, known_time: str, at: str,
                     features: Mapping[str, PitFeature],
                     by: Any = None, safety_lag: Any = 0,
                     out_table: Optional[str] = None):
    """Build features from DuckDB tables.

    Returns a pandas DataFrame, or creates ``out_table`` in DuckDB and
    returns its name when ``out_table`` is given.
    """
    if not features:
        raise KnownAtError("features must be a non-empty mapping")
    key_cols = _key_list(key)
    by_cols = _key_list(by or key)
    if len(key_cols) != len(by_cols):
        raise KnownAtError("`by` must have the same number of columns as `key`")
    lag = _parse_window(safety_lag) if safety_lag else 0.0
    join = " AND ".join(
        f"e.{_ident(k)} = s.{_ident(b)}" for k, b in zip(key_cols, by_cols))
    feature_sql = ",\n  ".join(
        _feature_sql(name, feat, at, lag) for name, feat in features.items())
    group_cols = ", ".join(f"s.{_ident(c)}" for c in by_cols + [at])
    sql = f"""
SELECT s.*, {feature_sql}
FROM {_ident(spine_table)} s
LEFT JOIN (
  SELECT *, {_ident(event_time)} AS event_time,
         {_ident(known_time)} AS known_time
  FROM {_ident(view_table)}
) e
  ON {join}
 AND e.event_time <= s.{_ident(at)}
 AND e.known_time <= s.{_ident(at)} - INTERVAL {int(lag)} SECOND
GROUP BY ALL
"""
    if out_table:
        con.execute(f"CREATE OR REPLACE TABLE {_ident(out_table)} AS {sql}")
        return out_table
    return con.execute(sql).fetchdf()

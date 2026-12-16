import numpy as np
import pandas as pd
import pytest

from knownat import (KnownAtError, pit_build, pit_count, pit_first, pit_last,
                     pit_mean,
                     pit_sum, pit_view)


def make():
    events = pd.DataFrame({
        "id": [1, 1, 1, 2],
        "event_time": pd.to_datetime(
            ["2026-01-01", "2026-01-05", "2026-01-20", "2026-01-03"]),
        "known_time": pd.to_datetime(
            ["2026-01-02", "2026-01-12", "2026-01-21", "2026-01-04"]),
        "amount": [10.0, 20.0, 30.0, 5.0],
    })
    view = pit_view(events, key="id", event_time="event_time",
                    known_time="known_time")
    spine = pd.DataFrame({
        "id": [1, 1, 2, 99],
        "at": pd.to_datetime(
            ["2026-01-10", "2026-01-25", "2026-01-10", "2026-01-10"]),
    })
    return view, spine


def test_dual_clock_excludes_late_arriving():
    view, spine = make()
    res = pit_build(spine, view, at="at", features={
        "total": pit_sum("amount"), "n": pit_count(),
        "avg": pit_mean("amount")})
    # Jan 5 event known only Jan 12: excluded at Jan 10.
    assert res["total"].tolist() == [10.0, 60.0, 5.0, 0.0]
    assert res["n"].tolist() == [1, 3, 1, 0]
    assert res["avg"].iloc[0] == 10.0
    assert np.isnan(res["avg"].iloc[3])
    assert res.audit["excluded_not_known_pairs"] >= 1
    assert res.audit["unmatched_spine_rows"] == 1


def test_window_and_last():
    view, spine = make()
    res = pit_build(spine, view, at="at", features={
        "total_7d": pit_sum("amount", window="7 days"),
        "last_amt": pit_last("amount")})
    assert res["total_7d"].iloc[1] == 30.0
    assert res["last_amt"].iloc[1] == 30.0


def test_safety_lag():
    view, spine = make()
    res = pit_build(spine, view, at="at", safety_lag="10 days",
                    features={"total": pit_sum("amount")})
    assert res["total"].iloc[1] == 30.0


def test_tie_requires_tiebreak():
    events = pd.DataFrame({
        "id": [1, 1],
        "event_time": pd.to_datetime(["2026-01-01", "2026-01-01"]),
        "known_time": pd.to_datetime(["2026-01-02", "2026-01-02"]),
        "amount": [1.0, 2.0],
    })
    view = pit_view(events, key="id", event_time="event_time",
                    known_time="known_time")
    spine = pd.DataFrame({"id": [1],
                          "at": pd.to_datetime(["2026-01-10"])})
    with pytest.raises(KnownAtError):
        pit_build(spine, view, at="at",
                  features={"last_amt": pit_last("amount")})


def test_pit_first():
    view, spine = make()
    res = pit_build(spine, view, at="at", features={
        "first_amt": pit_first("amount")})
    assert res["first_amt"].iloc[0] == 10.0
    assert res["first_amt"].iloc[1] == 10.0
    assert np.isnan(res["first_amt"].iloc[3])

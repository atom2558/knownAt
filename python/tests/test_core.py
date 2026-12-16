import numpy as np
import pandas as pd
import pytest

from knownat import (KnownAtError, pit_build, pit_count, pit_first, pit_last,
                     pit_max, pit_mean, pit_min, pit_sum, pit_view)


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


def all_features():
    return {"n": pit_count(), "total": pit_sum("amount"),
            "avg": pit_mean("amount"), "low": pit_min("amount"),
            "high": pit_max("amount"), "first": pit_first("amount"),
            "last": pit_last("amount")}


def test_empty_spine_retains_feature_columns():
    view, spine = make()
    features = all_features()
    res = pit_build(spine.iloc[:0], view, at="at", features=features)
    assert len(res) == 0
    assert list(res.columns) == [*spine.columns, *features]
    assert res.audit["candidate_pairs"] == 0


@pytest.mark.parametrize("empty_source", [True, False])
def test_no_eligible_events(empty_source):
    events = pd.DataFrame({
        "id": [1, 1],
        "event": pd.to_datetime(["2026-01-01", "2026-01-12"]),
        "known": pd.to_datetime(["2026-01-12", "2026-01-01"]),
        "amount": [10.0, 20.0],
    })
    view = pit_view(events.iloc[:0] if empty_source else events,
                    key="id", event_time="event", known_time="known")
    spine = pd.DataFrame({"id": [1], "at": pd.to_datetime(["2026-01-10"])})
    res = pit_build(spine, view, at="at", features=all_features())
    assert res["n"].tolist() == [0]
    assert res["total"].tolist() == [0.0]
    assert res[["avg", "low", "high", "first", "last"]].isna().all().all()
    excluded = 0 if empty_source else 1
    assert res.audit["excluded_not_known_pairs"] == excluded
    assert res.audit["excluded_future_event_pairs"] == excluded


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


def test_composite_key():
    events = pd.DataFrame({
        "customer": ["A", "A", "A"],
        "product": ["x", "y", "x"],
        "occurred": pd.to_datetime(["2026-01-01", "2026-01-02", "2026-01-03"]),
        "loaded": pd.to_datetime(["2026-01-01", "2026-01-02", "2026-01-10"]),
        "amount": [10.0, 100.0, 30.0],
    })
    spine = pd.DataFrame({
        "customer": ["A"], "product": ["x"],
        "at": pd.to_datetime(["2026-01-05"]),
    })
    view = pit_view(events, key=["customer", "product"],
                    event_time="occurred", known_time="loaded")
    out = pit_build(spine, view, at="at",
                    features={"total": pit_sum("amount")})
    assert out["total"].iloc[0] == 10.0


def test_multiple_views():
    tx = pd.DataFrame({
        "customer": ["A", "A"],
        "occurred": pd.to_datetime(["2026-01-01", "2026-01-03"]),
        "loaded": pd.to_datetime(["2026-01-01", "2026-01-12"]),
        "amount": [10.0, 50.0],
    })
    tickets = pd.DataFrame({
        "customer": ["A"],
        "occurred": pd.to_datetime(["2026-01-02"]),
        "loaded": pd.to_datetime(["2026-01-02"]),
    })
    spine = pd.DataFrame({"customer": ["A"],
                          "at": pd.to_datetime(["2026-01-10"])})
    out = pit_build(
        spine,
        {"tx": pit_view(tx, key="customer", event_time="occurred",
                        known_time="loaded"),
         "tickets": pit_view(tickets, key="customer",
                             event_time="occurred", known_time="loaded")},
        at="at",
        features={"tx": {"total": pit_sum("amount")},
                  "tickets": {"n": pit_count()}},
    )
    assert out["tx_total"].iloc[0] == 10.0
    assert out["tickets_n"].iloc[0] == 1
    assert set(out.audit["views"]) == {"tx", "tickets"}

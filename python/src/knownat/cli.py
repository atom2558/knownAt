"""Command line interface: knownat audit / scan."""

from __future__ import annotations

import argparse
import json
import sys

import pandas as pd


def scan_leakage(events: pd.DataFrame, event_time: str, known_time: str,
                 at: str) -> dict:
    """Count rows that event-time-only filtering would leak."""
    event = pd.to_datetime(events[event_time])
    known = pd.to_datetime(events[known_time])
    cutoff = pd.Timestamp(at)
    event_only = event <= cutoff
    dual = event_only & (known <= cutoff)
    leaked = int((event_only & ~dual).sum())
    return {"rows": int(len(events)), "event_time_only": int(event_only.sum()),
            "dual_clock": int(dual.sum()), "leaked_rows": leaked,
            "leaked_share": leaked / len(events) if len(events) else 0.0}


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(prog="knownat")
    sub = parser.add_subparsers(dest="command", required=True)
    scan = sub.add_parser("scan", help="Scan a CSV for temporal leakage")
    scan.add_argument("csv")
    scan.add_argument("--event-time", required=True)
    scan.add_argument("--known-time", required=True)
    scan.add_argument("--at", required=True)
    args = parser.parse_args(argv)
    if args.command == "scan":
        result = scan_leakage(pd.read_csv(args.csv), args.event_time,
                              args.known_time, args.at)
        print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())

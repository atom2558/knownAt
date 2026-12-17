"""Streaming ingestion: capture known_time as facts arrive."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Iterable, Mapping

import pandas as pd


class FactStream:
    """Collect facts, stamping known_time at ingestion if not supplied."""

    def __init__(self) -> None:
        self._rows: list[dict[str, Any]] = []

    def add(self, fact: Mapping[str, Any],
            known_time: Any = None) -> None:
        row = dict(fact)
        row.setdefault("known_time",
                       known_time or datetime.now(timezone.utc))
        self._rows.append(row)

    def extend(self, facts: Iterable[Mapping[str, Any]]) -> None:
        for fact in facts:
            self.add(fact)

    def to_frame(self) -> pd.DataFrame:
        return pd.DataFrame(self._rows)

    def __len__(self) -> int:
        return len(self._rows)

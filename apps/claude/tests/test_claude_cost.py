"""Tests for apps/claude/bin/claude-cost. Run with: make test"""
import importlib.util
import sys
from datetime import datetime
from importlib.machinery import SourceFileLoader
from pathlib import Path

import pytest

SCRIPT = Path(__file__).parents[1] / "bin" / "claude-cost"
DAY = 86400
MIDNIGHT = 20_000 * DAY  # any 00:00 UTC


@pytest.fixture
def cc(monkeypatch):
    """A fresh module per test: window_seconds is cached for the life of a run."""
    monkeypatch.setattr(sys, "dont_write_bytecode", True)
    loader = SourceFileLoader("claude_cost", str(SCRIPT))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader("claude_cost", loader))
    loader.exec_module(module)
    return module


def freeze(cc, monkeypatch, *when):
    class Frozen(datetime):
        @classmethod
        def now(cls, tz=None):
            return datetime(*when, tzinfo=tz)

    monkeypatch.setattr(cc, "datetime", Frozen)


@pytest.mark.parametrize(("window", "seconds"), [("90s", 90), ("24h", DAY), ("7d", 7 * DAY), ("1w", 7 * DAY)])
def test_window_seconds_rolling(cc, window, seconds):
    assert cc.window_seconds(window) == seconds


def test_today_counts_from_local_midnight(cc, monkeypatch):
    freeze(cc, monkeypatch, 2026, 6, 10, 9, 30)
    assert cc.window_seconds("today") == 9 * 3600 + 30 * 60
    assert cc.window_range("today") == "34200s"


def test_today_at_midnight_is_never_an_empty_range(cc, monkeypatch):
    freeze(cc, monkeypatch, 2026, 6, 10, 0, 0)
    assert cc.window_range("today") == "1s"


@pytest.mark.parametrize(("window", "days"), [("6h", 1), ("24h", 1), ("25h", 2), ("7d", 7)])
@pytest.mark.parametrize("offset", [0, 1, 12 * 3600, DAY - 1])
def test_daily_bounds_cover_exactly_the_window_days(cc, window, days, offset):
    first, last = cc.daily_bounds(window, MIDNIGHT + offset)
    assert first % DAY == last % DAY == 0
    assert last == MIDNIGHT + DAY  # closes today
    assert (last - first) // DAY + 1 == days


@pytest.mark.parametrize(("rng", "baseline"), [("1h", "[1d] offset 1h"), ("7d", "[7d] offset 7d")])
def test_delta_baseline_looks_back_at_least_a_day(cc, rng, baseline):
    assert baseline in cc.delta("cost_usage_USD_total", [], rng)


def test_team_queries_slice_long_windows_per_day(cc):
    assert set(cc.team_queries("3d")) == {"cost", "tok", "time"}
    sliced = cc.team_queries("7d")
    assert sum(k.startswith("cost#") for k in sliced) == 7
    assert "cost#today" in sliced


def test_team_active_time_excludes_the_cli(cc):
    assert 'type="user"' in cc.team_queries("24h")["time"][0]


def test_merge_slices_sums_each_user(cc):
    def row(user, value):
        return {"metric": {"user_email": user}, "value": [0, value]}

    merged = cc.merge_slices({"cost#0": [row("a", "1.5"), row("b", "2")], "cost#today": [row("a", "3")]})
    assert dict(cc.grouped(merged["cost"], "user_email")) == {"a": 4.5, "b": 2.0}


@pytest.mark.parametrize("argv", [["0h"], ["00d"], ["abc"], ["7d", "--today"], ["today", "--own", "--split", "daily"]])
def test_main_rejects_bad_windows_before_any_query(cc, monkeypatch, argv):
    monkeypatch.setattr(sys, "argv", ["claude-cost", *argv])
    monkeypatch.setattr(cc, "load_config", lambda: cc.CFG.update(default_user="someone"))
    monkeypatch.setattr(cc, "query", lambda *a: pytest.fail("queried Prometheus"))
    with pytest.raises(SystemExit) as e:
        cc.main()
    assert "window" in str(e.value)

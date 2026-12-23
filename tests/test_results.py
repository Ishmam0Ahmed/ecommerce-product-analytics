"""Recompute the published numbers from the published tables.

Standard library + pytest only. The 110M-event log is not in the repo, so these checks
verify that every headline number follows from the result tables and that the A/B-test
statistics can be reproduced from the arm counts alone.
"""
import csv
import json
import math
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
from abstats import gini_from_lorenz, holm, mde_two_prop, n_per_arm_two_prop, srm_chi2, two_prop  # noqa: E402

M = json.loads((ROOT / "results/metrics.json").read_text())
D = json.loads((ROOT / "results/dashboard_data.json").read_text())
AB = M["ab_test"]


def rows(name):
    with open(ROOT / "results/csv" / f"{name}.csv", newline="") as f:
        return list(csv.DictReader(f))


# ---------------- Part A: product analytics ----------------

def test_data_quality_adds_up():
    dq = M["data_quality"]
    assert dq["rows_loaded"] - dq["duplicate_or_invalid_rows_removed"] == dq["events_clean"] == 109_820_004
    assert dq["views"] + dq["carts"] + dq["purchases"] == dq["rows_loaded"]


def test_session_funnel_rates():
    f = M["funnel"]
    assert f["sessions_view_cart"] / f["sessions_with_view"] == pytest.approx(f["view_to_cart_rate"], rel=1e-6)
    assert f["sessions_view_cart_purchase"] / f["sessions_view_cart"] == pytest.approx(f["cart_to_purchase_rate"], rel=1e-6)
    assert f["sessions_with_purchase"] / f["sessions"] == pytest.approx(f["session_conversion_rate"], rel=1e-6)
    # abandonment = cart sessions with no purchase / all cart sessions (incl. carts added without a view event)
    cart_sessions = M["cart_abandonment"]["abandoned_sessions"] / f["cart_abandonment_rate"]
    assert cart_sessions == pytest.approx(f["sessions_view_cart"], rel=0.01)
    assert f["users_purchase_any"] / f["users"] == pytest.approx(f["user_conversion_rate"], rel=1e-6)


@pytest.mark.parametrize("name", ["funnel_by_category", "funnel_by_price_band", "funnel_by_brand_top15"])
def test_breakdown_ratios(name):
    for r in rows(name):
        v, c, p = float(r["views"]), float(r["carts"]), float(r["purchases"])
        assert c / v == pytest.approx(float(r["view_to_cart"]), rel=1e-9)
        assert p / v == pytest.approx(float(r["view_to_purchase"]), rel=1e-9)
        assert float(r["carts_purchased"]) / c == pytest.approx(float(r["cart_to_purchase"]), rel=1e-9)
        if r["v2p_ci_low"]:  # the brand table has no intervals
            assert float(r["v2p_ci_low"]) < float(r["view_to_purchase"]) < float(r["v2p_ci_high"])


def test_category_and_price_shares_sum_to_one():
    for name in ("funnel_by_category", "funnel_by_price_band"):
        rs = rows(name)
        assert sum(float(r["share_of_views"]) for r in rs) == pytest.approx(1, abs=1e-6)
    # price bands cover every priced purchase, so their revenue shares sum to ~1
    assert sum(float(r["share_of_revenue"]) for r in rows("funnel_by_price_band")) == pytest.approx(1, abs=1e-3)


def test_new_vs_returning_sessions_cover_all():
    rs = rows("funnel_new_vs_returning")
    assert sum(int(r["sessions"]) for r in rs) == M["funnel"]["sessions"]
    assert sum(int(r["s_purchase"]) for r in rs) == M["funnel"]["sessions_with_purchase"]
    first, ret = rs
    assert float(ret["conversion"]) > float(first["conversion"])


def test_rfm_segments_partition_buyers_and_revenue():
    segs = M["rfm"]["segments"]
    assert sum(s["customers"] for s in segs) == M["rfm"]["buyers"] == 697_470
    assert sum(s["share_customers"] for s in segs) == pytest.approx(1, abs=1e-6)
    assert sum(s["share_revenue"] for s in segs) == pytest.approx(1, abs=1e-6)
    assert M["funnel"]["revenue"] / M["rfm"]["orders"] == pytest.approx(M["rfm"]["aov"], rel=1e-5)


def test_pareto_curve_matches_summary_and_gini():
    curve = rows("pareto_curve")
    for s in M["pareto"]:
        pts = [(int(r["top_pct_of_entities"]) / 100, float(r["cum_share_of_revenue"]))
               for r in curve if r["entity"] == s["entity"]]
        ys = [y for _, y in pts]
        assert ys == sorted(ys) and ys[-1] == pytest.approx(1, abs=1e-6)
        at = dict(pts)
        assert at[0.10] == pytest.approx(s["top10pct_share"], abs=0.01)
        assert at[0.20] == pytest.approx(s["top20pct_share"], abs=0.01)
        assert gini_from_lorenz(pts) == pytest.approx(s["gini"], abs=0.03)


def test_daily_series_matches_totals():
    daily = rows("daily_trend")
    assert len(daily) == 61
    assert sum(float(d["revenue"]) for d in daily) == pytest.approx(M["funnel"]["revenue"], rel=1e-4)
    revs = sorted(float(d["revenue"]) for d in daily)
    median = (revs[30])
    best = max(daily, key=lambda d: float(d["revenue"]))
    assert best["day"] == M["time"]["best_revenue_day"] == "2019-11-17"
    assert float(best["revenue"]) / median == pytest.approx(M["time"]["best_day_revenue_vs_median"], rel=1e-3)


def test_known_logging_gap_on_15_november():
    # documented in the README: the sale weekend has a day with traffic but no purchases logged
    day = {d["day"]: d for d in rows("daily_trend")}["2019-11-15"]
    assert int(day["purchases"]) == 0 and int(day["views"]) > 5_000_000 and int(day["carts"]) > 400_000


def test_time_heatmap_is_complete():
    t = rows("time_patterns")
    assert len(t) == 7 * 24
    by_hr = {}
    for r in t:
        by_hr[int(r["hr"])] = by_hr.get(int(r["hr"]), 0) + int(r["views"])
    assert max(by_hr, key=by_hr.get) == M["time"]["peak_traffic_hour_utc"]


def test_cart_abandonment_value():
    c = M["cart_abandonment"]
    assert c["value_bought_later"] / c["abandoned_value"] == pytest.approx(c["share_items_bought_later"], abs=0.01)


def test_sql_files_are_numbered_and_present():
    names = sorted(p.name for p in (ROOT / "sql").glob("*.sql"))
    assert len(names) == 22 and names[0].startswith("01_") and names[-1].startswith("21_")


# ---------------- Part B: A/B test ----------------

def _counts(metric):
    f = AB["frequentist"][metric]
    na, nb = AB["n_A_gate30"], AB["n_B_gate40"]
    return round(f["p_A"] * na), na, round(f["p_B"] * nb), nb


@pytest.mark.parametrize("metric", ["retention_1", "retention_7"])
def test_two_proportion_test_reproduces(metric):
    got = two_prop(*_counts(metric))
    want = AB["frequentist"][metric]
    for k in ("diff", "ci_low", "ci_high", "rel_lift", "rel_ci_low", "rel_ci_high", "z", "p_value"):
        assert got[k] == pytest.approx(want[k], rel=1e-4, abs=1e-9), k


def test_srm_check():
    chi2, p = srm_chi2(AB["n_A_gate30"], AB["n_B_gate40"])
    assert chi2 == pytest.approx(AB["srm"]["chi2"], rel=1e-5)
    assert p == pytest.approx(AB["srm"]["p"], rel=1e-4)
    assert 0.001 < p < 0.05 and AB["srm"]["status"] == "WATCH"


def test_holm_and_decision():
    f = AB["frequentist"]
    adj = holm({"r7": f["retention_7"]["p_value"], "r1": f["retention_1"]["p_value"], "rounds": f["gamerounds"]["p_value"]})
    assert adj["r7"] == pytest.approx(0.004663, rel=1e-3) and adj["r7"] < 0.05
    assert adj["r1"] > 0.05 and adj["rounds"] > 0.05
    assert f["retention_7"]["ci_high"] < 0  # the whole CI is below zero
    assert AB["guardrail"]["non_inferior"] is (f["retention_1"]["ci_low"] > AB["guardrail"]["margin"])
    assert D["ab_test"]["decision"].startswith("DON'T SHIP")


def test_power_and_mde():
    for row in AB["power"]:
        p, n = row["baseline"], row["n_per_arm"]
        assert mde_two_prop(p, n) == pytest.approx(row["mde_abs"], rel=1e-6)
        assert n_per_arm_two_prop(p, p * 1.02) == row["n_needed_for_2pct_rel_lift"]
        assert n_per_arm_two_prop(p, p * 1.05) == row["n_needed_for_5pct_rel_lift"]


def test_bayes_and_bootstrap_agree_with_frequentist():
    for m in ("retention_1", "retention_7"):
        f, b, bs = AB["frequentist"][m], AB["bayesian"][m], AB["bootstrap"][m]
        assert b["diff_cri_low"] == pytest.approx(f["ci_low"], abs=5e-4)
        assert bs["ci_high"] == pytest.approx(f["ci_high"], abs=5e-4)
        assert (b["prob_B_better"] < 0.05) == (f["ci_high"] < 0 or f["p_value"] < 0.1)


def test_peeking_inflates_and_corrections_hold():
    fpr = M["peeking"]["fpr_by_looks"]
    naive = [r["fpr_naive"] for r in fpr]
    assert naive == sorted(naive) and naive[-1] > 0.3
    for r in fpr:
        assert abs(r["fpr_pocock"] - 0.05) < 0.01 and abs(r["fpr_obrien_fleming"] - 0.05) < 0.01


def test_cuped_variance_follows_one_minus_rho_squared():
    for r in M["cuped"]["simulation"]:
        assert r["var_ratio_theory"] == pytest.approx(1 - r["rho"] ** 2, abs=1e-9)
        assert r["var_ratio_observed"] == pytest.approx(r["var_ratio_theory"], abs=0.03)
    real = M["cuped"]["real_data_aa"]["single_covariate_pre_revenue"]
    assert real["var_reduction_theory"] == pytest.approx(real["rho"] ** 2, abs=1e-6)


def test_dashboard_data_matches_metrics():
    assert D["kpis"]["revenue"] == M["funnel"]["revenue"]
    assert D["ab_test"]["frequentist"] == AB["frequentist"]
    assert len(D["heatmap"]) == 168 and len(D["daily"]) == 61

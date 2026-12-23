"""Standard-library versions of the A/B-test formulas used in the notebook.

The notebook uses numpy/scipy; these functions reproduce the same numbers with only
`math` and `statistics`, so the published results can be checked without the data or
heavy dependencies (see tests/test_results.py). The live demo's power calculator uses
the same formulas in JavaScript.
"""
from __future__ import annotations

import math
from statistics import NormalDist

_N = NormalDist()
Z975 = 1.959964  # the constant the notebook uses for 95% intervals


def two_prop(xa: int, na: int, xb: int, nb: int) -> dict:
    """Two-proportion z-test (pooled SE for the test, unpooled SE for the CI)."""
    pa, pb = xa / na, xb / nb
    diff = pb - pa
    se_u = math.sqrt(pa * (1 - pa) / na + pb * (1 - pb) / nb)
    pp = (xa + xb) / (na + nb)
    se_p = math.sqrt(pp * (1 - pp) * (1 / na + 1 / nb))
    z = diff / se_p
    p = 2 * (1 - _N.cdf(abs(z)))
    se_log = math.sqrt((1 - pa) / (na * pa) + (1 - pb) / (nb * pb))
    return {
        "p_A": pa, "p_B": pb, "diff": diff,
        "ci_low": diff - Z975 * se_u, "ci_high": diff + Z975 * se_u,
        "rel_lift": pb / pa - 1,
        "rel_ci_low": math.exp(math.log(pb / pa) - Z975 * se_log) - 1,
        "rel_ci_high": math.exp(math.log(pb / pa) + Z975 * se_log) - 1,
        "z": z, "p_value": p,
    }


def mde_two_prop(p: float, n_per_arm: int, alpha: float = 0.05, power: float = 0.8) -> float:
    """Minimum detectable absolute difference for a two-proportion test."""
    return (_N.inv_cdf(1 - alpha / 2) + _N.inv_cdf(power)) * math.sqrt(2 * p * (1 - p) / n_per_arm)


def n_per_arm_two_prop(p1: float, p2: float, alpha: float = 0.05, power: float = 0.8) -> int:
    """Sample size per arm to detect p1 -> p2."""
    pbar = (p1 + p2) / 2
    num = (_N.inv_cdf(1 - alpha / 2) * math.sqrt(2 * pbar * (1 - pbar))
           + _N.inv_cdf(power) * math.sqrt(p1 * (1 - p1) + p2 * (1 - p2))) ** 2
    return math.ceil(num / (p2 - p1) ** 2)


def srm_chi2(n_a: int, n_b: int) -> tuple[float, float]:
    """Sample-ratio-mismatch chi-square test against a 50/50 split (1 dof)."""
    exp = (n_a + n_b) / 2
    chi2 = (n_a - exp) ** 2 / exp + (n_b - exp) ** 2 / exp
    p = 2 * (1 - _N.cdf(math.sqrt(chi2)))  # chi2(1) tail == two-sided normal tail
    return chi2, p


def holm(pvals: dict[str, float]) -> dict[str, float]:
    """Holm step-down adjusted p-values."""
    order = sorted(pvals, key=pvals.get)
    m, running, out = len(order), 0.0, {}
    for i, k in enumerate(order):
        running = max(running, min(1.0, (m - i) * pvals[k]))
        out[k] = running
    return out


def gini_from_lorenz(points: list[tuple[float, float]]) -> float:
    """Approximate Gini from Lorenz-curve points (x = share of entities, y = share of revenue).

    `points` are cumulative shares of the *top* entities, as in pareto_curve.csv; they are
    mirrored into a bottom-up Lorenz curve and integrated with the trapezoid rule.
    """
    pts = sorted(points)
    lorenz = [(0.0, 0.0)] + [(1 - x, 1 - y) for x, y in reversed(pts)] + [(1.0, 1.0)]
    lorenz = sorted(set(lorenz))
    area = sum((x2 - x1) * (y1 + y2) / 2 for (x1, y1), (x2, y2) in zip(lorenz, lorenz[1:]))
    return 1 - 2 * area

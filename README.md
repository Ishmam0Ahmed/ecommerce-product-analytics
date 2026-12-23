# E-commerce product analytics & A/B testing

An end-to-end product analytics case study written the way a data scientist would present it to a product team, in two parts:

- **Part A, product analytics in SQL**: 110 million clickstream events from a multi-category online store (REES46, Oct–Nov 2019). Data quality, sessionisation, funnels, cohort retention, RFM segmentation, revenue concentration, timing, cart abandonment, and five sized recommendations. **Every table is computed by one of 22 DuckDB queries** in [`sql/`](sql/).
- **Part B, experimentation**: the Cookie Cats randomised test (90,189 players). Moving the game's first gate from level 30 to level 40 is read out with a frequentist test, a bootstrap, a Bayesian analysis, a guardrail, a Holm correction, a sample-ratio check and segment checks. Simulations then show why peeking at a running test inflates false positives, and how much CUPED would help on this store's real data.

**[Live demo →](https://ishmam0ahmed.github.io/ecommerce-product-analytics/)**: the funnel drawn as a metro line, an hour × weekday "timetable", cohorts, RFM, the A/B test as a signal box, a peeking simulator, a CUPED slider and a sample-size planner.

---

## Headline results

| | |
|---|---|
| Events after cleaning | **109,820,004** (130,739 duplicate/invalid rows removed) |
| Shoppers · sessions | 5,316,649 · 18,756,054 (30-minute inactivity gap, built in SQL) |
| Session funnel | view → cart **10.9%** · cart → purchase **43.0%** · session conversion **6.88%** |
| Cart abandonment | **57.2%** of cart sessions end without a purchase; only 8.1% of those items are bought later |
| First vs returning visits | conversion 5.10% vs **7.58%** |
| Retention | 24% of visitors return the next week; 13% of buyers buy again the next week |
| Customers | 697,470 buyers, AOV 391; **Champions are 3.8% of buyers and 21.6% of revenue** |
| Concentration | top 1% of products = **80%** of revenue (Gini 0.96); top 1% of brands = 90% |
| Timing (UTC) | traffic peaks at 16:00, conversion peaks at **09:00**; 07–10 hold 29% of purchases |

![Session funnel](results/figures/a1_session_funnel.webp)

### Recommendations (scenarios, not forecasts)

Each one pairs a measured finding with an explicit assumption; the impact is what that assumption implies.

| | Recommendation | Assumption | Revenue impact |
|---|---|---|---|
| R1 | Recover abandoned carts (reminder within 24 h) | reminders recover 10% of carts that are otherwise lost | **+7.5%** |
| R3 | Reduce risk on high-ticket items (instalments, reviews, delivery promises) | +5% relative view→purchase for items ≥ 500 | +2.7% |
| R2 | Fix product pages in under-converting categories (apparel, furniture, construction) | close half the gap to the category median | +0.7% |
| R4 | Win the second order | +1 pp of one-time buyers order once more | +0.4% |
| R5 | Protect the revenue head (stock alerts on top SKUs) | a top-1% SKU out of stock on a peak day loses that day | not sized |

### A/B test: don't ship gate 40

| Metric | gate_30 | gate_40 | Difference (95% CI) | p (Holm) |
|---|---|---|---|---|
| **7-day retention (primary)** | 19.02% | 18.20% | **−0.82 pp** (−1.33 to −0.31) | **0.0047** |
| 1-day retention (guardrail) | 44.82% | 44.23% | −0.59 pp (−1.24 to +0.06) | 0.149 |
| Game rounds (secondary, winsorised) | 51.0 | 50.9 | −0.10 (−1.37 to +1.18) | 0.883 |

- The bootstrap (10,000 resamples) and the Bayesian analysis agree: **P(gate_40 better on 7-day retention) = 0.08%**.
- The guardrail can't rule out a drop of more than 1 point in day-1 retention.
- **Caveat:** the arms are 50.4/49.6 (sample-ratio χ² = 6.9, p = 0.009). That is below the strict 0.001 alert threshold but worth checking in the assignment logs. Players who quit before level 30 (and never met either gate) also show a small difference (−0.33 pp, p = 0.049), consistent with a slight imbalance.
- With 44,700 players per arm the test could detect 0.74 pp on 7-day retention (3.9% relative); detecting a 2% relative change would need about 168,000 per arm.

![A/B effects](results/figures/b1_ab_effects.webp)

### Peeking and CUPED

- **Peeking:** stopping at the first p < 0.05 across 10 looks raises the false-positive rate from 5% to **19%** (100 looks: 38%), from 10,000 simulated A/A tests. Pocock and O'Brien–Fleming boundaries hold it at 5%.
- **CUPED:** on the store's own users (October as the pre-period, November as the "test"), pre-period revenue correlates at ρ = 0.35 with the outcome. 500 random A/A splits showed a **14% variance reduction**; theory predicts ρ² = 12%. The simulation confirms the variance ratio follows 1 − ρ².

![Peeking](results/figures/b3_peeking.webp)

---

## Data notes and honest caveats

- **A hole in the log.** 15 November has 5.7M views and 468k add-to-carts but **zero purchases**; 16–17 November are unusually high. That looks like a sale weekend plus a gap in purchase logging. The notebook's "best day = 8.1× the median" (17 Nov) should not be read as one day's demand. A test in `tests/` documents the anomaly.
- **Sessions are rebuilt.** The log has a site session id, but it splits one browsing burst into pieces. Of our 30-minute-gap sessions, 84% contain a single site session, and 98% of site sessions fit inside one of ours.
- **Purchases without a cart:** 32% of purchase sessions have no add-to-cart event (buy-now or logging). The strict funnel excludes them; session conversion counts them.
- **Messy fields:** 32% of events have no category, 14% no brand, 256k rows have a price ≤ 0. The currency isn't documented, so revenue is reported without a symbol.
- **Times are UTC**; the store's timezone isn't documented.
- **Heavy users:** the top 0.1% of users generate 4.3% of events (one user: 22,925 events).
- The breakdown funnels (category, brand, price) are on **user × product journeys**, not sessions.

## How it works

```
Kaggle CSVs (110M rows) ──► DuckDB: load as text, cast, validate          sql/01–02
                         ──► de-duplicate, sessionise (LAG + 30-min gap)   sql/03–06
                         ──► session & user funnels, user×product journeys sql/07–11
                         ──► weekly cohorts, RFM quintiles, Pareto/Gini    sql/12–17
                         ──► hour×weekday, daily trend, cart abandonment   sql/18–20
                         ──► CUPED user table (Oct vs Nov)                 sql/21
Cookie Cats CSV (90k) ───► pandas/scipy: z-tests, bootstrap, Beta posteriors, Holm,
                           SRM, power/MDE, segment checks, peeking & CUPED simulations
```

## Repository

```
notebooks/product_analytics.ipynb  the full Kaggle run (FAST_MODE = 2% user sample, ~10 min; full run ~11 min, 4 CPUs)
sql/                               the 22 DuckDB queries, in run order (${param} placeholders filled by the notebook)
results/metrics.json               every number in the analysis
results/dashboard_data.json        data behind the live demo
results/csv/                       the result table behind each chart
results/figures/                   the notebook's charts (WebP)
results/RESULTS_SUMMARY.txt        the run's printed summary
src/abstats.py                     standard-library A/B formulas (z-test, MDE, sample size, SRM, Holm, Gini)
tests/test_results.py              23 checks that re-derive the published numbers from the published tables
scripts/build_site.py              builds the GitHub Pages demo into docs/
```

## Reproduce

```bash
pip install pytest
pytest -q                       # re-derives funnels, RFM, Pareto, daily totals, and the full A/B readout from arm counts
python scripts/build_site.py    # writes docs/; serve with: python -m http.server -d docs
```

To rerun the analysis, open the notebook on Kaggle (Internet on, CPU), set `FAST_MODE`, and *Save & Run All*. Both datasets are attached through `kagglehub`, so there's nothing to add by hand.

## Data

- REES46, [eCommerce behavior data from multi category store](https://www.kaggle.com/datasets/mkechinov/ecommerce-behavior-data-from-multi-category-store) (Oct + Nov 2019).
- [Mobile Games A/B Testing: Cookie Cats](https://www.kaggle.com/datasets/yufengsui/mobile-games-ab-testing).

Code under the MIT License. Built by [Ishmam Ahmed](https://github.com/Ishmam0Ahmed).

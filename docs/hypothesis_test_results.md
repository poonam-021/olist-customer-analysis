# Hypothesis Test Results

**Project:** Olist Customer Retention & Experience Analysis | **Author:** Poonam Rout | **Tool:** Python (SciPy)

| Test | Method | p-value | Effect size | Plain-English meaning |
|---|---|---|---|---|
| H1: late and on-time orders have the same review score | Mann-Whitney U | below 0.001 | rank-biserial -0.64 (large) | Late orders score much lower. |
| H2: review score is unrelated to delivery delay | Spearman correlation | below 0.001 | rho = -0.18 (weak) | Weak because the damage is a cliff that starts once the promised date passes. |
| H3: repeat and one-time customers have the same first-order value | Mann-Whitney U | below 0.001 | rank-biserial -0.04 (negligible) | Statistically significant but tiny; first-order value does not identify who returns. |
| H4: a late first order does not change repeat purchase | Two-proportion z-test | 0.024 | -0.50 percentage points (2.53% vs 3.03%) | Small effect, weak evidence. It would not survive a Bonferroni correction for five tests (cutoff 0.01). |
| H5: first-order review score is unrelated to repeat purchase | Chi-square | 0.090 | repeat rate 2.8% to 3.1% | Not significant. |

**Note on effect size:** with more than 90,000 customers almost any difference is statistically significant, so each result is reported with its effect size.

**Note on H5:** an earlier rough estimate (p about 0.07) came from SQL counts. Customers with two orders at the same timestamp can have a different "first order" in SQL and pandas. The Python figure above is the one to cite; the conclusion is the same.

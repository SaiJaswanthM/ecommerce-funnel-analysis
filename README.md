# E-commerce funnel analysis (SQL + experimentation)

**Question:** An online electronics store converts 5% of sessions. Where are buyers lost, and which three tests should run first?

![Funnel: 488,586 visits viewed a product, 41,261 added to cart, 20,710 bought](images/funnel.png)

*Not drawn to scale.*

**Short answer:** half of all carts end without a purchase. PC components are the biggest leak, and they convert at about 39% whether they are cheap or expensive.

![Cart conversion by price: PC components vs everything else](images/components_vs_price.png)

## Data
[eCommerce events history in electronics store](https://www.kaggle.com/datasets/mkechinov/ecommerce-events-history-in-electronics-store) on Kaggle, published by Michael Kechinov (REES46).
The file covers 24 Sep 2020 – 28 Feb 2021. It is not included here: download `events.csv` from Kaggle.

885,129 raw events → 884,474 after removing 655 exact duplicates; 407K users, 490K sessions.
Events: `view`, `cart`, `purchase`. No device or traffic-source fields, so segments are
session depth, new vs returning, category and price band.

Known gaps: 27% of rows have no category (kept as `unknown`), 24% no brand, 162 rows no session id
(excluded from session metrics). 3,589 purchase sessions have no cart event ("buy now" or tracking gaps); they are
reported separately, not as funnel purchases. 2% of recorded sessions last over 24 h; splitting them moves
cart → purchase by under 2 points.
September covers one week only.

## Stage definitions
Session = session id + user id (214 session ids are shared by several users).

| Stage | Definition | Sessions | From previous |
|---|---|---:|---:|
| View | At least one `view` | 488,586 | – |
| Cart | Viewed and at least one `cart` | 41,261 | 8.4% |
| Purchase | Bought at or after the first `cart` | 20,710 | 50.2% |

4.2% of view sessions go through all three stages. Counting direct purchases too, 5.0% of all sessions buy.
Category and price-band tables count each product once per session; a lost cart is a product carted but not bought in that session.

## How to run
1. Download `events.csv` from Kaggle and put it in this folder.
2. Run:

```
pip install -r requirements.txt
python run_pipeline.py      # builds funnel.db, writes outputs/*.csv
```

SQLite is built into Python.

| File | What it does |
|---|---|
| `sql/00_load_and_clean.sql` | Loads into SQLite, dedupes, defines the stages, runs data-quality checks |
| `sql/01_funnel_overall.sql` | Session funnel view → cart → purchase |
| `sql/02_funnel_by_depth.sql` | Conversion by number of product views per session (leak 1) |
| `sql/03_funnel_by_category.sql` | Cart → purchase and lost carts by category (leak 2) |
| `sql/04_funnel_by_price_band.sql` | Cart → purchase by price band (leak 2) |
| `sql/05_cohort_weekly.sql` | Weekly cohort retention, weeks 0–8 (leak 3) |
| `sql/06_repeat_and_returning.sql` | Repeat-purchase rate; first vs returning session conversion (leak 3) |
| `sql/07_components_vs_price.sql` | Splits the price effect into PC components vs everything else (leak 2) |

Data checks and how each issue was handled: [docs/data_checks.md](docs/data_checks.md)

## Headline findings
1. **One-and-done sessions:** 75% of sessions have one product view or fewer and buy at 2.6%; 3–4 views buy at 14%, 10+ at 31%.
2. **Cart abandonment in PC components:** cart → purchase is 39% (≈10.7K lost carts, the biggest pool); items priced 250+ convert ≈40% vs ≈53% under 50, but components convert ≈39% at every price.
3. **Low retention:** week-1 retention ≈3%; 11.7% of buyers buy again, yet returning sessions convert 10.9% vs 3.8% for first sessions.

## Experiments (α = 0.05, power = 0.8, at observed traffic)
| Leak | Change | Primary metric | Guardrail | Sample / runtime |
|---|---|---|---|---|
| 1 | "Compatible with / often bought together" on product pages | Session view → cart, 8.4% → 9.3% | Bounce rate, page speed | ~17.8K sessions/arm, ~12 days |
| 2 | Compatibility checker + delivery/returns line in cart (components) | Component carts that convert, 43.6% → 48.0% | AOV, return rate | ~2.0K component cart sessions/arm, ~49 days |
| 3 | Accessory/upgrade email within 7 days of purchase | Repeat-purchase rate, 11.7% → 13.7% | Unsubscribe rate | ~4.35K buyers/arm, ~65 days |

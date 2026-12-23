# Data checks and stage definitions

Source: `events.csv`, 885,129 rows, 24 Sep 2020 – 28 Feb 2021 (UTC). 884,474 rows after cleaning.
The rules are in [`sql/00_load_and_clean.sql`](../sql/00_load_and_clean.sql).

## Checks
| Check | Found | Treatment |
|---|---|---|
| Exact duplicates | 655 (649 views, 3 carts, 3 purchases) | Removed |
| Repeats of the same product and event within 1 s | 930 | Kept: could be real refreshes or quantities. Stages count a session once, so rates are unaffected |
| Missing category | 236,219 raw rows (27%) | Labelled `unknown`; cannot be recovered from category_id |
| Missing brand | 212,364 raw rows (24%) | Labelled `unknown` |
| Missing session id | 162 rows after dedupe (156 views, 6 carts) | Kept in file, excluded from session metrics |
| Session id shared by several users | 214 ids | Session = session id + user id |
| Price | No zero or negative; 359 rows under 1; max 64,771 | Kept: every product has one constant price |
| Timestamps | One format, none missing, all 158 days present, file in time order | None needed |
| Gap in log | 24 Nov 2020: 2 h 45 min with no events, ending 02:20 UTC | Kept: likely outage, overnight |
| Sessions lasting over 24 h | 10,291 (2% of sessions, 9% of rows; longest 155 days) | Kept |
| Partial periods | September covers 7 days | Do not compare September with full months |

## Stages (unit: session)
| Stage | Definition | Sessions | From previous | From view |
|---|---|---:|---:|---:|
| 1. View | At least one `view` | 488,586 | – | – |
| 2. Cart | Stage 1 and at least one `cart` | 41,261 | 8.4% | 8.4% |
| 3. Purchase after cart | Stage 2 and a `purchase` at or after the first `cart` | 20,710 | 50.2% | 4.2% |

Reported beside the funnel, not inside it:
- **Direct purchase:** purchase with no cart event, 3,589 sessions (15% of buying sessions). Buy-now or missing tracking; the data cannot say which.
- **Overall purchase rate:** any purchase / all sessions = 24,348 / 490,633 = 5.0%.
- **Category and price band:** one row per product per session. Lost item = carted but not bought in that session (order of events not checked).

## Why not 59%
A first version of this funnel showed cart → purchase at 59%. It divided all 24,344 buying sessions by 41,270 cart sessions, but 3,582 of those buyers never had a cart event.

## Sensitivity
Splitting sessions after inactivity barely moves cart → purchase (any order): 48.7% at 30 min, 49.3% at 60 min, 50.1% at 24 h, 50.3% unsplit. The recorded session is kept.

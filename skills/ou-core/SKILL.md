---
name: ou-core
description: Foundation skill for Estonian OÜ bookkeeping. Covers DB conventions,
  account code structure, the no-fallbacks invariant, and the confirmation-before-write
  protocol. Load this skill first before any other skill in this kit.
  Baasoskus Eesti OÜ raamatupidamiseks. Laadi esimesena.
last-verified: 2026-05-23
---

# ou-core — Foundation / Alused

## When to load / Millal laadida

Load this skill at the start of every session. All other skills in this kit depend on
the conventions defined here.

Laadi iga sessiooni alguses. Kõik teised oskused toetuvad siin defineeritud
konventsioonidele.

## Database / Andmebaas

The general ledger is a **SQLite** database. Default filename: `ou.db`. Create it:

Pearaamat on **SQLite** andmebaas. Vaikenimi: `ou.db`. Loomine:

```bash
sqlite3 ou.db < db/schema.sql
sqlite3 ou.db < db/seed_chart_of_accounts.sql
```

## Account code structure / Kontode struktuur

| Range | Category (ET) | Category (EN) |
|---|---|---|
| 1xxx | Käibevara | Current assets |
| 2xxx | Põhivara | Fixed assets |
| 3xxx | Lühiajalised kohustised | Current liabilities |
| 4xxx | Pikaajalised kohustised | Long-term liabilities |
| 5xxx | Omakapital | Equity |
| 6xxx | Tulud | Revenue |
| 7xxx | Kulud | Expenses |

Common codes: `6010` domestic services revenue, `6020` foreign services revenue,
`7010` telecom, `7020` IT/hosting, `7030` accounting fees, `7500` depreciation,
`7990` CIT on dividends, `5010` share capital, `5020` retained earnings, `5030` current year profit/loss.

## Money convention / Raha konventsioon

All amounts are stored as **TEXT** in EUR (e.g. `'3000.00'`).

- **Never store REAL for money** — IEEE-754 float causes cent-level drift.
- Cast to REAL only inside SQL expressions: `CAST(amount_eur AS REAL)`.
- The schema has no rounding function — the agent must round to 2 decimal places
  before inserting.

Kõik summad on TEXT-ina EUR-ides. Ära kasuta REAL raha jaoks.

## No-fallbacks invariant / Vaikeväärtuste puudumine

Every amount field is `NOT NULL`. If a value is unknown, **stop and ask** — do not insert
`0` or `''` as a placeholder. A missing amount means the source document is incomplete.

Iga summaväli on NOT NULL. Kui väärtus on teadmata, küsi — ära sisesta 0 ega tühja stringi.

## Confirmation-before-write protocol / Kinnitus enne kirjutamist

Before any `INSERT`, `UPDATE`, or `DELETE`:

1. Show the proposed SQL or a human-readable summary of the change.
2. Wait for explicit user confirmation ("yes" / "jah" / "ok").
3. Execute only after confirmation.
4. On error, surface the full SQLite error — do not silently swallow it.

Enne iga INSERT/UPDATE/DELETE: näita kasutajale muudatust, oota kinnitust, täida alles siis.

Exception: read-only `SELECT` queries do not need confirmation.
Erand: ainult lugevad SELECT-päringud ei vaja kinnitust.

## Skill loading order / Oskuste laadimise järjekord

For a bookkeeping task → load `ou-core` then `bookkeeping`
For a tax question → load `ou-core` then `estonian-tax-rules`
For year-end → load `ou-core`, `estonian-tax-rules`, `year-end-report`
For payroll/TSD → load `ou-core`, `estonian-tax-rules`, `payroll-tsd`

## Model requirement / Mudeli nõue

Use **Claude Opus 4.7** (`claude-opus-4-7`) or equivalent capability.
This task requires multi-step reasoning across tax law, double-entry accounting, and SQL.
Do not use smaller/faster models.

Kasuta Claude Opus 4.7 või samaväärset mudelit. Ülesanne nõuab keerukat mitmeetapilist
arutlust maksuõiguse, kahekordse kirjendamise ja SQL-i üle.

## Prototype disclaimer / Prototüübi hoiatus

**This kit is a prototype.** All calculations and year-end figures must be reviewed by
a qualified accountant before filing with EMTA or äriregister.

**See tööriist on prototüüp.** Kõik arvutused ja aastaaruande numbrid tuleb enne
EMTA-le või äriregistrisse esitamist lasta üle vaadata kvalifitseeritud raamatupidajal.

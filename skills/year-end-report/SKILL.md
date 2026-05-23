---
name: year-end-report
description: Producing the Estonian aastaaruanne (annual report) from the SQLite DB.
  Covers mikroettevõtja form (bilanss + kasumiaruanne only), ariregister.rik.ee filing,
  ÄS §176 equity check, and TSD/dividend tax calculations.
  Majandusaasta aruande koostamine SQLite andmebaasist.
last-verified: 2026-05-23
---

# Year-End Report / Majandusaasta Aruanne

Load `ou-core` and `estonian-tax-rules` before this skill.

## Mikroettevõtja form / Mikroettevõtja vorm

An OÜ qualifies as **mikroettevõtja** (RPS §3 p 14) if it meets 2 of 3:
- Revenue ≤ 700 000 EUR
- Total assets ≤ 350 000 EUR
- Average employees ≤ 10

Mikroettevõtja annual report contains **only**:
1. Bilanss (balance sheet)
2. Kasumiaruanne (income statement, Skeem 1)
3. Minimum notes (lisad) — typically just accounting policies

No: tegevusaruanne, rahavoogude aruanne, omakapitali muutuste aruanne.
Filing fee (riigilõiv): 0 EUR. Deadline: 30.06 following year-end.

## Step 1: Calculate income statement / Kasumiaruande arvutamine

```sql
SELECT * FROM v_income_statement WHERE year = '2025';
```

EBIT = revenue − opex − depreciation.
Add/subtract FX gains/losses (accounts 6910 / 7910).
Subtract CIT on dividends paid in the year (account 7990).

## Step 2: Calculate balance sheet / Bilansi arvutamine

Assets:
- Cash: `SELECT balance FROM v_bank_balance WHERE currency = 'EUR'`
- Receivables: unpaid sales invoices at year-end
- Fixed assets net: `acquisition_cost - accumulated_depreciation`

Liabilities:
- Trade payables: unpaid purchase invoices
- Tax liabilities: outstanding EMTA obligations

Equity:
- `5010` share capital (constant unless changed)
- `5020` prior retained earnings
- `5030` current year profit/loss

Equity must balance: Total assets − Total liabilities = Total equity.

## Step 3: ÄS §176 check / Omakapitali kontroll

```sql
SELECT
  actual_equity_eur,
  required_minimum_eur,
  is_compliant,
  shortfall_eur
FROM equity_check
WHERE fiscal_year = 2025;
```

If `is_compliant = 0`: OÜ must notify äriregister and resolve within reasonable time.
Cheapest fix: reduce share capital to 0.01 EUR (ÄS §199–203), which lowers the minimum
to 0.005 EUR — effectively any positive equity is compliant.

## Step 4: ariregister.rik.ee filing / Ariregistrisse esitamine

1. Log in at ariregister.rik.ee with ID card or Mobile-ID.
2. Ettevõtja portaal → Annual reports → New report.
3. Select mikroettevõtja form.
4. Enter bilanss figures row by row (see line codes in `year_end_snapshots`).
5. Enter kasumiaruanne figures (Skeem 1).
6. Add accounting policy note: state "Varud puuduvad. Põhivara amortiseeritakse
   lineaarsel meetodil. Valuutatehingud ümber arvestatakse EKP kursi järgi."
7. Preview → Submit. Confirmation email arrives immediately.

Filing deadline: 30 June following the fiscal year-end.

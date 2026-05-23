---
name: payroll-tsd
description: TSD declarations, board member fee (juhatuse liikme tasu), and dividend
  tax for an Estonian OÜ. Covers zero-declarations, social tax on actual amounts,
  and TSD Lisa 7 dividend reporting.
  TSD deklaratsioonid, juhatuse liikme tasu ja dividendide tulumaks.
last-verified: 2026-05-23
---

# Payroll & TSD / Palgaarvestus ja TSD

Load `ou-core` and `estonian-tax-rules` before this skill.

## Board member fee / Juhatuse liikme tasu

Board member fee (juhatuse liikme tasu, võlaõiguslik suhe) differs from employment:

| Item | Board member fee | Employee salary |
|---|---|---|
| Social tax | 33% of actual amount | 33% of amount, min social tax base applies |
| Unemployment (employer) | 0% | 0.8% |
| Unemployment (employee) | 0% | 1.6% |
| Pension II pillar | 0% | 2% / 4% / 6% |
| TSD form | TSD Lisa 1 (or Lisa 2) | TSD Lisa 1 |

**Social tax minimum does not apply** to board member fee when the person has no
employment with this entity (SMS §21 exception). Tax only on amount actually paid.
If no fee paid in a month: file zero TSD by the 10th of the following month.

### TSD calculation example / TSD arvutuse näide

```
Gross board fee: 1 000 EUR
Income tax (22%): 220 EUR        → deducted from gross
Social tax (33%): 330 EUR        → paid by company on top of gross
Net to board member: 780 EUR
Total cost to company: 1 000 + 330 = 1 330 EUR
TSD total to EMTA by 10th of next month: 220 + 330 = 550 EUR
```

```sql
INSERT INTO payroll
  (period, payment_type, recipient_name, recipient_id_code,
   gross_amount, income_tax, social_tax,
   unemployment_employee, unemployment_employer, pension_2_pillar,
   net_amount, tsd_filed_date, tsd_paid_date, tsd_total_to_emta)
VALUES
  ('2025-01','juhatuse_liikme_tasu','Mari Mägi','38001010000',
   '1000','220','330','0','0','0',
   '780','2025-02-10','2025-02-10','550');
```

## Dividend / Dividend

### CIT calculation / Tulumaksu arvutamine

Rate from 2025: **22/78** (TuMS §50 lg 1).

```
Gross payout G = 10 000 EUR
CIT (22/78)  = ROUND(10 000 × 22 / 78, 2) = 2 820.51 EUR
Net to shareholder = 10 000 − 2 820.51 = 7 179.49 EUR
Total cost to company = 10 000 + 2 820.51 = 12 820.51 EUR

Pre-2025 rate (20/80):
CIT = ROUND(G × 0.25, 2)
```

### TSD Lisa 7 filing / TSD Lisa 7 esitamine

Dividend triggers TSD Lisa 7. Deadline: 10th of the month following payment.

```sql
INSERT INTO dividends
  (declaration_date, fiscal_year_distributed, recipient_name, recipient_id_code,
   gross_amount_eur, tax_rate_applied, cit_amount_eur, withholding_tax_eur)
VALUES
  ('2025-06-01', 2024, 'Mari Mägi', '38001010000',
   '10000', '22/78', '2820.51', '0');

INSERT INTO tax_payments
  (payment_date, amount_eur, payment_type, period, reference_number, emta_iban)
VALUES
  ('2025-07-10', '2820.51', 'dividend_tulumaks', '2025-06',
   '<your EMTA reference number>', 'EE522200221013264447');
```

EMTA reference number (viitenumber): find yours at emta.ee → Minu maksukonto.

## TSD zero-declaration / Nulldeklaratsioon

If no payments were made in a month, file a zero TSD by the 10th nonetheless (if the
company has active TSD registration). In practice: many solo-owner OÜs terminate their
TSD obligation (TSD lõpetamine) if they stop paying board fees — then no monthly filing
required until the next dividend or fee payment.

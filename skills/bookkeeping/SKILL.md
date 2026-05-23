---
name: bookkeeping
description: Workflow for posting sales/purchase invoices, matching bank transactions,
  recording depreciation, and handling FX gains/losses in the ou-raamatupidaja SQLite DB.
  Requires ou-core to be loaded first.
  Töövoog arvete sisestamiseks, pangatehingute sidumiseks, kulumi ja FX-iks.
last-verified: 2026-05-23
---

# Bookkeeping Workflow / Raamatupidamise töövoog

Always load `ou-core` before this skill.

## 1. Posting a sales invoice / Müügiarve sisestamine

**Pre-conditions:** source document registered in `source_documents`.

```sql
-- 1a. Register the source document (if not done yet)
INSERT INTO source_documents (path, sha256, doc_type, parse_status)
VALUES ('<relative/path/to/invoice.pdf>', '<sha256hex>', 'sales_invoice', 'parsed');

-- 1b. Insert the invoice
INSERT INTO sales_invoices (
  invoice_number, invoice_date,
  customer_name, customer_reg_nr, customer_country,
  description,
  amount_original, currency, fx_rate, amount_eur,
  vat_rate, vat_amount_eur,
  payment_due_date,
  revenue_account, source_document_id
) VALUES (
  'Arve N', '2025-01-15',
  'Client Name', '10000001', 'EE',
  'Consulting services Jan 2025',
  '3500', 'EUR', NULL, '3500',
  0.0, '0',
  '2025-02-14',
  '6010',
  (SELECT id FROM source_documents WHERE path = '<relative/path/to/invoice.pdf>')
);
```

Revenue account rules:
- `6010` — domestic client (customer_country = 'EE')
- `6020` — foreign client (customer_country != 'EE')

For USD invoices: `fx_rate` = ECB rate on invoice_date, `amount_eur` = amount_original / fx_rate.

## 2. Posting a purchase invoice / Ostuarve sisestamine

```sql
INSERT INTO purchase_invoices (
  supplier_name, supplier_reg_nr, supplier_country,
  invoice_number, invoice_date, description,
  amount_original, currency, amount_eur,
  vat_rate, vat_amount_eur,
  expense_account, is_fixed_asset,
  paid_date, paid_from_account,
  source_document_id
) VALUES (
  'Elisa Eesti AS', '10178070', 'EE',
  'ELISA-2025-01', '2025-01-31', 'Mobile & internet Jan 2025',
  '50', 'EUR', '50',
  0.0, '0',
  '7010',
  0,
  '2025-01-31', 'business',
  (SELECT id FROM source_documents WHERE path = '<path>')
);
```

Non-VAT-registered OÜ: `vat_rate = 0.0`, `vat_amount_eur = '0'` always.
Paid from personal account: `paid_from_account = 'personal'` (still a company expense).
Capitalized asset: `is_fixed_asset = 1`, insert into `fixed_assets` as well.

## 3. Matching bank transactions / Pangatehingute sidumine

**After loading bank statement** (see `docs/parsing_bank_statements.md`):

```sql
-- Link a bank credit to a sales invoice
UPDATE bank_transactions
SET matched_sales_id = <sales_invoice_id>, match_status = 'matched'
WHERE id = <bank_txn_id>;

-- Update the invoice with the payment date and bank txn link
UPDATE sales_invoices
SET paid_date = '<YYYY-MM-DD>', paid_bank_txn_id = <bank_txn_id>
WHERE id = <sales_invoice_id>;
```

Check unmatched lines regularly:
```sql
SELECT * FROM v_unmatched_bank ORDER BY txn_date;
```

## 4. Recording depreciation / Kulumi kirjendamine

At year-end, for each fixed asset still in use:
```sql
INSERT INTO depreciation_entries (fixed_asset_id, year, amount_eur, accumulated_eur)
VALUES (
  <asset_id>,
  2025,
  ROUND(<annual_amount>, 2),
  ROUND(<prior_accumulated> + <annual_amount>, 2)
);
```

Verify the asset is not fully depreciated: `accumulated < acquisition_cost - residual_value`.

## 5. FX gain/loss on USD transactions / Kursivahe USD tehingutel

When a USD invoice is paid:
```
FX gain (bank rate > invoice rate): credit account 6910
FX loss (bank rate < invoice rate): debit account 7910
Difference: (bank_fx_rate - invoice_fx_rate) × original_amount_usd
```

Record as a bank_transaction note and adjust amount_eur on the matched invoice if material.

## 6. Year-end closing checklist / Aastalõpu kontrollnimekiri

1. All bank transactions matched (`SELECT COUNT(*) FROM v_unmatched_bank` → 0 or explained)
2. All sales invoices paid or overdue noted
3. Depreciation entries added for the year
4. Equity check updated: `INSERT OR REPLACE INTO equity_check ...`
5. Run income statement view: `SELECT * FROM v_income_statement WHERE year = '2025';`
6. Cross-check against `year_end_snapshots` if available

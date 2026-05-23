# Parsing Invoices / Arvete Parsimine

How to extract data from PDF invoices and insert it into the database.
Kuidas PDF-arvetelt andmeid eraldada ja andmebaasi sisestada.

## What to extract from a sales invoice / Müügiarve andmeväliad

When you receive a sales invoice you issued (for your records), extract:

| Field | DB column | Notes |
|---|---|---|
| Invoice number | `invoice_number` | e.g. "Arve 5", must be unique |
| Invoice date | `invoice_date` | ISO-8601: YYYY-MM-DD |
| Client name | `customer_name` | Exact legal name |
| Client reg nr | `customer_reg_nr` | NULL for foreign clients without one |
| Client country | `customer_country` | ISO-3166 2-letter: "EE", "GB", "US" |
| Description | `description` | What service/goods were sold |
| Amount (original currency) | `amount_original` | Numeric, no currency symbol |
| Currency | `currency` | "EUR", "USD" etc. |
| FX rate | `fx_rate` | ECB rate on invoice_date; NULL if EUR |
| Amount EUR | `amount_eur` | = amount_original if EUR; = amount_original / fx_rate otherwise |
| Payment due date | `payment_due_date` | |
| Revenue account | `revenue_account` | `6010` if client in EE, `6020` if abroad |

**VAT:** Non-KMKR OÜ: `vat_rate = 0.0`, `vat_amount_eur = '0'` always.

## What to extract from a purchase invoice / Ostuarve andmeväliad

| Field | DB column | Notes |
|---|---|---|
| Supplier name | `supplier_name` | Exact legal name |
| Supplier reg nr | `supplier_reg_nr` | Look up on ariregister.rik.ee if unknown |
| Supplier country | `supplier_country` | "EE" for most local suppliers |
| Supplier's invoice number | `invoice_number` | As shown on the invoice; NULL if receipt only |
| Invoice date | `invoice_date` | Date on the invoice, not payment date |
| Description | `description` | What was bought |
| Amount | `amount_original` + `amount_eur` | Same as sales invoice rules |
| Expense account | `expense_account` | See account guide below |
| Is fixed asset? | `is_fixed_asset` | 1 if capitalizable (usually ≥ 1 000 EUR, useful life ≥ 2 years) |
| Payment date | `paid_date` | When actually paid |
| Paid from | `paid_from_account` | `'business'`, `'personal'`, or `'kassa'` |

## Expense account guide / Kulukontode juhis

| What | Account |
|---|---|
| Mobile phone / internet | 7010 |
| Hosting, domain, SaaS | 7020 |
| Accounting, legal fees | 7030 |
| Office supplies, postage | 7040 |
| Bank fees | 7050 |
| Marketing, ads | 7060 |
| Travel, accommodation | 7070 |
| Other | 7090 |
| Board member fee (gross) | 7400 |
| Social tax | 7410 |
| Depreciation | 7500 |
| IT equipment (capitalized) | 2010 |

## What to extract from a receipt / Tšeki andmeväliad

Receipts (kassatšekk) often lack an invoice number. Extract:
- Supplier name (from receipt header)
- Date
- Total amount
- Description (what was bought)
- Set `invoice_number = NULL`
- If amount ≥ 1 000 EUR and item has multi-year useful life → `is_fixed_asset = 1`

## Registering the source document first / Algdokumendi registreerimine

Before inserting any invoice, always register the file:

```sql
INSERT INTO source_documents (path, sha256, doc_type, parse_status)
VALUES ('invoices/2025/arve5.pdf', '<sha256>', 'sales_invoice', 'parsed');
```

Compute sha256: `shasum -a 256 arve5.pdf`

The sha256 UNIQUE constraint prevents the same file being imported twice.
SHA256 UNIQUE piirang takistab sama faili topeltimportimist.

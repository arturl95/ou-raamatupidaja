# Parsing Bank Statements / Pangaväljavõtete Parsimine

How to import Swedbank CSV exports into the `bank_transactions` table.
Kuidas importida Swedbanki CSV-eksport `bank_transactions` tabelisse.

## Swedbank CSV format / Swedbanki CSV-i vorming

Export from Swedbank Business → Accounts → Download statement → CSV.
Columns in the export:

| CSV column | DB column | Notes |
|---|---|---|
| Kuupäev / Date | `txn_date` | Convert to YYYY-MM-DD |
| Deebet / Kreedit | `direction` | "D" if money left, "C" if money arrived |
| Summa / Amount | `amount` | Always positive; direction is in `direction` |
| Valuuta / Currency | `currency` | "EUR" typically |
| Tehingupartner / Counterparty | `counterparty_name` | |
| Tehingupartneri konto / Counterparty IBAN | `counterparty_iban` | |
| Tehingupartneri pank / Counterparty bank | `counterparty_bank` | |
| Viitenumber / Reference number | `reference_number` | Critical for matching |
| Selgitus / Description | `description` | |
| Arhiveerimistunnus / Archive ID | `archive_id` | Unique per transaction — use for dedup |

## Import SQL pattern / Import SQL muster

For each row in the CSV, construct:

```sql
INSERT OR IGNORE INTO bank_transactions
  (account_iban, txn_date, direction, amount, currency,
   counterparty_name, counterparty_iban, counterparty_bank,
   reference_number, description, archive_id, fee)
VALUES
  ('EE95...', '2025-01-15', 'C', '3000', 'EUR',
   'Klient OÜ', 'EE10...', 'HABAEE2X',
   '12345678', 'Arve 5 tasumine', 'ARCH-2025-001', '0');
```

`INSERT OR IGNORE` is safe because `archive_id` has a UNIQUE constraint — re-importing
the same statement will skip already-loaded rows.

`INSERT OR IGNORE` on ohutu, kuna `archive_id` on UNIQUE — sama väljavõtte uuesti
laadimine jätab olemasolevad read vahele.

## After import: match transactions / Pärast importi: sidumine

Run the unmatched view:
```sql
SELECT id, txn_date, direction, amount, description
FROM v_unmatched_bank
ORDER BY txn_date;
```

For each unmatched credit: find the corresponding sales invoice.
For each unmatched debit: find the purchase invoice or tax payment.

Matching rules:
1. Check `reference_number` first — Estonian invoices use viitenumber for matching.
2. Fall back to `counterparty_name` + `amount` + approximate date.
3. If a debit is an owner transfer (to owner's personal IBAN): this is `kassa` movement
   (account 1001), not a salary or dividend — mark `match_status = 'ignored'` with a note.
4. If genuinely unidentifiable: `match_status = 'manual_review'`, add a `notes` entry.

## Owner transfers / Omaniku ülekanded

Transfers to the owner's personal IBAN are **not salary, not dividend** unless a TSD
or dividend decision document exists. Treat as kassa (cash) movement. Never book as expense
without a corresponding source document. If in doubt: ask the owner what the transfer was for.

Ülekanded omaniku isiklikule kontole ei ole töötasu ega dividend, kui puudub TSD
või dividendiotsuse dokument. Raamata kassana.

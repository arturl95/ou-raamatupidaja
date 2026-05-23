# Validating Against Your Accountant / Raamatupidaja Andmetega Valideerimine

The strongest signal that this tool is working correctly is when its calculated numbers
match a real accountant's year-end figures across 2+ historical years.

Tugevaim signaal, et tööriist töötab õigesti, on kui ta arvutab sama tulemuse
kui reaalne raamatupidaja kahe või enama aasta lõikes.

## Step 1: Load accountant figures / Laadi raamatupidaja numbrid

From your accountant's year-end PDF (bilanss + kasumiaruanne), insert each line:

```sql
INSERT INTO year_end_snapshots
  (fiscal_year, report_type, line_code, line_label, amount_eur)
VALUES
  (2023, 'bilanss', 'A.I', 'Käibevara kokku', '5720.00'),
  (2023, 'bilanss', 'C',   'Omakapital kokku', '110.00'),
  (2023, 'kasumiaruanne', '1', 'Müügitulu', '6000.00'),
  (2023, 'kasumiaruanne', '9', 'Aruandeaasta kasum/kahjum', '1930.00');
  -- add all lines from the accountant's report
```

## Step 2: Calculate the same figures from the DB / Arvuta samad näitajad andmebaasist

```sql
-- Revenue / Müügitulu
SELECT substr(invoice_date,1,4) AS year,
       ROUND(SUM(CAST(amount_eur AS REAL)), 2) AS revenue
FROM sales_invoices
GROUP BY year;

-- Operating expenses (excluding depreciation) / Ärikulud (v.a kulum)
SELECT substr(invoice_date,1,4) AS year,
       ROUND(SUM(CAST(amount_eur AS REAL)), 2) AS opex
FROM purchase_invoices
WHERE is_fixed_asset = 0
GROUP BY year;

-- Depreciation / Kulum
SELECT year, ROUND(SUM(CAST(amount_eur AS REAL)), 2) AS depreciation
FROM depreciation_entries
GROUP BY year;
```

## Step 3: Diff the results / Võrdle tulemusi

```sql
-- Compare calculated revenue to accountant's snapshot
SELECT
  s.fiscal_year,
  s.amount_eur AS accountant_revenue,
  CAST((SELECT SUM(CAST(amount_eur AS REAL))
        FROM sales_invoices
        WHERE substr(invoice_date,1,4) = CAST(s.fiscal_year AS TEXT)
       ) AS TEXT) AS calculated_revenue,
  ROUND(
    CAST(s.amount_eur AS REAL) -
    (SELECT SUM(CAST(amount_eur AS REAL))
     FROM sales_invoices
     WHERE substr(invoice_date,1,4) = CAST(s.fiscal_year AS TEXT)),
    2
  ) AS diff
FROM year_end_snapshots s
WHERE s.report_type = 'kasumiaruanne'
  AND s.line_code = '1'
ORDER BY s.fiscal_year;
```

A `diff` of 0.00 means your DB revenue matches the accountant. Any other value needs
investigation.

Diff 0.00 tähendab, et andmebaasi müügitulu vastab raamatupidajale. Muu väärtus
vajab uurimist.

## Step 4: Interpret differences / Tõlgenda erinevusi

| Difference pattern | Likely cause |
|---|---|
| Revenue off by one invoice amount | That invoice is missing from the DB — find and insert it |
| Revenue off by a small FX amount | FX rate difference on invoice date — check the ECB rate used |
| Expense off by round number (e.g. 200) | A purchase invoice is missing |
| Equity off but P&L matches | Opening balance wrong — check prior year retained earnings |
| Systematic offset every year | Timing difference — check accruals or prepayments |

## The "prototype contract" / Prototüübi leping

This tool earns trust incrementally:
1. Load 2 historical years → diffs must be zero on all key lines (revenue, EBIT, equity).
2. Explain any non-zero diff and resolve it.
3. Only then proceed to use the tool for the current open year.

Selle tööriista usaldusväärsus kasvab järk-järgult. Laadi kaks ajaloolist aastat,
vii kõik diffs nullini, alles siis kasuta avatud aasta jaoks.

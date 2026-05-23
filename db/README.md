# Database / Andmebaas

SQLite general ledger for an Estonian OÜ. The schema covers every document type
a solo-owner, non-VAT-registered micro entity typically generates.

Eesti OÜ pearaamat SQLite-andmebaasis. Skeem katab kõiki dokumendiliike,
mida väikeettevõtja (üks omanik, käibemaksukohuslaseks mitteolenud) tavaliselt genereerib.

## Quick start / Kiire alustamine

```bash
sqlite3 my_ou.db < schema.sql
sqlite3 my_ou.db < seed_chart_of_accounts.sql
# Optionally load the Demo OÜ example data:
sqlite3 my_ou.db < seed_example_data.sql
```

Verify / Kontroll:
```bash
sqlite3 my_ou.db ".tables"
sqlite3 my_ou.db "SELECT code, name_en FROM chart_of_accounts ORDER BY code;"
```

## Files / Failid

| File | Purpose |
|---|---|
| `schema.sql` | All table and view DDL |
| `seed_chart_of_accounts.sql` | RTJ-compliant Estonian chart of accounts |
| `seed_example_data.sql` | Fictional "Demo OÜ" — 3 fiscal years for testing |

## Design decisions / Disainiotsused

### TEXT for money / TEXT rahasummadele
SQLite has no real DECIMAL type. `REAL` is IEEE-754 float — `0.1 + 0.2 != 0.3`.
All amounts are stored as TEXT (e.g. `"3000.00"`) and cast only at query time.
CHECK constraints block obviously malformed entries.

SQLite-l puudub päris DECIMAL tüüp. REAL on IEEE-754 float. Summad hoitakse TEXT-ina
ja teisendatakse ainult arvutuste hetkel.

### No fallbacks
Every amount field is `NOT NULL`. A missing amount is an invalid entry — it must fail loudly,
not silently produce a zero.

Iga summaväli on NOT NULL. Puuduv summa = vigane sisestus — peab valjult kukkuma.

### source_documents as anchor
Every invoice and bank transaction links to a `source_documents` row via FK.
An agent must register the raw file before posting the entry.

Iga arve ja pangatehingut on seotud `source_documents` reaga FK kaudu.

### year_end_snapshots as validation oracle
Load your accountant's year-end figures here, then compare against the agent's calculated
P&L and balance. Agreement across 2+ historical years = validated.

Laadi siia oma raamatupidaja lõpuaruande numbrid, seejärel võrdle agendi arvutustega.
Vastavus 2+ aastaga = valideeritud.

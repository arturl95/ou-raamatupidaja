-- Estonian OÜ general ledger — SQLite schema
-- Eesti OÜ pearaamat — SQLite skeem
--
-- Conventions / Konventsioonid:
--   * All monetary amounts in EUR as TEXT (SQLite has no real DECIMAL — see CHECK regex).
--     Kõik rahasummad EUR-ides TEXT-ina (SQLite-l pole päris DECIMAL — vt CHECK regex).
--   * Original currency stored separately for FX reconstruction.
--     Originaalvaluuta hoitakse eraldi väljadel kursivahe rekonstrueerimiseks.
--   * All dates ISO-8601 (YYYY-MM-DD).
--     Kõik kuupäevad ISO-8601 (YYYY-MM-DD).
--   * Account codes follow RTJ standard structure:
--     1xxx = current assets (käibevara), 2xxx = fixed assets (põhivara),
--     3xxx = current liabilities (lühiajalised kohustised),
--     4xxx = long-term liabilities (pikaajalised kohustised),
--     5xxx = equity (omakapital), 6xxx = revenue (tulud), 7xxx = expenses (kulud).
--   * "No fallbacks" — all amount fields NOT NULL. Empty amount = invalid entry, must fail loudly.
--     "No fallbacks" — kõik amount-väljad NOT NULL. Tühi summa = vigane andmesisestus.
--   * source_pdf_path is relative to your project root.
--     source_pdf_path on suhteline projekti juurkaustast.

PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

-- ============================================================================
-- KONTOPLAAN (chart of accounts)
-- Chart of accounts
-- ============================================================================
CREATE TABLE chart_of_accounts (
    code        TEXT PRIMARY KEY,                 -- nt "1010", "5210" / e.g. "1010", "5210"
    name_et     TEXT NOT NULL,
    name_en     TEXT,
    category    TEXT NOT NULL CHECK (category IN (
                    'käibevara', 'põhivara',
                    'lühiajalised_kohustised', 'pikaajalised_kohustised',
                    'omakapital',
                    'müügitulu', 'muud_äritulud', 'finantstulud',
                    'kaubad_teenused', 'tööjõukulud', 'amortisatsioon',
                    'muud_ärikulud', 'finantskulud', 'tulumaks'
                )),
    is_active   INTEGER NOT NULL DEFAULT 1
);

-- ============================================================================
-- ALUSDOKUMENDID (source documents — algdokumendid RPS §7 mõttes)
-- Source documents in the sense of RPS §7 (Raamatupidamise seadus)
-- ============================================================================
CREATE TABLE source_documents (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    path                TEXT NOT NULL UNIQUE,     -- suhteline projekti juurkaustast / relative to your project root
    sha256              TEXT NOT NULL UNIQUE,     -- duplikaatide tuvastus / duplicate detection
    doc_type            TEXT NOT NULL CHECK (doc_type IN (
                            'sales_invoice', 'purchase_invoice', 'bank_statement',
                            'tsd_declaration', 'tax_receipt', 'year_end_report',
                            'contract', 'other'
                        )),
    parse_status        TEXT NOT NULL DEFAULT 'pending' CHECK (parse_status IN (
                            'pending', 'parsed', 'skipped', 'manual_review', 'error'
                        )),
    parse_error         TEXT,
    parsed_at           TEXT,                     -- ISO-8601 timestamp
    notes               TEXT
);
CREATE INDEX idx_source_docs_status ON source_documents(parse_status);
CREATE INDEX idx_source_docs_type   ON source_documents(doc_type);

-- ============================================================================
-- MÜÜGIARVED (sales invoices — meie poolt välja antud)
-- Sales invoices issued by your company
-- ============================================================================
CREATE TABLE sales_invoices (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    invoice_number      TEXT NOT NULL UNIQUE,     -- "Arve 1", "Invoice 37" jne / e.g. "Arve 1", "Invoice 37"
    invoice_date        TEXT NOT NULL,            -- ISO-8601
    customer_name       TEXT NOT NULL,
    customer_reg_nr     TEXT,
    customer_country    TEXT NOT NULL DEFAULT 'EE',
    description         TEXT,

    -- Summad / Amounts
    amount_original     TEXT NOT NULL,
    currency            TEXT NOT NULL DEFAULT 'EUR' CHECK (length(currency) = 3),
    fx_rate             TEXT,                     -- EKP päevakurss arve kuupäeva seisuga (NULL kui EUR) / ECB rate on invoice date (NULL if EUR)
    amount_eur          TEXT NOT NULL,            -- arvutatud / sama mis amount_original kui EUR / computed; equals amount_original if EUR

    -- KM (kui OÜ pole KMKR-kohuslane — alati 0) / VAT (if OÜ is not VAT-registered — always 0)
    vat_rate            REAL NOT NULL DEFAULT 0.0,
    vat_amount_eur      TEXT NOT NULL DEFAULT '0',

    -- Makseseire / Payment tracking
    payment_due_date    TEXT,
    paid_date           TEXT,                     -- NULL = maksmata / NULL = unpaid
    paid_bank_txn_id    INTEGER REFERENCES bank_transactions(id),

    -- Kontoplaani jaotus / Account assignment
    revenue_account     TEXT NOT NULL REFERENCES chart_of_accounts(code),  -- nt "6011" müügitulu teenused / e.g. "6011" service revenue

    source_document_id  INTEGER REFERENCES source_documents(id),
    notes               TEXT,
    created_at          TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX idx_sales_date     ON sales_invoices(invoice_date);
CREATE INDEX idx_sales_customer ON sales_invoices(customer_name);
CREATE INDEX idx_sales_year     ON sales_invoices(substr(invoice_date, 1, 4));

-- ============================================================================
-- OSTUARVED (purchase invoices — meile esitatud kuluarved)
-- Purchase invoices (expense receipts presented to your company)
-- ============================================================================
CREATE TABLE purchase_invoices (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    supplier_name       TEXT NOT NULL,            -- "Elisa Eesti AS", "ArvutiTark", "Fiverr" jne
    supplier_reg_nr     TEXT,
    supplier_country    TEXT NOT NULL DEFAULT 'EE',
    invoice_number      TEXT,                     -- tarnija arve number; NULL kui ainult tšekk / supplier invoice nr; NULL if receipt only
    invoice_date        TEXT NOT NULL,
    description         TEXT NOT NULL,            -- "Mobiiltelefoni teenus mai 2021", "Asus Vivobook" jne

    -- Summad / Amounts
    amount_original     TEXT NOT NULL,
    currency            TEXT NOT NULL DEFAULT 'EUR' CHECK (length(currency) = 3),
    fx_rate             TEXT,
    amount_eur          TEXT NOT NULL,

    -- KM (non-KMKR — sisendkäibemaksu mahaarvamise õigust pole, kogu summa = kulu)
    -- VAT (non-VAT-registered — no input VAT deduction right, full amount = expense)
    vat_rate            REAL NOT NULL DEFAULT 0.0,
    vat_amount_eur      TEXT NOT NULL DEFAULT '0',

    -- Klassifikatsioon / Classification
    expense_account     TEXT NOT NULL REFERENCES chart_of_accounts(code),  -- nt "5210" sideteenused / e.g. "5210" telecom
    is_fixed_asset      INTEGER NOT NULL DEFAULT 0 CHECK (is_fixed_asset IN (0,1)),
    fixed_asset_id      INTEGER REFERENCES fixed_assets(id),

    -- Makseseire / Payment tracking
    paid_date           TEXT,
    paid_from_account   TEXT CHECK (paid_from_account IN ('business', 'personal', 'kassa', NULL)),
    paid_bank_txn_id    INTEGER REFERENCES bank_transactions(id),

    source_document_id  INTEGER REFERENCES source_documents(id),
    notes               TEXT,
    created_at          TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX idx_purchase_date     ON purchase_invoices(invoice_date);
CREATE INDEX idx_purchase_supplier ON purchase_invoices(supplier_name);
CREATE INDEX idx_purchase_year     ON purchase_invoices(substr(invoice_date, 1, 4));

-- ============================================================================
-- PANGATEHINGUD (bank transactions — EUR ja muud kontod)
-- Bank transactions — EUR and other accounts
-- ============================================================================
CREATE TABLE bank_transactions (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    account_iban        TEXT NOT NULL,            -- teie ärikonto IBAN / your business account IBAN
    txn_date            TEXT NOT NULL,            -- ISO-8601
    direction           TEXT NOT NULL CHECK (direction IN ('D', 'C')),  -- Deebet (välja) / Kreedit (sisse) — Debit (out) / Credit (in)
    amount              TEXT NOT NULL,            -- alati positiivne; D vs C eristab suuna / always positive; D vs C sets direction
    currency            TEXT NOT NULL CHECK (length(currency) = 3),
    counterparty_name   TEXT,
    counterparty_iban   TEXT,
    counterparty_bank   TEXT,
    reference_number    TEXT,                     -- viitenumber / reference number
    description         TEXT,                     -- "Selgitus" / description field from bank export
    archive_id          TEXT UNIQUE,              -- "Arhiveerimistunnus" — globaalne unikaalne tehingu ID / globally unique transaction ID
    fee                 TEXT NOT NULL DEFAULT '0',

    -- Sidumine / Matching
    matched_sales_id    INTEGER REFERENCES sales_invoices(id),
    matched_purchase_id INTEGER REFERENCES purchase_invoices(id),
    matched_tax_id      INTEGER REFERENCES tax_payments(id),
    match_status        TEXT NOT NULL DEFAULT 'unmatched' CHECK (match_status IN (
                            'unmatched', 'matched', 'split', 'ignored'
                        )),

    source_document_id  INTEGER REFERENCES source_documents(id),
    notes               TEXT
);
CREATE INDEX idx_bank_date    ON bank_transactions(txn_date);
CREATE INDEX idx_bank_account ON bank_transactions(account_iban);
CREATE INDEX idx_bank_match   ON bank_transactions(match_status);

-- ============================================================================
-- TÖÖTASU / TSD (payroll declarations)
-- Payroll / TSD declarations
-- ============================================================================
-- Ainult mõned perioodid (nt juhatuse liikme tasu, dividendid) — vt oma TSD ajalugu
-- Only relevant periods (e.g. board member fee, dividends) — see your TSD history
CREATE TABLE payroll (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    period                  TEXT NOT NULL,        -- "2021-05" (kuu, mille eest) / "2021-05" (month it covers)
    payment_type            TEXT NOT NULL CHECK (payment_type IN (
                                'juhatuse_liikme_tasu', 'töötasu', 'dividend', 'erisoodustus'
                            )),
    recipient_name          TEXT NOT NULL,
    recipient_id_code       TEXT,                 -- isikukood / personal ID code

    gross_amount            TEXT NOT NULL,
    income_tax              TEXT NOT NULL DEFAULT '0',
    social_tax              TEXT NOT NULL DEFAULT '0',  -- 33% bruto pealt; dividendil 0 / 33% of gross; 0 for dividends
    unemployment_employee   TEXT NOT NULL DEFAULT '0',  -- juhatuse tasul 0 / 0 for board member fee
    unemployment_employer   TEXT NOT NULL DEFAULT '0',  -- juhatuse tasul 0 / 0 for board member fee
    pension_2_pillar        TEXT NOT NULL DEFAULT '0',  -- juhatuse tasul 0 / 0 for board member fee
    net_amount              TEXT NOT NULL,

    -- TSD esitamine / TSD filing
    tsd_filed_date          TEXT,
    tsd_paid_date           TEXT,
    tsd_total_to_emta       TEXT NOT NULL,        -- tulumaks + sotsiaalmaks + töötukassa (kõik EMTA-le) / income tax + social tax + unemployment (all to EMTA)

    source_document_id      INTEGER REFERENCES source_documents(id),
    notes                   TEXT
);
CREATE INDEX idx_payroll_period ON payroll(period);

-- ============================================================================
-- MAKSUMAKSED (tax payments to EMTA)
-- Tax payments to EMTA (Estonian Tax and Customs Board)
-- ============================================================================
CREATE TABLE tax_payments (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    payment_date        TEXT NOT NULL,
    amount_eur          TEXT NOT NULL,
    payment_type        TEXT NOT NULL CHECK (payment_type IN (
                            'TSD_tulumaks', 'TSD_sotsiaalmaks', 'TSD_töötukassa',
                            'TSD_kogusumma', 'dividend_tulumaks', 'käibemaks',
                            'intress_viivis', 'muu'
                        )),
    period              TEXT,                     -- mis perioodi eest, nt "2021-05" / which period, e.g. "2021-05"
    reference_number    TEXT NOT NULL,            -- EMTA viitenumber / EMTA reference number
    emta_iban           TEXT NOT NULL DEFAULT 'EE522200221013264447',
    payroll_id          INTEGER REFERENCES payroll(id),
    bank_txn_id         INTEGER REFERENCES bank_transactions(id),
    notes               TEXT
);
CREATE INDEX idx_tax_date ON tax_payments(payment_date);

-- ============================================================================
-- PÕHIVARA (fixed assets — RTJ 5, amortisatsioon)
-- Fixed assets — RTJ 5, depreciation
-- ============================================================================
-- Kapitaliseeritavuse piir: TBD (vaikimisi 1000 EUR; väiksem → kulu kohe)
-- Capitalisation threshold: TBD (default 1000 EUR; below → expense immediately)
CREATE TABLE fixed_assets (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    name                    TEXT NOT NULL,
    category                TEXT NOT NULL CHECK (category IN (
                                'IT_seadmed', 'mööbel', 'transport', 'muu'
                            )),
    purchase_date           TEXT NOT NULL,
    acquisition_cost_eur    TEXT NOT NULL,
    useful_life_years       INTEGER NOT NULL,     -- nt 3 arvutid, 5 mööbel / e.g. 3 for computers, 5 for furniture
    depreciation_method     TEXT NOT NULL DEFAULT 'lineaarne' CHECK (depreciation_method IN (
                                'lineaarne', 'kasutusele_orienteeritud'
                            )),
    residual_value_eur      TEXT NOT NULL DEFAULT '0',
    disposed_date           TEXT,
    disposal_value_eur      TEXT,
    purchase_invoice_id     INTEGER REFERENCES purchase_invoices(id),
    notes                   TEXT
);

-- Iga-aastane amortisatsioon / Annual depreciation entries
CREATE TABLE depreciation_entries (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    fixed_asset_id      INTEGER NOT NULL REFERENCES fixed_assets(id),
    year                INTEGER NOT NULL,
    amount_eur          TEXT NOT NULL,
    accumulated_eur     TEXT NOT NULL,            -- kumulatiivne pärast seda aastat / cumulative after this year
    UNIQUE(fixed_asset_id, year)
);

-- ============================================================================
-- AASTAARUANDED — raamatupidaja "ground truth" snapshotid
-- Year-end snapshots — accountant "ground truth" for validation
-- ============================================================================
-- Iga rida = üks rida bilansist/kasumiaruandest selle aasta lõpu seisuga.
-- Each row = one line from the balance sheet or income statement at year-end.
-- Kasutame neid → võrdleme oma arvutatud numbritega → tuvastame erinevused.
-- Use these to compare against computed figures and detect discrepancies.
CREATE TABLE year_end_snapshots (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    fiscal_year         INTEGER NOT NULL,
    report_type         TEXT NOT NULL CHECK (report_type IN (
                            'bilanss', 'kasumiaruanne', 'rahavoogude_aruanne',
                            'omakapitali_muutused', 'lisad'
                        )),
    line_code           TEXT NOT NULL,            -- nt "1.1.1" RPS lisa-1 rea kood VÕI XBRL element / e.g. "1.1.1" RPS annex-1 line code OR XBRL element
    line_label          TEXT NOT NULL,            -- "Raha", "Müügitulu", "Aruandeaasta kasum/kahjum"
    amount_eur          TEXT NOT NULL,
    source_document_id  INTEGER REFERENCES source_documents(id),
    UNIQUE(fiscal_year, report_type, line_code)
);
CREATE INDEX idx_yes_year ON year_end_snapshots(fiscal_year);

-- ============================================================================
-- OMAKAPITALI KONTROLL (ÄS §176)
-- Equity compliance check (Commercial Code §176)
-- ============================================================================
-- Iga aasta lõpu seisuga — kas omakapital >= ½ osakapitalist?
-- Per year-end: is equity >= ½ of share capital?
CREATE TABLE equity_check (
    fiscal_year             INTEGER PRIMARY KEY,
    share_capital_eur       TEXT NOT NULL,        -- OÜ osakapital / share capital of your OÜ
    required_minimum_eur    TEXT NOT NULL,        -- ½ osakapitalist VÕI miinimum (ÄS §176) / ½ of share capital OR minimum per ÄS §176
    actual_equity_eur       TEXT NOT NULL,        -- bilansi "Omakapital kokku" rida / balance sheet "Total equity" line
    is_compliant            INTEGER NOT NULL CHECK (is_compliant IN (0, 1)),
    shortfall_eur           TEXT,                 -- kui mittevastav, kui palju puudu / if non-compliant, how much is missing
    notes                   TEXT
);

-- ============================================================================
-- DIVIDENDID (eraldi tabel — TSD Lisa 7 jälgimiseks)
-- Dividends (separate table — for tracking TSD Annex 7)
-- ============================================================================
CREATE TABLE dividends (
    id                          INTEGER PRIMARY KEY AUTOINCREMENT,
    declaration_date            TEXT NOT NULL,    -- otsuse kuupäev / decision date
    fiscal_year_distributed     INTEGER NOT NULL, -- mis aasta kasumist / from which year's profit
    recipient_name              TEXT NOT NULL,
    recipient_id_code           TEXT,
    gross_amount_eur            TEXT NOT NULL,    -- brutodividend / gross dividend amount
    tax_rate_applied            TEXT NOT NULL,    -- "20/80", "22/78", "14/86"
    cit_amount_eur              TEXT NOT NULL,    -- ettevõtte tulumaks / corporate income tax
    withholding_tax_eur         TEXT NOT NULL DEFAULT '0',  -- 7% kui 14/86 rakendati / 7% if 14/86 rate applied
    payout_bank_txn_id          INTEGER REFERENCES bank_transactions(id),
    cit_payment_id              INTEGER REFERENCES tax_payments(id),
    notes                       TEXT
);

-- ============================================================================
-- VAATED — kiired raportid
-- Views — quick reports
-- ============================================================================

-- Kasumiaruanne arvutus aasta kaupa (skeem 1)
-- Income statement computation by year (scheme 1)
CREATE VIEW v_income_statement AS
SELECT
    substr(invoice_date, 1, 4) AS year,
    'müügitulu' AS row_type,
    SUM(CAST(amount_eur AS REAL)) AS amount
FROM sales_invoices
GROUP BY substr(invoice_date, 1, 4)
UNION ALL
SELECT
    substr(invoice_date, 1, 4) AS year,
    'kulud' AS row_type,
    -SUM(CAST(amount_eur AS REAL)) AS amount
FROM purchase_invoices
WHERE is_fixed_asset = 0
GROUP BY substr(invoice_date, 1, 4)
UNION ALL
SELECT
    CAST(year AS TEXT) AS year,
    'amortisatsioon' AS row_type,
    -SUM(CAST(amount_eur AS REAL)) AS amount
FROM depreciation_entries
GROUP BY year;

-- Pangaseis perioodi lõpus
-- Bank balance at end of period
CREATE VIEW v_bank_balance AS
SELECT
    account_iban,
    currency,
    SUM(CASE WHEN direction = 'C' THEN CAST(amount AS REAL) ELSE -CAST(amount AS REAL) END) AS balance
FROM bank_transactions
GROUP BY account_iban, currency;

-- Sidumata pangatehingud — vaja käsitsi siduda arve/maksuga
-- Unmatched bank transactions — need manual matching to invoice/payment
CREATE VIEW v_unmatched_bank AS
SELECT * FROM bank_transactions WHERE match_status = 'unmatched' ORDER BY txn_date;

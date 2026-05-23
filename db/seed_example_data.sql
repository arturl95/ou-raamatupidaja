-- Demo OÜ — example data for 3 fiscal years (2022, 2023, 2024)
-- Demo OÜ — näidisandmed kolme majandusaasta kohta (2022, 2023, 2024)
--
-- This data is entirely fictional. It demonstrates every table in the schema
-- and intentionally produces a §176 equity shortfall in 2023 so agents can
-- practice detecting and explaining it.
-- Andmed on täielikult väljamõeldud. Katavad kõik skeema tabelid ja tekitavad
-- tahtlikult 2023. aastal §176 omakapitali puudujäägi.
--
-- Load after schema.sql and seed_chart_of_accounts.sql.
-- Laadi pärast schema.sql-i ja seed_chart_of_accounts.sql-i.

PRAGMA foreign_keys = ON;

-- ============================================================
-- SOURCE DOCUMENTS (minimal stubs so FK constraints are met)
-- ALGDOKUMENDID (minimaalsed, et FK-piirangud oleksid täidetud)
-- ============================================================
INSERT INTO source_documents (id, path, sha256, doc_type, parse_status) VALUES
(1,  'demo/arve1.pdf',    'aa01', 'sales_invoice',    'parsed'),
(2,  'demo/arve2.pdf',    'aa02', 'sales_invoice',    'parsed'),
(3,  'demo/arve3.pdf',    'aa03', 'sales_invoice',    'parsed'),
(4,  'demo/arve4.pdf',    'aa04', 'sales_invoice',    'parsed'),
(5,  'demo/arve5.pdf',    'aa05', 'sales_invoice',    'parsed'),
(6,  'demo/arve6.pdf',    'aa06', 'sales_invoice',    'parsed'),
(7,  'demo/arve7.pdf',    'aa07', 'sales_invoice',    'parsed'),
(8,  'demo/arve8.pdf',    'aa08', 'sales_invoice',    'parsed'),
(9,  'demo/arve9.pdf',    'aa09', 'sales_invoice',    'parsed'),
(10, 'demo/laptop.pdf',   'aa10', 'purchase_invoice', 'parsed'),
(11, 'demo/phone2022.pdf','aa11', 'purchase_invoice', 'parsed'),
(12, 'demo/phone2023.pdf','aa12', 'purchase_invoice', 'parsed'),
(13, 'demo/phone2024.pdf','aa13', 'purchase_invoice', 'parsed'),
(14, 'demo/host2022.pdf', 'aa14', 'purchase_invoice', 'parsed'),
(15, 'demo/host2023.pdf', 'aa15', 'purchase_invoice', 'parsed'),
(16, 'demo/host2024.pdf', 'aa16', 'purchase_invoice', 'parsed'),
(17, 'demo/rmt2022.pdf',  'aa17', 'purchase_invoice', 'parsed'),
(18, 'demo/rmt2023.pdf',  'aa18', 'purchase_invoice', 'parsed'),
(19, 'demo/rmt2024.pdf',  'aa19', 'purchase_invoice', 'parsed');

-- ============================================================
-- FIXED ASSETS / PÕHIVARA
-- Laptop acquired 2022-01-10, 1 200 EUR, 3-year straight-line
-- Arvuti soetatud 2022-01-10, 1 200 EUR, 3 aasta lineaarne kulum
--
-- NB: purchase_invoice_id left NULL here to avoid a circular FK deadlock
-- (fixed_assets → purchase_invoices → fixed_assets).  It is patched below
-- after the laptop purchase invoice (id=1) has been inserted.
-- ============================================================
INSERT INTO fixed_assets
  (id, name, category, purchase_date, acquisition_cost_eur,
   useful_life_years, depreciation_method, residual_value_eur, purchase_invoice_id)
VALUES
  (1, 'Laptop (Demo OÜ)', 'IT_seadmed', '2022-01-10', '1200', 3, 'lineaarne', '0', NULL);

-- ============================================================
-- 2022 PURCHASE INVOICES / OSTUARVED 2022
-- (inserted before depreciation_entries so fixed_asset_id=1 reference is valid)
-- ============================================================

-- Laptop (capitalized — expense_account = 2010, is_fixed_asset = 1)
INSERT INTO purchase_invoices
  (id, supplier_name, supplier_reg_nr, supplier_country, invoice_number,
   invoice_date, description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, expense_account, is_fixed_asset, fixed_asset_id,
   paid_date, paid_from_account, source_document_id)
VALUES
(1, 'ArvutiTark OÜ','10000004','EE','AT-2022-001',
   '2022-01-10','Laptop Dell Latitude 5530','1200','EUR','1200',
   0.0,'0','2010',1,1,'2022-01-10','business',10);

-- Patch the circular FK now that purchase invoice id=1 exists
UPDATE fixed_assets SET purchase_invoice_id = 1 WHERE id = 1;

-- Phone/internet 2022
INSERT INTO purchase_invoices
  (id, supplier_name, supplier_reg_nr, supplier_country, invoice_number,
   invoice_date, description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, expense_account, is_fixed_asset,
   paid_date, paid_from_account, source_document_id)
VALUES
(2, 'Elisa Eesti AS','10178070','EE','ELISA-2022',
   '2022-12-31','Mobile & internet Jan–Dec 2022 (12 × 50 EUR)','600','EUR','600',
   0.0,'0','7010',0,'2022-12-31','business',11);

-- Hosting 2022
INSERT INTO purchase_invoices
  (id, supplier_name, supplier_reg_nr, supplier_country, invoice_number,
   invoice_date, description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, expense_account, is_fixed_asset,
   paid_date, paid_from_account, source_document_id)
VALUES
(3, 'Hosting OÜ','10000002','EE','HOST-2022',
   '2022-02-01','Domain + hosting 2022','120','EUR','120',
   0.0,'0','7020',0,'2022-02-01','business',14);

-- Accounting fee 2022
INSERT INTO purchase_invoices
  (id, supplier_name, supplier_reg_nr, supplier_country, invoice_number,
   invoice_date, description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, expense_account, is_fixed_asset,
   paid_date, paid_from_account, source_document_id)
VALUES
(4, 'Raamat OÜ','10000003','EE','RMT-2022',
   '2022-06-15','Raamatupidamisteenus 2022','200','EUR','200',
   0.0,'0','7030',0,'2022-06-15','business',17);

-- ============================================================
-- DEPRECIATION ENTRIES / AMORTISATSIOONIKIRJED
-- Laptop acquired 2022-01-10, 1 200 EUR, 3-year straight-line = 400 EUR/year
-- ============================================================
INSERT INTO depreciation_entries (fixed_asset_id, year, amount_eur, accumulated_eur) VALUES
  (1, 2022, '400', '400'),
  (1, 2023, '400', '800'),
  (1, 2024, '400', '1200');

-- ============================================================
-- 2022 SALES INVOICES / MÜÜGIARVED 2022
-- ============================================================
INSERT INTO sales_invoices
  (id, invoice_number, invoice_date, customer_name, customer_reg_nr, customer_country,
   description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, payment_due_date, paid_date,
   revenue_account, source_document_id)
VALUES
(1,'Arve 1','2022-03-15','Klient OÜ','10000001','EE',
   'Consulting services Q1 2022','3000','EUR','3000',
   0.0,'0','2022-04-14','2022-03-22','6010',1),
(2,'Arve 2','2022-07-01','Klient OÜ','10000001','EE',
   'Consulting services Q2/Q3 2022','3000','EUR','3000',
   0.0,'0','2022-07-31','2022-07-08','6010',2),
(3,'Arve 3','2022-11-01','Foreign Client Ltd',NULL,'GB',
   'Development services Nov 2022','2000','EUR','2000',
   0.0,'0','2022-12-01','2022-11-10','6020',3);

-- ============================================================
-- 2022 BANK TRANSACTIONS / PANGATEHINGUD 2022
-- ============================================================
INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, counterparty_iban, description, archive_id,
   matched_sales_id, match_status)
VALUES
(1,'EE952200221099999999','2022-03-22','C','3000','EUR',
   'Klient OÜ','EE101000000001','Arve 1 tasumine','DEMO-2022-001',1,'matched'),
(2,'EE952200221099999999','2022-07-08','C','3000','EUR',
   'Klient OÜ','EE101000000001','Arve 2 tasumine','DEMO-2022-002',2,'matched'),
(3,'EE952200221099999999','2022-11-10','C','2000','EUR',
   'Foreign Client Ltd',NULL,'Invoice 3 payment','DEMO-2022-003',3,'matched');

INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, description, archive_id,
   matched_purchase_id, match_status)
VALUES
(4,'EE952200221099999999','2022-01-10','D','1200','EUR',
   'ArvutiTark OÜ','Laptop Dell','DEMO-2022-004',1,'matched'),
(5,'EE952200221099999999','2022-12-31','D','600','EUR',
   'Elisa Eesti AS','Mobiilarve 2022','DEMO-2022-005',2,'matched'),
(6,'EE952200221099999999','2022-02-01','D','120','EUR',
   'Hosting OÜ','Domeen + hosting 2022','DEMO-2022-006',3,'matched'),
(7,'EE952200221099999999','2022-06-15','D','200','EUR',
   'Raamat OÜ','Raamatupidamine 2022','DEMO-2022-007',4,'matched');

-- ============================================================
-- 2023 SALES INVOICES / MÜÜGIARVED 2023
-- ============================================================
INSERT INTO sales_invoices
  (id, invoice_number, invoice_date, customer_name, customer_reg_nr, customer_country,
   description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, payment_due_date, paid_date,
   revenue_account, source_document_id)
VALUES
(4,'Arve 4','2023-04-01','Klient OÜ','10000001','EE',
   'Consulting services Q1/Q2 2023','3000','EUR','3000',
   0.0,'0','2023-05-01','2023-04-07','6010',4),
(5,'Arve 5','2023-09-15','Foreign Client Ltd',NULL,'GB',
   'Development services Sep 2023','3000','EUR','3000',
   0.0,'0','2023-10-15','2023-09-22','6020',5);

-- ============================================================
-- 2023 PURCHASE INVOICES / OSTUARVED 2023
-- ============================================================
INSERT INTO purchase_invoices
  (id, supplier_name, supplier_reg_nr, supplier_country, invoice_number,
   invoice_date, description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, expense_account, is_fixed_asset,
   paid_date, paid_from_account, source_document_id)
VALUES
(5,'Elisa Eesti AS','10178070','EE','ELISA-2023',
   '2023-12-31','Mobile & internet Jan–Dec 2023 (12 × 50 EUR)','600','EUR','600',
   0.0,'0','7010',0,'2023-12-31','business',12),
(6,'Hosting OÜ','10000002','EE','HOST-2023',
   '2023-02-01','Domain + hosting 2023','120','EUR','120',
   0.0,'0','7020',0,'2023-02-01','business',15),
(7,'Raamat OÜ','10000003','EE','RMT-2023',
   '2023-06-20','Raamatupidamisteenus 2023','200','EUR','200',
   0.0,'0','7030',0,'2023-06-20','business',18);

-- ============================================================
-- 2023 DIVIDEND + TAX
-- Gross 11 000 EUR declared 2023-10-01
-- CIT: 11 000 × 20/80 = 2 750 EUR (TuMS §50 lg 1, rate 20/80 still in 2023)
-- Jaotatud kasum 11 000 EUR, otsus 2023-10-01
-- Tulumaks: 11 000 × 20/80 = 2 750 EUR
-- ============================================================
INSERT INTO payroll
  (id, period, payment_type, recipient_name, recipient_id_code,
   gross_amount, income_tax, social_tax, unemployment_employee,
   unemployment_employer, pension_2_pillar, net_amount,
   tsd_filed_date, tsd_paid_date, tsd_total_to_emta)
VALUES
(1,'2023-10','dividend','Mari Mägi','38001010000',
   '11000','0','0','0','0','0','8250',
   '2023-11-10','2023-11-10','2750');

INSERT INTO dividends
  (declaration_date, fiscal_year_distributed, recipient_name, recipient_id_code,
   gross_amount_eur, tax_rate_applied, cit_amount_eur, withholding_tax_eur)
VALUES
  ('2023-10-01',2022,'Mari Mägi','38001010000',
   '11000','20/80','2750','0');

INSERT INTO tax_payments
  (payment_date, amount_eur, payment_type, period,
   reference_number, emta_iban)
VALUES
  ('2023-11-10','2750','dividend_tulumaks','2023-10',
   '10000000001','EE522200221013264447');

-- ============================================================
-- 2023 BANK TRANSACTIONS / PANGATEHINGUD 2023
-- ============================================================
INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, counterparty_iban, description, archive_id,
   matched_sales_id, match_status)
VALUES
(8,'EE952200221099999999','2023-04-07','C','3000','EUR',
   'Klient OÜ','EE101000000001','Arve 4 tasumine','DEMO-2023-001',4,'matched'),
(9,'EE952200221099999999','2023-09-22','C','3000','EUR',
   'Foreign Client Ltd',NULL,'Invoice 5 payment','DEMO-2023-002',5,'matched');

INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, description, archive_id,
   matched_purchase_id, match_status)
VALUES
(10,'EE952200221099999999','2023-12-31','D','600','EUR',
    'Elisa Eesti AS','Mobiilarve 2023','DEMO-2023-003',5,'matched'),
(11,'EE952200221099999999','2023-02-01','D','120','EUR',
    'Hosting OÜ','Domeen + hosting 2023','DEMO-2023-004',6,'matched'),
(12,'EE952200221099999999','2023-06-20','D','200','EUR',
    'Raamat OÜ','Raamatupidamine 2023','DEMO-2023-005',7,'matched');

-- Dividend payout to owner / Dividendi väljamakse omanikule
INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, description, archive_id, match_status)
VALUES
(13,'EE952200221099999999','2023-10-08','D','8250','EUR',
    'Mari Mägi','Dividend 2023','DEMO-2023-006','matched');

-- CIT payment to EMTA / Tulumaks dividendilt EMTA-le
INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, counterparty_iban, description, archive_id,
   matched_tax_id, match_status)
VALUES
(14,'EE952200221099999999','2023-11-10','D','2750','EUR',
    'EMTA','EE522200221013264447','Tulumaks dividendilt 2023','DEMO-2023-007',1,'matched');

-- ============================================================
-- 2024 SALES INVOICES / MÜÜGIARVED 2024
-- ============================================================
INSERT INTO sales_invoices
  (id, invoice_number, invoice_date, customer_name, customer_reg_nr, customer_country,
   description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, payment_due_date, paid_date,
   revenue_account, source_document_id)
VALUES
(6,'Arve 6','2024-02-01','Klient OÜ','10000001','EE',
   'Consulting Jan–Feb 2024','2500','EUR','2500',
   0.0,'0','2024-03-02','2024-02-08','6010',6),
(7,'Arve 7','2024-05-15','Klient OÜ','10000001','EE',
   'Consulting May 2024','2500','EUR','2500',
   0.0,'0','2024-06-14','2024-05-22','6010',7),
(8,'Arve 8','2024-09-01','Foreign Client Ltd',NULL,'GB',
   'Development services Q3 2024','2500','EUR','2500',
   0.0,'0','2024-10-01','2024-09-08','6020',8),
(9,'Arve 9','2024-12-01','Klient OÜ','10000001','EE',
   'Consulting Nov–Dec 2024','2500','EUR','2500',
   0.0,'0','2024-12-31','2024-12-10','6010',9);

-- ============================================================
-- 2024 PURCHASE INVOICES / OSTUARVED 2024
-- ============================================================
INSERT INTO purchase_invoices
  (id, supplier_name, supplier_reg_nr, supplier_country, invoice_number,
   invoice_date, description, amount_original, currency, amount_eur,
   vat_rate, vat_amount_eur, expense_account, is_fixed_asset,
   paid_date, paid_from_account, source_document_id)
VALUES
(8,'Elisa Eesti AS','10178070','EE','ELISA-2024',
   '2024-12-31','Mobile & internet Jan–Dec 2024 (12 × 50 EUR)','600','EUR','600',
   0.0,'0','7010',0,'2024-12-31','business',13),
(9,'Hosting OÜ','10000002','EE','HOST-2024',
   '2024-02-01','Domain + hosting 2024','120','EUR','120',
   0.0,'0','7020',0,'2024-02-01','business',16),
(10,'Raamat OÜ','10000003','EE','RMT-2024',
    '2024-06-15','Raamatupidamisteenus 2024','200','EUR','200',
    0.0,'0','7030',0,'2024-06-15','business',19);

-- ============================================================
-- 2024 BANK TRANSACTIONS / PANGATEHINGUD 2024
-- ============================================================
INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, counterparty_iban, description, archive_id,
   matched_sales_id, match_status)
VALUES
(15,'EE952200221099999999','2024-02-08','C','2500','EUR',
    'Klient OÜ','EE101000000001','Arve 6 tasumine','DEMO-2024-001',6,'matched'),
(16,'EE952200221099999999','2024-05-22','C','2500','EUR',
    'Klient OÜ','EE101000000001','Arve 7 tasumine','DEMO-2024-002',7,'matched'),
(17,'EE952200221099999999','2024-09-08','C','2500','EUR',
    'Foreign Client Ltd',NULL,'Invoice 8 payment','DEMO-2024-003',8,'matched'),
(18,'EE952200221099999999','2024-12-10','C','2500','EUR',
    'Klient OÜ','EE101000000001','Arve 9 tasumine','DEMO-2024-004',9,'matched');

INSERT INTO bank_transactions
  (id, account_iban, txn_date, direction, amount, currency,
   counterparty_name, description, archive_id,
   matched_purchase_id, match_status)
VALUES
(19,'EE952200221099999999','2024-12-31','D','600','EUR',
    'Elisa Eesti AS','Mobiilarve 2024','DEMO-2024-005',8,'matched'),
(20,'EE952200221099999999','2024-02-01','D','120','EUR',
    'Hosting OÜ','Domeen + hosting 2024','DEMO-2024-006',9,'matched'),
(21,'EE952200221099999999','2024-06-15','D','200','EUR',
    'Raamat OÜ','Raamatupidamine 2024','DEMO-2024-007',10,'matched');

-- ============================================================
-- YEAR-END SNAPSHOTS — accountant ground truth
-- AASTAARUANDE SNAPSHOTID — raamatupidaja põhitõde
-- ============================================================
INSERT INTO year_end_snapshots (fiscal_year, report_type, line_code, line_label, amount_eur) VALUES
(2022,'bilanss','A.I','Käibevara kokku','9980'),
(2022,'bilanss','A.II','Põhivara kokku','800'),
(2022,'bilanss','B.I','Lühiajalised kohustised','100'),
(2022,'bilanss','C','Omakapital kokku','9180'),
(2022,'kasumiaruanne','1','Müügitulu','8000'),
(2022,'kasumiaruanne','4','Muud ärikulud','-920'),
(2022,'kasumiaruanne','5','Amortisatsioon','-400'),
(2022,'kasumiaruanne','9','Aruandeaasta kasum/kahjum','6680'),
(2023,'bilanss','A.I','Käibevara kokku','5720'),
(2023,'bilanss','A.II','Põhivara kokku','400'),
(2023,'bilanss','B.I','Lühiajalised kohustised','510'),
(2023,'bilanss','C','Omakapital kokku','110'),
(2023,'kasumiaruanne','1','Müügitulu','6000'),
(2023,'kasumiaruanne','4','Muud ärikulud','-920'),
(2023,'kasumiaruanne','5','Amortisatsioon','-400'),
(2023,'kasumiaruanne','7','Tulumaks dividendidelt','-2750'),
(2023,'kasumiaruanne','9','Aruandeaasta kasum/kahjum','1930'),
(2023,'kasumiaruanne','10','Makstud dividendid','-11000'),
(2024,'bilanss','A.I','Käibevara kokku','9010'),
(2024,'bilanss','A.II','Põhivara kokku','0'),
(2024,'bilanss','B.I','Lühiajalised kohustised','220'),
(2024,'bilanss','C','Omakapital kokku','8790'),
(2024,'kasumiaruanne','1','Müügitulu','10000'),
(2024,'kasumiaruanne','4','Muud ärikulud','-920'),
(2024,'kasumiaruanne','5','Amortisatsioon','-400'),
(2024,'kasumiaruanne','9','Aruandeaasta kasum/kahjum','8680');

-- ============================================================
-- EQUITY CHECK — ÄS §176 compliance per year
-- Rule: equity >= ½ × share_capital (2 500 EUR) → min 1 250 EUR
-- ============================================================
INSERT INTO equity_check
  (fiscal_year, share_capital_eur, required_minimum_eur, actual_equity_eur, is_compliant, shortfall_eur)
VALUES
(2022,'2500','1250','9180',1,NULL),
(2023,'2500','1250','110', 0,'1140'),
(2024,'2500','1250','8790',1,NULL);

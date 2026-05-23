-- RTJ-compliant Estonian OÜ chart of accounts
-- RTJ-soovituslik Eesti OÜ kontoplaan
-- Covers a non-VAT-registered solo-owner micro entity.
-- Katab käibemaksukohuslaseks mitteolevat ühe omanikuga mikroettevõtjat.

INSERT INTO chart_of_accounts (code, name_et, name_en, category) VALUES

-- 1xxx — CURRENT ASSETS / KÄIBEVARA
('1001', 'Kassa',                                   'Cash on hand',                  'käibevara'),
('1010', 'Raha pangakontol (EUR)',                  'Cash at bank (EUR)',             'käibevara'),
('1011', 'Raha pangakontol (USD)',                  'Cash at bank (USD)',             'käibevara'),
('1020', 'Nõuded ostjate vastu',                    'Trade receivables',              'käibevara'),
('1030', 'Ettemakstud kulud',                       'Prepaid expenses',               'käibevara'),

-- 2xxx — FIXED ASSETS / PÕHIVARA
('2010', 'IT-seadmed (soetushind)',                 'IT equipment (acquisition cost)','põhivara'),
('2019', 'Akumuleeritud amortisatsioon — IT',       'Accumulated depreciation — IT',  'põhivara'),
('2020', 'Muu seadmed (soetushind)',                'Other equipment (cost)',          'põhivara'),
('2029', 'Akumuleeritud amortisatsioon — muu',      'Accumulated depreciation — other','põhivara'),

-- 3xxx — CURRENT LIABILITIES / LÜHIAJALISED KOHUSTISED
('3010', 'Võlad tarnijatele',                       'Trade payables',                 'lühiajalised_kohustised'),
('3110', 'Maksuvõlad (EMTA)',                       'Tax liabilities (EMTA)',         'lühiajalised_kohustised'),
('3120', 'Töötasu kohustised',                      'Payroll liabilities',            'lühiajalised_kohustised'),
('3130', 'Dividendivõlad',                          'Dividend payable',               'lühiajalised_kohustised'),

-- 5xxx — EQUITY / OMAKAPITAL
('5010', 'Osakapital',                              'Share capital',                  'omakapital'),
('5020', 'Eelmiste perioodide jaotamata kasum',     'Retained earnings',              'omakapital'),
('5030', 'Aruandeaasta kasum/kahjum',               'Net profit/loss for the period', 'omakapital'),

-- 6xxx — REVENUE / TULUD
('6010', 'Müügitulu — teenused (kodumaa)',          'Revenue — services (domestic)',  'müügitulu'),
('6020', 'Müügitulu — teenused (välismaa)',         'Revenue — services (foreign)',   'müügitulu'),
('6910', 'Valuutakursi kasumid',                    'FX gains',                       'finantstulud'),

-- 7xxx — EXPENSES / KULUD
('7010', 'Sideteenused',                            'Telecom / internet expenses',    'muud_ärikulud'),
('7020', 'IT-kulud (hosting, domeen, SaaS)',        'IT expenses (hosting, domain)',  'muud_ärikulud'),
('7030', 'Raamatupidamisteenus',                    'Accounting services',            'muud_ärikulud'),
('7040', 'Bürookulud',                              'Office expenses',                'muud_ärikulud'),
('7050', 'Pangateenuse tasud',                      'Bank fees',                      'muud_ärikulud'),
('7060', 'Turundus ja reklaam',                     'Marketing / advertising',        'muud_ärikulud'),
('7070', 'Lähetuskulud',                            'Travel expenses',                'muud_ärikulud'),
('7090', 'Muud tegevuskulud',                       'Other operating expenses',       'muud_ärikulud'),
('7400', 'Juhatuse liikme tasu',                    'Board member fees',              'tööjõukulud'),
('7410', 'Sotsiaalmaks',                            'Social tax',                     'tööjõukulud'),
('7500', 'Amortisatsioon',                          'Depreciation',                   'amortisatsioon'),
('7910', 'Valuutakursi kahjumid',                   'FX losses',                      'finantskulud'),
('7920', 'Intressikulud',                           'Interest expense',               'finantskulud'),
('7990', 'Tulumaks dividendidelt',                  'CIT on dividends',               'tulumaks');

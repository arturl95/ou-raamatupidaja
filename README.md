# ou-raamatupidaja

**English** | [Eesti keeles allpool ↓](#eesti-keeles)

An open-source starter kit that turns an AI agent (Claude, ChatGPT, or any
instruction-following LLM) into an end-to-end virtual accountant for an
**Estonian OÜ** — from posting invoices to producing the aastaaruanne.

> ⚠️ **Prototype.** All outputs must be reviewed by a qualified accountant before
> filing with EMTA or äriregister. See [docs/validating_against_accountant.md](docs/validating_against_accountant.md)
> for the validation workflow.

## What's inside

| Path | What it does |
|---|---|
| `AGENTS.md` | AI agent entry point — load this in your session |
| `db/schema.sql` | SQLite general ledger schema |
| `db/seed_chart_of_accounts.sql` | RTJ-compliant Estonian chart of accounts |
| `db/seed_example_data.sql` | Demo OÜ — 3 fiscal years of example data |
| `skills/ou-core/` | DB conventions, confirmation protocol, model requirement |
| `skills/estonian-tax-rules/` | Tax rates 2021–2026, TuMS/SMS/RPS/ÄS references |
| `skills/bookkeeping/` | Posting invoices, bank matching, depreciation |
| `skills/year-end-report/` | Aastaaruanne, ariregister filing, §176 check |
| `skills/payroll-tsd/` | Board member fee, TSD, dividends |
| `docs/parsing_invoices.md` | What to extract from PDF invoices |
| `docs/parsing_bank_statements.md` | Importing Swedbank CSV exports |
| `docs/validating_against_accountant.md` | How to trust the tool |

## Quick start

```bash
git clone https://github.com/arturl95/ou-raamatupidaja.git
cd ou-raamatupidaja
sqlite3 ou.db < db/schema.sql
sqlite3 ou.db < db/seed_chart_of_accounts.sql
# Optional: explore with example data
sqlite3 ou.db < db/seed_example_data.sql
```

Then open `AGENTS.md` in a Claude Code session (or paste it into any LLM's system
prompt) and ask:

> "Load the ou-raamatupidaja skills and tell me what you can do."

## Model recommendation

Use **Claude Opus 4.7** or equivalent. Tax law + double-entry bookkeeping + SQL
requires strong multi-step reasoning.

## Optimal adoption path

1. Have 2+ years of accountant-prepared year-end reports.
2. Load those figures into `year_end_snapshots`.
3. Let the agent calculate the same figures from your invoice/bank data.
4. Resolve any diffs. When diffs are zero → the tool is validated for your OÜ.
5. Use it for the current open year with confidence.

## License

[PolyForm Noncommercial 1.0.0](LICENSE) — free for personal and non-commercial use.
Commercial use requires a separate license. Open an issue to inquire.

---

## Eesti keeles

Avatud lähtekoodiga starter kit, mis muudab AI agendi (Claude, ChatGPT või muu
LLM) **Eesti OÜ täielikuks virtuaalraamatupidajaks** — arvete sisestamisest
kuni aastaaruande koostamiseni.

> ⚠️ **Prototüüp.** Kõik väljundid tuleb enne EMTA-le või äriregistrisse esitamist
> lasta üle vaadata kvalifitseeritud raamatupidajal.

### Mis sees on

| Kaust/fail | Kirjeldus |
|---|---|
| `AGENTS.md` | AI agendi sisselaadimispunkt |
| `db/schema.sql` | SQLite pearaamatu skeem |
| `db/seed_chart_of_accounts.sql` | RTJ-soovituslik kontoplaan |
| `db/seed_example_data.sql` | Demo OÜ näidisandmed (3 majandusaastat) |
| `skills/` | Viis domeenil põhinevat oskust |
| `docs/` | Arvete, pangaväljavõtete ja valideerimise juhendid |

### Kiire alustamine

```bash
git clone https://github.com/arturl95/ou-raamatupidaja.git
cd ou-raamatupidaja
sqlite3 ou.db < db/schema.sql
sqlite3 ou.db < db/seed_chart_of_accounts.sql
```

Ava seejärel `AGENTS.md` Claude Code'i sessioonis ja küsi:

> "Laadi ou-raamatupidaja oskused ja ütle, mida suudad."

### Litsents

[PolyForm Noncommercial 1.0.0](LICENSE) — tasuta isiklikuks ja mitteäriliseks
kasutamiseks. Äriline kasutamine vajab eraldi litsentsi. Kirjuta issue kaudu.

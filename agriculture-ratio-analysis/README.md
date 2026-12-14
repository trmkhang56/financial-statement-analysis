# Financial Ratio Analysis of Ten Agriculture Companies (FY2020-FY2024)

**MGMT340 team project** · Devan Zepeda, Ashley Muniz Gonzalez, Cree Shupla, Khang Tran

We compared ten public companies in or near agriculture on 14 financial ratios over five fiscal years. Every input comes from the companies' 10-K filings, pulled from the SEC's XBRL data service.

## Key findings

- **Only Corteva and Fresh Del Monte made an operating profit over the five years.** They are also the only two whose profit covered their interest (12.0x and 5.5x).
- **High liquidity is not the same as a strong business.** Tejon Ranch and Arcadia have current ratios above 5. Arcadia's cash comes from funding that it is using to cover losses.
- **Alico's profit comes from land sales.** It earned $200M from selling land over five years, more than its total net income of $80M. Its farming lost money.
- **Local Bounti and Edible Garden had negative equity in some years.** They owed more than they owned.
- On the ratios alone, the three strongest companies are **Corteva, Fresh Del Monte and Tejon Ranch**. This is a ratio screen, not a buy list: it does not use stock prices.

## Files

| File | What it is |
|---|---|
| `MGMT340_Ratio_Analysis_Report.docx` | The team report: method, 14 ratios, findings and conclusion |
| `MGMT340_Ratio_Analysis_Data.xlsx` | Inputs from 10-Ks, yearly ratios and 5-year summary (all live formulas) |
| `charts/` | The 14 charts used in the report |
| `data/sec_xbrl_raw.json` | Raw values downloaded from the SEC API |
| `python_check/` | Python scripts that rebuild every ratio as an independent check of the Excel formulas |

The R dashboard for this project (15 charts) is in `r_dashboard/`. Run `ratio_dashboard.R` from inside that folder.

## Method in brief

- 14 ratios: current, quick, cash, debt ratio, interest coverage, debt-to-equity, asset turnover, inventory turnover, receivables turnover, days inventory, gross margin, operating margin, ROA, ROE.
- Turnover ratios, ROA and ROE use average balances. Margins and interest coverage use 5-year totals.
- Ratios are marked n/m when the denominator is zero, missing or negative.

Source: U.S. SEC, EDGAR XBRL company facts API (data.sec.gov), 10-K filings FY2020-FY2024, retrieved 11 Dec 2026.

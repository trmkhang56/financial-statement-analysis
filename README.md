# Financial Statement Analysis

**Khang Tran** · M.S. Finance and MBA candidate, Portland State University

Ratio, trend and cash flow analysis of public companies, built from their 10-K filings. Each project folder has its own README with the method, key findings and files.

| Project | Type | Tools | Highlight |
|---|---|---|---|
| [Ten agriculture companies](agriculture-ratio-analysis) (MGMT 340) | Team | Excel, R, Python, SEC XBRL API | 14 ratios for 10 companies over 5 years, pulled from the SEC API, checked in Python and charted in an R dashboard |
| [Costco](costco) | Team | Excel | Negative net operating cycle: Costco collects from members before it pays suppliers |
| [NWPX Infrastructure vs. Mueller Water](nwpx-northwest-pipe) (ACTG 550) | Individual | Excel | A DuPont test shows Mueller's higher ROE comes from margin, not leverage |
| [PepsiCo vs. Coca-Cola](pepsico-vs-cocacola) | Individual | Excel | Similar ROE reached two ways: Coca-Cola's margins vs. PepsiCo's asset use and leverage |
| [Tesla vs. NVIDIA](tesla-vs-nvidia) | Individual | Excel | NVIDIA's revenue grew 114%; Tesla's grew 0.9% |
| [NVIDIA, AMD and a two-stock portfolio](nvidia-amd-portfolio) | Individual | Excel | Ten years of returns, betas and CAPM vs. realized returns |

## How I work

- Inputs come from the 10-K filings (SEC EDGAR), and each workbook names its sources.
- Ratios are live Excel formulas, so they update when an input changes.
- Built-in checks tie the statements together (for example, assets = liabilities + equity).
- Team projects list every member. The files are the team's final work.

## Related work

- [Valuation and M&A models](https://github.com/trmkhang56/valuation-and-ma-models) · [Portfolio analytics in R](https://github.com/trmkhang56/portfolio-analytics-r)

# External Integrations

**Analysis Date:** 2026-06-21

## APIs & External Services

**None detected.** This is a standalone, offline R analysis script. It does not call any external APIs, web services, or SDKs. No `httr`, `curl`, `jsonlite`, or REST/GraphQL client packages are used anywhere in `BiProjectCode FINAL.R`.

## Data Storage

**Databases:**
- None. No database connections, ORMs, or query libraries (`DBI`, `RMySQL`, `RPostgres`, etc.) are used.

**File Storage:**
- Local filesystem only. The dataset is read directly from a flat CSV file checked into the repo: `HousingPrices.csv` (460,676 bytes, 1,460 observations / 81 raw features per the README), loaded via `read_csv("HousingPrices.csv")` — `BiProjectCode FINAL.R:10`.
- The dataset originates from the "Kaggle Housing Prices Competition" per `README.md`, but it is a static, manually-downloaded snapshot — there is no live Kaggle API integration (no `kaggle` CLI calls, no API credentials, no download script).

**Caching:**
- None.

## Authentication & Identity

**Auth Provider:**
- Not applicable. There is no application, no users, and no auth flow — this is a single offline script.

## Monitoring & Observability

**Error Tracking:**
- None. No logging framework, no error tracking service integration.

**Logs:**
- Console-only, implicit. R's default behavior prints `summary()`, `colSums(is.na(...))`, model tuning results (`rf_model$bestTune`, `lasso_model$bestTune`), and `postResample()` metrics directly to the R console as the script executes — `BiProjectCode FINAL.R:12, 14, 84, 88, 112, 116`. Nothing is written to a log file.

## CI/CD & Deployment

**Hosting:**
- None. The script is not deployed anywhere; it produces console output and plots (`varImpPlot`, `plot(lasso_model)`) for ad hoc analysis, and the final write-up lives in `Housing Price Prediction.pdf`.

**CI Pipeline:**
- None detected in the repo. (Note: this repository does contain extensive GSD/Claude Code tooling scaffolding under `.claude/`, `.github/`, `gsd-core/`, etc., but that tooling is unrelated to the housing-price R analysis itself and is not an "integration" of the analysis project.)

## Environment Configuration

**Required env vars:**
- None.

**Secrets location:**
- Not applicable — no secrets, credentials, or API keys are used anywhere in the project.

## Webhooks & Callbacks

**Incoming:**
- None.

**Outgoing:**
- None.

## Downstream / Adjacent Tooling (non-integrated)

- **Tableau** - The README states Tableau dashboards were built for visualization (sale price by garage capacity, by overall quality, price distribution histogram, living area vs. price, median price by year built). No Tableau workbook files (`.twb`/`.twbx`) or Tableau data connections exist in this repo; the R script does not export data specifically for Tableau consumption (e.g., no dedicated CSV export step for Tableau is present in `BiProjectCode FINAL.R`). Treat this as an external, manual, disconnected step performed outside the codebase.

---

*Integration audit: 2026-06-21*

# Technology Stack

**Analysis Date:** 2026-06-21

## Languages

**Primary:**
- R - All analysis/modeling code in `BiProjectCode FINAL.R`

**Secondary:**
- None detected. No Python, SQL, shell, or other scripting languages used. Tableau is used downstream for visualization but is not represented as code in this repo.

## Runtime

**Environment:**
- R (no version pinned anywhere in the repo — no `.Rprofile`, no `renv.lock`, no `DESCRIPTION` file specifying a required R version)

**Package Manager:**
- None. Packages are loaded directly via `library()` calls in `BiProjectCode FINAL.R:1-5` with no version constraints, no `renv`/`packrat` lockfile, and no `install.packages()` bootstrap script.
- Lockfile: missing

## Frameworks

**Core:**
- `tidyverse` - data wrangling (`read_csv`, `mutate`, `case_when`, `select`) — `BiProjectCode FINAL.R:1, 10, 17-58`
- `dplyr` - explicitly loaded alongside tidyverse (redundant, since dplyr is a tidyverse member) — `BiProjectCode FINAL.R:5`
- `caret` - train/test split (`createDataPartition`), cross-validation harness (`trainControl`, `train`), and evaluation (`postResample`) — `BiProjectCode FINAL.R:2, 63, 74, 77-82, 88`
- `glmnet` - LASSO regression backend, invoked through caret's `method = "glmnet"` — `BiProjectCode FINAL.R:3, 104-108`
- `randomForest` - Random Forest backend, invoked through caret's `method = "rf"`; also used directly for `varImpPlot()` — `BiProjectCode FINAL.R:4, 77-82, 90-92`

**Testing:**
- None. No unit tests, no testthat suite, no CI test runner.

**Build/Dev:**
- None. No Makefile, no R Markdown/Quarto build pipeline, no package build scaffolding (`DESCRIPTION`/`NAMESPACE`). The script is run interactively/top-to-bottom in an R session (likely RStudio, given the `getwd()` sanity check on line 8).

## Key Dependencies

**Critical:**
- `caret` - orchestrates model training, hyperparameter tuning (10-fold CV via `trainControl(method = "cv", number = 10)`), and evaluation for both models — `BiProjectCode FINAL.R:74, 100`
- `randomForest` (via caret `method = "rf"`) - primary predictive model, tuned over `mtry = 1:p` — `BiProjectCode FINAL.R:72-82`
- `glmnet` (via caret `method = "glmnet"`) - LASSO model for interpretable coefficient directionality, tuned over `lambda = 10^seq(3, -3, length = 100)` with `alpha = 1` — `BiProjectCode FINAL.R:101-108`

**Infrastructure:**
- `tidyverse` - umbrella package providing `readr` (`read_csv`) and `dplyr` (`select`, `mutate`, `drop_na`) used throughout data prep — `BiProjectCode FINAL.R:10-58`

## Configuration

**Environment:**
- No environment variables, no `.env` files, no config files of any kind.
- The only environment-sensitive call is `getwd()` (`BiProjectCode FINAL.R:8`), used to confirm the working directory contains `HousingPrices.csv` before `read_csv("HousingPrices.csv")` is called with a relative path (`BiProjectCode FINAL.R:10`). The script assumes it is run from the repo root.

**Build:**
- None. No build config files exist.

## Platform Requirements

**Development:**
- Any machine with R installed (RStudio recommended given the `getwd()` pattern) and the five packages (`tidyverse`, `caret`, `glmnet`, `randomForest`, `dplyr`) installed manually via `install.packages()`, since there is no lockfile or dependency manifest.
- Tableau Desktop (or Tableau Public) for the dashboards described in the README, though no `.twb`/`.twbx` files are present in this repo.

**Production:**
- Not applicable. This is a one-off academic/BI analysis script, not a deployed application. There is no server, no packaging, and no production runtime target.

---

*Stack analysis: 2026-06-21*

# Codebase Concerns

**Analysis Date:** 2026-06-21

## Tech Debt

**Hardcoded relative file path for data load:**
- Issue: `housing <- read_csv("HousingPrices.csv")` (`BiProjectCode FINAL.R:10`) assumes the CSV is in the current working directory, with `getwd()` (`BiProjectCode FINAL.R:8`) called but its result never used or checked
- Why: Quick academic script run interactively in RStudio with working directory set manually
- Impact: Script fails immediately with "cannot open file" for anyone who runs it from a different directory or via `Rscript` from elsewhere; no use of `here::here()` or `file.path()` for portability
- Fix approach: Use `here::here("HousingPrices.csv")` or accept a path argument; remove the unused `getwd()` call or use it to set `setwd()` explicitly with a comment

**No project/dependency management:**
- Issue: No `renv.lock`, `DESCRIPTION`, or `sessionInfo()` capture; five libraries (`tidyverse`, `caret`, `glmnet`, `randomForest`, `dplyr`) are loaded with `library()` calls only (`BiProjectCode FINAL.R:1-5`), with no version pinning
- Why: One-off school project, not intended for long-term maintenance
- Impact: Results (RMSE/R²/coefficients reported in `README.md:26-29`) may not be reproducible on a different machine if package versions change behavior (e.g., `randomForest`'s `mtry` defaults, `glmnet`'s solver updates)
- Fix approach: Add `renv::init()` + commit `renv.lock`, or at minimum a `sessionInfo()` printout in a comment block

**Redundant/unused library import:**
- Issue: Both `library(tidyverse)` and `library(dplyr)` are loaded (`BiProjectCode FINAL.R:1` and `:5`), but `dplyr` is already part of `tidyverse` and is loaded automatically
- Why: Likely copy-pasted from a template or added defensively
- Impact: No functional impact, but signals a lack of cleanup pass on the final script (despite being named "FINAL")
- Fix approach: Remove the duplicate `library(dplyr)` line

**Manual, repetitive categorical encoding instead of a reusable function:**
- Issue: Four near-identical `case_when()` blocks manually map categorical strings to integers (`BiProjectCode FINAL.R:23-51`) for `MSZoningN`, `CentralAirN`, `GarageFinishN`, `KitchenQualN`, `SaleConditionN`
- Why: Straightforward for a one-time script with only 5 variables
- Impact: Any new categorical variable requires copy-pasting the pattern; encoding logic is duplicated and easy to get inconsistent (note `CentralAirN` has no `TRUE ~ 0` fallback, unlike the other three — see Known Bugs)
- Fix approach: Extract a small helper function `encode_ordinal(x, levels)` that takes a named vector mapping and applies it consistently with an explicit default

**No output capture/export of model artifacts:**
- Issue: Trained models (`rf_model`, `lasso_model`) and predictions are never saved (no `saveRDS()`, no `write_csv()` of predictions/residuals)
- Why: Script was run interactively in RStudio with results inspected in the console/viewer rather than persisted
- Impact: Re-running the script is the only way to inspect results; no artifact trail for the report (`Housing Price Prediction.pdf`) to be regenerated or audited against script output
- Fix approach: Add `saveRDS(rf_model, "rf_model.rds")` and `write_csv()` calls for predictions/metrics at the end of each modeling section

## Known Bugs

**`CentralAirN` produces `NA` for unexpected/missing values:**
- Symptoms: Any row where `CentralAir` is not exactly `"Y"` or `"N"` (including `NA`) yields `NA` for `CentralAirN`, silently dropped later by `drop_na()` (`BiProjectCode FINAL.R:58`)
- Trigger: `case_when(CentralAir == "Y" ~ 1, CentralAir == "N" ~ 0)` (`BiProjectCode FINAL.R:31`) has no `TRUE ~` fallback clause, unlike the other three `case_when()` blocks in the same `mutate()` (lines 23-30, 32-37, 38-45) which all default to `0`
- Workaround: None in the script; rows are silently lost via the downstream `drop_na()` call
- Root cause: Inconsistent encoding pattern — three of four categorical mappings handle unmatched/`NA` values, one does not
- Fix: Add `TRUE ~ 0` (or another explicit default) to the `CentralAirN` case_when for consistency with the other encodings

**Silent row loss from `drop_na()` with no reporting:**
- Symptoms: `housing_numeric <- drop_na(housing_numeric)` (`BiProjectCode FINAL.R:58`) removes any row with an `NA` in any of the 11 selected columns, but the number of rows dropped is never logged or compared against the original 1,460-row dataset
- Trigger: Any `NA` in `TotalBsmtSF`, `GarageCars`, `KitchenQualN`, etc. (which can occur from genuinely missing data or from the `CentralAirN` bug above) silently shrinks the training/test sets
- Workaround: None; analyst must manually run `nrow()` before/after to know how many rows were dropped
- Root cause: No data-quality check or assertion after cleaning steps
- Blocked by: N/A — straightforward fix, add `nrow()` diff print statement

**No validation that `select(-c(...))` columns exist:**
- Issue: `select(-c(LotFrontage, Alley, FireplaceQu, PoolQC, Fence, MiscFeature))` (`BiProjectCode FINAL.R:18`) will throw a hard error if the input CSV's column names ever change (e.g., a different Kaggle export or schema version)
- Symptoms: Script halts with a tidyselect "column doesn't exist" error and no clear message about which Kaggle dataset version is expected
- Trigger: Swapping in an updated/different version of `HousingPrices.csv`
- Workaround: None
- Root cause: No schema validation step at the top of the script

## Security Considerations

**No secrets or sensitive data in this codebase:**
- Risk: None identified — this is a static R analysis script and a public Kaggle dataset (`HousingPrices.csv`) with no credentials, API keys, or PII beyond aggregate housing data
- Current mitigation: N/A
- Recommendations: None required; standard precaution is to avoid embedding any future API keys (e.g., if Tableau Server/Public publishing is automated) directly in the script

## Performance Bottlenecks

**Random Forest exhaustive `mtry` grid search:**
- Problem: `tunegrid <- expand.grid(mtry = 1:p)` (`BiProjectCode FINAL.R:73`) combined with `trainControl(method = "cv", number = 10)` (`BiProjectCode FINAL.R:74`) trains a Random Forest model for every value of `mtry` from 1 to `p` (10 predictors), each with 10-fold CV — 100 total model fits
- Measurement: Not benchmarked in the script (no `system.time()` or `tictoc` calls); with only 1,022 training rows (~70% of 1,460) this is fast in practice, but the script provides no timing instrumentation
- Cause: Full grid search rather than a randomized or adaptive search, though justified here given the small `p`
- Improvement path: Acceptable at this dataset size; if scaled to more features, switch to `caret::train(..., tuneLength = N)` with random search or reduce CV folds

## Fragile Areas

**Entire script is a single linear, unparameterized flow with no functions:**
- Files: `BiProjectCode FINAL.R` (full 133 lines, single top-level script, zero function definitions)
- Why fragile: Every step (cleaning, encoding, splitting, modeling) depends on prior steps executing in exact order with no checkpoints; rerunning any single line out of order (e.g., re-running line 58 `drop_na()` on an already-cleaned `housing_numeric`) silently produces different results
- Common failures: Partial re-execution after an edit (common in interactive RStudio sessions) leaves stale objects in the environment; e.g., editing the `case_when()` encoding (lines 23-51) and only re-running from line 54 onward would use the old `housing` object
- Safe modification: Always run the script top-to-bottom from a clean environment (`rm(list=ls())` or fresh R session) before trusting results; consider wrapping cleaning/encoding/modeling in named functions
- Test coverage: None — no unit tests, no `testthat` setup, no assertions on intermediate object shapes (e.g., no check that `housing_numeric` has the expected 11 columns or no unexpected `NA` counts before modeling)

**Reliance on console/global-environment side effects for inspection:**
- Files: `BiProjectCode FINAL.R:12, 14, 69, 84, 90-93, 112, 121-132` (`summary()`, `colSums(is.na())`, `varImpPlot()`, `varImp()`, `plot()`, multiple `sd()` calls)
- Why fragile: All diagnostic/descriptive output is printed to console or plotting device only, not captured to variables or files; running via `Rscript` (non-interactive) instead of RStudio will not display plots and may error on `varImpPlot()` without an active graphics device
- Common failures: Running `Rscript "BiProjectCode FINAL.R"` headless will likely fail or silently skip plot output depending on the R graphics backend
- Safe modification: Wrap plot calls in `png()`/`dev.off()` if non-interactive execution is needed; otherwise document that the script is RStudio-interactive-only
- Test coverage: None

## Scaling Limits

**Single static CSV, in-memory processing only:**
- Current capacity: 1,460 rows / 81 columns (`HousingPrices.csv`, ~460KB) — trivially small, loads and processes in memory without issue
- Limit: Not a concern at this scale; the modeling approach (full grid search Random Forest + LASSO CV) would become slow at significantly larger row/feature counts (tens of thousands of rows, hundreds of features) due to the exhaustive `mtry` grid in `trainControl` (`BiProjectCode FINAL.R:73-74`)
- Scaling path: Not applicable for this academic project; if dataset grew substantially, switch to `ranger` (faster RF implementation) and randomized hyperparameter search

## Dependencies at Risk

**No version pinning across all five R packages:**
- Risk: `tidyverse`, `caret`, `glmnet`, `randomForest`, `dplyr` (`BiProjectCode FINAL.R:1-5`) are loaded with no version constraints; `caret` is in CRAN maintenance mode with `tidymodels` recommended as its successor by its own maintainers
- Impact: Running this script with a future R/package version could change default behaviors (e.g., `randomForest`'s variable importance calculation, `caret`'s `train()` defaults) and produce results that no longer match the reported metrics in `README.md:26-29`
- Migration plan: Not urgent for an archived academic project; if revived, consider migrating to `tidymodels` (`parsnip`, `recipes`, `rsample`) for a more maintained, reproducible workflow

## Missing Critical Features

**No data dictionary or schema documentation for `HousingPrices.csv`:**
- Problem: The script assumes intimate knowledge of the Kaggle "House Prices: Advanced Regression Techniques" column meanings (e.g., `KitchenQual`, `GarageFinish` codes) with no in-repo data dictionary
- Current workaround: Relies on external Kaggle documentation and domain knowledge encoded directly into `case_when()` mappings (`BiProjectCode FINAL.R:23-51`)
- Blocks: A new contributor cannot verify the categorical encodings are correct without cross-referencing the original Kaggle data description
- Implementation complexity: Low — add a `data-dictionary.md` summarizing the 81 original columns and the encoding scheme used

**No script-level reproducibility check (random seed coverage incomplete):**
- Problem: `set.seed(123L)` is called before `createDataPartition()` (`BiProjectCode FINAL.R:61`), and `set.seed(123)` is called again before each model train (`BiProjectCode FINAL.R:76, 97`), but R's `set.seed()` behavior for `caret::train()` with parallel backends (if `doParallel`/`doMC` were ever registered) is not guaranteed deterministic across machines/cores
- Current workaround: None; relies on sequential (non-parallel) execution, which is not explicitly enforced or documented
- Blocks: Full reproducibility of the reported `R²`/`RMSE` figures (`README.md:26-29`) on a different machine or R version cannot be guaranteed
- Implementation complexity: Low — add a comment noting sequential execution is required, or explicitly set `registerDoSEQ()` before training

## Test Coverage Gaps

**No automated tests of any kind:**
- What's not tested: Data cleaning logic (column drops, NA handling), categorical encoding correctness (especially the `CentralAirN` bug above), train/test split proportions, model training reproducibility
- Files: `BiProjectCode FINAL.R` (entire script)
- Risk: Any future edit (e.g., adding a new feature, changing an encoding) could silently change reported metrics with no automated signal
- Priority: Low — appropriate for a finished academic deliverable, but would be Medium/High priority if this script were to be extended or reused as a template for future projects
- Difficulty to test: Low effort to add — `testthat` could verify row counts after cleaning, no-NA guarantees on encoded columns, and that `housing_numeric` has exactly 11 columns post-selection

---

*Concerns audit: 2026-06-21*
*Update as issues are fixed or new ones discovered*

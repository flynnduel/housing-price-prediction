<!-- refreshed: 2026-06-21 -->
# Architecture

**Analysis Date:** 2026-06-21

## System Overview

```text
┌─────────────────────────────────────────────────────────────┐
│                      Data Source                              │
│            `HousingPrices.csv` (1,460 rows, 81 cols)          │
└────────────────────────────┬──────────────────────────────────┘
                             │ read_csv()
                             ▼
┌─────────────────────────────────────────────────────────────┐
│              Cleaning & Feature Engineering                   │
│         `BiProjectCode FINAL.R` (lines 1-46)                  │
│  - drop high-NA columns                                       │
│  - case_when() ordinal/categorical encoding                   │
│  - select() down to 11-column modeling frame                  │
│  - drop_na()                                                  │
└────────────────────────────┬──────────────────────────────────┘
                             │ housing_numeric (data frame)
                             ▼
┌─────────────────────────────────────────────────────────────┐
│                  Train/Test Split                             │
│         `BiProjectCode FINAL.R` (lines 48-54)                 │
│  createDataPartition(p = 0.7) → housing_train / housing_test  │
└────────────────────────────┬──────────────────────────────────┘
                             │
              ┌──────────────┴───────────────┐
              ▼                              ▼
┌───────────────────────────┐   ┌──────────────────────────────┐
│   Random Forest Model      │   │      LASSO Model              │
│ `BiProjectCode FINAL.R`    │   │ `BiProjectCode FINAL.R`       │
│ lines 60-79                │   │ lines 84-104                  │
│ caret::train(method="rf")  │   │ caret::train(method="glmnet") │
│ 10-fold CV, mtry grid      │   │ 10-fold CV, lambda grid        │
└────────────┬───────────────┘   └───────────────┬───────────────┘
             │ predict() / postResample()        │ predict() / postResample()
             ▼                                   ▼
┌─────────────────────────────────────────────────────────────┐
│              Evaluation & Reporting Output                    │
│   Console output: RMSE/R²/MAE, varImpPlot, lasso coef table,  │
│   descriptive stats (lines 107-133)                           │
│   Findings narrated in `Housing Price Prediction.pdf`         │
│   and `README.md`                                             │
└─────────────────────────────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| Data load | Read raw CSV into memory | `BiProjectCode FINAL.R:9` |
| NA-column drop | Remove 6 high-missingness columns | `BiProjectCode FINAL.R:15-17` |
| Categorical encoder | Map string categoricals to ordinal/numeric codes via `case_when()` | `BiProjectCode FINAL.R:19-43` |
| Feature selector | Narrow 81 columns to 11 (`SalePrice` + 10 predictors) | `BiProjectCode FINAL.R:45-47` |
| Row filter | `drop_na()` to remove any remaining incomplete rows | `BiProjectCode FINAL.R:49` |
| Splitter | 70/30 train/test partition, seeded | `BiProjectCode FINAL.R:52-56` |
| Correlation check | Sanity-check multicollinearity among predictors | `BiProjectCode FINAL.R:58` |
| Random Forest trainer | Fit + tune RF via `caret::train`, 10-fold CV, full `mtry` grid | `BiProjectCode FINAL.R:62-79` |
| LASSO trainer | Fit + tune `glmnet` (alpha=1) via `caret::train`, 10-fold CV, 100-point lambda grid | `BiProjectCode FINAL.R:84-104` |
| Evaluator | `postResample()` for RMSE/R²/MAE on held-out test set for both models | `BiProjectCode FINAL.R:74, 100` |
| Reporter | `varImpPlot`/`varImp` for RF, `coef()` for LASSO, descriptive `summary()`/`sd()` block | `BiProjectCode FINAL.R:81-82, 104, 107-133` |

## Pattern Overview

**Overall:** Linear, single-script ETL-then-model pipeline (no modularization). This is a one-shot analytical script, not an application — there are no functions, classes, modules, or reusable abstractions. Code executes top-to-bottom exactly once per run.

**Key Characteristics:**
- Single R script (`BiProjectCode FINAL.R`) is both the entry point and the entire system — there is no separation into source files, modules, or a package structure
- Tidyverse-style piped data transformations (`%>%`) for cleaning, base R / `caret` calls for modeling
- Two competing models are trained on the identical engineered dataset and compared by the same evaluation metrics, deliberately mirroring each other in structure (same split, same seed `123`, same `trainControl(method="cv", number=10)`)
- No persistence layer: data frames exist only in the R global environment for the session; nothing is written back to disk by the script itself (plots/output are interactive console-only)
- Reporting is external to the script: numeric outputs are read off the console and hand-transcribed into `README.md` and `Housing Price Prediction.pdf`, meaning the human is a manual "data flow" step between the script and the final documents

## Layers

**Ingestion (lines 7-13):**
- Purpose: load raw dataset and inspect shape/missingness
- Location: `BiProjectCode FINAL.R:7-13`
- Contains: `read_csv()`, `summary()`, `colSums(is.na())`
- Depends on: `HousingPrices.csv`, `tidyverse`
- Used by: Cleaning layer

**Cleaning / Feature Engineering (lines 15-49):**
- Purpose: drop unusable columns, encode categoricals to numeric, reduce to final feature set, remove residual NAs
- Location: `BiProjectCode FINAL.R:15-49`
- Contains: `dplyr::select()`, `mutate()` with `case_when()`, `drop_na()`
- Depends on: Ingestion layer's `housing` data frame, `dplyr`
- Used by: Splitting layer

**Splitting (lines 52-58):**
- Purpose: create reproducible 70/30 train/test partitions and a quick correlation sanity check
- Location: `BiProjectCode FINAL.R:52-58`
- Contains: `set.seed(123L)`, `caret::createDataPartition()`, `cor()`
- Depends on: `housing_numeric` from Cleaning layer
- Used by: both modeling layers

**Modeling — Random Forest (lines 60-82):**
- Purpose: train and tune a Random Forest regressor predicting `SalePrice`
- Location: `BiProjectCode FINAL.R:60-82`
- Contains: `expand.grid(mtry = 1:p)`, `trainControl(cv, 10)`, `caret::train(method="rf")`, `predict()`, `postResample()`, `varImpPlot()`, `varImp()`
- Depends on: `housing_train`/`housing_test`, `randomForest`, `caret`
- Used by: Reporting (manually, via console output)

**Modeling — LASSO (lines 84-105):**
- Purpose: train and tune an L1-regularized linear regression (via `glmnet`) for interpretable, directional coefficients
- Location: `BiProjectCode FINAL.R:84-105`
- Contains: `expand.grid(alpha=1, lambda=...)`, `caret::train(method="glmnet")`, `plot()`, `predict()`, `postResample()`, `coef()`
- Depends on: `housing_train`/`housing_test`, `glmnet`, `caret`
- Used by: Reporting (manually, via console output)

**Descriptive Statistics (lines 107-133):**
- Purpose: produce summary stats / standard deviations of all final modeling features for the written report
- Location: `BiProjectCode FINAL.R:107-133`
- Contains: repeated `sd()` calls per column, `summary()`
- Depends on: `housing_numeric`
- Used by: nothing programmatic — consumed manually for `Housing Price Prediction.pdf`

## Data Flow

### Primary Request Path

1. Raw dataset loaded from disk (`BiProjectCode FINAL.R:9`)
2. Six high-missingness columns dropped, five categorical features re-encoded to numeric ordinals via `case_when()` (`BiProjectCode FINAL.R:15-43`)
3. Data frame narrowed to `SalePrice` + 10 predictors, NA rows dropped (`BiProjectCode FINAL.R:45-49`)
4. Seeded 70/30 split into `housing_train` / `housing_test` (`BiProjectCode FINAL.R:52-56`)
5. Random Forest trained with 10-fold CV across `mtry = 1:10`, best tune selected, predictions scored against held-out test set (`BiProjectCode FINAL.R:62-74`)
6. LASSO trained with 10-fold CV across 100 lambda values, best tune selected, predictions scored against held-out test set (`BiProjectCode FINAL.R:84-100`)
7. Variable importance (RF) and coefficients (LASSO) printed for interpretation (`BiProjectCode FINAL.R:81-82, 104`)
8. Descriptive statistics computed and printed for the write-up (`BiProjectCode FINAL.R:107-133`)

**State Management:**
- All "state" is held in transient R global-environment variables (`housing`, `housing_numeric`, `housing_train`, `housing_test`, `rf_model`, `lasso_model`, etc.) for the duration of one interactive/batch session
- No external state store, no caching, no database — re-running the script recomputes everything from `HousingPrices.csv`
- Reproducibility relies entirely on `set.seed(123L)` / `set.seed(123)` calls placed immediately before each stochastic operation (partitioning, RF training, LASSO training)

## Key Abstractions

There are no custom abstractions (no functions, S3/S4 classes, or R6 objects defined anywhere in the script). The only structuring devices are:

**`caret::train()` model objects:**
- Purpose: wraps the cross-validation + hyperparameter search + final model fit into one object (`rf_model`, `lasso_model`)
- Examples: `BiProjectCode FINAL.R:67-72` (RF), `BiProjectCode FINAL.R:95-99` (LASSO)
- Pattern: identical `trainControl`/`train()` call shape reused for both algorithms, differing only in `method` and `tuneGrid`

**Ordinal encoding via `case_when()`:**
- Purpose: converts ordered categorical strings (e.g., `KitchenQual`: Po < Fa < TA < Gd < Ex) into integers that preserve rank for use in numeric models
- Examples: `BiProjectCode FINAL.R:19-43`
- Pattern: each categorical gets its own `case_when()` block producing a `*N`-suffixed column (`MSZoningN`, `CentralAirN`, `GarageFinishN`, `KitchenQualN`, `SaleConditionN`)

## Entry Points

**Script execution (`Rscript` or interactive `source`):**
- Location: `BiProjectCode FINAL.R`
- Triggers: manually run by the analyst (RStudio "Run All" or `Rscript "BiProjectCode FINAL.R"`); no CLI args, no scheduler, no web entry point
- Responsibilities: end-to-end execution of ingestion → cleaning → splitting → both models → evaluation → descriptive stats, in one pass, with several `summary()`/`plot()` calls intended for interactive viewing rather than headless batch output

## Architectural Constraints

- **Threading:** Single-threaded R session; `caret::train()` calls are not configured for parallel backends (no `doParallel`/`makeCluster` registered), so all 10-fold CV grid searches run sequentially
- **Global state:** Every variable in the script (`housing`, `housing_numeric`, `housing_train`, `housing_test`, `Correlations`, `rf_model`, `lasso_model`, `rf_predictions`, `lasso_predictions`, etc.) lives in the global environment with no namespacing — running the script twice in the same session silently overwrites prior results
- **Circular imports:** Not applicable (single file, no module system)
- **Interactive dependencies:** `varImpPlot()`, `plot(lasso_model)`, and the various `summary()` calls assume an interactive graphics device / console; running via `Rscript` without `--no-save`/output redirection will not capture plots
- **Hard-coded path assumption:** `read_csv("HousingPrices.csv")` is a relative path — the script must be run with the working directory set to the repo root (the `getwd()` call at line 8 exists to let the analyst verify this manually)

## Anti-Patterns

### No functions or reusable units

**What happens:** All logic (cleaning, encoding, training, evaluating) is written as flat top-level statements with no function decomposition.
**Why it's wrong:** Any change (e.g., adding a third model, or re-running on a new dataset) requires copy-pasting and re-editing inline code rather than calling a parameterized routine; there is no way to unit-test any step in isolation.
**Do this instead:** If extending this project, wrap each stage (load, clean, split, train, evaluate) in named functions (e.g., `clean_housing_data(df)`, `train_rf(train_df)`) so stages can be tested and reused independently.

### Manual, untracked transcription of results into report documents

**What happens:** Model metrics (RMSE 34,461 / R² 0.805 for RF, etc.) and coefficient values quoted in `README.md` are hand-copied from console output of `BiProjectCode FINAL.R`; there is no script that writes results to a file.
**Why it's wrong:** Numbers in `README.md` and the PDF can silently drift out of sync with the code if the script changes (e.g., a different `mtry` is selected on a re-run) since nothing enforces consistency between code output and documentation.
**Do this instead:** Have the script write its `postResample()` results and key coefficients to a results file (CSV/JSON) that the README/report generation can reference, or at minimum note the script run date/seed alongside any reported numbers.

## Error Handling

**Strategy:** None. The script has no `tryCatch`, no input validation, and no error handling of any kind.

**Patterns:**
- Implicit reliance on R/`caret`/`dplyr` default error messages if something fails (e.g., missing CSV, column rename mismatch)
- `drop_na()` is the only "defensive" step, silently discarding any row with NA in the final feature set rather than reporting how many rows were dropped

## Cross-Cutting Concerns

**Logging:** None — all visibility comes from default R console printing of `summary()`, `cor()`, `varImp()`, `coef()`, and `postResample()` results; nothing is written to a log file.

**Validation:** None — no schema validation, no checks that expected columns/levels exist in `HousingPrices.csv` before encoding (e.g., `case_when()` blocks assume specific string values like `"RL"`, `"Ex"`, `"Fin"` are present and silently map anything unmatched to `0`, see `TRUE ~ 0` fallback in each block).

**Authentication:** Not applicable — local, offline analytical script with no network or auth surface.

---

*Architecture analysis: 2026-06-21*

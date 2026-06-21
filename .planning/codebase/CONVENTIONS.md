# Coding Conventions

**Analysis Date:** 2026-06-21

## Project Type

This is a single-script R analysis project for an academic BI course, not a software application. There is one source file, `BiProjectCode FINAL.R` (133 lines), executed top-to-bottom in an interactive R session (e.g. RStudio) rather than invoked as a CLI tool or library. Conventions below reflect academic/exploratory data-analysis style, not production software engineering style.

## Naming Patterns

**Files:**
- Single script with a descriptive, human-readable name and spaces: `BiProjectCode FINAL.R`. No kebab-case/snake_case file naming convention exists because there is only one code file.
- Dataset file uses PascalCase: `HousingPrices.csv`.
- Report/output file uses Title Case with spaces: `Housing Price Prediction.pdf`.

**Variables:**
- Mixed case styles for data frames: `snake_case` for derived/intermediate data frames (`housing_numeric`, `housing_train`, `housing_test`, `trainIndex`).
- `camelCase` for some variables (`trainIndex`).
- `PascalCase`/capitalized for a couple of top-level objects (`Correlations`).
- Encoded numeric versions of categorical columns are suffixed with `N` (e.g. `MSZoningN`, `CentralAirN`, `GarageFinishN`, `KitchenQualN`, `SaleConditionN`). **Follow this `<OriginalColumnName>N` suffix pattern when adding new encoded/derived columns.**
- Model objects are suffixed `_model` (`rf_model`, `lasso_model`); prediction vectors are suffixed `_predictions` (`rf_predictions`, `lasso_predictions`). **Follow this `<algorithm>_model` / `<algorithm>_predictions` pattern for any new model added.**
- `control` and `tunegrid`/`lasso_grid` are reused/reassigned across the Random Forest and LASSO sections rather than given unique names per model — note this as an existing (non-strict) pattern, not one to copy if it risks confusion in new code.

**Functions:**
- No user-defined functions exist in the script. All logic uses base R / tidyverse / caret functions directly inline (`mutate()`, `case_when()`, `select()`, `train()`, `predict()`, `postResample()`). If new reusable logic is added, no existing function-naming convention is established — default to `snake_case` to match the dominant data-frame naming style.

## Code Style

**Formatting:**
- No formatter (no `styler`/`lintr` config present in the repo).
- Indentation is 2 spaces for multi-line `mutate()`/`case_when()`/`train()` calls (see lines 22–52, 77–82, 104–108 of `BiProjectCode FINAL.R`).
- Pipe operator `%>%` (magrittr/tidyverse pipe) is used for chained data transformations, not the base R `|>` pipe.
- Trailing commas are not used; arguments are comma-separated with the closing paren on its own line for multi-line calls.
- Inconsistent spacing around `=` in named arguments (e.g. `tuneGrid = tunegrid` has spaces, alignment varies between calls).

**Linting:**
- No linter configured (no `.lintr` file). Treat the existing script as the de facto style reference.

## Script Structure / Flow

The script is organized as a **linear, top-to-bottom narrative**, not as composable functions or modules:

1. Library imports (lines 1–5)
2. Data load + inspection (`read_csv`, `summary`, `colSums(is.na(...))`) (lines 7–14)
3. Data cleaning — drop high-NA columns (lines 16–18)
4. Feature engineering — encode categoricals to numeric via `case_when()` inside a single `mutate()` (lines 20–52)
5. Feature selection — `select()` down to the 10 modeling variables + target (lines 54–58)
6. NA drop on the final modeling frame (line 58)
7. Train/test split via `set.seed()` + `createDataPartition()` (lines 60–65)
8. Correlation + descriptive checks (line 67, 69)
9. Model 1: Random Forest with 10-fold CV grid search over `mtry` (lines 71–93)
10. Model 2: LASSO with 10-fold CV grid search over `lambda` (lines 96–118)
11. Descriptive statistics block at the end (`summary()`, repeated `sd()` calls per column) (lines 120–132)

**When extending this script:** add new models as a new numbered section following the same Random Forest/LASSO template — `set.seed(123)`, `trainControl(method = "cv", number = 10)`, a `tuneGrid`/`expand.grid`, `train()`, `predict()` on the held-out test set, then `postResample()` for RMSE/R²/MAE. Keep each model's CV/fit/predict/evaluate block self-contained.

## Reproducibility Pattern

- `set.seed(123L)` is called once before `createDataPartition()` and `set.seed(123)` is called again before each model fit (`rf_model`, `lasso_model`). **Always reseed with `123` immediately before any stochastic operation (sampling, CV fold assignment, RF training) to keep results reproducible** — this is the established pattern even though it means seeding multiple times in one script.

## Comments

**When to Comment:**
- Section headers use a single `#` comment in Title Case or ALL CAPS to mark major phases, e.g. `# Cleaning the data`, `# RANDOM FOREST - with 10 fold CV`, `### LASSO REGRESSION`, `##Descriptive Statistics`. **Use a short `#`-prefixed banner comment before each major analysis phase.**
- Inline comments explain *intent* of a transformation rather than syntax, e.g. `#Mutating seemingly important categorical variables to numeric`, `# Droping features with too many NA values`, `# Seperate the into test/train data`.
- Result annotations are left as trailing comments after a statement, e.g. `rf_model$bestTune #MTRY of 3 is best tune`. **When a line produces a key tunable/diagnostic result, annotate it inline with the interpreted value.**
- Minor spelling inconsistencies exist in comments ("Droping", "Seperate") — not corrected; do not treat as a hard convention but do not feel obligated to "fix" historical comments if extending the script.

**No TODO/FIXME markers** are present anywhere in the script.

## Error Handling

- **No explicit error handling exists** (no `tryCatch`, no input validation, no assertions). The script relies on R erroring naturally and the user re-running interactively.
- NA handling is the only defensive measure: columns with excessive missingness are dropped via `select(-c(...))`, and `drop_na()` is applied once to the final modeling frame before any train/test split. **Follow this pattern for new features: inspect with `colSums(is.na(df))`, drop or impute, then `drop_na()` on the final modeling subset before splitting.**
- Categorical encoding via `case_when()` always includes a `TRUE ~ 0` fallback (default/"other" bucket) except for `CentralAirN`, which only handles `"Y"` and `"N"` and will silently produce `NA` for any other value. **When adding new `case_when()` encodings, include an explicit `TRUE ~ <default>` fallback to avoid unintended `NA`s**, matching the majority pattern in this file (`MSZoningN`, `GarageFinishN`, `KitchenQualN`, `SaleConditionN` all do this; `CentralAirN` is the one exception/gap).

## Logging

- No structured logging or `print()`/`cat()` calls used for status reporting. The script relies entirely on R's auto-printing of expression results at the console (`summary(housing)`, `rf_model$bestTune`, `coef(...)`) when run interactively line-by-line.

## Function/Module Design

- Not applicable — no user-defined functions or modules. If this project grows, extracting the cleaning/encoding block (lines 7–58) and each model-training block (lines 71–93, 96–118) into named functions (`clean_housing_data()`, `fit_random_forest()`, `fit_lasso()`) would be the natural refactor, following the `snake_case` naming already used for data objects.

---

*Convention analysis: 2026-06-21*
*Update when patterns change*

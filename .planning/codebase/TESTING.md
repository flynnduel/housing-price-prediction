# Testing Patterns

**Analysis Date:** 2026-06-21

## Test Framework

**Runner:**
- None. There is no automated testing framework in this repository (no `testthat`, no `tinytest`, no CI test workflow).
- No test files, test directories, or test configuration exist anywhere in the repo (`BiProjectCode FINAL.R`, `HousingPrices.csv`, `Housing Price Prediction.pdf`, `README.md` are the only project artifacts).

**Assertion Library:**
- Not applicable — no assertion library is used or imported.

**Run Commands:**
```bash
# No test runner exists. The "validation" workflow is:
# 1. Open BiProjectCode FINAL.R in RStudio (or `Rscript "BiProjectCode FINAL.R"`)
# 2. Run top-to-bottom interactively
# 3. Visually inspect console output / plots at each step
```

## Test File Organization

Not applicable. There are no `*.test.R`, `*_test.R`, or `tests/` directory conventions to follow because no automated tests exist.

## What Validation Actually Exists (Manual / Statistical, Not Automated Tests)

This project substitutes statistical model evaluation for software tests. The closest equivalents to "testing" present in `BiProjectCode FINAL.R` are:

**1. Train/test split for out-of-sample validation:**
```r
set.seed(123L)
trainIndex <- createDataPartition(housing_numeric$SalePrice, p = 0.7, list = FALSE)
housing_train <- housing_numeric[trainIndex, ]
housing_test  <- housing_numeric[-trainIndex, ]
```
70/30 split, seeded for reproducibility (`BiProjectCode FINAL.R:61-65`).

**2. Cross-validation as the in-training "test":**
```r
control <- trainControl(method = "cv", number = 10)
rf_model <- train(SalePrice ~ ., data = housing_train, method = "rf",
                   tuneGrid = tunegrid, trControl = control, importance = TRUE)
```
Both Random Forest (`BiProjectCode FINAL.R:71-93`) and LASSO (`BiProjectCode FINAL.R:96-118`) use 10-fold CV via `caret::trainControl(method = "cv", number = 10)` to select hyperparameters (`mtry` for RF, `lambda` for LASSO) before touching the held-out test set.

**3. Held-out evaluation metrics ("assertions" in spirit):**
```r
rf_predictions <- predict(rf_model, housing_test)
postResample(pred = rf_predictions, obs = housing_test$SalePrice)
```
`postResample()` (`caret`) is called once per model against `housing_test` to report RMSE, R², and MAE (`BiProjectCode FINAL.R:86-88` for RF, `BiProjectCode FINAL.R:114-116` for LASSO). These numeric outputs are the de facto "pass/fail" signal — there is no scripted threshold check (e.g. no `stopifnot(rmse < X)`); a human reads the printed values and judges them against expectations documented in `README.md` (RF: RMSE 34,461, R² 0.805, MAE 19,480; LASSO: RMSE 38,000, R² 0.762, MAE 24,000).

**4. Descriptive/sanity checks (informal data validation, not assertions):**
```r
summary(housing)
colSums(is.na(housing))
summary(housing_train$SalePrice)
summary(housing_numeric)
sd(housing_numeric$SalePrice)
```
These calls (`BiProjectCode FINAL.R:12,14,69,121-132`) are used to eyeball missingness, distributions, and variance before and after cleaning. They are diagnostic prints, not automated checks — nothing fails the script if values look wrong.

**5. Visual/diagnostic plots:**
```r
varImpPlot(rf_model$finalModel, sort = TRUE, main = "Variable Importance")
plot(lasso_model)
```
(`BiProjectCode FINAL.R:90-92, 110`) Used for human visual inspection of variable importance and the LASSO lambda tuning curve. Tableau dashboards (external to this repo, described in `README.md`) provide further visual validation of relationships (price vs. garage capacity, price vs. quality, etc.).

## Coverage

**Requirements:** None. No coverage concept applies to a one-shot analysis script.

## Recommendations If Tests Are Ever Added

Since this is a single-script analysis project, "tests" would most usefully take the form of a lightweight `testthat` suite (or a `tinytest` suite, given its zero-dependency footprint) verifying:
- Data loading: `HousingPrices.csv` loads with the expected column count and no unexpected encoding errors.
- Cleaning step: the 6 dropped columns (`LotFrontage`, `Alley`, `FireplaceQu`, `PoolQC`, `Fence`, `MiscFeature`) are absent post-cleaning.
- Encoding correctness: each `case_when()`-derived column (`MSZoningN`, `CentralAirN`, `GarageFinishN`, `KitchenQualN`, `SaleConditionN`) maps known category values to the expected integer and has no unexpected `NA`s (this would catch the `CentralAirN` fallback gap noted in `CONVENTIONS.md`).
- Split reproducibility: re-running `createDataPartition()` with `set.seed(123L)` produces an identical `trainIndex`.
- Model regression check: re-fitting `rf_model`/`lasso_model` with the same seed and CV settings yields `postResample()` metrics within a small tolerance of the values recorded in `README.md`, to catch silent regressions from `caret`/`randomForest`/`glmnet` version drift.

These would require restructuring the script's cleaning/encoding/modeling logic into callable functions first (see `CONVENTIONS.md` → Function/Module Design), since `testthat` tests target functions, not top-level script side effects.

---

*Testing analysis: 2026-06-21*
*Update when test patterns change*

# Housing Price Prediction

What actually drives a home's sale price, and can you build a model a buyer would trust? The Kaggle housing dataset hands you 81 features, most of them noise. The job was finding the ones that matter, running two models against each other, and being clear about what each one is good for.

---

## Business context

Buyers usually can't tell which features justify a premium. Developers don't always know which upgrades pay off. A lot of price gouging just comes down to an opaque market. A model that surfaces the real drivers of fair market value helps the buyer, the seller, and the developer at once, and I built it with all three in mind from the start.

**Target variable:** SalePrice (continuous, dollars)  
**Dataset:** Kaggle Housing Prices Competition, 1,460 observations, 81 features

---

## Key findings

Overall quality and above-ground living area are the two heavyweights, correlating with sale price at 0.80 and 0.72. Garage capacity carries more weight than most buyers would guess: a 3-car garage averaged $310K against $103K for no garage at all. The quality-to-price curve bends upward rather than running straight, so the jump from a quality rating of 8 to 9 adds more value than 4 to 5 does. Sale condition and zoning, on the other hand, barely moved anything (correlation around 0.24 each), and LASSO dropped them, which is worth knowing before you overpay on a neighborhood classification. Newer builds consistently command more, and the trend steepens after 1980.

---

## Models compared

| Model | RMSE | R² | MAE |
|---|---|---|---|
| Random Forest | 34,461 | 0.805 | 19,480 |
| LASSO | 38,000 | 0.762 | 24,000 |

Random Forest explained 80.5% of the variance. LASSO trailed it but pulled its weight in a different way: it mapped directionality, which Random Forest won't do. KitchenQual at +$17,914, OverallQual at +$17,143, and GarageCars at +$12,517 carried the largest positive coefficients. Both models landed on the same short list of variables that matter most, which is reassuring.

---

## Feature selection

Started at 81 variables, cut to 10 based on market relevance and correlation with SalePrice. Out went the redundant ones (half-bathrooms, say), the hard-to-interpret ones, and anything structurally unlikely to move price. What stayed:

`OverallQual` (the strongest single predictor), `GrLivArea` (above-ground sq ft), `GarageCars`, `TotalBsmtSF`, `YearBuilt`, plus the encoded categoricals `KitchenQual`, `GarageFinish`, `MSZoning`, `SaleCondition`, and `CentralAir`.

`GrLivArea` and `TotalBsmtSF` correlate at 0.45, so there's some multicollinearity there. It's mild enough that I monitored it rather than dropping either one.

---

## Approach

Data prep:
- Dropped 6 features with too much missing data (LotFrontage, Alley, FireplaceQu, PoolQC, Fence, MiscFeature)
- Encoded ordinal categoricals with explicit ordering, so KitchenQual runs Ex=5 down to Po=1
- Split 70/30 with `createDataPartition()`

Modeling:
- Random Forest ran 10-fold CV with a full `mtry` grid search, best tune at mtry=3
- LASSO ran 10-fold CV with lambda over `10^seq(3, -3, length=100)`

Visualization: Tableau dashboards for sale price by garage capacity, by overall quality, the price distribution histogram, living area against price, and median price over time by year built.

---

## Recommendations

If you're buying, watch overall quality and above-ground square footage; almost everything else is secondary. If you're developing, kitchen quality and garage capacity give you the cleanest return on a targeted upgrade, with central air and garage finish close behind. If you're analyzing, run Random Forest for the price estimate and LASSO for the direction of each effect, because they answer different questions and work better as a pair.

---

## Limitations

The model reflects one region and a snapshot in time, not a live market. The things that move a sale but don't sit in the data (curb appeal, school district, neighborhood reputation) aren't in the model either. Use the output as an informed starting point, not a final number.

---

## Files

```
housing-price-prediction/
├── BiProjectCode FINAL.R          # Cleaning, encoding, modeling, evaluation
├── Housing Price Prediction.pdf   # Full writeup
├── HousingPrices.csv              # Dataset (public Kaggle competition set)
└── README.md
```

---

## Tools

R, caret, randomForest, glmnet, tidyverse, Tableau

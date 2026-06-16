library(tidyverse)
library(caret)
library(glmnet)
library(randomForest)
library(dplyr)

# Cleaning the data
getwd()

housing <- read_csv("HousingPrices.csv")

summary(housing)

colSums(is.na(housing))

# Droping features with too many NA values
housing <- housing %>%
  select(-c(LotFrontage, Alley, FireplaceQu, PoolQC, Fence, MiscFeature))

#Mutating seemingly important categorical variables to numeric
housing <- housing %>%
  mutate(
    MSZoningN = case_when(
      MSZoning == "RL" ~ 1,
      MSZoning == "RM" ~ 2,
      MSZoning == "FV" ~ 3,
      MSZoning == "RH" ~ 4,
      MSZoning == "C (all)" ~ 5,
      TRUE ~ 0
    ),
    CentralAirN = case_when(CentralAir == "Y" ~ 1, CentralAir == "N" ~ 0),
    GarageFinishN = case_when(
      GarageFinish == "Fin" ~ 3,
      GarageFinish == "RFn" ~ 2,
      GarageFinish == "Unf" ~ 1,
      TRUE ~ 0
    ),
    KitchenQualN = case_when(
      KitchenQual == "Ex" ~ 5,
      KitchenQual == "Gd" ~ 4,
      KitchenQual == "TA" ~ 3,
      KitchenQual == "Fa" ~ 2,
      KitchenQual == "Po" ~ 1,
      TRUE ~ 0
    ),
    SaleConditionN = case_when(
      SaleCondition == "Normal" ~ 1,
      SaleCondition == "Abnorml" ~ 2,
      SaleCondition == "Partial" ~ 3,
      TRUE ~ 0
    )
  )

housing_numeric <- housing %>%
  select(SalePrice, OverallQual, GrLivArea, GarageCars, TotalBsmtSF, YearBuilt,
         MSZoningN, CentralAirN, GarageFinishN, KitchenQualN, SaleConditionN)

housing_numeric <- drop_na(housing_numeric)

# Seperate the into test/train data
set.seed(123L)

trainIndex <- createDataPartition(housing_numeric$SalePrice, p = 0.7, list = FALSE)
housing_train <- housing_numeric[trainIndex, ]
housing_test <- housing_numeric[-trainIndex, ]

Correlations <- cor(housing_train)

summary(housing_train$SalePrice)

# RANDOM FOREST - with 10 fold CV
p <- ncol(housing_train) - 1
tunegrid <- expand.grid(mtry = 1:p)
control <- trainControl(method = "cv", number = 10)

set.seed(123)
rf_model <- train(SalePrice ~ ., 
                  data = housing_train,
                  method = "rf",
                  tuneGrid = tunegrid,
                  trControl = control,
                  importance = TRUE)

rf_model$bestTune #MTRY of 3 is best tune

rf_predictions <- predict(rf_model, housing_test)

postResample(pred = rf_predictions, obs = housing_test$SalePrice)

varImpPlot(rf_model$finalModel,
           sort = TRUE,
           main = "Variable Importance")
varImp(rf_model)


### LASSO REGRESSION
set.seed(123)

# Lasso w/ 10-fold cv
control <- trainControl(method = "cv", number = 10)
lasso_grid <- expand.grid(alpha = 1, 
                          lambda = 10^seq(3, -3, length = 100))

lasso_model <- train(SalePrice ~ ., 
                     data = housing_train,
                     method = "glmnet",
                     tuneGrid = lasso_grid,
                     trControl = control)

plot(lasso_model)

lasso_model$bestTune

lasso_predictions <- predict(lasso_model, housing_test)

postResample(pred = lasso_predictions, obs = housing_test$SalePrice)

coef(lasso_model$finalModel, s = lasso_model$bestTune$lambda)

##Descriptive Statistics
summary(housing_numeric)
sd(housing_numeric$SalePrice)
sd(housing_numeric$OverallQual)
sd(housing_numeric$GrLivArea)
sd(housing_numeric$GarageCars)
sd(housing_numeric$TotalBsmtSF)
sd(housing_numeric$YearBuilt)
sd(housing_numeric$MSZoningN)
sd(housing_numeric$CentralAirN)
sd(housing_numeric$GarageFinishN)
sd(housing_numeric$KitchenQualN)
sd(housing_numeric$SaleConditionN)


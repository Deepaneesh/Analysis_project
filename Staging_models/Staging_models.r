# Cleaning the Environment -----------------------------------------------

rm(list = ls())
gc()
set.seed(123)
options(scipen = 999)


# Libraries --------------------------------------------------------------

library(tidyverse)
library(janitor)
library(RVD)
library(magrittr)
library(AER)
library(corrplot)
library(lmtest)
library(car)
library(systemfit)
# Data -------------------------------------------------------------------

n <- 300

df <- data.frame(
  week = 1:n,

  tv_spend = runif(n, 20, 100),

  digital_spend = runif(n, 10, 80),

  promotion = runif(n, 0, 20),

  distribution = runif(n, 60, 100),

  competitor_price = runif(n, 80, 120),

  competitor_ad_spend = runif(n, 20, 100),

  seasonality = sin(2 * pi * (1:n) / 52)
)

# Unobserved demand factor
unobserved_demand <- rnorm(n, 0, 1)


# Our price
# Price is affected by competitor price AND unobserved demand
df$price <-
  100 +
  0.40 * df$competitor_price +
  0.03 * df$competitor_ad_spend -
  5 * unobserved_demand +
  rnorm(n, 0, 2)


# Our sales
df$sales <-
  5000 -
  35 * df$price +
  20 * df$tv_spend +
  25 * df$digital_spend +
  60 * df$promotion +
  30 * df$distribution +
  300 * df$seasonality +
  800 * unobserved_demand +
  rnorm(n, 0, 150)


head(df)

# OLS Model ---------------------------------------------------------------

lm_model <- lm(
  sales ~ price +
    tv_spend +
    digital_spend +
    promotion +
    distribution +
    seasonality,
  data = df
)

summary(lm_model)

bptest(lm_model)

data1 <- df

data1$error <- lm_model$residuals

data1 %>%
  cor() %>%
  corrplot(method = "number", tl.col = "black", tl.srt = 45, diag = FALSE)

model_2sls <- ivreg(
  sales ~ price +
    tv_spend +
    digital_spend +
    promotion +
    distribution +
    seasonality |

    competitor_price +
      competitor_ad_spend +
      tv_spend +
      digital_spend +
      promotion +
      distribution +
      seasonality,

  data = df
)

summary(model_2sls)

model_2sls$terms

data2 <- df
data2$error <- model_2sls$residuals

data2 %>%
  cor() %>%
  corrplot(method = "number", tl.col = "black", tl.srt = 45, diag = FALSE)


# 3SLS -------------------------------------------------------------------

# Install once if needed
# install.packages("systemfit")

library(systemfit)

# =========================================================
# 1. Create synthetic data
# =========================================================

set.seed(123)

n <- 200

data <- data.frame(
  tv_spend = runif(n, 50, 500),
  digital_spend = runif(n, 30, 300),
  promotion = runif(n, 10, 100),
  distribution = runif(n, 50, 200),
  competitor_price = runif(n, 80, 150),
  competitor_ad_spend = runif(n, 30, 250)
)

# Create price
data$price <- 80 +
  0.4 * data$competitor_price +
  0.05 * data$competitor_ad_spend +
  0.03 * data$distribution +
  rnorm(n, 0, 5)

# Create sales
data$sales <- 500 +
  0.5 * data$tv_spend +
  0.3 * data$digital_spend +
  2 * data$promotion +
  0.8 * data$distribution -
  2 * data$price +
  rnorm(n, 0, 20)


# =========================================================
# 2. Split into train and test
# =========================================================

set.seed(123)

train_index <- sample(
  1:n,
  size = floor(0.8 * n)
)

train <- data[train_index, ]

test <- data[-train_index, ]


# Check
dim(train)
dim(test)

head(train)
head(test)


# =========================================================
# 3. Sales equation
# =========================================================

eq_sales <- sales ~ price +
  tv_spend +
  digital_spend +
  promotion +
  distribution


# =========================================================
# 4. Price equation
# =========================================================

eq_price <- price ~ competitor_price +
  competitor_ad_spend +
  distribution


# =========================================================
# 5. Create system
# =========================================================

system <- list(
  sales = eq_sales,
  price = eq_price
)


# =========================================================
# 6. Define instruments
# =========================================================

instruments <- ~ tv_spend +
  digital_spend +
  promotion +
  distribution +
  competitor_price +
  competitor_ad_spend


# =========================================================
# 7. Fit 3SLS using TRAIN data
# =========================================================

model_3sls <- systemfit(
  system,
  method = "3SLS",
  inst = instruments,
  data = train
)


# =========================================================
# 8. View model
# =========================================================

summary(model_3sls)


# =========================================================
# 9. Predict on TEST data
# =========================================================

pred_sales <- predict(
  model_3sls$eq[[1]],
  newdata = test
)

pred_price <- predict(
  model_3sls$eq[[2]],
  newdata = test
)


# =========================================================
# 10. Compare actual vs predicted
# =========================================================

test_results <- data.frame(
  actual_sales = test$sales,
  predicted_sales = pred_sales,
  actual_price = test$price,
  predicted_price = pred_price
)

head(test_results)


# =========================================================
# 11. Calculate RMSE
# =========================================================

rmse_sales <- sqrt(
  mean(
    (test_results$actual_sales - test_results$fit)^2,
    na.rm = TRUE
  )
)

rmse_price <- sqrt(
  mean(
    (test_results$actual_price - test_results$fit.1)^2,
    na.rm = TRUE
  )
)

rmse_sales
rmse_price

# Cleaning the Environment -----------------------------------------------

rm(list = ls())
gc()
set.seed(123)
options(scipen = 999)


# Libraries --------------------------------------------------------------

library(tidyverse)
library(RVD)
library(magrittr)
library(mgcv)

# Data -------------------------------------------------------------------

n_store <- 10
n_week <- 104

data <- expand.grid(
  store = 1:n_store,
  week = 1:n_week
)

# Sort properly
data <- data[order(data$store, data$week), ]

# Store-specific baseline
store_effect <- rnorm(
  n_store,
  mean = 0,
  sd = 80
)

data$store_effect <- store_effect[data$store]

# Seasonal pattern
data$seasonality <-
  80 * sin(2 * pi * data$week / 52) + 40 * cos(2 * pi * data$week / 52)

# TV spend
data$tv_spend <-
  100 +
  0.6 * data$week +
  rnorm(nrow(data), 0, 20)

# Digital spend
data$digital_spend <-
  60 +
  0.4 * data$week +
  rnorm(nrow(data), 0, 15)

# Promotion
data$promotion <- rbinom(
  nrow(data),
  size = 1,
  prob = 0.25
)

# Holiday
data$holiday <- ifelse(
  data$week %% 52 %in% c(48, 49, 50, 51, 52),
  1,
  0
)

# Price
data$price <-
  100 +
  rnorm(nrow(data), 0, 5)

# Nonlinear TV response
tv_effect <-
  180 * log1p(data$tv_spend)

# Nonlinear digital response
digital_effect <-
  140 * sqrt(data$digital_spend)

# Price has a nonlinear negative effect
price_effect <-
  -2 * (data$price - 100) - 0.03 * (data$price - 100)^2

# Generate sales
data$sales <-
  300 +
  data$store_effect +
  tv_effect +
  digital_effect +
  100 * data$promotion +
  150 * data$holiday +
  data$seasonality +
  price_effect +
  rnorm(nrow(data), 0, 40)

# Remove intermediate variable
data$store_effect <- NULL

# Look at the data
head(data)
rm(digital_effect, price_effect, tv_effect, store_effect, n_store, n_week)


# GAM model --------------------------------------------------------------

library(mgcv)

gam_model <- gam(
  sales ~
    s(tv_spend) +
    s(digital_spend) +
    s(price) +
    promotion +
    holiday,
  data = data,
  method = "REML"
)

summary(gam_model)

par(mfrow = c(2, 2))

plot(
  gam_model,
  shade = TRUE,
  pages = 1
)

gam_store <- gam(
  sales ~
    s(tv_spend) +
    s(digital_spend) +
    s(price) +
    promotion +
    holiday +
    s(store, bs = "re"),
  data = data,
  method = "REML"
)

summary(gam_store)

plot(
  gam_store,
  shade = TRUE,
  pages = 1
)

data$predicted_sales <- predict(
  gam_model,
  newdata = data
)

head(data[, c("sales", "predicted_sales")])

data %>%
  ggplot(aes(x = week)) +
  geom_line(aes(y = sales, color = "Actual Sales")) +
  geom_line(aes(y = predicted_sales, color = "Predicted Sales")) +
  labs(
    title = "Actual vs Predicted Sales",
    x = "Week",
    y = "Sales"
  ) +
  scale_color_manual(
    name = "Legend",
    values = c("Actual Sales" = "blue", "Predicted Sales" = "red")
  ) +
  theme_minimal()

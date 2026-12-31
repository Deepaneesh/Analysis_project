# Cleaning the Environment -----------------------------------------------
rm(list = ls())
gc()
set.seed(123)
options(scipen = 999)

# libraries --------------------------------------------------------------
library(tidyverse)
library(janitor)
library(magrittr)


# Function ---------------------------------------------------------------

add_fourier_series <- function(data, t, period = 52, k = 1) {
  for (i in 1:k) {
    data[[paste0("fourier_sin_", i)]] <-
      sin(2 * pi * i * data[[t]] / period)

    data[[paste0("fourier_cos_", i)]] <-
      cos(2 * pi * i * data[[t]] / period)
  }

  return(data)
}


# Data -------------------------------------------------------------------

df <- data.frame(
  t = 1:104,
  sales = rnorm(104, 100, 10)
)

df %<>%
  add_fourier_series(
    t = "t",
    period = 52,
    k = 2
  )

lm(sales ~ ., data = df) %>% summary()

# Cleaning the Environment ------------------------------------------------

rm(list = ls())
gc()
set.seed(123)
options(scipen = 999)


# Libraries ---------------------------------------------------------------

library(tidyverse)
library(magrittr)
library(geepack) # for GEE modeling

data <- data.frame(
  store = rep(1:10, each = 4),
  week = rep(1:4, times = 10),

  tv_spend = c(
    100,
    120,
    110,
    140,
    80,
    90,
    100,
    110,
    150,
    160,
    140,
    170,
    70,
    85,
    90,
    100,
    130,
    145,
    135,
    155,
    95,
    105,
    115,
    125,
    180,
    190,
    175,
    200,
    60,
    75,
    80,
    90,
    115,
    125,
    120,
    140,
    105,
    115,
    125,
    135
  ),

  digital_spend = c(
    50,
    55,
    60,
    70,
    40,
    45,
    50,
    55,
    80,
    85,
    75,
    90,
    35,
    40,
    45,
    50,
    65,
    70,
    68,
    75,
    45,
    50,
    55,
    60,
    90,
    95,
    88,
    100,
    30,
    35,
    40,
    45,
    55,
    60,
    58,
    65,
    50,
    55,
    60,
    65
  ),

  promotion = c(
    0,
    1,
    0,
    1,
    0,
    0,
    1,
    1,
    1,
    1,
    0,
    1,
    0,
    0,
    1,
    1,
    0,
    1,
    0,
    1,
    0,
    0,
    1,
    1,
    1,
    1,
    0,
    1,
    0,
    0,
    1,
    1,
    0,
    1,
    0,
    1,
    0,
    0,
    1,
    1
  ),

  sales = c(
    520,
    610,
    570,
    680,
    450,
    470,
    550,
    590,
    720,
    760,
    680,
    810,
    400,
    430,
    500,
    540,
    620,
    700,
    650,
    750,
    480,
    510,
    580,
    620,
    850,
    890,
    820,
    930,
    370,
    410,
    470,
    510,
    550,
    630,
    590,
    690,
    500,
    530,
    600,
    650
  )
)

library(geepack)

# GEE model --------------------------------------------------------------

gee_model1 <- geeglm(
  sales ~ tv_spend + digital_spend + promotion,
  id = store,
  data = data,
  corstr = "ar1"
)

summary(gee_model1)

gee_model2 <- geeglm(
  sales ~ tv_spend + digital_spend + promotion,
  id = store,
  data = data,
  corstr = "exchangeable"
)

gee_model3 <- geeglm(
  sales ~ tv_spend + digital_spend + promotion,
  id = store,
  data = data,
  corstr = "independence"
)

gee_model4 <- geeglm(
  sales ~ tv_spend + digital_spend + promotion,
  id = store,
  data = data,
  corstr = "unstructured"
)

QIC(gee_model1, gee_model2, gee_model3, gee_model4) %>%
  as.data.frame() %>%
  rownames_to_column("Model") %>%
  arrange(QIC) %>%
  print()

summary(gee_model1)

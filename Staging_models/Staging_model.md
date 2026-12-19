OLS vs 2SLS vs 3SLS: A Workflow for Endogenous Marketing Variables
================
Deepaneesh
2026-12-19

# Introduction

This document explains the difference between OLS, 2SLS, and 3SLS using
one simulated marketing dataset.

We will move step by step from:

1.  Data generation
2.  Data exploration
3.  Correlation analysis
4.  OLS
5.  Endogeneity
6.  Control-function approach
7.  2SLS
8.  Hausman/Durbin-Wu-Hausman test
9.  3SLS
10. 2SLS vs 3SLS Hausman test
11. Model comparison
12. Prediction
13. Final interpretation

## 1. Load packages

``` r
# Load all packages required for the analysis.
# These packages are used for regression, instrumental variables,
# system estimation, diagnostics, correlation plots, and visualization.

library(AER)
```

    ## Loading required package: car

    ## Warning: package 'car' was built under R version 4.4.3

    ## Loading required package: carData

    ## Loading required package: lmtest

    ## Warning: package 'lmtest' was built under R version 4.4.3

    ## Loading required package: zoo

    ## Warning: package 'zoo' was built under R version 4.4.3

    ## 
    ## Attaching package: 'zoo'

    ## The following objects are masked from 'package:base':
    ## 
    ##     as.Date, as.Date.numeric

    ## Loading required package: sandwich

    ## Warning: package 'sandwich' was built under R version 4.4.3

    ## Loading required package: survival

``` r
library(systemfit)
```

    ## Warning: package 'systemfit' was built under R version 4.4.3

    ## Loading required package: Matrix

    ## Warning: package 'Matrix' was built under R version 4.4.3

    ## 
    ## Please cite the 'systemfit' package as:
    ## Arne Henningsen and Jeff D. Hamann (2007). systemfit: A Package for Estimating Systems of Simultaneous Equations in R. Journal of Statistical Software 23(4), 1-40. http://www.jstatsoft.org/v23/i04/.
    ## 
    ## If you have questions, suggestions, or comments regarding the 'systemfit' package, please use a forum or 'tracker' at systemfit's R-Forge site:
    ## https://r-forge.r-project.org/projects/systemfit/

``` r
library(lmtest)
library(car)
library(sandwich)
library(corrplot)
```

    ## corrplot 0.95 loaded

``` r
library(ggplot2)
```

    ## Warning: package 'ggplot2' was built under R version 4.4.3

``` r
library(knitr)
```

    ## Warning: package 'knitr' was built under R version 4.4.3

## 2. Create the dataset

First, we create one simulated weekly marketing dataset.

The dataset contains variables such as:

- TV spend
- Digital spend
- Promotion
- Distribution
- Price
- Competitor price
- Competitor advertising spend
- Seasonality
- Sales

We also introduce an unobserved demand shock.

The purpose of this hidden variable is to create a situation where price
becomes correlated with the error term in the sales equation. This
allows us to demonstrate why OLS can become biased and why
instrumental-variable methods such as 2SLS can be useful.

``` r
set.seed(123)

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

# Unobserved demand shock.
# This variable is intentionally NOT included in the final model.

unobserved_demand <- rnorm(n, 0, 1)

# Price equation.
# The hidden demand shock affects price, creating endogeneity.

df$price <- 100 +
  0.40 * df$competitor_price +
  0.03 * df$competitor_ad_spend -
  5 * unobserved_demand +
  rnorm(n, 0, 2)

# Sales equation.
# The same hidden demand shock also affects sales.

df$sales <- 5000 -
  35 * df$price +
  20 * df$tv_spend +
  25 * df$digital_spend +
  60 * df$promotion +
  30 * df$distribution +
  300 * df$seasonality +
  800 * unobserved_demand +
  rnorm(n, 0, 150)

head(df)
```

    ##   week tv_spend digital_spend promotion distribution competitor_price
    ## 1    1 43.00620      64.92027  4.744594     96.94797        114.34366
    ## 2    2 83.06441      10.66009 13.729807     81.70393        115.49539
    ## 3    3 52.71815      64.53461  4.516368     94.09458         99.56366
    ## 4    4 90.64139      61.05735  6.369892     83.34251        108.72367
    ## 5    5 95.23738      54.10923  3.479676     86.73295         99.46822
    ## 6    6 23.64452      43.66376 16.028592     80.45258        119.54835
    ##   competitor_ad_spend seasonality    price    sales
    ## 1            95.04226   0.1205367 154.8990 4356.502
    ## 2            99.04026   0.2393157 151.6109 4288.970
    ## 3            56.50556   0.3546049 141.7257 6011.890
    ## 4            38.44920   0.4647232 134.9518 8043.135
    ## 5            75.63914   0.5680647 137.8939 7448.129
    ## 6            64.53059   0.6631227 155.0714 4530.643

## 3. Train-test split

We use the first 240 observations for model estimation and the final 60
observations for out-of-sample evaluation.

``` r
train <- df[1:240, ]
test  <- df[241:300, ]

nrow(train)
```

    ## [1] 240

``` r
nrow(test)
```

    ## [1] 60

## 4. Explore the data

Before fitting any model, we inspect the structure and summary
statistics of the variables.

``` r
str(train)
```

    ## 'data.frame':    240 obs. of  10 variables:
    ##  $ week               : int  1 2 3 4 5 6 7 8 9 10 ...
    ##  $ tv_spend           : num  43 83.1 52.7 90.6 95.2 ...
    ##  $ digital_spend      : num  64.9 10.7 64.5 61.1 54.1 ...
    ##  $ promotion          : num  4.74 13.73 4.52 6.37 3.48 ...
    ##  $ distribution       : num  96.9 81.7 94.1 83.3 86.7 ...
    ##  $ competitor_price   : num  114.3 115.5 99.6 108.7 99.5 ...
    ##  $ competitor_ad_spend: num  95 99 56.5 38.4 75.6 ...
    ##  $ seasonality        : num  0.121 0.239 0.355 0.465 0.568 ...
    ##  $ price              : num  155 152 142 135 138 ...
    ##  $ sales              : num  4357 4289 6012 8043 7448 ...

``` r
summary(train)
```

    ##       week           tv_spend     digital_spend     promotion       
    ##  Min.   :  1.00   Min.   :20.05   Min.   :10.03   Min.   : 0.02383  
    ##  1st Qu.: 60.75   1st Qu.:41.27   1st Qu.:26.74   1st Qu.: 5.00871  
    ##  Median :120.50   Median :58.37   Median :41.85   Median : 9.79265  
    ##  Mean   :120.50   Mean   :60.27   Mean   :44.01   Mean   : 9.81252  
    ##  3rd Qu.:180.25   3rd Qu.:77.80   3rd Qu.:61.55   3rd Qu.:14.87626  
    ##  Max.   :240.00   Max.   :99.54   Max.   :79.96   Max.   :19.89873  
    ##   distribution   competitor_price competitor_ad_spend  seasonality      
    ##  Min.   :60.16   Min.   : 80.05   Min.   :20.49       Min.   :-1.00000  
    ##  1st Qu.:71.03   1st Qu.: 89.69   1st Qu.:41.58       1st Qu.:-0.66312  
    ##  Median :80.39   Median : 99.60   Median :59.11       Median : 0.12054  
    ##  Mean   :79.88   Mean   : 99.49   Mean   :60.25       Mean   : 0.05884  
    ##  3rd Qu.:89.10   3rd Qu.:109.16   3rd Qu.:81.73       3rd Qu.: 0.74851  
    ##  Max.   :99.70   Max.   :119.96   Max.   :99.71       Max.   : 1.00000  
    ##      price           sales     
    ##  Min.   :123.2   Min.   :1020  
    ##  1st Qu.:136.5   1st Qu.:4454  
    ##  Median :141.3   Median :5360  
    ##  Mean   :141.3   Mean   :5402  
    ##  3rd Qu.:146.0   3rd Qu.:6352  
    ##  Max.   :161.0   Max.   :9040

## 5. Correlation analysis

Correlation analysis helps us understand the linear relationships
between the variables.

However, correlation alone cannot establish causality and cannot
determine whether a variable is endogenous.

``` r
cor_matrix <- cor(
  train[, c(
    "sales",
    "price",
    "tv_spend",
    "digital_spend",
    "promotion",
    "distribution",
    "competitor_price",
    "competitor_ad_spend"
  )]
)

round(cor_matrix, 2)
```

    ##                     sales price tv_spend digital_spend promotion distribution
    ## sales                1.00 -0.61     0.26          0.40      0.24         0.31
    ## price               -0.61  1.00     0.08          0.01      0.06        -0.03
    ## tv_spend             0.26  0.08     1.00         -0.06     -0.02         0.02
    ## digital_spend        0.40  0.01    -0.06          1.00      0.06         0.09
    ## promotion            0.24  0.06    -0.02          0.06      1.00         0.14
    ## distribution         0.31 -0.03     0.02          0.09      0.14         1.00
    ## competitor_price    -0.16  0.70     0.05          0.08     -0.01        -0.06
    ## competitor_ad_spend -0.07  0.17     0.03          0.02     -0.12         0.01
    ##                     competitor_price competitor_ad_spend
    ## sales                          -0.16               -0.07
    ## price                           0.70                0.17
    ## tv_spend                        0.05                0.03
    ## digital_spend                   0.08                0.02
    ## promotion                      -0.01               -0.12
    ## distribution                   -0.06                0.01
    ## competitor_price                1.00                0.09
    ## competitor_ad_spend             0.09                1.00

``` r
corrplot(
  cor_matrix,
  method = "color",
  type = "upper",
  tl.col = "black",
  tl.srt = 45
)
```

![](Staging_model_files/figure-gfm/correlation-plot-1.png)<!-- -->

## 6. Ordinary Least Squares

We first estimate a standard OLS regression.

The model assumes that the explanatory variables are uncorrelated with
the error term.

The main equation is:

Sales = β0 + β1 Price + β2 TV + β3 Digital + β4 Promotion + β5
Distribution + β6 Seasonality + Error

A key concern is `price`.

Because price is affected by the unobserved demand shock and the same
shock affects sales, price can be correlated with the error term in the
sales equation.

This violates the OLS exogeneity assumption.

``` r
ols_model <- lm(
  sales ~ price +
    tv_spend +
    digital_spend +
    promotion +
    distribution +
    seasonality,
  data = train
)

summary(ols_model)
```

    ## 
    ## Call:
    ## lm(formula = sales ~ price + tv_spend + digital_spend + promotion + 
    ##     distribution + seasonality, data = train)
    ## 
    ## Residuals:
    ##      Min       1Q   Median       3Q      Max 
    ## -1308.40  -410.70   -17.06   446.83  1507.24 
    ## 
    ## Coefficients:
    ##                Estimate Std. Error t value Pr(>|t|)    
    ## (Intercept)   16892.956    806.618  20.943  < 2e-16 ***
    ## price          -117.086      5.271 -22.215  < 2e-16 ***
    ## tv_spend         19.820      1.807  10.967  < 2e-16 ***
    ## digital_spend    26.649      1.951  13.656  < 2e-16 ***
    ## promotion        52.001      6.878   7.560 9.18e-13 ***
    ## distribution     27.025      3.637   7.431 2.03e-12 ***
    ## seasonality     381.652     56.185   6.793 9.08e-11 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 606.5 on 233 degrees of freedom
    ## Multiple R-squared:  0.8049, Adjusted R-squared:  0.7999 
    ## F-statistic: 160.2 on 6 and 233 DF,  p-value: < 2.2e-16

## 7. OLS diagnostics

We inspect the residuals and basic diagnostic plots.

``` r
par(mfrow = c(2, 2))

plot(ols_model)
```

![](Staging_model_files/figure-gfm/ols-diagnostics-1.png)<!-- -->

``` r
par(mfrow = c(1, 1))
```

We can also use heteroskedasticity-robust standard errors.

``` r
coeftest(
  ols_model,
  vcov. = vcovHC(ols_model, type = "HC1")
)
```

    ## 
    ## t test of coefficients:
    ## 
    ##                 Estimate Std. Error  t value  Pr(>|t|)    
    ## (Intercept)   16892.9560   787.8993  21.4405 < 2.2e-16 ***
    ## price          -117.0856     4.8846 -23.9705 < 2.2e-16 ***
    ## tv_spend         19.8198     1.7850  11.1033 < 2.2e-16 ***
    ## digital_spend    26.6488     1.9897  13.3935 < 2.2e-16 ***
    ## promotion        52.0011     6.6926   7.7699 2.494e-13 ***
    ## distribution     27.0249     3.4394   7.8573 1.439e-13 ***
    ## seasonality     381.6522    55.3337   6.8973 4.946e-11 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

## 8. Understanding endogeneity

An explanatory variable is endogenous when it is correlated with the
error term.

In this example, `price` is the suspected endogenous variable.

Conceptually:

Price ↔ Unobserved demand shock ↔ Sales

Therefore:

Cov(Price, Error) ≠ 0

When this occurs, the OLS coefficient for price can be biased and OLS is
generally inconsistent.

To investigate this formally, we can use a control-function approach.

## 9. First-stage regression

The first stage predicts the endogenous variable using instruments and
other exogenous variables.

Here, `competitor_price` and `competitor_ad_spend` are used as
instruments for `price`.

``` r
first_stage <- lm(
  price ~
    competitor_price +
    competitor_ad_spend +
    tv_spend +
    digital_spend +
    promotion +
    distribution +
    seasonality,
  data = train
)

summary(first_stage)
```

    ## 
    ## Call:
    ## lm(formula = price ~ competitor_price + competitor_ad_spend + 
    ##     tv_spend + digital_spend + promotion + distribution + seasonality, 
    ##     data = train)
    ## 
    ## Residuals:
    ##      Min       1Q   Median       3Q      Max 
    ## -14.0800  -3.3738   0.0316   4.0149  13.3779 
    ## 
    ## Coefficients:
    ##                      Estimate Std. Error t value Pr(>|t|)    
    ## (Intercept)         93.017638   4.191527  22.192   <2e-16 ***
    ## competitor_price     0.449838   0.030537  14.731   <2e-16 ***
    ## competitor_ad_spend  0.038561   0.015005   2.570   0.0108 *  
    ## tv_spend             0.012825   0.015896   0.807   0.4206    
    ## digital_spend       -0.017251   0.017254  -1.000   0.3184    
    ## promotion            0.105111   0.060882   1.726   0.0856 .  
    ## distribution         0.002777   0.032087   0.087   0.9311    
    ## seasonality         -0.221422   0.496380  -0.446   0.6560    
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 5.341 on 232 degrees of freedom
    ## Multiple R-squared:  0.506,  Adjusted R-squared:  0.4911 
    ## F-statistic: 33.95 on 7 and 232 DF,  p-value: < 2.2e-16

The fitted values represent the component of price that can be explained
by the instruments and exogenous variables.

The residual represents the unexplained component of price.

``` r
v_hat <- residuals(first_stage)

head(v_hat)
```

    ##          1          2          3          4          5          6 
    ##  6.6074518  0.3214958  1.5213053 -9.3637703 -3.5538959  4.4766346

## 10. Control-function endogeneity test

We include the first-stage residual in the structural sales equation.

The logic is:

- If the residual is insignificant, there is no strong evidence that
  price is endogenous.
- If the residual is significant, it provides evidence that price is
  endogenous.

``` r
endog_test <- lm(
  sales ~
    price +
    tv_spend +
    digital_spend +
    promotion +
    distribution +
    seasonality +
    v_hat,
  data = train
)

coeftest(
  endog_test,
  vcov. = vcovHC(endog_test, type = "HC1")
)
```

    ## 
    ## t test of coefficients:
    ## 
    ##                 Estimate Std. Error t value  Pr(>|t|)    
    ## (Intercept)   7386.71878  577.52170  12.790 < 2.2e-16 ***
    ## price          -49.61446    3.89240 -12.746 < 2.2e-16 ***
    ## tv_spend        17.92719    0.96337  18.609 < 2.2e-16 ***
    ## digital_spend   26.20776    1.10207  23.780 < 2.2e-16 ***
    ## promotion       46.55382    3.70011  12.582 < 2.2e-16 ***
    ## distribution    28.96967    1.91158  15.155 < 2.2e-16 ***
    ## seasonality    396.10008   29.95337  13.224 < 2.2e-16 ***
    ## v_hat         -134.99715    5.39641 -25.016 < 2.2e-16 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

The hypothesis for the coefficient of `v_hat` is:

H0: Price is exogenous.

H1: Price is endogenous.

If the p-value for `v_hat` is below 0.05, we reject H0 and conclude that
there is evidence of endogeneity.

## 11. Two-Stage Least Squares

When an explanatory variable is endogenous, instrumental variables can
be used.

2SLS works in two stages.

### Stage 1

Predict the endogenous variable using valid instruments.

### Stage 2

Use the predicted component of the endogenous variable in the structural
equation.

We can estimate the complete procedure using `ivreg()`.

``` r
iv_model <- ivreg(
  sales ~
    price +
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
  data = train
)

summary(iv_model, diagnostics = TRUE)
```

    ## 
    ## Call:
    ## ivreg(formula = sales ~ price + tv_spend + digital_spend + promotion + 
    ##     distribution + seasonality | competitor_price + competitor_ad_spend + 
    ##     tv_spend + digital_spend + promotion + distribution + seasonality, 
    ##     data = train)
    ## 
    ## Residuals:
    ##      Min       1Q   Median       3Q      Max 
    ## -2096.42  -522.47   -45.57   448.65  2198.98 
    ## 
    ## Coefficients:
    ##               Estimate Std. Error t value Pr(>|t|)    
    ## (Intercept)   7386.719   1430.654   5.163 5.20e-07 ***
    ## price          -49.614      9.726  -5.101 6.99e-07 ***
    ## tv_spend        17.927      2.367   7.575 8.39e-13 ***
    ## digital_spend   26.208      2.547  10.288  < 2e-16 ***
    ## promotion       46.554      8.994   5.176 4.89e-07 ***
    ## distribution    28.970      4.751   6.098 4.42e-09 ***
    ## seasonality    396.100     73.343   5.401 1.63e-07 ***
    ## 
    ## Diagnostic tests:
    ##                  df1 df2 statistic p-value    
    ## Weak instruments   2 232     116.1  <2e-16 ***
    ## Wu-Hausman         1 232     551.5  <2e-16 ***
    ## Sargan             1  NA       0.0   0.988    
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 791.6 on 233 degrees of freedom
    ## Multiple R-Squared: 0.6676,  Adjusted R-squared: 0.6591 
    ## Wald test: 50.09 on 6 and 233 DF,  p-value: < 2.2e-16

## 12. Interpreting the 2SLS diagnostics

The `ivreg()` diagnostics provide tests related to the quality of the
instrumental-variable specification.

One important diagnostic is the Wu-Hausman test.

The hypotheses are:

H0: The suspected endogenous variable is actually exogenous. ( Price is
not affected by the outside variable)

H1: The suspected endogenous variable is endogenous. ( Price is affected
by the outside variable)

Therefore:

- p-value \< 0.05 → reject H0 → evidence of endogeneity.
- p-value \> 0.05 → fail to reject H0 → insufficient evidence of
  endogeneity.

If there is strong evidence of endogeneity, an IV/2SLS approach is
preferred over OLS, provided that the instruments are valid.

## 13. Instrument relevance

An instrument should be related to the endogenous variable.

In our example, the first-stage model allows us to inspect whether the
instruments explain price.

``` r
summary(first_stage)
```

    ## 
    ## Call:
    ## lm(formula = price ~ competitor_price + competitor_ad_spend + 
    ##     tv_spend + digital_spend + promotion + distribution + seasonality, 
    ##     data = train)
    ## 
    ## Residuals:
    ##      Min       1Q   Median       3Q      Max 
    ## -14.0800  -3.3738   0.0316   4.0149  13.3779 
    ## 
    ## Coefficients:
    ##                      Estimate Std. Error t value Pr(>|t|)    
    ## (Intercept)         93.017638   4.191527  22.192   <2e-16 ***
    ## competitor_price     0.449838   0.030537  14.731   <2e-16 ***
    ## competitor_ad_spend  0.038561   0.015005   2.570   0.0108 *  
    ## tv_spend             0.012825   0.015896   0.807   0.4206    
    ## digital_spend       -0.017251   0.017254  -1.000   0.3184    
    ## promotion            0.105111   0.060882   1.726   0.0856 .  
    ## distribution         0.002777   0.032087   0.087   0.9311    
    ## seasonality         -0.221422   0.496380  -0.446   0.6560    
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 5.341 on 232 degrees of freedom
    ## Multiple R-squared:  0.506,  Adjusted R-squared:  0.4911 
    ## F-statistic: 33.95 on 7 and 232 DF,  p-value: < 2.2e-16

The first-stage F-statistic is commonly inspected as a rough diagnostic
for instrument strength.

However, instrument validity requires more than simply having a strong
first-stage relationship.

An instrument should also satisfy the exclusion restriction: it should
not affect the structural outcome through channels other than the
endogenous variable.

## 14. OLS versus 2SLS

We can compare the main coefficients from OLS and 2SLS.

``` r
comparison <- data.frame(
  Variable = names(coef(ols_model)),
  OLS = coef(ols_model),
  TwoSLS = coef(iv_model)[names(coef(ols_model))]
)

kable(
  comparison,
  digits = 3,
  caption = "OLS versus 2SLS coefficients"
)
```

|               | Variable      |       OLS |   TwoSLS |
|:--------------|:--------------|----------:|---------:|
| (Intercept)   | (Intercept)   | 16892.956 | 7386.719 |
| price         | price         |  -117.086 |  -49.614 |
| tv_spend      | tv_spend      |    19.820 |   17.927 |
| digital_spend | digital_spend |    26.649 |   26.208 |
| promotion     | promotion     |    52.001 |   46.554 |
| distribution  | distribution  |    27.025 |   28.970 |
| seasonality   | seasonality   |   381.652 |  396.100 |

OLS versus 2SLS coefficients

The difference between OLS and 2SLS coefficients can be informative,
especially when endogeneity is suspected.

However, coefficient differences alone are not a formal Hausman test.

The formal endogeneity diagnostic should be considered together with the
economic reasoning and instrument validity.

## 15. System of equations

We now move from a single structural equation to a system of equations.

The system contains:

1.  A sales equation.
2.  A price equation.

``` r
eq_sales <- sales ~
  price +
  tv_spend +
  digital_spend +
  promotion +
  distribution +
  seasonality

eq_price <- price ~
  competitor_price +
  competitor_ad_spend

eq_system <- list(
  sales = eq_sales,
  price = eq_price
)
```

## 16. Define the instruments

We provide the instruments to `systemfit`.

``` r
instruments <- ~
  tv_spend +
  digital_spend +
  promotion +
  distribution +
  seasonality +
  competitor_price +
  competitor_ad_spend
```

## 17. Cross-equation residual correlation

One reason to consider a system estimator such as 3SLS is that the
disturbances across equations may be correlated.

We first estimate the equations separately and inspect their residuals.

``` r
sales_lm <- lm(
  eq_sales,
  data = train
)

price_lm <- lm(
  eq_price,
  data = train
)

res_sales <- residuals(sales_lm)
res_price <- residuals(price_lm)

r_cross <- cor(
  res_sales,
  res_price
)

r_cross
```

    ## [1] -0.5839241

A correlation close to zero indicates little evidence of correlation
between the equation disturbances.

A larger absolute correlation indicates that the equations may contain
common unobserved factors.

This is one reason a system estimator can potentially gain efficiency.

## 18. Estimate the system using 2SLS

We now estimate the complete system using systemfit’s 2SLS method.

``` r
fit_2sls <- systemfit(
  eq_system,
  method = "2SLS",
  inst = instruments,
  data = train
)

summary(fit_2sls)
```

    ## 
    ## systemfit results 
    ## method: 2SLS 
    ## 
    ##          N  DF       SSR detRCov   OLS-R2 McElroy-R2
    ## system 480 470 146018603 3393915 0.667637   0.833776
    ## 
    ##         N  DF         SSR         MSE      RMSE       R2   Adj R2
    ## sales 240 233 146011850.7 626660.3035 791.61879 0.667642 0.659084
    ## price 240 237      6752.3     28.4907   5.33767 0.496081 0.491828
    ## 
    ## The covariance matrix of the residuals
    ##           sales      price
    ## sales 626660.30 -3802.6406
    ## price  -3802.64    28.4907
    ## 
    ## The correlations of the residuals
    ##           sales     price
    ## sales  1.000000 -0.899948
    ## price -0.899948  1.000000
    ## 
    ## 
    ## 2SLS estimates for 'sales' (equation 1)
    ## Model Formula: sales ~ price + tv_spend + digital_spend + promotion + distribution + 
    ##     seasonality
    ## Instruments: ~tv_spend + digital_spend + promotion + distribution + seasonality + 
    ##     competitor_price + competitor_ad_spend
    ## 
    ##                 Estimate Std. Error  t value   Pr(>|t|)    
    ## (Intercept)   7386.71878 1430.65351  5.16318 5.2034e-07 ***
    ## price          -49.61446    9.72602 -5.10121 6.9945e-07 ***
    ## tv_spend        17.92719    2.36659  7.57512 8.3866e-13 ***
    ## digital_spend   26.20776    2.54733 10.28831 < 2.22e-16 ***
    ## promotion       46.55382    8.99376  5.17623 4.8873e-07 ***
    ## distribution    28.96967    4.75051  6.09822 4.4192e-09 ***
    ## seasonality    396.10008   73.34254  5.40069 1.6349e-07 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 791.618787 on 233 degrees of freedom
    ## Number of observations: 240 Degrees of Freedom: 233 
    ## SSR: 146011850.721772 MSE: 626660.303527 Root MSE: 791.618787 
    ## Multiple R-Squared: 0.667642 Adjusted R-Squared: 0.659084 
    ## 
    ## 
    ## 2SLS estimates for 'price' (equation 2)
    ## Model Formula: price ~ competitor_price + competitor_ad_spend
    ## Instruments: ~tv_spend + digital_spend + promotion + distribution + seasonality + 
    ##     competitor_price + competitor_ad_spend
    ## 
    ##                       Estimate Std. Error  t value Pr(>|t|)    
    ## (Intercept)         94.5763552  3.0843640 30.66316  < 2e-16 ***
    ## competitor_price     0.4482606  0.0302934 14.79732  < 2e-16 ***
    ## competitor_ad_spend  0.0361056  0.0148276  2.43502  0.01563 *  
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 5.337668 on 237 degrees of freedom
    ## Number of observations: 240 Degrees of Freedom: 237 
    ## SSR: 6752.295753 MSE: 28.490699 Root MSE: 5.337668 
    ## Multiple R-Squared: 0.496081 Adjusted R-Squared: 0.491828

This is different from the earlier `ivreg()` model.

The `ivreg()` model estimates one structural equation.

The `systemfit()` model estimates the equations together as a system.

## 19. Estimate the system using 3SLS

Three-Stage Least Squares combines:

- Instrumental-variable estimation
- System estimation
- Information about covariance between equation disturbances

``` r
fit_3sls <- systemfit(
  eq_system,
  method = "3SLS",
  inst = instruments,
  data = train
)

summary(fit_3sls)
```

    ## 
    ## systemfit results 
    ## method: 3SLS 
    ## 
    ##          N  DF       SSR detRCov  OLS-R2 McElroy-R2
    ## system 480 470 149861296 3103834 0.65889   0.846826
    ## 
    ##         N  DF         SSR         MSE     RMSE       R2   Adj R2
    ## sales 240 233 1.49855e+08 643152.5465 801.9679 0.658895 0.650111
    ## price 240 237 6.75263e+03     28.4921   5.3378 0.496055 0.491803
    ## 
    ## The covariance matrix of the residuals used for estimation
    ##           sales      price
    ## sales 626660.30 -3802.6406
    ## price  -3802.64    28.4907
    ## 
    ## The covariance matrix of the residuals
    ##          sales      price
    ## sales 643152.5 -3901.4033
    ## price  -3901.4    28.4921
    ## 
    ## The correlations of the residuals
    ##           sales     price
    ## sales  1.000000 -0.911384
    ## price -0.911384  1.000000
    ## 
    ## 
    ## 3SLS estimates for 'sales' (equation 1)
    ## Model Formula: sales ~ price + tv_spend + digital_spend + promotion + distribution + 
    ##     seasonality
    ## Instruments: ~tv_spend + digital_spend + promotion + distribution + seasonality + 
    ##     competitor_price + competitor_ad_spend
    ## 
    ##                 Estimate Std. Error  t value   Pr(>|t|)    
    ## (Intercept)   7104.43834 1368.04099  5.19315 4.5056e-07 ***
    ## price          -48.79589    9.66475 -5.04885 8.9620e-07 ***
    ## tv_spend        19.63011    1.03796 18.91212 < 2.22e-16 ***
    ## digital_spend   23.92005    1.12071 21.34364 < 2.22e-16 ***
    ## promotion       60.45698    4.04660 14.94019 < 2.22e-16 ***
    ## distribution    29.34469    2.07245 14.15942 < 2.22e-16 ***
    ## seasonality    366.49551   32.12343 11.40898 < 2.22e-16 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 801.967921 on 233 degrees of freedom
    ## Number of observations: 240 Degrees of Freedom: 233 
    ## SSR: 149854543.345896 MSE: 643152.546549 Root MSE: 801.967921 
    ## Multiple R-Squared: 0.658895 Adjusted R-Squared: 0.650111 
    ## 
    ## 
    ## 3SLS estimates for 'price' (equation 2)
    ## Model Formula: price ~ competitor_price + competitor_ad_spend
    ## Instruments: ~tv_spend + digital_spend + promotion + distribution + seasonality + 
    ##     competitor_price + competitor_ad_spend
    ## 
    ##                        Estimate  Std. Error  t value   Pr(>|t|)    
    ## (Intercept)         94.56503942  3.08294943 30.67356 < 2.22e-16 ***
    ## competitor_price     0.44741146  0.02947128 15.18127 < 2.22e-16 ***
    ## competitor_ad_spend  0.03769562  0.00689973  5.46335 1.1796e-07 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 5.337801 on 237 degrees of freedom
    ## Number of observations: 240 Degrees of Freedom: 237 
    ## SSR: 6752.633026 MSE: 28.492122 Root MSE: 5.337801 
    ## Multiple R-Squared: 0.496055 Adjusted R-Squared: 0.491803

If the equation errors are correlated, 3SLS can use this cross-equation
information to improve asymptotic efficiency.

However, 3SLS relies on stronger assumptions than equation-by-equation
2SLS.

## 20. 2SLS versus 3SLS Hausman test

This is an important distinction.

The earlier Wu-Hausman test was used to investigate whether an
individual explanatory variable was endogenous.

Here we are comparing two system estimators:

- 2SLS
- 3SLS

Both models must be estimated using `systemfit`.

Therefore, we use:

`hausman.systemfit()`

``` r
hausman_test <- hausman.systemfit(
  fit_2sls,
  fit_3sls
)

hausman_test
```

    ## 
    ##  Hausman specification test for consistency of the 3SLS estimation
    ## 
    ## data:  train
    ## Hausman = 4.7082, df = 10, p-value = 0.9098

### Hypotheses

For the `systemfit` Hausman test:

**H0:** The exogenous variables are uncorrelated with all disturbance
terms. Under H0, both 2SLS and 3SLS are consistent, while 3SLS is
asymptotically more efficient. (3SLS is better)

**H1:** The assumptions required for 3SLS consistency do not hold. Under
the alternative, 2SLS remains consistent while 3SLS is inconsistent.
(2SLS is better)

Therefore:

- p-value \< 0.05 → reject H0 → evidence against the consistency of 3SLS
  → prefer 2SLS.
- p-value \> 0.05 → fail to reject H0 → no evidence against 3SLS
  consistency → 3SLS can be preferred when its efficiency advantage is
  relevant.

Importantly, a p-value greater than 0.05 does **not** prove that 3SLS is
correct. It means that the test did not find evidence against the
assumptions being tested.

## 21. Important distinction between the two Hausman tests

There are two different questions.

### OLS versus IV / 2SLS

The question is:

> Is the suspected explanatory variable endogenous?

``` r
summary(
  iv_model,
  diagnostics = TRUE
)
```

    ## 
    ## Call:
    ## ivreg(formula = sales ~ price + tv_spend + digital_spend + promotion + 
    ##     distribution + seasonality | competitor_price + competitor_ad_spend + 
    ##     tv_spend + digital_spend + promotion + distribution + seasonality, 
    ##     data = train)
    ## 
    ## Residuals:
    ##      Min       1Q   Median       3Q      Max 
    ## -2096.42  -522.47   -45.57   448.65  2198.98 
    ## 
    ## Coefficients:
    ##               Estimate Std. Error t value Pr(>|t|)    
    ## (Intercept)   7386.719   1430.654   5.163 5.20e-07 ***
    ## price          -49.614      9.726  -5.101 6.99e-07 ***
    ## tv_spend        17.927      2.367   7.575 8.39e-13 ***
    ## digital_spend   26.208      2.547  10.288  < 2e-16 ***
    ## promotion       46.554      8.994   5.176 4.89e-07 ***
    ## distribution    28.970      4.751   6.098 4.42e-09 ***
    ## seasonality    396.100     73.343   5.401 1.63e-07 ***
    ## 
    ## Diagnostic tests:
    ##                  df1 df2 statistic p-value    
    ## Weak instruments   2 232     116.1  <2e-16 ***
    ## Wu-Hausman         1 232     551.5  <2e-16 ***
    ## Sargan             1  NA       0.0   0.988    
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 791.6 on 233 degrees of freedom
    ## Multiple R-Squared: 0.6676,  Adjusted R-squared: 0.6591 
    ## Wald test: 50.09 on 6 and 233 DF,  p-value: < 2.2e-16

The main hypotheses are:

H0: The suspected variable is exogenous.

H1: The suspected variable is endogenous.

### 2SLS versus 3SLS

The question is:

> Are the assumptions required for 3SLS consistency supported?

``` r
hausman.systemfit(
  fit_2sls,
  fit_3sls
)
```

    ## 
    ##  Hausman specification test for consistency of the 3SLS estimation
    ## 
    ## data:  train
    ## Hausman = 4.7082, df = 10, p-value = 0.9098

These two tests should not be confused.

Also, we should **not** use:

``` r
hausman.systemfit(
  iv_model,
  fit_3sls
)
```

because `iv_model` is an `ivreg` object, while `hausman.systemfit()`
expects the 2SLS and 3SLS results to both come from `systemfit()`.

## 22. Compare coefficients across system estimators

We can compare the system-level 2SLS and 3SLS coefficients.

``` r
coef_2sls <- coef(fit_2sls)
coef_3sls <- coef(fit_3sls)

common_names <- intersect(
  names(coef_2sls),
  names(coef_3sls)
)

system_comparison <- data.frame(
  Parameter = common_names,
  TwoSLS = coef_2sls[common_names],
  ThreeSLS = coef_3sls[common_names]
)

kable(
  system_comparison,
  digits = 3,
  caption = "System 2SLS versus 3SLS coefficients"
)
```

|                           | Parameter                 |   TwoSLS | ThreeSLS |
|:--------------------------|:--------------------------|---------:|---------:|
| sales\_(Intercept)        | sales\_(Intercept)        | 7386.719 | 7104.438 |
| sales_price               | sales_price               |  -49.614 |  -48.796 |
| sales_tv_spend            | sales_tv_spend            |   17.927 |   19.630 |
| sales_digital_spend       | sales_digital_spend       |   26.208 |   23.920 |
| sales_promotion           | sales_promotion           |   46.554 |   60.457 |
| sales_distribution        | sales_distribution        |   28.970 |   29.345 |
| sales_seasonality         | sales_seasonality         |  396.100 |  366.496 |
| price\_(Intercept)        | price\_(Intercept)        |   94.576 |   94.565 |
| price_competitor_price    | price_competitor_price    |    0.448 |    0.447 |
| price_competitor_ad_spend | price_competitor_ad_spend |    0.036 |    0.038 |

System 2SLS versus 3SLS coefficients

Small differences between 2SLS and 3SLS are not automatically a problem.

The important question is whether the assumptions behind the estimators
are appropriate for the research problem.

## 23. Residual covariance from the 3SLS system

The system estimator provides information about the estimated
disturbance covariance matrix.

``` r
fit_3sls$residCov
```

    ##            sales       price
    ## sales 643152.547 -3901.40327
    ## price  -3901.403    28.49212

The off-diagonal elements represent the estimated covariance between
equation disturbances.

A non-zero covariance suggests that the equations may share unobserved
factors.

## 24. Model prediction

We now generate predictions for the test period.

For the single-equation OLS and 2SLS models, prediction is direct.

``` r
test$ols_pred <- predict(
  ols_model,
  newdata = test
)

test$iv_pred <- predict(
  iv_model,
  newdata = test
)
```

For the system model, we obtain predictions for the sales equation.

``` r
predict_3sls <- predict(
  fit_3sls,
  newdata = test
)

names(predict_3sls)
```

    ## [1] "sales.pred" "price.pred"

Depending on the installed `systemfit` version, the prediction object
can be structured differently. Therefore, inspect the returned object
before selecting the sales-equation predictions.

``` r
str(predict_3sls)
```

    ## 'data.frame':    60 obs. of  2 variables:
    ##  $ sales.pred: num  6874 4479 5172 4986 4786 ...
    ##  $ price.pred: num  134 145 134 140 145 ...

## 25. Prediction error

For a single vector of predictions, RMSE and MAE can be calculated as:

``` r
rmse <- function(actual, predicted) {
  sqrt(mean((actual - predicted)^2))
}

mae <- function(actual, predicted) {
  mean(abs(actual - predicted))
}

ols_rmse <- rmse(
  test$sales,
  test$ols_pred
)

ols_mae <- mae(
  test$sales,
  test$ols_pred
)

iv_rmse <- rmse(
  test$sales,
  test$iv_pred
)

iv_mae <- mae(
  test$sales,
  test$iv_pred
)

prediction_comparison <- data.frame(
  Model = c("OLS", "2SLS"),
  RMSE = c(ols_rmse, iv_rmse),
  MAE = c(ols_mae, iv_mae)
)

kable(
  prediction_comparison,
  digits = 2,
  caption = "Out-of-sample prediction performance"
)
```

| Model |   RMSE |    MAE |
|:------|-------:|-------:|
| OLS   | 540.80 | 447.33 |
| 2SLS  | 670.36 | 516.30 |

Out-of-sample prediction performance

Prediction accuracy is not the only criterion for selecting an
econometric model.

A structurally valid model can be preferable even if its predictive
performance is not the best.

## 26. Visual comparison of OLS and 2SLS predictions

``` r
plot_data <- data.frame(
  week = test$week,
  actual = test$sales,
  OLS = test$ols_pred,
  TwoSLS = test$iv_pred
)

ggplot(plot_data, aes(x = week)) +
  geom_line(aes(y = actual, linetype = "Actual")) +
  geom_line(aes(y = OLS, linetype = "OLS")) +
  geom_line(aes(y = TwoSLS, linetype = "2SLS")) +
  labs(
    title = "Actual versus Model Predictions",
    x = "Week",
    y = "Sales",
    linetype = "Series"
  ) +
  theme_minimal()
```

![](Staging_model_files/figure-gfm/prediction-plot-1.png)<!-- -->

## 27. Overall model comparison

The three approaches answer different questions.

| Model | Main purpose                                                       |
|-------|--------------------------------------------------------------------|
| OLS   | Estimate relationships under exogeneity                            |
| 2SLS  | Handle endogenous explanatory variables using instruments          |
| 3SLS  | Estimate a system while exploiting cross-equation error covariance |

The choice should therefore be based on the data-generating process,
economic theory, identification, instrument validity, and the
assumptions of each estimator.

## 28. Practical decision framework

The general workflow can be summarized as follows.

### Step 1: Start with OLS

Estimate the structural relationship using OLS.

### Step 2: Ask whether endogeneity is theoretically possible

For example, price may be affected by the same unobserved demand factors
that affect sales.

### Step 3: Test for endogeneity

Use a Wu-Hausman/control-function approach.

If there is evidence of endogeneity, OLS may be inconsistent.

### Step 4: Check instruments

An instrument should:

1.  Be relevant to the endogenous variable.
2.  Satisfy the exclusion restriction.
3.  Be defensible from an economic/business perspective.

### Step 5: Estimate 2SLS

Use IV/2SLS to address endogeneity.

### Step 6: Consider a system model

If multiple equations are structurally related, a system estimator such
as 3SLS may be considered.

### Step 7: Compare 2SLS and 3SLS

Use `hausman.systemfit()` when comparing systemfit 2SLS and 3SLS.

### Step 8: Select the estimator

The final choice should consider:

- Endogeneity
- Instrument validity
- Identification
- Cross-equation error correlation
- Model assumptions
- Statistical diagnostics
- Economic interpretation

## 29. Important cautions

### 1. Correlation does not prove endogeneity

A correlation between two variables does not automatically mean that one
variable is endogenous.

Endogeneity is specifically related to correlation between an
explanatory variable and the structural error term.

### 2. A strong instrument is not necessarily a valid instrument

Instrument relevance is necessary but not sufficient.

The exclusion restriction is also required.

### 3. A Hausman test does not replace economic reasoning

Statistical tests should support, not replace, the theoretical
justification for the model and instruments.

### 4. 3SLS has stronger assumptions

3SLS can gain efficiency when the system is correctly specified and the
cross-equation covariance structure is useful.

However, if the 3SLS assumptions fail, 3SLS can be inconsistent.

### 5. Do not choose a model only because it has better R-squared

For causal/econometric analysis, identification and consistency are more
important than simply maximizing R-squared.

## 30. Final summary

The complete workflow is:

``` r
workflow <- data.frame(
  Step = 1:7,
  Method = c(
    "OLS",
    "Endogeneity test",
    "First stage",
    "2SLS",
    "System 2SLS",
    "System 3SLS",
    "Hausman: 2SLS vs 3SLS"
  ),
  Purpose = c(
    "Estimate the baseline structural relationship",
    "Check whether the suspected variable is endogenous",
    "Evaluate the relationship between instruments and endogenous variable",
    "Estimate the structural equation using instrumental variables",
    "Estimate the system equation-by-equation using IV",
    "Estimate the system jointly using cross-equation information",
    "Assess whether the stronger 3SLS assumptions are supported"
  )
)

kable(
  workflow,
  caption = "Econometric modelling workflow"
)
```

| Step | Method | Purpose |
|---:|:---|:---|
| 1 | OLS | Estimate the baseline structural relationship |
| 2 | Endogeneity test | Check whether the suspected variable is endogenous |
| 3 | First stage | Evaluate the relationship between instruments and endogenous variable |
| 4 | 2SLS | Estimate the structural equation using instrumental variables |
| 5 | System 2SLS | Estimate the system equation-by-equation using IV |
| 6 | System 3SLS | Estimate the system jointly using cross-equation information |
| 7 | Hausman: 2SLS vs 3SLS | Assess whether the stronger 3SLS assumptions are supported |

Econometric modelling workflow

# Conclusion

OLS is appropriate when the explanatory variables are exogenous.

When an explanatory variable is endogenous, instrumental variables and
2SLS provide a way to obtain consistent estimates under valid
identification assumptions.

When several equations form a system and their disturbances may be
correlated, 3SLS can exploit cross-equation information and potentially
improve efficiency.

The key distinction is:

**OLS vs 2SLS:**\
“Do I have an endogeneity problem?”

**2SLS vs 3SLS:**\
“Are the stronger assumptions required for 3SLS supported, so that I can
benefit from its potential efficiency?”

Therefore, the estimator should be selected based on the underlying
economic structure and identification strategy rather than simply
choosing the model with the best numerical fit.

Fixed Effects, Random Effects and Mixed Effects Models
================

# Fixed Effects, Random Effects and Mixed Effects Models

## 1. Objective

In this notebook, we will practice four important approaches for panel
and hierarchical data:

1.  **Pooled Ordinary Least Squares (Pooled OLS)**
2.  **Fixed Effects (FE) Model**
3.  **Random Effects (RE) Model**
4.  **Mixed Effects Model**

We will use a simulated country-year dataset.

The main objective is not only to learn the R syntax, but also to
understand:

- What variation each model uses
- What the country effect means
- The difference between fixed and random effects
- How the Hausman test helps compare FE and RE
- How mixed models allow random intercepts and random slopes

------------------------------------------------------------------------

## 2. Load Packages

``` r
# Install packages if required
# install.packages(c("dplyr", "ggplot2", "plm", "lme4", "broom"))

library(dplyr)
library(ggplot2)
library(plm)
library(lme4)
library(broom)
options(scipen = 999)
```

------------------------------------------------------------------------

# 3. Generate the Panel Dataset

We will create data for:

- 20 countries
- 10 years
- 2015–2024
- 200 observations

Our dependent variable will be `gdp`.

The explanatory variables will be:

- `investment`
- `education`
- `unemployment`
- `inflation`
- `exports`

``` r
set.seed(123)

# ---------------------------------------------------------
# Countries
# ---------------------------------------------------------

countries <- c(
  "India",
  "China",
  "Japan",
  "South_Korea",
  "Indonesia",
  "Australia",
  "Germany",
  "France",
  "UK",
  "Italy",
  "Spain",
  "Netherlands",
  "Canada",
  "USA",
  "Mexico",
  "Brazil",
  "South_Africa",
  "Nigeria",
  "Turkey",
  "Saudi_Arabia"
)

# ---------------------------------------------------------
# Years
# ---------------------------------------------------------

years <- 2015:2024

# ---------------------------------------------------------
# Create country-year combinations
# (stringsAsFactors = FALSE keeps country names as characters)
# ---------------------------------------------------------

df <- expand.grid(
  country = countries,
  year = years,
  stringsAsFactors = FALSE
)

df <- df %>%
  arrange(country, year)

rownames(df) <- NULL

dim(df)
```

    ## [1] 200   2

At this point we should have:

``` text
200 rows
2 columns (country, year)
```

After all variables are generated (before the final selection step), the
dataset should have 11 columns.

------------------------------------------------------------------------

# 4. Add Region

Each country will belong to a region.

``` r
region_map <- c(
  India = "Asia",
  China = "Asia",
  Japan = "Asia",
  South_Korea = "Asia",
  Indonesia = "Asia",
  Australia = "Oceania",
  Germany = "Europe",
  France = "Europe",
  UK = "Europe",
  Italy = "Europe",
  Spain = "Europe",
  Netherlands = "Europe",
  Canada = "North_America",
  USA = "North_America",
  Mexico = "North_America",
  Brazil = "South_America",
  South_Africa = "Africa",
  Nigeria = "Africa",
  Turkey = "Asia",
  Saudi_Arabia = "Asia"
)

# Index the named vector by character country names (not factor codes)
df$region <- unname(region_map[df$country])

df$region <- factor(df$region)
df$country <- factor(df$country)
```

------------------------------------------------------------------------

# 5. Generate Country-Specific Effects

Every country has characteristics that are not directly included in our
explanatory variables.

For example:

- institutional quality
- geography
- infrastructure
- culture
- long-term economic structure

We will represent these using a **country-specific effect**.

``` r
country_effect <- rnorm(
  length(countries),
  mean = 0,
  sd = 8
)

names(country_effect) <- countries

df$country_effect <- country_effect[
  as.character(df$country)
]
```

Each country therefore has its own underlying effect.

For example:

``` r
head(
  data.frame(
    country = names(country_effect),
    effect = country_effect
  )
)
```

    ##                 country     effect
    ## India             India -4.4838052
    ## China             China -1.8414199
    ## Japan             Japan 12.4696665
    ## South_Korea South_Korea  0.5640671
    ## Indonesia     Indonesia  1.0343019
    ## Australia     Australia 13.7205199

------------------------------------------------------------------------

# 6. Generate Year Effects

Economic conditions can also change over time.

For example:

- economic growth
- global recessions
- technological changes
- policy changes

We therefore introduce a year-specific effect.

``` r
year_effect <- seq(
  from = 0,
  to = 4.5,
  length.out = length(years)
)

names(year_effect) <- years

df$year_effect <- year_effect[
  as.character(df$year)
]
```

------------------------------------------------------------------------

# 7. Generate Independent Variables

## Investment

``` r
df$investment <- round(
  runif(nrow(df), 15, 40) +
    df$country_effect * 0.3 +
    rnorm(nrow(df), 0, 2),
  2
)
```

## Education

``` r
df$education <- round(
  runif(nrow(df), 50, 90) +
    df$country_effect * 0.2 +
    rnorm(nrow(df), 0, 3),
  2
)
```

## Unemployment

``` r
df$unemployment <- round(
  runif(nrow(df), 3, 15) -
    df$country_effect * 0.1 +
    rnorm(nrow(df), 0, 1),
  2
)
```

## Inflation

``` r
df$inflation <- round(
  runif(nrow(df), 1, 10) +
    rnorm(nrow(df), 0, 1),
  2
)
```

## Exports

``` r
df$exports <- round(
  runif(nrow(df), 20, 80) +
    df$country_effect * 0.5 +
    rnorm(nrow(df), 0, 5),
  2
)
```

------------------------------------------------------------------------

# 8. Generate GDP

We will create GDP using a known data-generating process.

``` r
df$gdp <-
  50 +
  1.8 * df$investment +
  0.6 * df$education -
  0.9 * df$unemployment -
  0.4 * df$inflation +
  0.5 * df$exports +
  df$country_effect +
  df$year_effect +
  rnorm(nrow(df), 0, 5)
```

Conceptually, our data-generating process is:

$$GDP_{it} = \beta_0 + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \alpha_i + \lambda_t + \varepsilon_{it}$$

where:

- $i$ = country
- $t$ = year
- $\alpha_i$ = country-specific effect
- $\lambda_t$ = year-specific effect
- $\varepsilon_{it}$ = random error

------------------------------------------------------------------------

# 9. Select Final Variables

``` r
df <- df %>%
  select(
    country,
    region,
    year,
    gdp,
    investment,
    education,
    unemployment,
    inflation,
    exports
  )
```

Check the data:

``` r
head(df)
```

    ##     country  region year      gdp investment education unemployment inflation
    ## 1 Australia Oceania 2015 183.5556      22.92     81.84         1.53      3.89
    ## 2 Australia Oceania 2016 174.1015      27.58     85.56         3.76      5.17
    ## 3 Australia Oceania 2017 177.9714      28.48     88.66         9.77      6.14
    ## 4 Australia Oceania 2018 172.1638      27.83     71.97         5.38      8.89
    ## 5 Australia Oceania 2019 148.8898      26.61     54.20        11.25      3.72
    ## 6 Australia Oceania 2020 186.7140      21.28     76.42         5.23      1.37
    ##   exports
    ## 1   63.70
    ## 2   31.54
    ## 3   45.99
    ## 4   47.29
    ## 5   28.81
    ## 6   81.11

``` r
str(df)
```

    ## 'data.frame':    200 obs. of  9 variables:
    ##  $ country     : Factor w/ 20 levels "Australia","Brazil",..: 1 1 1 1 1 1 1 1 1 1 ...
    ##  $ region      : Factor w/ 6 levels "Africa","Asia",..: 5 5 5 5 5 5 5 5 5 5 ...
    ##  $ year        : int  2015 2016 2017 2018 2019 2020 2021 2022 2023 2024 ...
    ##  $ gdp         : num  184 174 178 172 149 ...
    ##  $ investment  : num  22.9 27.6 28.5 27.8 26.6 ...
    ##  $ education   : num  81.8 85.6 88.7 72 54.2 ...
    ##  $ unemployment: num  1.53 3.76 9.77 5.38 11.25 ...
    ##  $ inflation   : num  3.89 5.17 6.14 8.89 3.72 1.37 8.44 4.53 8.14 4.38 ...
    ##  $ exports     : num  63.7 31.5 46 47.3 28.8 ...
    ##  - attr(*, "out.attrs")=List of 2
    ##   ..$ dim     : Named int [1:2] 20 10
    ##   .. ..- attr(*, "names")= chr [1:2] "country" "year"
    ##   ..$ dimnames:List of 2
    ##   .. ..$ country: chr [1:20] "country=India" "country=China" "country=Japan" "country=South_Korea" ...
    ##   .. ..$ year   : chr [1:10] "year=2015" "year=2016" "year=2017" "year=2018" ...

``` r
summary(df)
```

    ##       country              region        year           gdp        
    ##  Australia: 10   Africa       :20   Min.   :2015   Min.   : 92.54  
    ##  Brazil   : 10   Asia         :70   1st Qu.:2017   1st Qu.:145.47  
    ##  Canada   : 10   Europe       :60   Median :2020   Median :158.27  
    ##  China    : 10   North_America:30   Mean   :2020   Mean   :160.36  
    ##  France   : 10   Oceania      :10   3rd Qu.:2022   3rd Qu.:174.58  
    ##  Germany  : 10   South_America:10   Max.   :2024   Max.   :220.15  
    ##  (Other)  :140                                                     
    ##    investment      education      unemployment      inflation     
    ##  Min.   :12.45   Min.   :44.67   Min.   : 1.260   Min.   : 0.220  
    ##  1st Qu.:22.06   1st Qu.:59.88   1st Qu.: 5.815   1st Qu.: 2.990  
    ##  Median :27.30   Median :69.75   Median : 9.140   Median : 5.085  
    ##  Mean   :27.70   Mean   :69.64   Mean   : 8.826   Mean   : 5.294  
    ##  3rd Qu.:33.60   3rd Qu.:79.77   3rd Qu.:11.395   3rd Qu.: 7.375  
    ##  Max.   :45.48   Max.   :92.98   Max.   :16.380   Max.   :11.710  
    ##                                                                   
    ##     exports     
    ##  Min.   : 4.05  
    ##  1st Qu.:34.99  
    ##  Median :52.48  
    ##  Mean   :50.18  
    ##  3rd Qu.:63.76  
    ##  Max.   :83.97  
    ## 

Check the dimensions:

``` r
dim(df)
```

    ## [1] 200   9

Expected:

``` text
200 observations
9 variables
```

------------------------------------------------------------------------

# 10. Understand the Panel Structure

Each country appears multiple times.

``` r
table(df$country)
```

    ## 
    ##    Australia       Brazil       Canada        China       France      Germany 
    ##           10           10           10           10           10           10 
    ##        India    Indonesia        Italy        Japan       Mexico  Netherlands 
    ##           10           10           10           10           10           10 
    ##      Nigeria Saudi_Arabia South_Africa  South_Korea        Spain       Turkey 
    ##           10           10           10           10           10           10 
    ##           UK          USA 
    ##           10           10

Each country should have:

``` text
10 observations
```

Each year should contain:

``` r
table(df$year)
```

    ## 
    ## 2015 2016 2017 2018 2019 2020 2021 2022 2023 2024 
    ##   20   20   20   20   20   20   20   20   20   20

There should be:

``` text
20 countries per year
```

This is a **balanced panel** because every country has observations for
every year.

------------------------------------------------------------------------

# 11. Explore GDP

``` r
ggplot(
  df,
  aes(
    x = year,
    y = gdp,
    group = country,
    color = country
  )
) +
  geom_line() +
  labs(
    title = "GDP by Country Over Time",
    x = "Year",
    y = "GDP"
  ) +
  theme(
    legend.position = "bottom"
  )
```

![](Pooled_fixed_random_mixed_model_files/figure-gfm/unnamed-chunk-20-1.png)<!-- -->

The lines represent individual countries.

This is useful because panel models are designed to handle observations
that belong to the same entity over time.

------------------------------------------------------------------------

# 12. Pooled OLS

Before using panel models, we will start with ordinary least squares.

The pooled model ignores the fact that observations belong to different
countries.

**Model equation:**

$$GDP_{it} = \beta_0 + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \varepsilon_{it}$$

``` r
model_pool <- lm(
  gdp ~ investment +
    education +
    unemployment +
    inflation +
    exports,
  data = df
)

summary(model_pool)
```

    ## 
    ## Call:
    ## lm(formula = gdp ~ investment + education + unemployment + inflation + 
    ##     exports, data = df)
    ## 
    ## Residuals:
    ##      Min       1Q   Median       3Q      Max 
    ## -21.2824  -5.3518   0.9754   6.5329  20.4121 
    ## 
    ## Coefficients:
    ##              Estimate Std. Error t value             Pr(>|t|)    
    ## (Intercept)  36.41751    5.11606   7.118     0.00000000002069 ***
    ## investment    2.09887    0.08432  24.892 < 0.0000000000000002 ***
    ## education     0.67140    0.05224  12.853 < 0.0000000000000002 ***
    ## unemployment -1.30478    0.17695  -7.374     0.00000000000469 ***
    ## inflation    -0.45041    0.23763  -1.895               0.0595 .  
    ## exports       0.65676    0.03528  18.616 < 0.0000000000000002 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Residual standard error: 8.755 on 194 degrees of freedom
    ## Multiple R-squared:  0.8523, Adjusted R-squared:  0.8485 
    ## F-statistic: 223.9 on 5 and 194 DF,  p-value: < 0.00000000000000022

The important limitation is that it does not explicitly control for
unobserved country-specific characteristics.

------------------------------------------------------------------------

# 13. Fixed Effects Model

Now we use a Fixed Effects model.

**Model equation:**

$$GDP_{it} = \alpha_i + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} +\beta_6 \text{year}_{i}+ \varepsilon_{it}$$

``` r
model_fe <- plm(
  gdp ~ investment +
    education +
    unemployment +
    inflation +
    year+
    exports,
  data = df,
  index = c("country"),
  model = "within"
)

print(summary(model_fe))
```

    ## Oneway (individual) effect Within Model
    ## 
    ## Call:
    ## plm(formula = gdp ~ investment + education + unemployment + inflation + 
    ##     year + exports, data = df, model = "within", index = c("country"))
    ## 
    ## Balanced Panel: n = 20, T = 10, N = 200
    ## 
    ## Residuals:
    ##      Min.   1st Qu.    Median   3rd Qu.      Max. 
    ## -14.56479  -3.65342  -0.42398   3.35634  14.17569 
    ## 
    ## Coefficients:
    ##               Estimate Std. Error t-value              Pr(>|t|)    
    ## investment    1.776578   0.058032 30.6136 < 0.00000000000000022 ***
    ## education     0.607654   0.033531 18.1222 < 0.00000000000000022 ***
    ## unemployment -0.809824   0.116702 -6.9393      0.00000000007474 ***
    ## inflation    -0.543229   0.148553 -3.6568             0.0003381 ***
    ## year          0.655140   0.131634  4.9770      0.00000154358396 ***
    ## exports       0.543954   0.023938 22.7234 < 0.00000000000000022 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Total Sum of Squares:    44879
    ## Residual Sum of Squares: 4837.1
    ## R-Squared:      0.89222
    ## Adj. R-Squared: 0.87673
    ## F-statistic: 240.061 on 6 and 174 DF, p-value: < 0.000000000000000222

``` r
print("---------- Country Specific Effects: -----------------------------------------------")
```

    ## [1] "---------- Country Specific Effects: -----------------------------------------------"

``` r
fixef(
  model_fe,
  type = "level"
)
```

    ##    Australia       Brazil       Canada        China       France      Germany 
    ##      -1259.0      -1256.7      -1267.5      -1275.8      -1283.0      -1270.3 
    ##        India    Indonesia        Italy        Japan       Mexico  Netherlands 
    ##      -1277.7      -1273.1      -1275.0      -1260.2      -1274.2      -1270.3 
    ##      Nigeria Saudi_Arabia South_Africa  South_Korea        Spain       Turkey 
    ##      -1288.7      -1278.6      -1267.7      -1270.7      -1264.7      -1267.9 
    ##           UK          USA 
    ##      -1277.1      -1271.6

## What does Fixed Effects do?

The Fixed Effects model controls for **time-invariant characteristics of
each country**.

For example, suppose India has some characteristic that does not change
much over time.

Fixed Effects controls for that characteristic even if we do not
directly observe it.

The important idea is:

> Fixed Effects estimates the relationship using variation **within
> countries over time**.

For example:

> When India’s investment changes over time, how does India’s GDP
> change?

rather than simply:

> Do countries with higher investment have higher GDP?

------------------------------------------------------------------------

# 14. Random Effects Model

Now estimate the Random Effects model.

**Model equation:**

$$GDP_{it} = \beta_0 + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it}+\beta_6 \text{year}_{i} + u_i + \varepsilon_{it}$$

``` r
model_re <- plm(
  gdp ~ investment +
    education +
    unemployment +
    inflation +
    year+
    exports,
  data = df,
  index = c("country"),
  model = "random"
)

print(summary(model_re))
```

    ## Oneway (individual) effect Random Effect Model 
    ##    (Swamy-Arora's transformation)
    ## 
    ## Call:
    ## plm(formula = gdp ~ investment + education + unemployment + inflation + 
    ##     year + exports, data = df, model = "random", index = c("country"))
    ## 
    ## Balanced Panel: n = 20, T = 10, N = 200
    ## 
    ## Effects:
    ##                  var std.dev share
    ## idiosyncratic 27.800   5.273 0.566
    ## individual    21.336   4.619 0.434
    ## theta: 0.6605
    ## 
    ## Residuals:
    ##      Min.   1st Qu.    Median   3rd Qu.      Max. 
    ## -16.48142  -4.25164   0.34553   3.85866  13.94916 
    ## 
    ## Coefficients:
    ##                  Estimate   Std. Error z-value              Pr(>|z|)    
    ## (Intercept)  -1298.637060   284.965438 -4.5572    0.0000051846494470 ***
    ## investment       1.830303     0.060956 30.0264 < 0.00000000000000022 ***
    ## education        0.622508     0.035650 17.4615 < 0.00000000000000022 ***
    ## unemployment    -0.889961     0.123476 -7.2076    0.0000000000005697 ***
    ## inflation       -0.536558     0.158347 -3.3885             0.0007028 ***
    ## year             0.667175     0.140914  4.7346    0.0000021947736201 ***
    ## exports          0.563764     0.025197 22.3739 < 0.00000000000000022 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Total Sum of Squares:    51311
    ## Residual Sum of Squares: 6151.2
    ## R-Squared:      0.88012
    ## Adj. R-Squared: 0.87639
    ## Chisq: 1416.92 on 6 DF, p-value: < 0.000000000000000222

``` r
print(" ")
```

    ## [1] " "

``` r
print("---------- Country Specific Effects: -----------------------------------------------")
```

    ## [1] "---------- Country Specific Effects: -----------------------------------------------"

``` r
print(" ")
```

    ## [1] " "

``` r
ranef(model_re)
```

    ##    Australia       Brazil       Canada        China       France      Germany 
    ##   10.8502680   12.6006289    3.6683390   -3.4613894   -9.9531897    1.1582986 
    ##        India    Indonesia        Italy        Japan       Mexico  Netherlands 
    ##   -5.7027425   -1.4826906   -2.9369763    9.1815967   -2.2493054    1.0703044 
    ##      Nigeria Saudi_Arabia South_Africa  South_Korea        Spain       Turkey 
    ##  -14.5608598   -6.1921764    3.0345879    0.7140985    5.7533967    2.9849311 
    ##           UK          USA 
    ##   -4.6185478    0.1414282

The Random Effects model treats the country-specific effect as a random
component.

where:

- $u_i$ = country-specific random effect
- $\varepsilon_{it}$ = observation-specific error

------------------------------------------------------------------------

# 15. Fixed Effects vs Random Effects

The central difference is the assumption about the relationship between
the country effect and the explanatory variables.

### Fixed Effects

The country-specific effect may be correlated with the explanatory
variables.

$$\text{Cov}(\alpha_i, X_{it}) \neq 0$$

### Random Effects

The country-specific effect is assumed to be uncorrelated with the
explanatory variables.

$$\text{Cov}(u_i, X_{it}) = 0$$

This assumption is extremely important.

------------------------------------------------------------------------

# 16. Hausman Test

The Hausman test helps compare Fixed Effects and Random Effects.

Both models use the same specification, so the coefficients being
compared are directly comparable.

``` r
hausman_test <- phtest(
  model_fe,
  model_re
)

hausman_test
```

    ## 
    ##  Hausman Test
    ## 
    ## data:  gdp ~ investment + education + unemployment + inflation + year +  ...
    ## chisq = 21.716, df = 6, p-value = 0.001363
    ## alternative hypothesis: one model is inconsistent

The hypotheses are:

### Null hypothesis

Random Effects is appropriate.

$$H_0: \text{Cov}(u_i, X_{it}) = 0$$

### Alternative hypothesis

Random Effects is inconsistent, so Fixed Effects is preferred.

$$H_1: \text{Cov}(u_i, X_{it}) \neq 0$$

A common interpretation is:

``` text
p-value < 0.05
    -> Reject H0
    -> Prefer Fixed Effects

p-value >= 0.05
    -> Fail to reject H0
    -> Random Effects may be appropriate
```

Do not interpret the test as simply saying:

> “FE is always better.”

It is testing an important assumption behind Random Effects.

------------------------------------------------------------------------

# 17. Fixed Effects with Year Effects

Country effects are not the only possible source of unobserved
heterogeneity.

There can also be common shocks affecting all countries in a particular
year.

We can include year effects.

**Model equation:**

$$GDP_{it} = \alpha_i + \lambda_t + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \varepsilon_{it}$$

``` r
model_fe_year <- plm(
  gdp ~ investment +
    education +
    unemployment +
    inflation +
    exports +
    factor(year),
  data = df,
  index = c("country", "year"),
  model = "within"
)

summary(model_fe_year)
```

    ## Oneway (individual) effect Within Model
    ## 
    ## Call:
    ## plm(formula = gdp ~ investment + education + unemployment + inflation + 
    ##     exports + factor(year), data = df, model = "within", index = c("country", 
    ##     "year"))
    ## 
    ## Balanced Panel: n = 20, T = 10, N = 200
    ## 
    ## Residuals:
    ##      Min.   1st Qu.    Median   3rd Qu.      Max. 
    ## -12.59668  -3.45846   0.05203   3.04744  11.84116 
    ## 
    ## Coefficients:
    ##                   Estimate Std. Error t-value              Pr(>|t|)    
    ## investment        1.783656   0.058231 30.6305 < 0.00000000000000022 ***
    ## education         0.591504   0.034567 17.1120 < 0.00000000000000022 ***
    ## unemployment     -0.784526   0.118472 -6.6220       0.0000000004701 ***
    ## inflation        -0.515498   0.151296 -3.4072             0.0008234 ***
    ## exports           0.553263   0.024284 22.7830 < 0.00000000000000022 ***
    ## factor(year)2016  3.694110   1.675529  2.2047             0.0288473 *  
    ## factor(year)2017  0.154233   1.673806  0.0921             0.9266940    
    ## factor(year)2018  4.514877   1.678235  2.6903             0.0078697 ** 
    ## factor(year)2019  2.317282   1.678877  1.3803             0.1693635    
    ## factor(year)2020  2.825950   1.661716  1.7006             0.0908868 .  
    ## factor(year)2021  4.981295   1.681554  2.9623             0.0035018 ** 
    ## factor(year)2022  5.122541   1.716721  2.9839             0.0032757 ** 
    ## factor(year)2023  5.509122   1.656131  3.3265             0.0010828 ** 
    ## factor(year)2024  7.439443   1.677036  4.4361       0.0000166240211 ***
    ## ---
    ## Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
    ## 
    ## Total Sum of Squares:    44879
    ## Residual Sum of Squares: 4527.5
    ## R-Squared:      0.89912
    ## Adj. R-Squared: 0.87906
    ## F-statistic: 105.676 on 14 and 166 DF, p-value: < 0.000000000000000222

Now we are controlling for:

- country-specific effects
- year-specific effects

This is commonly called a **two-way Fixed Effects model**.

where:

- $\alpha_i$ = country effect
- $\lambda_t$ = year effect

------------------------------------------------------------------------

# 18. Mixed Effects Models

Now we move to a different framework.

Mixed Effects models combine:

- **fixed effects**
- **random effects**

We use the `lme4` package, which is already loaded in Section 2.

**Model equation:**

$$GDP_{it} = (\beta_0 + u_{0i}) + (\beta_{\text{Year}} + u_{1i})\,\text{Year}_{it} + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \varepsilon_{it}$$

``` r
model_mixed <- lmer(
  gdp ~ investment +
    education +
    unemployment +
    inflation +
    exports +
    year +
    (1 + year | country),
  data = df
)
```

    ## boundary (singular) fit: see help('isSingular')

``` r
print(summary(model_mixed))
```

    ## Linear mixed model fit by REML ['lmerMod']
    ## Formula: gdp ~ investment + education + unemployment + inflation + exports +  
    ##     year + (1 + year | country)
    ##    Data: df
    ## 
    ## REML criterion at convergence: 1305.8
    ## 
    ## Scaled residuals: 
    ##      Min       1Q   Median       3Q      Max 
    ## -2.81987 -0.72152 -0.03746  0.64301  2.71385 
    ## 
    ## Random effects:
    ##  Groups   Name        Variance     Std.Dev. Corr
    ##  country  (Intercept) 27.843060526 5.276652     
    ##           year         0.000001501 0.001225 0.93
    ##  Residual             27.818382304 5.274313     
    ## Number of obs: 200, groups:  country, 20
    ## 
    ## Fixed effects:
    ##                 Estimate  Std. Error t value
    ## (Intercept)  -1282.61718   266.27126  -4.817
    ## investment       1.79861     0.05760  31.223
    ## education        0.61375     0.03345  18.350
    ## unemployment    -0.84258     0.11618  -7.252
    ## inflation       -0.54082     0.14834  -3.646
    ## exports          0.55209     0.02378  23.214
    ## year             0.66007     0.13167   5.013
    ## 
    ## Correlation of Fixed Effects:
    ##             (Intr) invstm eductn unmply infltn exprts
    ## investment  -0.001                                   
    ## education   -0.166  0.102                            
    ## unemploymnt  0.041 -0.078 -0.030                     
    ## inflation    0.007 -0.011 -0.075 -0.077              
    ## exports     -0.041  0.190  0.079 -0.041 -0.037       
    ## year        -1.000 -0.006  0.157 -0.044 -0.009  0.035
    ## optimizer (nloptwrap) convergence code: 0 (OK)
    ## boundary (singular) fit: see help('isSingular')

``` r
print(ranef(model_mixed)$country)
```

    ##               (Intercept)            year
    ## Australia      8.11754484  0.001836502165
    ## Brazil         9.54358673  0.002158944328
    ## Canada         2.65769790  0.000600976483
    ## China         -2.70917863 -0.000613045076
    ## France        -7.47825443 -0.001691905805
    ## Germany        0.82226112  0.000185934322
    ## India         -4.13591706 -0.000935443156
    ## Indonesia     -1.09026357 -0.000246447590
    ## Italy         -2.24956825 -0.000508538755
    ## Japan          7.15749055  0.001619115617
    ## Mexico        -1.74660267 -0.000395308755
    ## Netherlands    0.77892722  0.000176579067
    ## Nigeria      -11.05529831 -0.002501199498
    ## Saudi_Arabia  -4.62960876 -0.001047462932
    ## South_Africa   2.39139619  0.000541177720
    ## South_Korea    0.50958422  0.000115352043
    ## Spain          4.36909092  0.000987919162
    ## Turkey         2.29015829  0.000518015062
    ## UK            -3.55800249 -0.000804497862
    ## USA            0.01495618  0.000003333462

where:

- $\beta_0$ = overall intercept
- $u_{0i}$ = country-specific random intercept
- $\beta_{\text{Year}}$ = overall year slope
- $u_{1i}$ = country-specific random year slope
- $\beta_1,\ldots,\beta_5$ = common slopes across countries
- $\varepsilon_{it}$ = residual

The key part is:

**Country intercept:**

$$\beta_0 + u_{0i}$$

**Country year slope:**

$$\beta_{\text{Year}} + u_{1i}$$

------------------------------------------------------------------------

# Panel Data Models — Equations, Explanation, and Model Selection

Suppose we have GDP data for multiple countries observed over multiple
years.

The general notation is:

- $i$ = country
- $t$ = year
- $GDP_{it}$ = GDP of country $i$ in year $t$
- $\text{Investment}_{it}$ = investment
- $\text{Education}_{it}$ = education
- $\text{Unemployment}_{it}$ = unemployment
- $\text{Inflation}_{it}$ = inflation
- $\text{Exports}_{it}$ = exports

------------------------------------------------------------------------

## 1. Pooled OLS

### Equation

$$GDP_{it} = \beta_0 + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \varepsilon_{it}$$

### Explanation

Pooled OLS treats all countries as if they follow **one common
regression relationship**.

There is:

- One common intercept.
- One common investment effect.
- One common education effect.
- One common unemployment effect.
- One common inflation effect.
- One common exports effect.

For example, the investment coefficient $\beta_1$ is assumed to be the
same for India, USA, Germany, Japan, etc.

### Why select Pooled OLS?

We use pooled OLS as a **baseline model** when we initially want to
assume that countries do not have important systematic differences.

The assumption is essentially:

> “All countries can be described by one common regression equation.”

------------------------------------------------------------------------

## 2. Fixed Effects Model

### Equation

$$GDP_{it} = \alpha_i + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \varepsilon_{it}$$

Here, $\alpha_i$ is the **country-specific fixed effect**.

Therefore:

$$\alpha_{\text{India}} \neq \alpha_{\text{USA}}$$

The intercept can be different for every country, but the slopes are
common.

### Explanation

Fixed Effects allows each country to have its own baseline level of GDP.

For example, countries may have permanent characteristics such as:

- geography
- historical development
- institutions
- infrastructure
- natural resources
- long-term economic structure

These characteristics may affect GDP but may not be directly included in
our dataset.

The Fixed Effects model controls for these **time-invariant
country-specific characteristics**.

The important idea is:

> We compare a country with itself over time.

For example:

$$GDP_{\text{India},2015} \rightarrow GDP_{\text{India},2016} \rightarrow \cdots \rightarrow GDP_{\text{India},2024}$$

rather than simply comparing India with the USA.

### Why select Fixed Effects?

We select Fixed Effects when:

> “Countries are different, and those country-specific differences may
> be related to our explanatory variables.”

For example, countries with better infrastructure may also have higher
investment. If infrastructure is not directly measured, Fixed Effects
can control for its time-invariant component through the country effect.

### Main characteristic

**Different country intercepts, common slopes.**

------------------------------------------------------------------------

## 3. Random Effects Model

### Equation

$$GDP_{it} = \beta_0 + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + u_i + \varepsilon_{it}$$

Here:

- $\beta_0$ = overall intercept
- $u_i$ = country-specific random effect
- $\varepsilon_{it}$ = observation-level error

The country effect is therefore:

$$u_i \sim N(0, \sigma_u^2)$$

### Explanation

Random Effects also recognizes that countries are different.

However, instead of estimating a completely separate fixed intercept for
every country, we treat the country-specific differences as **random
deviations from the overall intercept**.

For example:

$$\text{Country Intercept}_i = \beta_0 + u_i$$

So India, USA, Germany, etc. can have different intercepts.

But the slopes remain common.

### Important assumption

The major assumption is:

$$\text{Cov}(u_i, X_{it}) = 0$$

This means the country-specific random effect should be **uncorrelated
with the explanatory variables**.

### Why select Random Effects?

We select Random Effects when:

> “Countries have their own random differences, but those differences
> are assumed to be unrelated to the explanatory variables.”

Random Effects is also useful when:

- We want to generalize beyond the observed countries.
- We want to estimate time-invariant variables.
- We want a more efficient model when the RE assumptions are reasonable.

### Fixed Effects vs Random Effects

The key difference is the assumption about the country effect.

**Fixed Effects:**

$$\text{Cov}(\alpha_i, X_{it}) \neq 0$$

The country-specific effect may be correlated with the explanatory
variables.

**Random Effects:**

$$\text{Cov}(u_i, X_{it}) = 0$$

The country-specific effect is assumed to be uncorrelated with the
explanatory variables.

The Hausman test is commonly used to help compare FE and RE.

------------------------------------------------------------------------

## 4. Mixed Effects Model

The Mixed Effects model combines **fixed effects and random effects**.

In our model, we allow:

- A common fixed effect for the explanatory variables.
- A random intercept for each country.
- A random year slope for each country.

### Equation

$$GDP_{it} = (\beta_0 + u_{0i}) + (\beta_{\text{Year}} + u_{1i})\,\text{Year}_{it} + \beta_1 \text{Investment}_{it} + \beta_2 \text{Education}_{it} + \beta_3 \text{Unemployment}_{it} + \beta_4 \text{Inflation}_{it} + \beta_5 \text{Exports}_{it} + \varepsilon_{it}$$

This can be understood as:

$$\text{Country Intercept}_i = \beta_0 + u_{0i}$$

and

$$\text{Country Year Slope}_i = \beta_{\text{Year}} + u_{1i}$$

### Explanation

This model allows countries to differ in **two ways**:

### 1. Different baseline levels

Each country can have its own intercept:

$$\beta_0 + u_{0i}$$

For example:

- India has one baseline.
- USA has another baseline.
- Germany has another baseline.

### 2. Different time trends

Each country can have its own year slope:

$$\beta_{\text{Year}} + u_{1i}$$

Therefore, GDP does not have to increase at exactly the same rate in
every country.

For example:

$$\text{Year Slope}_{\text{India}} = \beta_{\text{Year}} + u_{1,\text{India}}$$

$$\text{Year Slope}_{\text{USA}} = \beta_{\text{Year}} + u_{1,\text{USA}}$$

$$\text{Year Slope}_{\text{Germany}} = \beta_{\text{Year}} + u_{1,\text{Germany}}$$

### Why select Mixed Effects?

We select Mixed Effects when:

> “Countries have different baseline levels and may also have different
> time trends, but we still want to estimate common population-level
> relationships.”

This is particularly useful for hierarchical or grouped data.

The model also performs **partial pooling**, meaning that
country-specific estimates are informed by both:

- that country’s own data
- information from the overall dataset

This generally gives more stable estimates than fitting completely
separate models when each country has limited observations.

### Main characteristic

**Random intercept + random slope.**

In our case:

$$(1 + \text{Year} \mid \text{Country})$$

means:

- $1$ → random country intercept
- $\text{Year}$ → random country year slope

------------------------------------------------------------------------

## 5. Separate Country-wise Linear Models

Instead of using one panel model, we can fit a completely separate
regression model for every country.

### General equation

For country $i$:

$$GDP_{it} = \alpha_i + \beta_{1i} \text{Investment}_{it} + \beta_{2i} \text{Education}_{it} + \beta_{3i} \text{Unemployment}_{it} + \beta_{4i} \text{Inflation}_{it} + \beta_{5i} \text{Exports}_{it} + \varepsilon_{it}$$

The important difference is that **every coefficient can vary by
country**.

For example:

$$GDP_{\text{India},t} = \alpha_{\text{India}} + \beta_{1,\text{India}} \text{Investment}_{\text{India},t} + \cdots + \varepsilon_{\text{India},t}$$

while:

$$GDP_{\text{USA},t} = \alpha_{\text{USA}} + \beta_{1,\text{USA}} \text{Investment}_{\text{USA},t} + \cdots + \varepsilon_{\text{USA},t}$$

Therefore:

$$\beta_{1,\text{India}} \neq \beta_{1,\text{USA}}$$

### Explanation

This approach gives every country its **own complete regression
equation**.

Therefore, unlike Fixed Effects or Random Effects, we are not forcing
the investment, education, unemployment, inflation, or exports effects
to be common across countries.

### Why select Separate LMs?

We select separate models when:

> “We believe each country may have a completely different economic
> relationship and we want to study each country independently.”

This can be useful for:

- country-specific analysis
- country-specific forecasting
- comparing economic relationships
- exploratory analysis
- understanding how coefficients differ across countries

### Main disadvantage

If we have only a small number of observations per country, separate
models can become unstable.

For example, if we have:

- 20 countries
- 10 years per country

then each country has only 10 observations.

If we estimate many coefficients from only 10 observations, the
estimates can have:

- large standard errors
- low statistical power
- unstable coefficients
- high risk of overfitting

This is one reason Mixed Effects models are often attractive: they allow
country-specific differences while **partially pooling information
across countries**.

------------------------------------------------------------------------

## 6. Comparing the Models

| Model | Country Intercept | Country-Specific Slopes | Common Slopes |
|----|----|----|----|
| Pooled OLS | Same | None | All |
| Fixed Effects | Different, fixed | None | All |
| Random Effects | Different, random | None | All |
| Mixed Effects | Different, random | Year slope, random | Investment, Education, Unemployment, Inflation, Exports |
| Separate LM | Different | Different for every variable | None |

------------------------------------------------------------------------

## 7. The Main Conceptual Difference

### Pooled OLS

> “All countries follow the same regression equation.”

$$\text{Same intercept + same slopes}$$

------------------------------------------------------------------------

### Fixed Effects

> “Countries have different permanent characteristics, so give each
> country its own fixed intercept.”

$$\text{Different fixed intercepts + same slopes}$$

------------------------------------------------------------------------

### Random Effects

> “Countries have different random characteristics, but those
> characteristics are assumed to be unrelated to the explanatory
> variables.”

$$\text{Different random intercepts + same slopes}$$

------------------------------------------------------------------------

### Mixed Effects

> “Countries have different baseline levels and different time trends.”

$$\text{Random intercepts + random slopes}$$

------------------------------------------------------------------------

### Separate Linear Models

> “Every country can have its own completely different regression
> relationship.”

$$\text{Different intercepts + different slopes}$$

------------------------------------------------------------------------

## 8. Simple Model Selection Logic

The progression can be understood like this:

### Step 1 — Pooled OLS

Start with:

> “Assume all countries behave similarly.”

↓

### Step 2 — Fixed Effects

If country-specific characteristics are important and potentially
correlated with the explanatory variables:

> “Give each country its own fixed intercept.”

↓

### Step 3 — Random Effects

If country-specific effects are better treated as random and are assumed
to be uncorrelated with the explanatory variables:

> “Use random country effects.”

↓

### Step 4 — Mixed Effects

If countries may also have different time trends:

> “Allow both random intercepts and random slopes.”

↓

### Step 5 — Separate LMs

If we want every country to have a completely independent relationship:

> “Fit one regression model per country.”

------------------------------------------------------------------------

## 9. Easy Way to Remember

| Model | Think |
|----|----|
| Pooled OLS | **Everyone is the same** |
| Fixed Effects | **Countries are different, control for their fixed differences** |
| Random Effects | **Countries are different, but differences are random** |
| Mixed Effects | **Countries differ in baseline and time trend** |
| Separate LM | **Every country gets its own model** |

The key progression is:

$$\text{Pooled} \rightarrow \text{Fixed/Random Effects} \rightarrow \text{Mixed Effects} \rightarrow \text{Separate Models}$$

As we move from left to right, we allow **more country-specific
variation** in the model.

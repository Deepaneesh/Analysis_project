# =========================================================
# 1. Create synthetic MMM data
# =========================================================

set.seed(123)

n <- 100

df <- data.frame(
  week = 1:n,
  tv = runif(n, 10000, 50000),
  google = runif(n, 5000, 30000),
  meta = runif(n, 5000, 25000)
)


# =========================================================
# 2. Adstock function
# =========================================================

adstock <- function(x, decay = 0.5) {
  
  result <- numeric(length(x))
  
  result[1] <- x[1]
  
  for (i in 2:length(x)) {
    
    result[i] <-
      x[i] +
      decay * result[i - 1]
  }
  
  return(result)
}


# =========================================================
# 3. Apply adstock
# =========================================================

df$tv_adstock <-
  adstock(
    df$tv,
    decay = 0.5
  )

df$google_adstock <-
  adstock(
    df$google,
    decay = 0.4
  )

df$meta_adstock <-
  adstock(
    df$meta,
    decay = 0.3
  )


# =========================================================
# 4. Hill saturation function
# =========================================================

hill_saturation <- function(
    x,
    alpha = 2,
    gamma) {
  
  x^alpha /
    (x^alpha + gamma^alpha)
}


# =========================================================
# 5. Apply Hill saturation
# =========================================================

df$tv_sat <-
  hill_saturation(
    df$tv_adstock,
    alpha = 2,
    gamma = median(df$tv_adstock)
  )

df$google_sat <-
  hill_saturation(
    df$google_adstock,
    alpha = 2,
    gamma = median(df$google_adstock)
  )

df$meta_sat <-
  hill_saturation(
    df$meta_adstock,
    alpha = 2,
    gamma = median(df$meta_adstock)
  )


# =========================================================
# 6. Generate sales
# =========================================================
#
# Sales are generated from the transformed media variables.
# Therefore, the data-generating process is:
#
# Spend → Adstock → Saturation → Sales
#
# =========================================================

df$sales <-
  100000 +
  300000 * df$tv_sat +
  400000 * df$google_sat +
  350000 * df$meta_sat +
  rnorm(
    n,
    mean = 0,
    sd = 20000
  )


# =========================================================
# 7. Inspect data
# =========================================================

head(df)

summary(df)


# =========================================================
# 8. Bayesian MMM
# =========================================================

library(brms)

model <- brm(
  
  sales ~ tv_sat +
    google_sat +
    meta_sat,
  
  data = df,
  
  family = gaussian(),
  
  prior = c(
    
    prior(
      normal(100000, 50000),
      class = "Intercept"
    ),
    
    prior(
      normal(0, 500000),
      class = "b"
    ),
    
    prior(
      exponential(1),
      class = "sigma"
    )
  ),
  
  chains = 4,
  iter = 2000,
  cores = 4
)


# =========================================================
# 9. Model summary
# =========================================================

summary(model)


# =========================================================
# 10. Posterior predictive check
# =========================================================

pp_check(model)


# =========================================================
# 11. Model plots
# =========================================================

plot(model)


# =========================================================
# 12. Extract posterior draws
# =========================================================

posterior <- as_draws_df(model)

head(posterior)


# =========================================================
# 13. Posterior coefficient summary
# =========================================================

summary(posterior) %>%
  data.frame()


# =========================================================
# 14. Bayesian R-squared
# =========================================================

bayes_R2(model)


# =========================================================
# 15. Calculate channel contribution
# =========================================================
#
# Contribution = transformed media × estimated coefficient
#
# =========================================================

df$tv_contribution <-
  df$tv_sat *
  median(posterior$b_tv_sat)

df$google_contribution <-
  df$google_sat *
  median(posterior$b_google_sat)

df$meta_contribution <-
  df$meta_sat *
  median(posterior$b_meta_sat)


# =========================================================
# 16. Convert contribution into incremental sales
# =========================================================
#
# In this learning example:
#
# Contribution = Incremental sales
#
# We keep separate columns so that the concept is clear.
#
# =========================================================

df$tv_increment <-
  df$tv_contribution

df$google_increment <-
  df$google_contribution

df$meta_increment <-
  df$meta_contribution


# =========================================================
# 17. Channel-level metrics
# =========================================================

channel_data <- data.frame(
  
  channel = c(
    "TV",
    "Google",
    "Meta"
  ),
  
  # -------------------------------------------------------
  # Original media spend
  # -------------------------------------------------------
  
  spend = c(
    sum(df$tv),
    sum(df$google),
    sum(df$meta)
  ),
  
  
  # -------------------------------------------------------
  # Bayesian estimated coefficient
  # -------------------------------------------------------
  
  coefficient = c(
    median(posterior$b_tv_sat),
    median(posterior$b_google_sat),
    median(posterior$b_meta_sat)
  ),
  
  
  # -------------------------------------------------------
  # Total contribution
  # -------------------------------------------------------
  
  contribution = c(
    sum(df$tv_contribution),
    sum(df$google_contribution),
    sum(df$meta_contribution)
  ),
  
  
  # -------------------------------------------------------
  # Total incremental sales
  # -------------------------------------------------------
  
  increment = c(
    sum(df$tv_increment),
    sum(df$google_increment),
    sum(df$meta_increment)
  )
)


# =========================================================
# 18. ROAS
# =========================================================
#
# ROAS = Incremental sales / Media spend
#
# =========================================================

channel_data$ROAS <-
  channel_data$increment /
  channel_data$spend


# =========================================================
# 19. ROI
# =========================================================
#
# ROI = (Incremental sales - Spend) / Spend
#
# =========================================================

channel_data$ROI <-
  (
    channel_data$increment -
      channel_data$spend
  ) /
  channel_data$spend


# =========================================================
# 20. Old budget allocation
# =========================================================

channel_data$old_budget_allocation <-
  channel_data$spend /
  sum(channel_data$spend)


# =========================================================
# 21. New budget allocation based on ROI
# =========================================================
#
# Higher ROI → higher new budget allocation
#
# =========================================================

channel_data$new_budget_allocation <-
  channel_data$ROI /
  sum(channel_data$ROI)


# =========================================================
# 22. Final channel-level table
# =========================================================

channel_data

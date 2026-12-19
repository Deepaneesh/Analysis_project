# ================================================================
# MMM: Adstock + Hill Saturation + NLS Parameter Estimation
# ================================================================

# Packages --------------------------------------------------------

library(dplyr)
library(tidyr)
library(ggplot2)
library(purrr)
library(stats)

# ================================================================
# 1. MMM TRANSFORMATION FUNCTION
# ================================================================

# The function performs three steps:
#
# Step 1:
# Apply geometric Adstock
#
# Step 2:
# Calculate gamma from the selected percentile of the
# ADSTOCKED variable
#
# Step 3:
# Apply Hill saturation
#
# Arguments:
#
# x                    = media variable
# adstock_parameter_decay = Adstock decay parameter
# hill_alpha           = Hill alpha parameter
# hill_gamma_percent   = percentile used to calculate gamma
#
# Example:
#
# hill_gamma_percent = 0.50
#
# means:
# gamma = 50th percentile (median) of the adstocked variable.


mmm_transformation <- function(
    x,
    adstock_parameter_decay,
    hill_alpha,
    hill_gamma_percent
) {
  
  # --------------------------------------------------------------
  # Step 1: Geometric Adstock
  # --------------------------------------------------------------
  
  adstocked_x <- numeric(length(x))
  
  # First observation
  adstocked_x[1] <- x[1]
  
  # Remaining observations
  for (i in 2:length(x)) {
    
    adstocked_x[i] <-
      x[i] +
      adstock_parameter_decay * adstocked_x[i - 1]
  }
  
  
  # --------------------------------------------------------------
  # Step 2: Calculate Gamma
  # --------------------------------------------------------------
  
  # IMPORTANT:
  #
  # Gamma is NOT directly estimated as an independent raw value.
  #
  # Instead:
  #
  # gamma =
  # quantile(adstocked_x, hill_gamma_percent)
  #
  # Therefore, hill_gamma_percent is the NLS parameter.
  
  gamma <- quantile(
    adstocked_x,
    probs = hill_gamma_percent,
    names = FALSE,
    na.rm = TRUE
  )
  
  
  # --------------------------------------------------------------
  # Step 3: Hill Saturation
  # --------------------------------------------------------------
  
  hill_transformed <-
    adstocked_x^hill_alpha /
    (
      adstocked_x^hill_alpha +
        gamma^hill_alpha
    )
  
  
  # Return transformed variable
  return(hill_transformed)
}


# ================================================================
# 2. CREATE SAMPLE MMM DATA
# ================================================================

set.seed(123)

n <- 104       # 104 weeks

mmm_data <- data.frame(
  
  week = 1:n,
  
  tv = rgamma(
    n,
    shape = 5,
    scale = 100
  ),
  
  google = rgamma(
    n,
    shape = 6,
    scale = 70
  ),
  
  meta = rgamma(
    n,
    shape = 5,
    scale = 60
  ),
  
  youtube = rgamma(
    n,
    shape = 5,
    scale = 50
  ),
  
  radio = rgamma(
    n,
    shape = 4,
    scale = 40
  )
)


# ================================================================
# 3. GENERATE TRUE TRANSFORMED CHANNELS
# ================================================================

# These are the TRUE parameters used to generate
# synthetic sales data.
#
# We will later see whether NLS can recover
# approximately these values.


true_parameters <- list(
  
  tv = list(
    decay = 0.60,
    alpha = 1.50,
    gamma_percent = 0.50
  ),
  
  google = list(
    decay = 0.35,
    alpha = 1.20,
    gamma_percent = 0.60
  ),
  
  meta = list(
    decay = 0.55,
    alpha = 2.00,
    gamma_percent = 0.45
  ),
  
  youtube = list(
    decay = 0.45,
    alpha = 1.70,
    gamma_percent = 0.55
  ),
  
  radio = list(
    decay = 0.70,
    alpha = 0.90,
    gamma_percent = 0.50
  )
)


# Apply the transformation to every channel

mmm_data$tv_transformed <-
  mmm_transformation(
    mmm_data$tv,
    true_parameters$tv$decay,
    true_parameters$tv$alpha,
    true_parameters$tv$gamma_percent
  )


mmm_data$google_transformed <-
  mmm_transformation(
    mmm_data$google,
    true_parameters$google$decay,
    true_parameters$google$alpha,
    true_parameters$google$gamma_percent
  )


mmm_data$meta_transformed <-
  mmm_transformation(
    mmm_data$meta,
    true_parameters$meta$decay,
    true_parameters$meta$alpha,
    true_parameters$meta$gamma_percent
  )


mmm_data$youtube_transformed <-
  mmm_transformation(
    mmm_data$youtube,
    true_parameters$youtube$decay,
    true_parameters$youtube$alpha,
    true_parameters$youtube$gamma_percent
  )


mmm_data$radio_transformed <-
  mmm_transformation(
    mmm_data$radio,
    true_parameters$radio$decay,
    true_parameters$radio$alpha,
    true_parameters$radio$gamma_percent
  )


# ================================================================
# 4. GENERATE SALES
# ================================================================

# The transformed variables are multiplied by their
# corresponding media coefficients.
#
# This creates synthetic sales data based on:
#
# Sales =
# baseline
# + TV contribution
# + Google contribution
# + Meta contribution
# + YouTube contribution
# + Radio contribution
# + random noise


mmm_data$sales <-
  
  1000 +
  
  500 * mmm_data$tv_transformed +
  
  400 * mmm_data$google_transformed +
  
  350 * mmm_data$meta_transformed +
  
  300 * mmm_data$youtube_transformed +
  
  250 * mmm_data$radio_transformed +
  
  rnorm(
    n,
    mean = 0,
    sd = 20
  )


# We no longer need the true transformed variables
# for fitting the model.

mmm_data <- mmm_data %>%
  select(
    week,
    sales,
    tv,
    google,
    meta,
    youtube,
    radio
  )


# ================================================================
# 5. NLS MODEL
# ================================================================

# We estimate:
#
# 5 Adstock parameters
# 5 Hill alpha parameters
# 5 Hill gamma-percent parameters
#
# Total nonlinear transformation parameters = 15
#
# Additionally:
#
# baseline
# beta_tv
# beta_google
# beta_meta
# beta_youtube
# beta_radio
#
# are estimated.
#
#
# IMPORTANT:
#
# NLS does NOT test every value in:
#
# seq(0.01, 0.99, ...)
#
# Instead, lower and upper define continuous bounds.
#
# Therefore:
#
# decay       = 0.01 to 0.99
# alpha       = 0.01 to 2.99
# gamma_pct   = 0.01 to 0.99


mmm_nls <- nls(
  
  sales ~
    
    baseline +
    
    beta_tv *
    mmm_transformation(
      tv,
      decay_tv,
      alpha_tv,
      gamma_pct_tv
    ) +
    
    beta_google *
    mmm_transformation(
      google,
      decay_google,
      alpha_google,
      gamma_pct_google
    ) +
    
    beta_meta *
    mmm_transformation(
      meta,
      decay_meta,
      alpha_meta,
      gamma_pct_meta
    ) +
    
    beta_youtube *
    mmm_transformation(
      youtube,
      decay_youtube,
      alpha_youtube,
      gamma_pct_youtube
    ) +
    
    beta_radio *
    mmm_transformation(
      radio,
      decay_radio,
      alpha_radio,
      gamma_pct_radio
    ),
  
  data = mmm_data,
  
  # --------------------------------------------------------------
  # Starting values
  # --------------------------------------------------------------
  
  start = list(
    
    baseline = 1000,
    
    beta_tv = 500,
    beta_google = 400,
    beta_meta = 350,
    beta_youtube = 300,
    beta_radio = 250,
    
    decay_tv = 0.50,
    decay_google = 0.50,
    decay_meta = 0.50,
    decay_youtube = 0.50,
    decay_radio = 0.50,
    
    alpha_tv = 1.50,
    alpha_google = 1.50,
    alpha_meta = 1.50,
    alpha_youtube = 1.50,
    alpha_radio = 1.50,
    
    gamma_pct_tv = 0.50,
    gamma_pct_google = 0.50,
    gamma_pct_meta = 0.50,
    gamma_pct_youtube = 0.50,
    gamma_pct_radio = 0.50
  ),
  
  # --------------------------------------------------------------
  # Parameter bounds
  # --------------------------------------------------------------
  
  lower = c(
    
    # Baseline
    baseline = 0,
    
    # Media coefficients
    beta_tv = 0,
    beta_google = 0,
    beta_meta = 0,
    beta_youtube = 0,
    beta_radio = 0,
    
    # Adstock decay
    decay_tv = 0.01,
    decay_google = 0.01,
    decay_meta = 0.01,
    decay_youtube = 0.01,
    decay_radio = 0.01,
    
    # Hill alpha
    alpha_tv = 0.01,
    alpha_google = 0.01,
    alpha_meta = 0.01,
    alpha_youtube = 0.01,
    alpha_radio = 0.01,
    
    # Hill gamma percentile
    gamma_pct_tv = 0.01,
    gamma_pct_google = 0.01,
    gamma_pct_meta = 0.01,
    gamma_pct_youtube = 0.01,
    gamma_pct_radio = 0.01
  ),
  
  upper = c(
    
    # Baseline
    baseline = Inf,
    
    # Media coefficients
    beta_tv = Inf,
    beta_google = Inf,
    beta_meta = Inf,
    beta_youtube = Inf,
    beta_radio = Inf,
    
    # Adstock decay
    decay_tv = 0.99,
    decay_google = 0.99,
    decay_meta = 0.99,
    decay_youtube = 0.99,
    decay_radio = 0.99,
    
    # Hill alpha
    alpha_tv = 2.99,
    alpha_google = 2.99,
    alpha_meta = 2.99,
    alpha_youtube = 2.99,
    alpha_radio = 2.99,
    
    # Hill gamma percentile
    gamma_pct_tv = 0.99,
    gamma_pct_google = 0.99,
    gamma_pct_meta = 0.99,
    gamma_pct_youtube = 0.99,
    gamma_pct_radio = 0.99
  ),
  
  algorithm = "port",
  
  control = nls.control(
    maxiter = 1000,
    warnOnly = TRUE,
    minFactor = 1e-10
  )
)


# ================================================================
# 6. NLS MODEL RESULTS
# ================================================================

summary(mmm_nls)


# Coefficients

coef(mmm_nls)


# ================================================================
# 7. EXTRACT PARAMETERS
# ================================================================

estimated_parameters <- coef(mmm_nls)


# ================================================================
# 8. CREATE PARAMETER TABLE
# ================================================================

parameter_table <- data.frame(
  
  channel = c(
    "TV",
    "Google",
    "Meta",
    "YouTube",
    "Radio"
  ),
  
  adstock_decay = c(
    estimated_parameters["decay_tv"],
    estimated_parameters["decay_google"],
    estimated_parameters["decay_meta"],
    estimated_parameters["decay_youtube"],
    estimated_parameters["decay_radio"]
  ),
  
  hill_alpha = c(
    estimated_parameters["alpha_tv"],
    estimated_parameters["alpha_google"],
    estimated_parameters["alpha_meta"],
    estimated_parameters["alpha_youtube"],
    estimated_parameters["alpha_radio"]
  ),
  
  gamma_percent = c(
    estimated_parameters["gamma_pct_tv"],
    estimated_parameters["gamma_pct_google"],
    estimated_parameters["gamma_pct_meta"],
    estimated_parameters["gamma_pct_youtube"],
    estimated_parameters["gamma_pct_radio"]
  ),
  
  beta = c(
    estimated_parameters["beta_tv"],
    estimated_parameters["beta_google"],
    estimated_parameters["beta_meta"],
    estimated_parameters["beta_youtube"],
    estimated_parameters["beta_radio"]
  )
)


# ================================================================
# 9. CALCULATE RAW GAMMA
# ================================================================

# Gamma is calculated AFTER obtaining the fitted
# gamma percentile and fitted adstock decay.
#
# Therefore:
#
# fitted gamma =
# quantile(
#   fitted adstocked variable,
#   fitted gamma percentile
# )


adstock_function <- function(
    x,
    decay
) {
  
  result <- numeric(length(x))
  
  result[1] <- x[1]
  
  for (i in 2:length(x)) {
    
    result[i] <-
      x[i] +
      decay * result[i - 1]
  }
  
  return(result)
}


parameter_table$gamma <- NA_real_


for (i in 1:nrow(parameter_table)) {
  
  channel_name <- tolower(parameter_table$channel[i])
  
  x <- mmm_data[[channel_name]]
  
  adstocked_x <- adstock_function(
    x,
    parameter_table$adstock_decay[i]
  )
  
  parameter_table$gamma[i] <-
    quantile(
      adstocked_x,
      probs = parameter_table$gamma_percent[i],
      names = FALSE
    )
}


parameter_table


# ================================================================
# 10. RESPONSE CURVE FUNCTION
# ================================================================

# The response curve answers:
#
# "If weekly spend on this channel changes,
# how does the estimated incremental sales change?"
#
#
# For the response curve we assume constant weekly spend.
#
# Under geometric Adstock:
#
# steady-state adstock =
#
# spend / (1 - decay)
#
#
# Then:
#
# Adstock
#     ↓
# Gamma
#     ↓
# Hill saturation
#     ↓
# Incremental sales


create_response_curve <- function(
    channel,
    fit,
    data,
    n_points = 200
) {
  
  co <- coef(fit)
  
  # --------------------------------------------------------------
  # Parameter names
  # --------------------------------------------------------------
  
  channel_lower <- tolower(channel)
  
  decay_name <-
    paste0("decay_", channel_lower)
  
  alpha_name <-
    paste0("alpha_", channel_lower)
  
  gamma_pct_name <-
    paste0("gamma_pct_", channel_lower)
  
  beta_name <-
    paste0("beta_", channel_lower)
  
  
  # --------------------------------------------------------------
  # Extract fitted parameters
  # --------------------------------------------------------------
  
  decay <-
    co[decay_name]
  
  alpha <-
    co[alpha_name]
  
  gamma_percent <-
    co[gamma_pct_name]
  
  beta <-
    co[beta_name]
  
  
  # --------------------------------------------------------------
  # Historical adstock
  # --------------------------------------------------------------
  
  historical_adstock <-
    adstock_function(
      data[[channel_lower]],
      decay
    )
  
  
  # Gamma based on fitted percentile
  gamma <-
    quantile(
      historical_adstock,
      probs = gamma_percent,
      names = FALSE
    )
  
  
  # --------------------------------------------------------------
  # Spend range
  # --------------------------------------------------------------
  
  spend_grid <-
    seq(
      0,
      max(data[[channel_lower]]) * 1.5,
      length.out = n_points
    )
  
  
  # --------------------------------------------------------------
  # Steady-state Adstock
  # --------------------------------------------------------------
  
  adstock_grid <-
    spend_grid / (1 - decay)
  
  
  # --------------------------------------------------------------
  # Hill saturation
  # --------------------------------------------------------------
  
  saturation <-
    adstock_grid^alpha /
    (
      adstock_grid^alpha +
        gamma^alpha
    )
  
  
  # --------------------------------------------------------------
  # Incremental sales
  # --------------------------------------------------------------
  
  incremental_sales <-
    beta * saturation
  
  
  # --------------------------------------------------------------
  # Return response curve
  # --------------------------------------------------------------
  
  data.frame(
    
    channel = channel,
    
    spend = spend_grid,
    
    adstock = adstock_grid,
    
    saturation = saturation,
    
    incremental_sales = incremental_sales
    
  )
}


# ================================================================
# 11. CREATE RESPONSE CURVES FOR ALL 5 CHANNELS
# ================================================================

response_curves <-
  
  map_dfr(
    
    c(
      "TV",
      "Google",
      "Meta",
      "YouTube",
      "Radio"
    ),
    
    ~ create_response_curve(
      channel = .x,
      fit = mmm_nls,
      data = mmm_data
    )
  )


head(response_curves)


# ================================================================
# 12. PLOT RESPONSE CURVES
# ================================================================

ggplot(
  response_curves,
  aes(
    x = spend,
    y = incremental_sales
  )
) +
  
  geom_line(
    linewidth = 1
  ) +
  
  facet_wrap(
    ~ channel,
    scales = "free"
  ) +
  
  labs(
    title = "MMM Response Curves",
    subtitle = "Estimated incremental sales against weekly media spend",
    x = "Weekly Spend",
    y = "Incremental Sales"
  ) +
  
  theme_minimal()


# ================================================================
# 13. CALCULATE 90% RESPONSE POINT
# ================================================================

# This identifies approximately where each channel
# reaches 90% of its maximum estimated response.
#
# It is a useful way to identify the saturation region.


saturation_table <-
  
  response_curves %>%
  
  group_by(channel) %>%
  
  mutate(
    
    max_incremental_sales =
      max(incremental_sales),
    
    response_percentage =
      incremental_sales /
      max_incremental_sales
    
  ) %>%
  
  filter(
    response_percentage >= 0.90
  ) %>%
  
  slice_min(
    spend,
    n = 1
  ) %>%
  
  ungroup() %>%
  
  select(
    channel,
    spend,
    incremental_sales,
    response_percentage
  )


saturation_table


# ================================================================
# 14. CALCULATE MARGINAL ROAS FROM RESPONSE CURVE
# ================================================================

# Marginal ROAS:
#
# Change in incremental sales /
# Change in spend
#
# This tells us the additional return from
# increasing spend at each point on the curve.


response_curves <-
  
  response_curves %>%
  
  group_by(channel) %>%
  
  arrange(spend) %>%
  
  mutate(
    
    marginal_sales =
      c(
        NA,
        diff(incremental_sales)
      ),
    
    marginal_spend =
      c(
        NA,
        diff(spend)
      ),
    
    marginal_roas =
      marginal_sales /
      marginal_spend
    
  ) %>%
  
  ungroup()


# View marginal ROAS

head(response_curves)


# ================================================================
# 15. PLOT MARGINAL ROAS
# ================================================================

ggplot(
  response_curves,
  aes(
    x = spend,
    y = marginal_roas
  )
) +
  
  geom_line(
    linewidth = 1
  ) +
  
  facet_wrap(
    ~ channel,
    scales = "free"
  ) +
  
  labs(
    title = "Marginal ROAS Curves",
    subtitle = "Additional incremental sales generated per additional unit of spend",
    x = "Weekly Spend",
    y = "Marginal ROAS"
  ) +
  
  theme_minimal()


# ================================================================
# 16. FINAL PARAMETER OUTPUT
# ================================================================

parameter_table %>%
  
  mutate(
    
    adstock_decay =
      round(adstock_decay, 4),
    
    hill_alpha =
      round(hill_alpha, 4),
    
    gamma_percent =
      round(gamma_percent, 4),
    
    gamma =
      round(gamma, 4),
    
    beta =
      round(beta, 4)
    
  )


# ================================================================
# 17. FINAL MODEL FIT
# ================================================================

# Predicted sales

mmm_data$predicted_sales <-
  predict(mmm_nls)


# Residuals

mmm_data$residuals <-
  mmm_data$sales -
  mmm_data$predicted_sales


# R-squared

r_squared <-
  
  1 -
  sum(mmm_data$residuals^2) /
  sum(
    (
      mmm_data$sales -
        mean(mmm_data$sales)
    )^2
  )


r_squared


# ================================================================
# 18. ACTUAL VS PREDICTED SALES
# ================================================================

ggplot(
  mmm_data,
  aes(
    x = week
  )
) +
  
  geom_line(
    aes(
      y = sales,
      linetype = "Actual"
    ),
    linewidth = 1
  ) +
  
  geom_line(
    aes(
      y = predicted_sales,
      linetype = "Predicted"
    ),
    linewidth = 1
  ) +
  
  labs(
    title = "Actual vs Predicted Sales",
    x = "Week",
    y = "Sales",
    linetype = NULL
  ) +
  
  theme_minimal()


# ================================================================
# END
# ================================================================
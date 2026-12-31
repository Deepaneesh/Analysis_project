
# Cleaning the Environment ------------------------------------------------

rm(list = ls());gc()
options(scipen = 999)
set.seed(123)


# function ----------------------------------------------------------------


# Data download -----------------------------------------------------------

source("scripts/01_data_download.R")

# input -------------------------------------------------------------------

source("scripts/02_input.R")


# Data Manipulation -------------------------------------------------------

source("scripts/03_data_manipulation.R")

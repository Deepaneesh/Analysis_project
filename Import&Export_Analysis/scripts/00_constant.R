
# Flags -------------------------------------------------------------------

download_data <- FALSE
version <- 2026
year_upto_predict <- 2026

# Libraries ---------------------------------------------------------------

library(RVD)
library(tidyverse)
library(janitor)
library(magrittr)
library(skimr)

# Project folder ----------------------------------------------------------

create_project_folders(c(
  "input",
  paste0("input/", version),
  paste0("input/", version, "/import"),
  paste0("input/", version, "/export"),
  paste0("input/", version, "/trade"),
  "output",
  "plot",
  "scripts"
))


# Constants ---------------------------------------------------------------

data_start_year <- 1960
data_end_year <-  2025
data_years <- data_start_year:data_end_year

start_year <- 1960
end_year <- year_upto_predict
years <- start_year:end_year

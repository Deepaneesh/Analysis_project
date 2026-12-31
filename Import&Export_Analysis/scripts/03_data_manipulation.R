
# Trimming the data -------------------------------------------------------

export_data %<>% trimed_data()
import_data %<>% trimed_data()
trade_data %<>% trimed_data() 


# Checking for Duplicate and removing the duplicate -----------------------

export_data %>% get_dupes()
export_data %<>% distinct()

import_data %>% get_dupes()
import_data %<>% distinct()

trade_data %>% get_dupes()
trade_data %<>% distinct()


# Cleaning the colnames ---------------------------------------------------

export_data %<>% clean_names()
import_data %<>% clean_names()
trade_data %<>% clean_names()


# Selecting only the required columns -------------------------------------

export_data %<>% 
  select(country_name,country_code,paste0('x',data_years)) %>% 
  mutate(type = "export")

import_data %<>% 
  select(country_name,country_code,paste0('x',data_years)) %>% 
  mutate(type = "import")

trade_data %<>% 
  select(country_name,country_code,paste0('x',data_years)) %>% 
  mutate(type = "trade")


# Combaining the data -----------------------------------------------------

data_w <- bind_rows(export_data,import_data,trade_data) %>% 
          pivot_longer(cols = paste0('x',data_years),names_to = "year",values_to = "value") %>% 
          pivot_wider(names_from = type,values_from = value)




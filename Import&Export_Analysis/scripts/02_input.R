paste0("input/", version, "/import")


# Import data -------------------------------------------------------------


import_data <- get_latest_data(path = paste0("input/", version, "/import/"),
                name = "imports", ext = 'csv') %>% read_csv()


# Export data -------------------------------------------------------------

export_data <- get_latest_data(path = paste0("input/", version, "/export/"),
                name = "exports", ext = 'csv') %>% read_csv()               


# Trade -------------------------------------------------------------------

trade_data <- get_latest_data(path = paste0("input/", version, "/trade/"),
                name = "trade", ext = 'csv') %>% read_csv()              



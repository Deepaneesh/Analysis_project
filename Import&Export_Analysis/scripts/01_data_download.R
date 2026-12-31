
# -----------------------------------------------------------------------------
# 1. EXPORTS
#    Indicator NE.EXP.GNFS.ZS: exports of goods and services (% of GDP)
# -----------------------------------------------------------------------------

# 1a. Download the zip file from the World Bank.
#     save_with_date() builds a dated file path, such as ".../exports_<date>.zip".
#     mode = "wb" writes the binary zip intact, which matters on Windows.
download.file(
  url      = "https://api.worldbank.org/v2/en/indicator/NE.EXP.GNFS.ZS?downloadformat=csv",
  destfile = save_with_date(path = paste0("input/", version, "/export/"),
                            filename = "exports.zip"),
  mode     = "wb"
)

# 1b. Unzip the newest exports zip into the export folder.
#     get_latest_data() returns the path of the most recent file whose name matches "exports".
unzip(
  zipfile = get_latest_data(path = paste0("input/", version, "/export/"),
                            name = "exports"),
  exdir   = paste0("input/", version, "/export")
)

# 1c. Delete the metadata CSVs that came inside the zip.
#     The zip holds one data CSV and two "Metadata_..." CSVs. Only the data CSV is needed.
need_to_delete <- available_files(path = paste0("input/", version, "/export/")) %>%
  filter(extension == "csv" & str_detect(full_name, "Metadata")) %>%
  pull(full_name)

delete_files(path = paste0("input/", version, "/export"),
             filename = need_to_delete)

rm(need_to_delete)

# 1d. Find the main data CSV. World Bank data files start with "API_".
#     This prefix filter keeps the dated exports.csv saved by an earlier run from being picked up.
data_file <- available_files(path = paste0("input/", version, "/export/")) %>%
  filter(extension == "csv" & str_detect(full_name, "^API_")) %>%
  pull(full_name)

# 1e. Read the data. The first 4 lines of a World Bank CSV hold the title and
#     metadata, so skip = 4 makes line 5 (the column headers) the header row.
export_data <- read_csv(paste0("input/", version, "/export/", data_file), skip = 4)

# 1f. Save a clean copy with a date in the file name.
export_data %>%
  write_csv(save_with_date(path = paste0("input/", version, "/export/"),
                           filename = "exports.csv"))

# 1g. Remove the temporary objects from memory.
rm(export_data, data_file)


# -----------------------------------------------------------------------------
# 2. IMPORTS
#    Indicator NE.IMP.GNFS.ZS: imports of goods and services (% of GDP)
# -----------------------------------------------------------------------------

# 2a. Download the zip file.
download.file(
  url      = "https://api.worldbank.org/v2/en/indicator/NE.IMP.GNFS.ZS?downloadformat=csv",
  destfile = save_with_date(path = paste0("input/", version, "/import/"),
                            filename = "imports.zip"),
  mode     = "wb"
)

# 2b. Unzip the newest imports zip.
unzip(
  zipfile = get_latest_data(path = paste0("input/", version, "/import/"),
                            name = "imports"),
  exdir   = paste0("input/", version, "/import")
)

# 2c. Delete the metadata CSVs from the zip.
need_to_delete <- available_files(path = paste0("input/", version, "/import/")) %>%
  filter(extension == "csv" & str_detect(full_name, "Metadata")) %>%
  pull(full_name)

delete_files(path = paste0("input/", version, "/import"),
             filename = need_to_delete)

rm(need_to_delete)

# 2d. Find the main data CSV, which starts with "API_".
data_file <- available_files(path = paste0("input/", version, "/import/")) %>%
  filter(extension == "csv" & str_detect(full_name, "^API_")) %>%
  pull(full_name)

# 2e. Read the data, skipping the 4 metadata lines at the top of the file.
import_data <- read_csv(paste0("input/", version, "/import/", data_file), skip = 4)

# 2f. Save a clean, dated copy as imports.csv.
import_data %>%
  write_csv(save_with_date(path = paste0("input/", version, "/import/"),
                           filename = "imports.csv"))

# 2g. Remove the temporary objects.
rm(import_data, data_file)


# -----------------------------------------------------------------------------
# 3. TRADE
#    Indicator NE.TRD.GNFS.ZS: trade (exports + imports) as a % of GDP
# -----------------------------------------------------------------------------

# 3a. Download the zip file.
download.file(
  url      = "https://api.worldbank.org/v2/en/indicator/NE.TRD.GNFS.ZS?downloadformat=csv",
  destfile = save_with_date(path = paste0("input/", version, "/trade/"),
                            filename = "trade.zip"),
  mode     = "wb"
)

# 3b. Unzip the newest trade zip.
unzip(
  zipfile = get_latest_data(path = paste0("input/", version, "/trade/"),
                            name = "trade"),
  exdir   = paste0("input/", version, "/trade")
)

# 3c. Delete the metadata CSVs from the zip.
need_to_delete <- available_files(path = paste0("input/", version, "/trade/")) %>%
  filter(extension == "csv" & str_detect(full_name, "Metadata")) %>%
  pull(full_name)

delete_files(path = paste0("input/", version, "/trade"),
             filename = need_to_delete)

rm(need_to_delete)

# 3d. Find the main data CSV, which starts with "API_".
data_file <- available_files(path = paste0("input/", version, "/trade/")) %>%
  filter(extension == "csv" & str_detect(full_name, "^API_")) %>%
  pull(full_name)

# 3e. Read the data, skipping the 4 metadata lines at the top of the file.
trade_data <- read_csv(paste0("input/", version, "/trade/", data_file), skip = 4)

# 3f. Save a clean, dated copy as trade.csv.
trade_data %>%
  write_csv(save_with_date(path = paste0("input/", version, "/trade/"),
                           filename = "trade.csv"))

# 3g. Remove the temporary objects.
rm(trade_data, data_file)


# removing the files ------------------------------------------------------

keep_latest_files(path = paste0("input/", version, "/trade/"),n = 1)
keep_latest_files(path = paste0("input/", version, "/import/"),n = 1)
keep_latest_files(path = paste0("input/", version, "/export/"),n = 1)

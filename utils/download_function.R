packages = c(
	"tidyverse", "janitor", "haven", "zip",
	"stringi", "here")

check_packages <- lapply(
  packages,
  FUN = function(x) {
    if (!require(x, character.only = TRUE)) {
      install.packages(x, dependencies = TRUE)
      library(x, character.only = TRUE)
    }
  }
)
setwd(here())
rm(list = ls())
#=====================================================================
#------------------------ DOWNLOAD ENAHO DATA ------------------------
#=====================================================================
survey_download <- function(module_code, download_support_files = FALSE, skip_existing = TRUE) {
  # --- Configuration ---
  survey_codes <- c("603", "634", "687", "737", "759", "784", "906", "966")
  download_targets <- tibble::tibble(
    year = 2017:2024,
    code = survey_codes,
    module_folder = file.path("data", "raw_data", paste0("module", module_code)),
    url = paste0("https://proyectos.inei.gob.pe/iinei/srienaho/descarga/STATA/", code, "-Modulo", module_code, ".zip")
  )

  temp_download_dir <- tempdir()
  summary_list <- list()

  # --- Loop through each year/module ---
  for (i in 1:nrow(download_targets)) {
    year <- download_targets$year[i]
    url <- download_targets$url[i]
    module_folder <- download_targets$module_folder[i]
    dest_dir <- here::here(module_folder)

    # --- Skip existing check ---
    if (!dir.exists(dest_dir)) {
      dir.create(dest_dir, recursive = TRUE)
    }
    existing_files <- list.files(dest_dir, pattern = paste0(".*-", year, "-.*\\.dta$"), full.names = TRUE)
    if (skip_existing && length(existing_files) > 0) {
      message(paste("--- Skipping", year, ": File(s) already exist ---"))
      summary_list[[i]] <- tibble::tibble(year = year, status = "skipped", files = paste(basename(existing_files), collapse = ", "))
      next
    }

    zip_path <- file.path(temp_download_dir, paste0(year, "_", basename(module_folder), "_data.zip"))

    message(paste("--- Downloading data for", year, "---"))
    download_result <- try(
      download.file(url, destfile = zip_path, mode = "wb", quiet = TRUE),
      silent = TRUE
    )

    if (inherits(download_result, "try-error")) {
      message(paste("Failed to download", year, ":", as.character(download_result)))
      summary_list[[i]] <- tibble::tibble(year = year, status = "download_failed", files = NA_character_)
      next
    }

    if (file.size(zip_path) < 1024) {
      message(paste("Warning: Downloaded file for", year, "is very small. May be empty or corrupt."))
      summary_list[[i]] <- tibble::tibble(year = year, status = "download_empty", files = NA_character_)
      unlink(zip_path)
      next
    }

    # Define a temporary folder for extraction to handle nested folders in zips
    temp_extract_folder <- file.path(temp_download_dir, paste0("extract_", year))
    dir.create(temp_extract_folder, showWarnings = FALSE, recursive = TRUE)
    
    extract_result <- try({
      file_list_df <- zip::zip_list(zip_path)
      
      if (year == 2024 && download_support_files) {
        message("Including supporting files for 2024 (excluding PDFs).")
        files_to_extract <- file_list_df$filename[!grepl("\\.pdf$", file_list_df$filename, ignore.case = TRUE, useBytes = TRUE)]
      } else {
        dta_pattern <- "enaho\\d+[a-z]?-\\d{4}-\\d+\\.dta$"
        files_to_extract <- grep(dta_pattern, file_list_df$filename, ignore.case = TRUE, value = TRUE, useBytes = TRUE)
      }
      
      if (length(files_to_extract) > 0) {
        message(paste("Extracting", length(files_to_extract), "files for", year, "..."))
        zip::unzip(zipfile = zip_path, files = files_to_extract, exdir = temp_extract_folder, overwrite = TRUE)
        
        extracted_files_full <- list.files(temp_extract_folder, recursive = TRUE, full.names = TRUE)
        extracted_basenames <- basename(extracted_files_full)
        
        file.rename(from = extracted_files_full, to = file.path(dest_dir, extracted_basenames))
        
        tibble::tibble(year = year, status = "success", files = paste(extracted_basenames, collapse = ", "))
      } else {
        message(paste("No matching .dta files found in zip for year", year))
        tibble::tibble(year = year, status = "no_dta_found", files = NA_character_)
      }
    }, silent = TRUE)

    if (inherits(extract_result, "try-error")) {
      message(paste("Error during extraction for", year, ":", as.character(extract_result)))
      summary_list[[i]] <- tibble::tibble(year = year, status = "extract_failed", files = NA_character_)
    } else {
      summary_list[[i]] <- extract_result
    }

    # Clean up the now-empty temporary extraction folder
    unlink(temp_extract_folder, recursive = TRUE)
    # Clean up the downloaded zip file to save space
    unlink(zip_path)
  }
  return(dplyr::bind_rows(summary_list))
}
#-----------------------------  END ----------------------------------

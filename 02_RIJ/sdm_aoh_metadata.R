
library(openxlsx)
library(terra)
library(tidyverse)
source("02_RIJ/fct_calculate_targets.R")
# read in protected areas
ncc_1km <- rast("C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/_1km/const.tif")
protected <- rast("C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/includes/CPCAD_2025_NCCFSCA_20260428.tif")
terra::NAflag(protected) <- 128 # set NA pixel

# Generate protected sparse matrix ----
protected_rij <- prioritizr::rij_matrix(ncc_1km, protected, memory = FALSE)
rownames(protected_rij) <- c("Protected")

#  SDMs --------------------------------------------------------------------
## read-in prepped RIJ
species_rij <- readRDS("C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/themes/species/ncc_sdm/ncc_sdm.RDS")
## intersect species with protected areas
proteced_species <- rbind(species_rij, protected_rij) 
proteced_X_species <- proteced_species [, proteced_species ["Protected",] > 0]
proteced_X_species_tbl <- Matrix::rowSums(proteced_X_species, na.rm = TRUE) %>%
  as_tibble(rownames = "File") %>%
  rename(Protected_Km2 = value )

## build data frame
species_tbl <- Matrix::rowSums(species_rij, na.rm = TRUE) %>%
  as_tibble(rownames = "File") %>%
  rename(Total_Km2 = value) %>%
  left_join(proteced_X_species_tbl) %>%
  mutate(File = paste0("T_NAT_NCC_SDM_", File, ".tif")) %>%
  mutate(Pct_Protected = round(((Protected_Km2 / Total_Km2) * 100), 2)) %>%
  mutate(Goal = calculate_targets(Total_Km2)) %>%  
  as.data.frame()

## read sdm tbl and join data
metadata <- loadWorkbook("C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/WTW_NAT_SPECIES_METADATA.xlsx")
sdm_metadata <- read.xlsx(metadata, sheet = "NCC_SDM")
updated_sdm_metadata <- left_join(sdm_metadata, species_tbl, by= "File")
writeData(metadata, sheet = "NCC_SDM", x = updated_sdm_metadata)
saveWorkbook(metadata, "C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/WTW_NAT_SPECIES_METADATA.xlsx", overwrite = TRUE)


#  AOH --------------------------------------------------------------------
## read-in prepped RIJ
species_rij <- readRDS("C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/themes/species/ncc_sar_aoh/ncc_sar_aoh.RDS")
## intersect species with protected areas
proteced_species <- rbind(species_rij, protected_rij)
proteced_X_species <- proteced_species [, proteced_species ["Protected",] > 0]
## AOH values are hectares of habitat per 1 km cell (0-100), so the row sums
## are in ha: divide by 100 for km2, as the range-size targets expect km2
proteced_X_species_tbl <- Matrix::rowSums(proteced_X_species, na.rm = TRUE) %>%
  as_tibble(rownames = "File") %>%
  rename(Protected_Km2 = value ) %>%
  mutate(Protected_Km2 = Protected_Km2 / 100)

## build data frame
species_tbl <- Matrix::rowSums(species_rij, na.rm = TRUE) %>%
  as_tibble(rownames = "File") %>%
  rename(Total_Km2 = value) %>%
  mutate(Total_Km2 = Total_Km2 / 100) %>%
  left_join(proteced_X_species_tbl) %>%
  mutate(File = paste0("T_NAT_NCC_SAR_AOH_", File, ".tif")) %>%
  mutate(Pct_Protected = round(((Protected_Km2 / Total_Km2) * 100), 2)) %>%
  mutate(Goal = calculate_targets(Total_Km2)) %>%  
  as.data.frame()

## read aoh tbl and join data
metadata <- loadWorkbook("C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/WTW_NAT_SPECIES_METADATA.xlsx")
sdm_metadata <- read.xlsx(metadata, sheet = "NCC_SAR_AOH")
updated_sdm_metadata <- left_join(sdm_metadata, species_tbl, by= "File")
writeData(metadata, sheet = "NCC_SAR_AOH", x = updated_sdm_metadata)
saveWorkbook(metadata, "C:/Data/PRZ/NAT_DATA/NAT_DATA_20260605/WTW_NAT_SPECIES_METADATA.xlsx", overwrite = TRUE)



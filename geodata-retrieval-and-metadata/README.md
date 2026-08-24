# Geodata retrieval and metadata

This folder documents preparation of enriched metadata for HealthFerm sourdough integration analyses. The notebooks append geographic, land-cover, climate, population-density, biodiversity, agricultural, and assay-specific technical metadata, then build preprocessed metadata blocks for downstream variance partitioning and multi-omics analyses.

## Notebook flow

1. `1_metadata_geoloc_retrieve_land_cover_climate_and_pop_density.ipynb` retrieves and appends location-derived variables, including ESA WorldCover land-cover proportions, WorldPop population density, CHELSA climate variables, and urbanization/environment scores.
2. `2_metadata_prep_full_integrations.ipynb` builds the main enriched metadata table, adds country-level agricultural variables, biodiversity and leaf-trait indicators, collection-day hub temperature, and exports preprocessed metadata blocks for variance partitioning.
3. `3_metadata_prep_full_integrations_ITS_specific.ipynb` creates the ITS-specific collection-bias block while reusing the broader metadata block structure from the main integration workflow.
4. `4_metadata_prep_full_integrations_metabolomics_specific.ipynb` creates the metabolomics-specific collection-bias block with assay batch and injection-order variables.

## Notes for reuse

Notebook outputs are included as examples of expected metadata formats, checks, and figure appearance. Several steps depend on external services or files, including Google Earth Engine assets, ESA WorldCover rasters, CHELSA NetCDF climate files, WorldPop population-density data, BiodiversityMapping rasters, agricultural metadata spreadsheets, ERA5/CDS API access, local LP5/LP7 integration outputs, exploratory source tests, manual downloads, and local path assumptions. When rerunning, verify coordinates, CRS transformations, buffer sizes, API credentials, downloaded raster versions, metadata column names, and which exploratory data-source attempts are provenance only.

# Geodata retrieval and metadata

This folder documents preparation of enriched metadata for HealthFerm sourdough integration analyses. The notebooks append geographic, land-cover, climate, population-density, biodiversity, agricultural, and assay-specific technical metadata, then build preprocessed metadata blocks for downstream variance partitioning and multi-omics analyses.

## Notebook flow

| Stage | Notebook | Main products and dependencies |
| --- | --- | --- |
| Environmental retrieval | [1. Location-derived metadata](1_metadata_geoloc_retrieve_land_cover_climate_and_pop_density.ipynb) | Record source/download trials, extract WorldCover land cover, WorldPop population, and CHELSA climate variables, derive environmental scores, and explore country associations. |
| Main integration metadata | [2. Enrichment and predictor blocks](2_metadata_prep_full_integrations.ipynb) | Join country-level agriculture, sample biodiversity/richness/leaf-trait layers, retrieve hub-day temperature, and prepare individual/combined blocks under `important_metadata/`. Also exports ITS/metabolomics metadata variants. |
| ITS collection bias | [3. ITS-specific block](3_metadata_prep_full_integrations_ITS_specific.ipynb) | Read notebook 2's ITS metadata export, encode/check collection-bias predictors, and write `preprocessed_collection_bias_block_ITS.tsv`. |
| Metabolomics collection bias | [4. Metabolomics-specific block](4_metadata_prep_full_integrations_metabolomics_specific.ipynb) | Read the metabolomics metadata export, include assay-specific technical fields, and write `preprocessed_collection_bias_block_metabolomics.tsv`. |
| Completeness audit | [5. Missingness by block](5_metadata_prep_full_integrations_check_completeness_per_block.ipynb) | Join the reviewed plate/position mapping to its dated metadata input, apply the manual plate-column correction, and export missingness by variable and original predictor block. |

These notebooks include manual downloads, spreadsheet review, asset uploads, and separately named intermediate inputs. Notebook 2 does not automatically consume every export from notebook 1; stage its recorded metadata/agricultural inputs explicitly. Notebooks 3/4 reuse the shared blocks from notebook 2, and notebook 5 is a descriptive audit of its own metadata/block version. Prepared blocks and selected distance exports support [alpha- and beta-diversity variance partitioning](../alpha-beta-diversity/README.md).

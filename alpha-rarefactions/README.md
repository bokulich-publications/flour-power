# Alpha rarefactions

This folder documents rarefaction-depth selection and diversity-table preparation for the combined LP5/LP7 HealthFerm sourdough amplicon datasets. The notebooks produce ASV, OTU, and k-mer diversity artifacts and relative-frequency tables. The all-taxa notebooks also contain taxonomy curation and annotated species-table workflows used in downstream microbiome analyses.

## Notebook flow

| Notebook | Scope | Selected depth | Main workflow |
| --- | --- | --- | --- |
| [1. All bacterial taxa](1_LP5_LP7_combined_16S_alpha_rarefactions.ipynb) | 16S | 1,200 reads/sample | Filter to sourdough samples; cluster against SILVA at 97% identity; prepare diversity artifacts, relative frequencies, taxonomy mappings, and annotated tables. |
| [2. LAB/AAB](2_LP5_LP7_combined_16S_alpha_rarefactions_acetobacterales_lactobacillales.ipynb) | Lactobacillales and Acetobacterales | 1,000 reads/sample | Use notebook 1 artifacts and taxonomies, filter by order, and prepare subset diversity and relative-frequency outputs. Ends after relative-frequency exports. |
| [3. All fungal taxa](3_LP5_LP7_combined_ITS_alpha_rarefactions.ipynb) | ITS | 4,150 reads/sample | Filter to sourdough samples; cluster against UNITE at 90% identity; prepare diversity artifacts, relative frequencies, taxonomy mappings, and annotated tables. |
| [4. Sac/Deb](4_LP5_LP7_combined_ITS_alpha_rarefactions_saccharomycetales_debaryomycetales.ipynb) | Saccharomycetales and Debaryomycetales | 2,500 reads/sample | Use notebook 3 artifacts and fungal taxonomies, filter by order, and prepare subset diversity and relative-frequency outputs. Later annotation cells retain the all-fungi workflow. |

Run notebook 1 before 2, and notebook 3 before 4, or supply the corresponding precomputed artifacts. The subset notebooks retain commented-out clustering commands and expect the clustered tables to exist. ASV taxonomies classified externally in the cloud are additional inputs to annotation and order filtering.

## Outputs and downstream use

Core-metrics artifacts and relative-frequency tables are saved under `16S/` or `ITS/`, in representation- and depth-specific directories. K-mer branches use 10-mers derived from rarefied ASV tables and compute alpha metrics, Bray–Curtis/Jaccard distances, PCoA, and Emperor visualizations without another rarefaction step. The all-taxa notebooks include standard and TF–IDF variants; subset notebooks use standard k-mers.

Taxonomy mappings and curated labels are stored under `SILVA/` or `UNITE/`. Annotated abundance exports use names such as `*_unique_species_table.tsv` and `*_combined_species_table.tsv`; their contents depend on the selected mapping branch. The diversity artifacts feed [alpha- and beta-diversity analyses](../alpha-beta-diversity/README.md).

# flour-power

Analysis notebooks and scripts accompanying a sequencing-efficient hybrid multi-omics framework for human-managed microbial ecosystems. The workflows integrate citizen-science sampling, 16S, ITS, targeted shotgun metagenomics, LC-MS/MS metabolomics, environmental metadata, sensory data, and participant-facing reports to study how environmental information persists through anthropogenic selection and propagates across taxonomic, functional, metabolic, sensory, and biosynthetic layers.

## Repository map

- `amplicon-preprocessing`, `alpha-rarefactions`, `alpha-beta-diversity`: 16S/ITS preprocessing, rarefaction-depth selection, diversity statistics, and variance partitioning.
- `geodata-retrieval-and-metadata`, `biogeography`: metadata enrichment, environmental/geographic covariates, spatial structure, prediction, and distance-decay analyses.
- `metabolomics-analysis`, `microbiome-metabolome-correspondence`, `mfa-multiomics-integrations`, `networks`: metabolomics preprocessing/statistics and multi-omics integration across microbial, functional, and metabolite layers.
- `shotgun-metagenomics-preprocessing`, `weighted-classifiers`, `metagenomics-informed-functional-inference`: shotgun read/contig/MAG preprocessing, shotgun-informed classifier workflows, and validation of metagenomics-informed functional inference.
- `sourdough-community-types`, `biosynthetic-gene-clusters`, `fruitiness-case-study`, `MIND-case-study`: manuscript case studies on community states, biosynthetic gene clusters, sensory fruitiness, and MIND-related functional profiles.
- `personalized-report-generation`, `ena-uploads`: participant report generation and ENA submission workflows.
- `superpathway-nlp-classifier`: rule-assisted KO and pathway superpathway annotation.

Several workflows use or validate functionality now available in the Intelligrate Python package: <https://github.com/anninameyer/Intelligrate>. Intelligrate provides two main functions:
  `intelligrate.subset` for diversity-aware subset selection, for example to select representative samples for targeted shotgun sequencing, and `intelligrate.extrapolate` for transferring
  deeper-analysis results from a profiled subset to the full cohort, such as extrapolating shotgun-derived functional profiles from paired amplicon-shotgun samples to the full amplicon dataset.

## Notes

Folder-level READMEs describe the contents of each analysis directory. Notebook outputs are retained to show expected result formats and figure appearance.

## Please cite

Meyer AR et al. Environmental information persists through anthropogenic selection in human-managed microbiomes. DOI: TODO.

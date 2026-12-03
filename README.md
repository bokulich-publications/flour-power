# flour-power

Analysis notebooks and scripts accompanying *Environmental signatures and anthropogenic selection collectively predict community convergence in serially propagated sourdough microbiomes*.

The HealthFerm workflows integrate citizen-science sampling, 16S and ITS amplicon profiles, targeted shotgun metagenomics, LC-MS/MS metabolomics, environmental metadata, and sensory data to examine community convergence and its taxonomic, functional, metabolic, sensory, and biosynthetic associations.

## Repository map

- [Amplicon preprocessing](amplicon-preprocessing/README.md), [alpha rarefactions](alpha-rarefactions/README.md), and [alpha/beta diversity](alpha-beta-diversity/README.md): 16S/ITS preprocessing, rarefaction-depth selection, diversity statistics, and variance partitioning.
- [Geodata and metadata](geodata-retrieval-and-metadata/README.md) and [biogeography](biogeography/README.md): metadata enrichment, environmental/geographic covariates, spatial and seasonal structure, prediction, and distance-decay analyses.
- [Metabolomics](metabolomics-analysis/README.md), [microbiome–metabolome correspondence](microbiome-metabolome-correspondence/README.md), [MFA integration](mfa-multiomics-integrations/README.md), and [networks](networks/README.md): metabolomics preparation/statistics and integration across microbial, functional, and metabolite layers, including WGCNA metabolite modules.
- Shotgun metagenomics preprocessing: [reads](shotgun-metagenomics-preprocessing/reads/README.md), [contigs](shotgun-metagenomics-preprocessing/contigs/README.md), and [MAGs](shotgun-metagenomics-preprocessing/mags/README.md). Related workflows cover [weighted amplicon classifiers and sample-subset selection](weighted-classifiers/README.md) and [metagenomics-informed functional inference](metagenomics-informed-functional-inference/README.md).
- [Custom PICRUSt2 database construction](Custom-PICRUSt2-DB/README.md): genome acquisition, bacterial reference building, marker-copy estimation, and eggNOG-derived KO/EC trait tables for the custom-reference baseline used in functional-inference comparisons. Run its documented commands from `Custom-PICRUSt2-DB/`.
- [Sourdough community types](sourdough-community-types/README.md), [biosynthetic gene clusters](biosynthetic-gene-clusters/README.md), and [fruitiness](fruitiness-case-study/README.md): community-class discovery and characterization, BGC potential, and sensory case-study analyses.
- [ENA uploads](ena-uploads/README.md): separate LP5/LP7 raw amplicon submissions and their metadata/receipt workflows.
- [Superpathway annotation](superpathway-nlp-classifier/README.md): classifier- and rule-assisted KO/pathway categorization and annotation review.

## Intelligrate

Several workflows use or validate the [Intelligrate Python package](https://github.com/anninameyer/Intelligrate), which provides two related workflows:

- `intelligrate.subset`: select representative samples using diversity, metadata balance, and optional geographic information. The original shotgun-subset analysis is documented in [weighted classifiers](weighted-classifiers/README.md).
- `intelligrate.extrapolate`: learn from paired starting/follow-up profiles in a subset and predict follow-up profiles for the larger cohort, such as shotgun-derived functions from amplicon features. This repository's [functional-inference folder](metagenomics-informed-functional-inference/README.md) prepares validation inputs, compares baselines, and analyzes the resulting predictions; prediction/evaluation runs are handled in the external Intelligrate workflow.

## Notes

Folder-level READMEs describe the retained files, analysis variants, dependencies, and manual or external handoffs. Notebook numbering groups related stages and does not always define a strict execution order. In particular, the five-class MFA projection and the microbial community-type labels are separate clustering analyses.

Many inputs and output paths refer to the original analysis data tree rather than files bundled here. Check dated tables/artifacts, sample-ID alignment, working directories, environments, and the selected analysis variant before rerunning a workflow. Saved notebook outputs document earlier runs and have been retained; they do not establish that current inputs have been rerun. Functional predictions and BGC projections describe potential, while association analyses do not by themselves establish biological mechanisms.

## Licensing

See the root [LICENSE](LICENSE) for `flour-power`. The imported database builder retains its own [license and contributor attribution](Custom-PICRUSt2-DB/LICENSE); its [third-party notices](Custom-PICRUSt2-DB/THIRD_PARTY_NOTICES.md) identify the separately licensed PICRUSt2-derived modules and their included GPL license.

## Please cite

Meyer AR et al. Environmental signatures and anthropogenic selection collectively predict community convergence in serially propagated sourdough microbiomes. DOI: TODO.

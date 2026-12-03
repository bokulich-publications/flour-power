# Custom PICRUSt2 Database Builder

Reference-building scripts accompanying *Environmental signatures and anthropogenic selection collectively predict community convergence in serially propagated sourdough microbiomes*.

This subfolder contains the HealthFerm workflows for constructing a sourdough-focused bacterial reference for PICRUSt2: acquiring genomes, extracting representative 16S rRNA sequences, building a tree and alignment model, estimating marker copy numbers, and generating KEGG Orthology (KO) and Enzyme Commission (EC) trait tables from eggNOG-mapper annotations.

The parent [flour-power repository](../README.md) documents the wider manuscript analyses. Its [metagenomics-informed functional-inference workflow](../metagenomics-informed-functional-inference/README.md) consumes custom PICRUSt2 predictions for comparison with standard PICRUSt2 and [Intelligrate](https://github.com/anninameyer/Intelligrate). Database construction is performed here; downstream benchmarking and association analyses are separate.

## Repository map

| Location | Contents |
| --- | --- |
| [Tutorial-based workflow](pipelines/tutorial_based/README.md) | Separate bacterial reference construction from NCBI genomes, with prevalence-based selection, source-specific searches, CheckM QC, V4 selection, RAxML-NG, and KO/EC annotations. Includes retained prediction variants. |
| [Original workflow](scripts/README.md) | Extension of a staged default bacterial reference using custom genomes, MAFFT/FastTree rebuilding, trait merging, and prediction wrappers. |
| [Configuration](config/README.md) | Tracked path settings, external input requirements, and cluster-specific assumptions. |
| [Compatibility patches](pipelines/tutorial_based/patches/README.md) | Retained PICRUSt2-derived modules and temporary-directory diagnostics. |
| [Licensing and third-party notices](THIRD_PARTY_NOTICES.md) | Scope of the BSD 3-Clause license and separate terms for PICRUSt2-derived modules. |

The two workflows have different reference layouts and selection rules. They are alternatives, not consecutive stages. Their `legacy/` directories retain historical utilities and should not be treated as the current execution sequence.

## Inputs and software

Genome FASTA files, species/prevalence tables, default PICRUSt2 reference files, eggNOG databases, ASV sequences, BIOM tables, and generated references/results are **not bundled**. Several of these paths are deliberately ignored by Git. A fresh clone contains the scripts and documentation, rather than an immediately runnable manuscript dataset.

The retained jobs use Euler HPC paths and conda environments named `ncbi`, `picrust2db`, and `eggnog`. Dependencies vary by workflow:

| Stage | Software used by retained scripts |
| --- | --- |
| Genome acquisition and QC | Python, pandas, requests, NCBI Datasets CLI for the source-specific branch, CheckM v1 and its reference data when quality metadata are missing |
| Marker extraction/selection | barrnap, Biopython; VSEARCH and SSU-ALIGN for the tutorial workflow |
| Alignment and reference construction | HMMER/Easel; MAFFT, FastTree, and gotree for the original workflow; RAxML-NG and optionally classic RAxML for the tutorial workflow |
| Functional annotation | eggNOG-mapper, DIAMOND, Prodigal, and downloaded eggNOG reference data |
| Prediction and diagnostics | PICRUSt2 and its placement/HSP dependencies; R and castor for trait-failure diagnostics; the tutorial wrappers also call an external `picrust2_pipeline_singleRef.py` entrypoint |
| Cluster execution | SLURM and locally configured conda initialization, paths, resources, and log directories |

No pinned environment export or complete software-version record is tracked. Environment names do not specify versions. The external single-reference entrypoint is not included here; preserve the exact executable and environment used for the manuscript before attempting reproduction.

## Running a workflow

Start with the relevant workflow README and [configuration notes](config/README.md). The project root for these scripts is `Custom-PICRUSt2-DB/`, not the parent `flour-power/` directory. From the parent checkout, enter this subfolder before following the command examples:

```bash
cd Custom-PICRUSt2-DB
```

Prepare inputs and configure the working copy for the target system before running a workflow. SLURM jobs use `SLURM_SUBMIT_DIR` and/or historical absolute paths; submit from this subfolder, and note that setting one root variable does not replace every embedded path. Ignore rules for generated databases, results, local publication notes, and agent tooling are maintained in the parent [.gitignore](../.gitignore).

Submit dependent jobs only after their prerequisites finish successfully. Sequential `sbatch` commands alone do not establish dependencies. Inspect each job's output before proceeding, and use separate output directories for alternative references and prediction variants. Some reference-building stages overwrite or synchronize existing outputs, so rerunning is not a guarantee that previous results are preserved.

The [tutorial-based README](pipelines/tutorial_based/README.md) gives the detailed stage order, output contracts, and variant-specific caveats. The [original-workflow README](scripts/README.md) explains its separate reference/trait handoffs.

## Interpretation and reproducibility

PICRUSt2 predictions describe inferred functional potential from marker profiles and reference genomes. They do not directly measure gene expression, metabolite production, or metabolic activity. Results depend on genome selection, marker-copy estimates, annotations, reference coverage, HSP method, and any removed traits.

Trait tables count KO/EC identifier matches in eggNOG annotation rows. Tutorial tables exclude constant and all-zero traits and prefix columns with `ko:` or `ec:`. Preserve the selected genome IDs, reference files, annotation release, removed-trait lists, and exact prediction variant alongside exported results. Absence from a filtered table does not establish biological absence.

This publication-preparation pass reviewed documentation against tracked scripts; it did not execute the pipeline or submit HPC jobs. Independent reproduction still requires archived inputs and references, environment/version records, the external single-reference executable, validation evidence, and identification of the manuscript prediction variant.

## License

Original repository code and documentation are available under the [BSD 3-Clause License](LICENSE), following `flour-power`, with attribution to this repository's contributors. The PICRUSt2-derived modules under `pipelines/tutorial_based/patches/picrust2/` retain separate [GNU GPL v3 terms](pipelines/tutorial_based/patches/picrust2/LICENSE); they are excluded from the BSD grant. See [third-party notices](THIRD_PARTY_NOTICES.md) for scope and provenance.

## Please cite

Meyer AR et al. Environmental signatures and anthropogenic selection collectively predict community convergence in serially propagated sourdough microbiomes. DOI: TODO.

Also cite PICRUSt2 and the tools/databases used for the selected workflow according to their own citation guidance.

# Original reference-extension workflow

These scripts retain the original custom-genome extension of a staged default PICRUSt2 bacterial reference. The independent [tutorial-based workflow](../pipelines/tutorial_based/README.md) builds a different reference and should be followed separately.

All commands below assume `Custom-PICRUSt2-DB/` as the working directory, prepared external inputs, and the original Euler environment or a configured working copy. Enter this subfolder from the parent `flour-power` checkout before following the examples. See [configuration](../config/README.md) for required paths and inputs. No jobs were executed during the documentation review.

## Stage order and handoffs

| Stage | Entrypoint | Behavior and outputs |
| --- | --- | --- |
| Genome acquisition | `slurm/run_ncbi_download.slurm` → `download_ncbi_genomes.py` | Searches the supplied species names, downloads selected assembly FASTA files to `picrust2_database/custom_genomes/incoming/`, and writes metadata under the data root. Manual genomes can also be placed in `incoming/`. |
| Marker preparation | `pipeline/01_extract_16s.sh`, `02_pick_one_16s_per_genome.sh`, `03_make_combined_16s.sh` | Runs barrnap, selects the longest 16S/SSU-like sequence per genome (falling back to the longest rRNA if no header matches), and creates `picrust2_database/reference/combined_16s.fasta`. The current scripts do not perform within-genome clustering. |
| Reference update | `pipeline/04_update_sd_ref_dir.sh` | Synchronizes staged default bacterial files into `sd_ref_dir`, aligns custom markers with `hmmalign`, excludes IDs already in the default alignment, and appends the remaining markers. Uses `rsync --delete`; preserve previous results separately. |
| Tree/HMM rebuild | `pipeline/04b_rebuild_sd_tree.sh` | Converts dot gaps, realigns with MAFFT, rebuilds the HMM, and constructs a FastTree nucleotide tree. This is a tree rebuild rather than EPA-NG placement of the new genomes. |
| Finalization | `pipeline/05_finalize_sd_ref_dir.sh` | Prunes the tree with gotree and checks tree-tip/FASTA-header set equality. Required reference files are `sd_ref_dir.fna`, `.hmm`, `.model`, and `.tre` under `picrust2_database/reference/sd_ref_dir/`. |
| Genome annotation | `slurm/run_eggnog_array.slurm` | Runs eggNOG-mapper per incoming genome; annotations use the original scratch path. Supply a real array range with `sbatch --array=1-N%1` after determining `N`; the file's `1-<N>` directive is a template. |
| Traits and merge | `slurm/06_build_ref_pipeline.slurm` → `pipeline/06_build_traits_from_emapper.sh` | Builds KO/EC tables with `eggnog_to_trait_tables.py`, then merges them with the default tables using `merge_trait_tables.py`. New rows replace overlapping old IDs (`--prefer new`); missing trait columns are filled with zero. |

The full reference-build wrapper runs stages 01–05 **including 04b**:

```bash
sbatch scripts/slurm/build_ref_pipeline.slurm
```

For an existing combined marker FASTA, the partial wrapper starts at 04:

```bash
sbatch scripts/slurm/04_05_build_ref_pipeline.slurm
```

These wrappers use historical absolute paths. They do not configure an environment or stage the default reference data for a fresh clone.

Trait outputs include `traits/ko/ko_counts.tsv`, `traits/ec/ec_counts.tsv`, their `*_merged.tsv` counterparts, `traits/trait_qc_summary.tsv`, `traits/traits_qc.txt`, and `traits/traits_merge_qc.txt`. The KO and EC merge calls share the final report path, so the second call overwrites the first merge report. Preserve the separate stdout records if both summaries are needed.

`eggnog_to_trait_tables.py` currently uses hard-coded input/output paths and executes at module level; it does not parse the `--emapper_dir`, `--out_ko`, and `--out_ec` arguments supplied by its shell wrapper. Those arguments do not redirect its outputs. `slurm/aggregate_eggnog.slurm` also points to an untracked `scripts/traits/eggnog_tp_trait_tables.py` path and is retained as a historical wrapper, not a runnable alternative.

## Prediction variants

`slurm/run_picrust2_sd.slurm` uses fixed historical two-ASV test inputs and the custom `sd_ref_dir`. It passes the same bacterial reference to both `-r1` and `-r2`.

`slurm/run_picrust2_custom_traits.slurm` requires `IN_FASTA`, `IN_BIOM`, and `OUT_DIR`; accepts `TRAIT_TBL`, `SD_REF_DIR`, and `NCPU`; appends the SLURM job ID to the output directory; and disables pathway inference. Its default trait table is the merged KO table; specify the merged EC table for EC predictions. It also passes the same reference and traits to both reference slots, rather than selecting a separate archaeal reference.

Example, after local configuration and successful reference/trait construction:

```bash
export IN_FASTA=/path/to/asvs.fasta
export IN_BIOM=/path/to/table.biom
export OUT_DIR=/path/to/picrust2_custom_ko
export SD_REF_DIR="$PWD/picrust2_database/reference/sd_ref_dir"
export TRAIT_TBL="$PWD/traits/ko/ko_counts_merged.tsv"
sbatch --export=ALL scripts/slurm/run_picrust2_custom_traits.slurm
```

Matching tree/FASTA IDs alone does not establish trait coverage or biological validity. Check that each included genome has the intended annotations and marker-copy information before interpreting predictions.

## Historical utilities

`legacy/` retains earlier extraction, clustering, placement, and prediction approaches. `04_QC.sh` is an additional reference-inspection utility. Neither directory placement nor a legacy script name establishes which variant produced a manuscript result; retain the submitted command, job record, environment, and reference checksum for each reported run.

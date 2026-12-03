# ENA uploads

This folder records preparation and submission of HealthFerm raw amplicon sequencing data to the European Nucleotide Archive (ENA). Each notebook reconciles metadata, filters a run/marker-specific demultiplexed read artifact, imports prepared ENA metadata, checks aliases, and retains the live-submission and receipt-export commands. LP5 and LP7 raw-read submissions remain separate.

## Notebook flow

| Notebook | Raw-read set | Metadata mapping |
| --- | --- | --- |
| [LP5 16S](1_LP5_16S_ENA_upload.ipynb) | LP5 bacterial paired-end reads | Join run `sample_id` with project `Internal ID`, then match `seq_ids.tsv`. |
| [LP5 ITS](1_LP5_ITS_ENA_upload.ipynb) | LP5 fungal paired-end reads | Same LP5 identifier workflow, with fungal project metadata. |
| [LP7 16S](2_LP7_16S_ENA_upload.ipynb) | LP7 bacterial paired-end reads | Join `Sample_ID` to project metadata, then remap through `seq_ids.tsv`'s `mapping` column. |
| [LP7 ITS](2_LP7_ITS_ENA_upload.ipynb) | LP7 fungal paired-end reads | Same LP7 remapping workflow; review the existing target-filter mismatch noted below. |

Within each notebook, follow metadata reconciliation → raw demux filtering → metadata artifact import → alias checks → recorded submission → receipt export. The run/marker notebooks are independent; they are not successive data-merging steps.

## Notes for reuse

- The recorded environment is `qiime2-amplicon-2024.10` with `q2-ena-uploader`. Check the upload root, run-specific raw demux/metadata artifacts, project metadata, and `seq_ids.tsv`. Cells mix Python and terminal commands; terminal directory changes do not change the Python working directory.
- Reconciliation selects sourdough/fermented-food samples and project study `ST401`. In **LP7 ITS**, the existing project filter selects `target == 'bacteria'`; review that marker choice before using its merged metadata. This issue is annotated in the notebook; the code is unchanged.
- Demux filtering reads a separately curated `*_metadata_filtered_merged_minimal.tsv`, while the preceding export writes the full merged TSV. Prepare that minimal file and the study/sample/experiment TSVs as explicit handoffs; the import cells do not build all those metadata files automatically.
- Import commands run inside `metadata_uploads/`; later manifest checks and submission paths assume the upload root. Keep aliases and all study/sample/experiment relationships consistent. The ID-set check prints equality but does not assert uniqueness, validate every field, or prevent later commands from running.
- The recorded `submit-all` blocks target live submission with `--p-dev False`, action `ADD`, and hold date `2026-08-23`. Review those values and the intended study before reusing a submission command. Credential environment setup belongs in the same terminal session. Keep submission separate from local preparation checks.
- Preserve sample/read receipts and file-upload artifacts, plus their exported records, for each run and marker. Saved success notes describe earlier submissions. The LP5 16S country/date edits record historical submitted values, not a general ENA formatting specification.

The [amplicon-preprocessing workflow](../amplicon-preprocessing/README.md) denoises and cleans LP5/LP7 separately before merging feature counts for analysis. Those merged analytical tables do not replace the separate raw-read submissions documented here.

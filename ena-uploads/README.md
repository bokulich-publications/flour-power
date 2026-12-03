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

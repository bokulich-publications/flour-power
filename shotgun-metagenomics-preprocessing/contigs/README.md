# Shotgun contig preprocessing

This subfolder documents contig-level length estimation, abundance estimation, taxonomy conversion, and bacteria/fungi parsing for downstream antiSMASH analyses.

## Workflow

1. `0_contig_classification_abundance_estimation.ipynb` is the commented driver notebook for the contig workflow. It starts from contigs already assembled, classified, and read-mapped in nf-moshpit, then documents length estimation, TPM abundance estimation, Kraken2 report conversion, bacteria/fungi parsing, length summaries, and final contig collation.
2. `1_contig_length_estimation.sh` estimates contig feature lengths.
3. `2_contig_abundance_estimation.sh` estimates contig abundances from read-to-contig alignment maps.
4. `3_classify_kraken2_to_features.sh` converts Kraken2 contig reports into taxonomy and feature-table artifacts.
5. `3.1_contigs_taxa_barplot.sh` creates a contig taxonomy barplot visualization.
6. `4_contig_parsing_bact_fungi.sh` separates contigs into bacterial and fungal FASTA files using Kraken2 taxonomy assignments.
7. `5_summarize_contig_lengths_from_headers.py` summarizes contig length distributions from FASTA headers.
8. `6_collate_contigs.sh` collates per-sample contig artifacts into a combined contig artifact.

# Superpathway NLP classifier

This folder contains deterministic workflows for assigning KEGG Orthology (KO) entries and KEGG pathway names to curated functional superpathway categories. The workflow also adds independent flags for aromatic amino acid metabolism, including tryptophan/tyrosine/phenylalanine, and synaptic pathways.

## Notebook flow

1. `1_KO_superpathway_annotations.ipynb` trains a TF-IDF/logistic-regression classifier from a manually annotated KO reference table, applies symbol-exact and ordered-rule overrides, adds review flags, and writes the annotated KO table.
2. `2_Pathway_superpathway_annotations.ipynb` applies the same rule-family logic to pathway names, compares previous pathway labels with rule-based suggestions, flags mismatches for review, and writes the pathway QC table.

## Data files

- `superpathway_manually_annotated_reference.tsv` is the labeled KO reference table used to train and transfer superpathway labels.
- `full_KO_list_for_superpathway_classification.tsv` is the KO input table to classify.
- `annotated_KOs_with_superpathway_and_flags.tsv` is the KO output table with final labels, confidence metrics, label provenance, review flags, and orthogonal pathway flags.
- `pathway_superpathways_for_review.tsv` is the pathway input table with previous superpathway labels.
- `pathway_superpathways_with_flags_and_QC.tsv` is the pathway output table with suggested labels, mismatch flags, manual-review flags, and orthogonal pathway flags.

## Method summary

KO superpathway labels are assigned by fixed priority: unambiguous symbol-exact transfer, TF-IDF text classification, ordered keyword/rule overrides, and conservative review flags for low-confidence or empty annotations. Pathway labels are checked with a pathway-name rule set and flagged when suggestions disagree with previous labels. The aromatic amino acid and synaptic pathway flags are added independently and do not change the assigned superpathway label.

## Notes for reuse

Notebook outputs are included as examples of expected classification tables and QC fields. Before rerunning, verify the reference table version, input column names, rule order, confidence and margin thresholds, classifier settings, random seed, and any manual review decisions for flagged rows.

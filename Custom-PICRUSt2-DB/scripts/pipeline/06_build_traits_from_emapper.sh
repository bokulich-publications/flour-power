#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

EGGNOG_OUT="/cluster/scratch/neugebam/eggnog_out"

TRAITS_ROOT="$PROJECT_ROOT/traits"
KO_DIR="$TRAITS_ROOT/ko"
EC_DIR="$TRAITS_ROOT/ec"
mkdir -p "$KO_DIR" "$EC_DIR"

KO_TSV="$KO_DIR/ko_counts.tsv"
EC_TSV="$EC_DIR/ec_counts.tsv"
QC_TXT="$TRAITS_ROOT/traits_qc.txt"

shopt -s nullglob
ann=("$EGGNOG_OUT"/*.emapper.annotations)
if [[ ${#ann[@]} -eq 0 ]]; then
  echo "[ERROR] No emapper annotations found in $EGGNOG_OUT"
  exit 2
fi

echo "[INFO] Found ${#ann[@]} annotation files in $EGGNOG_OUT"
echo "[INFO] Writing KO table -> $KO_TSV"
echo "[INFO] Writing EC table -> $EC_TSV"

python /cluster/home/neugebam/data/custom-picrust2-db/scripts/eggnog_to_trait_tables.py \
  --emapper_dir "$EGGNOG_OUT" \
  --out_ko "$KO_TSV" \
  --out_ec "$EC_TSV"

echo "[QC] Basic checks" | tee "$QC_TXT"
echo "KO_TSV=$KO_TSV" | tee -a "$QC_TXT"
echo "EC_TSV=$EC_TSV" | tee -a "$QC_TXT"

python - <<PY | tee -a "$QC_TXT"
import pandas as pd

ko = pd.read_csv(r"$KO_TSV", sep="\t", index_col=0)
ec = pd.read_csv(r"$EC_TSV", sep="\t", index_col=0)

def summarize(df, label):
    n_genomes = df.shape[0]
    n_traits  = df.shape[1]
    nnz = (df.values != 0).sum()
    print(f"{label}: genomes={n_genomes} traits={n_traits} nonzero={nnz}")
    # show a few example traits
    print(f"{label}: first_traits={list(df.columns[:5])}")

summarize(ko, "KO")
summarize(ec, "EC")
PY

echo "[DONE] Trait tables built."

# Merge with default PICRUSt2 traits (preserve existing, add new)
DEFAULT_TRAITS="$PROJECT_ROOT/picrust2_database/reference/picrust2_default_files/bacteria"
DEFAULT_KO="$DEFAULT_TRAITS/ko.txt.gz"
DEFAULT_EC="$DEFAULT_TRAITS/ec.txt.gz"

MERGED_KO="$KO_DIR/ko_counts_merged.tsv"
MERGED_EC="$EC_DIR/ec_counts_merged.tsv"
MERGE_QC="$TRAITS_ROOT/traits_merge_qc.txt"

python "$PROJECT_ROOT/scripts/merge_trait_tables.py" \
  --old "$DEFAULT_KO" \
  --new "$KO_TSV" \
  --out "$MERGED_KO" \
  --prefer new \
  --strip-fasta-suffix \
  --report "$MERGE_QC"

python "$PROJECT_ROOT/scripts/merge_trait_tables.py" \
  --old "$DEFAULT_EC" \
  --new "$EC_TSV" \
  --out "$MERGED_EC" \
  --prefer new \
  --strip-fasta-suffix \
  --report "$MERGE_QC"

echo "[DONE] Merged traits -> $MERGED_KO / $MERGED_EC"

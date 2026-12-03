#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/../config/paths.env"

QUERY_FASTA="$REFERENCE_16S"
REFPKG_DIR="$REFERENCE_ROOT/picrust2_default_files/bacteria/bac_ref"
OUTDIR="$REFERENCE_ROOT/custom_ref_placement/bacteria"
P="$THREADS"

mkdir -p "$OUTDIR"

echo "[INFO] Query FASTA: $QUERY_FASTA"
echo "[INFO] Ref pkg dir: $REFPKG_DIR"
echo "[INFO] Output dir:  $OUTDIR"

if [[ ! -f "$QUERY_FASTA" ]]; then
  echo "[ERROR] Missing query FASTA: $QUERY_FASTA"
  exit 1
fi

for f in "$REFPKG_DIR"/bac_ref.{fna,hmm,tre,model}; do
  if [[ ! -f "$f" ]]; then
    echo "[ERROR] Missing ref file: $f"
    exit 1
  fi
done

if ! command -v place_seqs.py >/dev/null 2>&1; then
  echo "[ERROR] place_seqs.py not found in PATH."
  echo "        Run: which place_seqs.py"
  echo "        Or:  ls -1 \$(dirname \$(which picrust2_pipeline.py)) | grep -i place"
  exit 1
fi

# Place sequences into the reference tree using EPA-NG (default)
place_seqs.py \
  -s "$QUERY_FASTA" \
  -o "$OUTDIR" \
  -p "$P" \
  --ref_dir "$REFPKG_DIR"

echo "[DONE] Placement finished."
echo "[INFO] Output files in: $OUTDIR"

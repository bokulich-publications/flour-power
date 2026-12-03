#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: run_picrust2_sd.sh <input.fasta> <input.biom> <output_dir>"
  exit 1
fi

FASTA="$1"
BIOM="$2"
OUTDIR="$3"

SD_REF="/cluster/home/neugebam/data/custom-picrust2-db/picrust2_database/reference/sd_ref_dir"

echo "[INFO] Running PICRUSt2 with custom sd_ref_dir"
echo "[INFO] FASTA:  $FASTA"
echo "[INFO] BIOM:   $BIOM"
echo "[INFO] OUTDIR: $OUTDIR"
echo "[INFO] REF:    $SD_REF"

picrust2_pipeline.py \
  -s "$FASTA" \
  -i "$BIOM" \
  -o "$OUTDIR" \
  -p "${THREADS:-4}" \
  -r1 "$SD_REF"

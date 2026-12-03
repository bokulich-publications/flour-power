#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

mkdir -p "$SD_REF_DIR"

DEFAULT_BAC_REF="$REFERENCE_ROOT/picrust2_default_files/bacteria/bac_ref"

CUSTOM_16S="$REFERENCE_ROOT/combined_16s.fasta"

if [[ ! -d "$DEFAULT_BAC_REF" ]]; then
  echo "[04][ERROR] Missing $DEFAULT_BAC_REF"
  exit 2
fi

if [[ ! -f "$CUSTOM_16S" ]]; then
  echo "[04][ERROR] Missing $CUSTOM_16S"
  exit 2
fi

# copy all default bacteria files (ko/ec tables etc)
rsync -a --delete "$PROJECT_ROOT/picrust2_database/reference/picrust2_default_files/bacteria/" "$SD_REF_DIR/"

# create the 4 required ref files with correct basename
cp "$DEFAULT_BAC_REF/bac_ref.fna"   "$SD_REF_DIR/sd_ref_dir.fna"
cp "$DEFAULT_BAC_REF/bac_ref.hmm"   "$SD_REF_DIR/sd_ref_dir.hmm"
cp "$DEFAULT_BAC_REF/bac_ref.model" "$SD_REF_DIR/sd_ref_dir.model"
cp "$DEFAULT_BAC_REF/bac_ref.tre"   "$SD_REF_DIR/sd_ref_dir.tre"

# append your custom marker sequences (stable IDs from step 02)
ALIGNED_STO="$SD_REF_DIR/custom_16s_aligned.sto"
ALIGNED_FASTA="$SD_REF_DIR/custom_16s_aligned.fna"

# align custom 16S to the existing reference HMM and alignment
hmmalign --trim --dna --mapali "$SD_REF_DIR/sd_ref_dir.fna" \
  --informat FASTA \
  -o "$ALIGNED_STO" \
  "$SD_REF_DIR/sd_ref_dir.hmm" \
  "$CUSTOM_16S"

esl-reformat -o "$ALIGNED_FASTA" afa "$ALIGNED_STO"

# filter out any custom IDs already present in default reference
DEFAULT_IDS="$SD_REF_DIR/default_ref_ids.txt"
FILTERED_ALIGNED="$SD_REF_DIR/custom_16s_aligned.filtered.fna"
grep '^>' "$SD_REF_DIR/sd_ref_dir.fna" | sed 's/^>//' | sort -u > "$DEFAULT_IDS"

awk -v ids="$DEFAULT_IDS" '
BEGIN { while ((getline line < ids) > 0) { seen[line]=1 } }
/^>/ { keep = !(substr($0,2) in seen) }
{ if (keep) print }
' "$ALIGNED_FASTA" > "$FILTERED_ALIGNED"

# append aligned custom marker sequences (deduplicated)
cat "$FILTERED_ALIGNED" >> "$SD_REF_DIR/sd_ref_dir.fna"

echo "[04] Updated sd_ref_dir.{fna,hmm,model,tre}"

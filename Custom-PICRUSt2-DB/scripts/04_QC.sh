#!/usr/bin/env bash
set -euo pipefail

# QC for step 04_update_sd_ref_dir.sh
# - checks inputs exist
# - checks required outputs exist + non-empty
# - checks you actually appended custom sequences
# - checks header IDs are unique (no duplicate IDs after append)
# - checks tree still matches the DEFAULT tree (expected before 04b rebuild)

set -a
source "$(dirname "$0")/../config/paths.env"
set +a

DEFAULT_BAC_REF="$REFERENCE_ROOT/picrust2_default_files/bacteria/bac_ref"
CUSTOM_16S="$REFERENCE_ROOT/combined_16s.fasta"
REFDIR="$SD_REF_DIR"

echo "[QC04] DEFAULT_BAC_REF=$DEFAULT_BAC_REF"
echo "[QC04] CUSTOM_16S=$CUSTOM_16S"
echo "[QC04] SD_REF_DIR=$REFDIR"

# ---- inputs
[[ -d "$DEFAULT_BAC_REF" ]] || { echo "[QC04][FAIL] Missing $DEFAULT_BAC_REF"; exit 2; }
[[ -f "$CUSTOM_16S" ]]      || { echo "[QC04][FAIL] Missing $CUSTOM_16S"; exit 2; }

# ---- outputs
for f in "$REFDIR/sd_ref_dir.fna" "$REFDIR/sd_ref_dir.hmm" "$REFDIR/sd_ref_dir.model" "$REFDIR/sd_ref_dir.tre"; do
  [[ -s "$f" ]] || { echo "[QC04][FAIL] Missing/empty output: $f"; exit 2; }
done

# ---- counts: default vs custom vs final
default_n=$(grep -c '^>' "$DEFAULT_BAC_REF/bac_ref.fna")
custom_n=$(grep -c '^>' "$CUSTOM_16S")
final_n=$(grep -c '^>' "$REFDIR/sd_ref_dir.fna")

echo "[QC04] default_fna_headers=$default_n"
echo "[QC04] custom_16s_headers=$custom_n"
echo "[QC04] final_fna_headers=$final_n"

expected=$(( default_n + custom_n ))
if [[ "$final_n" -ne "$expected" ]]; then
  echo "[QC04][FAIL] Final header count != default+custom (expected $expected, got $final_n)"
  echo "[QC04] Maybe custom fasta had missing '>' lines, or sd_ref_dir.fna was modified before, or cat ran twice."
  exit 2
fi
echo "[QC04][OK] Final header count matches default+custom"

# ---- ensure custom IDs are present in final
tmp_custom_ids="$(mktemp)"
tmp_final_ids="$(mktemp)"
trap 'rm -f "$tmp_custom_ids" "$tmp_final_ids"' EXIT

grep '^>' "$CUSTOM_16S" | sed 's/^>//' | sort -u > "$tmp_custom_ids"
grep '^>' "$REFDIR/sd_ref_dir.fna" | sed 's/^>//' | sort -u > "$tmp_final_ids"

missing_custom_in_final=$(comm -23 "$tmp_custom_ids" "$tmp_final_ids" | wc -l)
if [[ "$missing_custom_in_final" -ne 0 ]]; then
  echo "[QC04][FAIL] $missing_custom_in_final custom IDs not found in final sd_ref_dir.fna"
  echo "[QC04] Examples:"
  comm -23 "$tmp_custom_ids" "$tmp_final_ids" | head -n 20
  exit 2
fi
echo "[QC04][OK] All custom IDs are present in final sd_ref_dir.fna"

# ---- check for duplicate IDs in final (important!)
dup_ids=$(grep '^>' "$REFDIR/sd_ref_dir.fna" | sed 's/^>//' | sort | uniq -d | wc -l)
if [[ "$dup_ids" -ne 0 ]]; then
  echo "[QC04][FAIL] Found $dup_ids duplicate header IDs in sd_ref_dir.fna (will break downstream)"
  echo "[QC04] Examples:"
  grep '^>' "$REFDIR/sd_ref_dir.fna" | sed 's/^>//' | sort | uniq -d | head -n 20
  exit 2
fi
echo "[QC04][OK] No duplicate IDs in sd_ref_dir.fna"

# ---- tree sanity: at step 04 the tree is still the DEFAULT tree
# (you haven't rebuilt it yet; 04b should do that)
if cmp -s "$REFDIR/sd_ref_dir.tre" "$DEFAULT_BAC_REF/bac_ref.tre"; then
  echo "[QC04][OK] sd_ref_dir.tre matches default tree (expected before 04b rebuild)"
else
  echo "[QC04][WARN] sd_ref_dir.tre differs from default tree already."
  echo "             If you haven't run 04b yet, this is unexpected (maybe leftover from a previous run)."
fi

echo "[QC04] PASS"

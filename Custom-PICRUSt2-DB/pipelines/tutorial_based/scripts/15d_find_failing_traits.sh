#!/usr/bin/env bash
# Find failing KO/EC traits from HSP subset tables for a given PICRUSt2 job.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: 15d_find_failing_traits.sh <JOB_ID>

Looks for subset_tab_* files in:
  /cluster/home/neugebam/tmp_picrust2_hsp/<JOB_ID>

Writes:
  failing_kos.txt
  failing_kos_uniq.txt

Outputs are placed in the same temp job directory.
EOF
}

JOB="${1:-}"
if [[ -z "$JOB" ]]; then
  usage
  exit 1
fi

PIPELINE_ROOT="${PIPELINE_ROOT:-/cluster/home/neugebam/data/custom-picrust2-db/pipelines/tutorial_based}"
TREE="$PIPELINE_ROOT/17_picrust2_asv/$JOB/out.tre"
BASE="/cluster/home/neugebam/tmp_picrust2_hsp/$JOB"

if [[ ! -d "$BASE" ]]; then
  echo "ERROR: missing base dir: $BASE"
  exit 2
fi
if [[ ! -f "$TREE" ]]; then
  echo "ERROR: missing tree: $TREE"
  exit 3
fi

OUT_ALL="$BASE/failing_kos.txt"
OUT_UNIQ="$BASE/failing_kos_uniq.txt"
> "$OUT_ALL"

found=0
while IFS= read -r f; do
  found=1
  echo "CHECK $f"
  Rscript "$PIPELINE_ROOT/scripts/15_check_hsp_traits.R" \
    --table "$f" --tree "$TREE" --method mp --edge-exponent 0.5 \
    | awk '/^failing cols:/ {next} /^[a-z]/ {print}' >> "$OUT_ALL"
done < <(find "$BASE" -type f -name "subset_tab_*" -print)

if [[ "$found" -eq 0 ]]; then
  echo "ERROR: no subset_tab_* files found under $BASE"
  exit 4
fi

sort -u "$OUT_ALL" > "$OUT_UNIQ"
echo "[DONE] failing traits: $(wc -l < "$OUT_UNIQ")"
echo "[DONE] $OUT_UNIQ"

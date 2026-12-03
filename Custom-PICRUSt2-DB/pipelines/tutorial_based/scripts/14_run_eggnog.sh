#!/usr/bin/env bash
# Step 14: Run eggNOG-mapper on genomes (skip already-annotated genomes).
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$SCRIPT_DIR/../../.." && pwd)

if [[ -f "$REPO_ROOT/config/paths.env" ]]; then
  set -a
  source "$REPO_ROOT/config/paths.env"
  set +a
fi

if [[ -f "$SCRIPT_DIR/../tutorial_paths.env" ]]; then
  set -a
  source "$SCRIPT_DIR/../tutorial_paths.env"
  set +a
fi

if [[ -z "${PIPELINE_ROOT:-}" && -n "${TUTORIAL_PIPELINE_ROOT:-}" ]]; then
  PIPELINE_ROOT="$TUTORIAL_PIPELINE_ROOT"
fi


PIPELINE_ROOT=${PIPELINE_ROOT:-""}
if [[ -z "$PIPELINE_ROOT" ]]; then
  echo "ERROR: PIPELINE_ROOT not set"
  exit 1
fi

THREADS=${THREADS:-2}
EGGNOG_DATA=${EGGNOG_DATA:-""}

if [[ -z "$EGGNOG_DATA" ]]; then
  echo "ERROR: EGGNOG_DATA not set (path to eggnog database)"
  exit 1
fi

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

# Use selected genomes list from 01d only
SELECTED_LIST="${SELECTED_GENOMES_FILE:-$ROOT/10_tiebreaker/10_selected_genomes.txt}"
if [[ -f "$SELECTED_LIST" ]] && [[ -s "$SELECTED_LIST" ]]; then
  mapfile -t GENOMES <"$SELECTED_LIST"
else
  echo "ERROR: selected genomes list missing or empty: $SELECTED_LIST"
  exit 2
fi

# If barrnap used a fallback genome for 16S, sync eggnog to that genome.
FALLBACK_LOG="$ROOT/03_barrnap/fallback_used.tsv"
declare -A FALLBACK_MAP=()
if [[ -f "$FALLBACK_LOG" ]]; then
  while IFS=$'\t' read -r selected fallback reason; do
    [[ "$selected" == "selected_genome" ]] && continue
    if [[ -n "$selected" && -n "$fallback" ]]; then
      FALLBACK_MAP["$(basename "$selected")"]="$fallback"
    fi
  done <"$FALLBACK_LOG"
fi

OUT_DIR="${EGGNOG_OUT:-$ROOT/14_eggnog/eggnog_out}"
mkdir -p "$OUT_DIR"

if [[ ${#GENOMES[@]} -eq 0 ]]; then
  echo "ERROR: No genomes found for eggnog input"
  exit 2
fi

# Optional: run a single genome (array mode).
if [[ -n "${EGGNOG_GENOME:-}" ]]; then
  GENOMES=("$EGGNOG_GENOME")
elif [[ -n "${EGGNOG_INDEX:-}" ]]; then
  idx=$((EGGNOG_INDEX - 1))
  if [[ "$idx" -lt 0 || "$idx" -ge "${#GENOMES[@]}" ]]; then
    echo "ERROR: EGGNOG_INDEX out of range: $EGGNOG_INDEX (1..${#GENOMES[@]})"
    exit 2
  fi
  GENOMES=("${GENOMES[$idx]}")
fi

for genome in "${GENOMES[@]}"; do
  base_name=$(basename "$genome")
  if [[ -n "${FALLBACK_MAP[$base_name]:-}" ]]; then
    genome="${FALLBACK_MAP[$base_name]}"
  fi
  if [[ ! -f "$genome" ]]; then
    if [[ -f "$ROOT/01d_selected/genomes/$base_name" ]]; then
      genome="$ROOT/01d_selected/genomes/$base_name"
    elif [[ -f "$ROOT/01d_selected/genomes/$(basename "$genome")" ]]; then
      genome="$ROOT/01d_selected/genomes/$(basename "$genome")"
    fi
  fi
  if [[ ! -f "$genome" ]]; then
    echo "[WARN] Genome file not found: $genome"
    continue
  fi
  base=$(basename "$genome" .fna)
  out="$OUT_DIR/${base}.emapper.annotations"
  if [[ -f "$out" ]]; then
    echo "[SKIP] $base"
    continue
  fi

  echo "[EGGNOG] $base"
  emapper.py \
    -m diamond \
    --itype genome \
    --genepred prodigal \
    --data_dir "$EGGNOG_DATA" \
    -i "$genome" \
    -o "$base" \
    --output_dir "$OUT_DIR" \
    --cpu "$THREADS"

done

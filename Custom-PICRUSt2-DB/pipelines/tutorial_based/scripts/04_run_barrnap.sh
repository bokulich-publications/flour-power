#!/usr/bin/env bash
# Step 4: Run barrnap on filtered bacteria genomes.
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

THREADS=${THREADS:-4}

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

# Use selected genomes from 01d only
IN_DIR="$ROOT/01d_selected/genomes"
if [[ ! -d "$IN_DIR" ]] || ! compgen -G "$IN_DIR/*.fna" >/dev/null; then
  echo "ERROR: No genomes found in $IN_DIR"
  exit 2
fi

OUT_DIR="$ROOT/03_barrnap"
OUT_BAC="$OUT_DIR/barrnap_bacteria"
FALLBACK_LOG="$OUT_DIR/fallback_used.tsv"
mkdir -p "$OUT_BAC"

shopt -s nullglob
GENOMES=("$IN_DIR"/*.fna)

# Barrnap, same settings as in original pipeline from PICRUSt2
for genome in "${GENOMES[@]}"; do
  base=$(basename "$genome")
  out="$OUT_BAC/${base%.fna}.fna"
  if [[ -f "$out" ]]; then
    echo "[SKIP] $base"
    continue
  fi
  echo "[BARRNAP] $base"
  barrnap -q -k bac "$genome" --outseq "$out" --reject 0.8 --threads "$THREADS" >/dev/null

  # If no 16S/SSU found, try fallback genome from ncbi_genomes by accession
  if [[ ! -s "$out" ]] || ! grep -q '^>' "$out" || ! grep -Eiq '16S|SSU|small subunit' "$out"; then
    acc=$(echo "$base" | grep -o 'GCA_[0-9.]*\\|GCF_[0-9.]*' | head -n 1 || true)
    if [[ -n "$acc" ]]; then
      fallback=$(ls "${TUTORIAL_NCBI_GENOMES_DIR:-$ROOT/00_inputs/ncbi_genomes}"/*"__${acc}.fna" 2>/dev/null | head -n 1 || true)
      if [[ -n "$fallback" ]]; then
        echo "[FALLBACK] $base -> $(basename "$fallback")"
        barrnap -q -k bac "$fallback" --outseq "$out" --threads "$THREADS" >/dev/null
        if [[ ! -f "$FALLBACK_LOG" ]]; then
          echo -e "selected_genome\tfallback_genome\treason" >"$FALLBACK_LOG"
        fi
        echo -e "$genome\t$fallback\tno_16s_in_selected" >>"$FALLBACK_LOG"
      fi
    fi
    if [[ ! -s "$out" ]] || ! grep -q '^>' "$out" || ! grep -Eiq '16S|SSU|small subunit' "$out"; then
      species=${base%%__*}
      if [[ -n "$species" ]]; then
        fallback=$(ls "${TUTORIAL_NCBI_GENOMES_DIR:-$ROOT/00_inputs/ncbi_genomes}/${species}__"*.fna 2>/dev/null | head -n 1 || true)
        if [[ -n "$fallback" ]]; then
          echo "[FALLBACK:species] $base -> $(basename "$fallback")"
          barrnap -q -k bac "$fallback" --outseq "$out" --threads "$THREADS" >/dev/null
          if [[ ! -f "$FALLBACK_LOG" ]]; then
            echo -e "selected_genome\tfallback_genome\treason" >"$FALLBACK_LOG"
          fi
          echo -e "$genome\t$fallback\tno_16s_in_selected_species_fallback" >>"$FALLBACK_LOG"
        fi
      fi
    fi
  fi

done

echo "[DONE] barrnap outputs -> $OUT_BAC"

#!/usr/bin/env bash
# Step 12: Assemble bac_ref directory from tree + HMM outputs.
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

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

REF_DIR="${REF_DIR:-$ROOT/12_ref/bac_ref}"
mkdir -p "$REF_DIR"

# Inputs
TREE_DIR="${TREE_DIR:-$ROOT/11_tree}"
FASTA="$TREE_DIR/bacteria_16S_aligned_dna.fna"
HMM="$TREE_DIR/bacteria_16S_aligned_dna.hmm"
TREE="$TREE_DIR/bacteria_raxml.raxml.bestTree"
MODEL="$TREE_DIR/bacteria_raxml.raxml.bestModel"
INFO="$TREE_DIR/bacteria_raxml.raxml_info"

for f in "$FASTA" "$HMM" "$TREE" "$MODEL" "$INFO"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: missing required file: $f"
    exit 2
  fi
done

cp "$FASTA" "$REF_DIR/bac_ref.fna"
cp "$HMM" "$REF_DIR/bac_ref.hmm"
cp "$TREE" "$REF_DIR/bac_ref.tre"
cp "$MODEL" "$REF_DIR/bac_ref.model"
cp "$INFO" "$REF_DIR/bac_ref.raxml_info"

# Optional trait tables from eggnog (KO/EC)
TRAITS_DIR="$ROOT/15_traits"
for trait in ko_counts.tsv ec_counts.tsv; do
  if [[ -f "$TRAITS_DIR/$trait" ]]; then
    cp "$TRAITS_DIR/$trait" "$REF_DIR/$trait"
  else
    echo "[WARN] Trait file not found: $TRAITS_DIR/$trait"
  fi
done

echo "[DONE] Assembled bac_ref -> $REF_DIR"

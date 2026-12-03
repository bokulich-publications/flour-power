#!/usr/bin/env bash
# Step 11b: Build tree with RAxML-NG and HMM from aligned 16S.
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

TREE_DIR="${TREE_DIR:-$ROOT/11_tree}"
PHY="$TREE_DIR/bacteria_16S_aligned.phy"
FASTA="$TREE_DIR/bacteria_16S_aligned.fna"
OUT_PREFIX="$TREE_DIR/bacteria_raxml"

if [[ ! -f "$PHY" ]]; then
  echo "ERROR: missing PHYLIP: $PHY"
  exit 2
fi

# Build tree and model
raxml-ng --all --msa "$PHY" --model GTR+G --prefix "$OUT_PREFIX" --threads "$THREADS"

# Evaluate tree to generate a log compatible with downstream raxml_info parsing
raxml-ng --evaluate \
  --msa "$PHY" \
  --model "$OUT_PREFIX.raxml.bestModel" \
  --tree "$OUT_PREFIX.raxml.bestTree" \
  --prefix "$TREE_DIR/bacteria_raxml_eval" \
  --threads "$THREADS"

# Build HMM from aligned fasta (DNA)
esl-reformat -d -o "$TREE_DIR/bacteria_16S_aligned_dna.fna" afa "$FASTA"
esl-reformat -o "$TREE_DIR/bacteria_16S_aligned_dna.sto" stockholm "$TREE_DIR/bacteria_16S_aligned_dna.fna"

hmmbuild --cpu "$THREADS" "$TREE_DIR/bacteria_16S_aligned_dna.hmm" "$TREE_DIR/bacteria_16S_aligned_dna.sto"

echo "[DONE] Tree + HMM built in $TREE_DIR"

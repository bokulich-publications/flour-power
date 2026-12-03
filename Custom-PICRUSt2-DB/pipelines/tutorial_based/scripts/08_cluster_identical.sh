#!/usr/bin/env bash
# Step 8: Cluster identical 16S sequences across genomes.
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

THREADS=${THREADS:-8}

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

IN_FASTA="$ROOT/06_16s_genes/bacteria_16S_genes.fasta"
OUT_DIR="$ROOT/07_centroids"
mkdir -p "$OUT_DIR"

OUT_CENTROIDS="$OUT_DIR/bacteria_16S_centroids.fasta"
OUT_UC="$OUT_DIR/bacteria_16S_clusters.uc"

if [[ ! -f "$IN_FASTA" ]]; then
  echo "ERROR: missing input fasta: $IN_FASTA"
  exit 2
fi

rm -f "$OUT_CENTROIDS" "$OUT_UC"

vsearch --cluster_fast "$IN_FASTA" --id 1 --centroids "$OUT_CENTROIDS" --uc "$OUT_UC" --threads "$THREADS" >/dev/null

echo "[DONE] Wrote centroids and clusters -> $OUT_DIR"

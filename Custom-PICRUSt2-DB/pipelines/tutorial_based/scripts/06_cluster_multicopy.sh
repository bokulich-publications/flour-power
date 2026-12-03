#!/usr/bin/env bash
# Step 6: Cluster multi-copy 16S per genome with vsearch.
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

THREADS=${THREADS:-6}

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

IN_DIR="$ROOT/04_16s_split/barrnap_bacteria_16S_multiple"
OUT_DIR="$ROOT/05_clustered/barrnap_bacteria_16S_clustered"
mkdir -p "$OUT_DIR"

shopt -s nullglob
FILES=("$IN_DIR"/*.fna)
if [[ ${#FILES[@]} -eq 0 ]]; then
  echo "[INFO] No multi-copy 16S files found in $IN_DIR"
  exit 0
fi

for f in "${FILES[@]}"; do
  base=$(basename "$f")
  out="$OUT_DIR/$base"
  if [[ -f "$out" ]]; then
    echo "[SKIP] $base"
    continue
  fi
  vsearch --cluster_fast "$f" --id 0.9 --centroids "$out" --threads "$THREADS" >/dev/null
  echo "[CLUSTER] $base"

done

echo "[DONE] Clustered multi-copy 16S -> $OUT_DIR"

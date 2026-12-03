#!/usr/bin/env bash
# Step 9: Align 16S centroids with ssu-align and reformat to FASTA.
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

# Ensure SSUALIGNDIR is set (needed by ssu-align)
if [[ -z "${SSUALIGNDIR:-}" ]]; then
  if [[ -n "${CONDA_PREFIX:-}" && -d "$CONDA_PREFIX/share/ssu-align-0.1.1" ]]; then
    export SSUALIGNDIR="$CONDA_PREFIX/share/ssu-align-0.1.1"
  fi
fi
if [[ -n "${CONDA_PREFIX:-}" ]]; then
  export PATH="$CONDA_PREFIX/bin:$PATH"
fi

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

IN_FASTA="$ROOT/07_centroids/bacteria_16S_centroids.fasta"
OUT_PARENT="$ROOT/08_align"
OUT_DIR_NAME="bacteria_16S_centroids_ssu_align"
OUT_DIR="$OUT_PARENT/$OUT_DIR_NAME"
OUT_FASTA="$OUT_PARENT/bacteria_16S_centroids_ssu_align.fna"

if [[ ! -f "$IN_FASTA" ]]; then
  echo "ERROR: missing input fasta: $IN_FASTA"
  exit 2
fi

mkdir -p "$OUT_PARENT"
export TMPDIR="$OUT_PARENT/tmp"
mkdir -p "$TMPDIR"
rm -rf "$OUT_DIR"
rm -f "$OUT_FASTA"

# ssu-align produces a .stk file in OUT_DIR
CM_FILE=""
if [[ -n "${SSUALIGNDIR:-}" && -f "$SSUALIGNDIR/bacteria-0p1.cm" ]]; then
  CM_FILE="$SSUALIGNDIR/bacteria-0p1.cm"
elif [[ -n "${SSUALIGNDIR:-}" && -f "$SSUALIGNDIR/ssu-align-0p1.cm" ]]; then
  CM_FILE="$SSUALIGNDIR/ssu-align-0p1.cm"
fi

if [[ -z "$CM_FILE" ]]; then
  echo "ERROR: could not find bacteria CM file in SSUALIGNDIR"
  echo "       SSUALIGNDIR=${SSUALIGNDIR:-<unset>}"
  exit 4
fi

# Run ssu-align from OUT_PARENT so temp files are created in a writable dir
pushd "$OUT_PARENT" >/dev/null
ssu-align --rfonly --dna -m "$CM_FILE" "$IN_FASTA" "$OUT_DIR_NAME"
popd >/dev/null

# Reformat to aligned FASTA
esl-reformat -o "$OUT_FASTA" afa "$OUT_DIR/${OUT_DIR_NAME}.bacteria.stk"

echo "[DONE] Wrote aligned fasta -> $OUT_FASTA"

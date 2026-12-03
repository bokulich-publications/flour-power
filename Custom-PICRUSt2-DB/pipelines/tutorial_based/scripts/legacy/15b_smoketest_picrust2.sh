#!/usr/bin/env bash
# Step 15b: Run a small PICRUSt2 smoke test on ASVs.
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

ASV_FASTA=${ASV_FASTA:-""}
TABLE_BIOM=${TABLE_BIOM:-""}

if [[ -z "$ASV_FASTA" || -z "$TABLE_BIOM" ]]; then
  echo "ERROR: set ASV_FASTA and TABLE_BIOM"
  exit 1
fi

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

BAC_REF="$ROOT/12_ref/bac_ref"
ARC_REF=${ARC_REF:-"$BAC_REF"}

if [[ ! -d "$BAC_REF" ]]; then
  echo "ERROR: missing bac_ref: $BAC_REF"
  exit 2
fi

OUT_DIR="$ROOT/15_validation/smoke_test"
mkdir -p "$OUT_DIR"

picrust2_pipeline.py \
  -s "$ASV_FASTA" \
  -i "$TABLE_BIOM" \
  -o "$OUT_DIR" \
  -p 8 \
  -r1 "$BAC_REF" \
  -r2 "$ARC_REF"

echo "[DONE] Smoke test outputs -> $OUT_DIR"

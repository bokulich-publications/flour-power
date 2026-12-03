#!/usr/bin/env bash
# Cleanup outputs from a test-only run (Step 16).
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

MARKER="$ROOT/.test_only_marker"
if [[ ! -f "$MARKER" ]]; then
  echo "ERROR: No test-only marker found at $MARKER"
  echo "Refusing to delete pipeline outputs without marker."
  exit 2
fi

rm -rf \
  "$ROOT/00_inputs/ncbi_genomes" \
  "$ROOT/00_inputs/metadata" \
  "$ROOT/01_filter" \
  "$ROOT/02_checkm" \
  "$ROOT/03_barrnap" \
  "$ROOT/04_16s_split" \
  "$ROOT/05_clustered" \
  "$ROOT/06_16s_genes" \
  "$ROOT/07_centroids" \
  "$ROOT/08_align" \
  "$ROOT/09_v4" \
  "$ROOT/10_tiebreaker" \
  "$ROOT/11_tree" \
  "$ROOT/12_ref" \
  "$ROOT/14_eggnog" \
  "$ROOT/09_traits" \
  "$ROOT/15_validation" \
  "$ROOT/logs"

rm -f "$MARKER"

echo "[DONE] Removed test-only outputs under $ROOT"

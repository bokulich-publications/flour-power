#!/usr/bin/env bash
# Step 3a: Run CheckM on prevalence-filtered genomes.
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

# Prefer prevalence-filtered genomes for CheckM
IN_DIR="$ROOT/01_filter/genomes"
if [[ ! -d "$IN_DIR" ]] || ! compgen -G "$IN_DIR/*.fna" >/dev/null; then
  echo "ERROR: No genomes found in $IN_DIR (run Step 2 first)"
  exit 2
fi

OUT_DIR="$ROOT/02_checkm"
mkdir -p "$OUT_DIR"

CHECKM_OUT="$OUT_DIR/checkm_out"
CHECKM_SUM="$OUT_DIR/checkm_summary.tsv"

# Run CheckM lineage workflow
checkm lineage_wf -x fna -t "$THREADS" "$IN_DIR" "$CHECKM_OUT"

# Export summary table
checkm qa -o 2 "$CHECKM_OUT/lineage.ms" "$CHECKM_OUT" > "$CHECKM_SUM"

echo "[DONE] CheckM summary -> $CHECKM_SUM"

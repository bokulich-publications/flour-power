#!/usr/bin/env bash
# Check required tools/packages per conda environment (no installs/updates).
set -euo pipefail

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
export CONDA_NO_PLUGINS=true

# Optional: load project paths if available
if [[ -f /cluster/home/neugebam/data/custom-picrust2-db/config/paths.env ]]; then
  set -a
  source /cluster/home/neugebam/data/custom-picrust2-db/config/paths.env
  set +a
fi
if [[ -f /cluster/home/neugebam/data/custom-picrust2-db/pipelines/tutorial_based/tutorial_paths.env ]]; then
  set -a
  source /cluster/home/neugebam/data/custom-picrust2-db/pipelines/tutorial_based/tutorial_paths.env
  set +a
fi

fail=0

check_cmd() {
  local cmd=$1
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "  [MISSING] $cmd"
    fail=1
  else
    echo "  [OK] $cmd"
  fi
}

check_py() {
  local expr=$1
  python - <<PY
import importlib
import sys
mod = "$expr"
try:
    importlib.import_module(mod)
    print(f"  [OK] python module {mod}")
except Exception as e:
    print(f"  [MISSING] python module {mod}: {e}")
    sys.exit(1)
PY
}

echo "\n== Environment: ncbi =="
conda activate ncbi
check_cmd python
python --version || true
check_py pandas || fail=1
check_py requests || fail=1
if command -v datasets >/dev/null 2>&1; then
  echo "  [OK] datasets"
else
  echo "  [WARN] datasets (optional for sourdough pipeline)"
fi
# CheckM (required)
if command -v checkm >/dev/null 2>&1; then
  echo "  [OK] checkm"
else
  echo "  [ERROR] checkm is required but not found"
  fail=1
fi
conda deactivate

echo "\n== Environment: picrust2db =="
conda activate picrust2db
check_cmd python
check_cmd barrnap
check_cmd vsearch
check_cmd ssu-align
check_cmd esl-reformat
check_cmd hmmbuild
check_cmd raxml-ng
check_cmd picrust2_pipeline.py
conda deactivate

echo "\n== Environment: eggnog =="
conda activate eggnog
check_cmd emapper.py
check_cmd diamond
check_cmd prodigal
conda deactivate

if [[ $fail -ne 0 ]]; then
  echo "\n[RESULT] Missing required tools in one or more envs."
  exit 2
fi

echo "\n[RESULT] All required tools found in the checked envs."

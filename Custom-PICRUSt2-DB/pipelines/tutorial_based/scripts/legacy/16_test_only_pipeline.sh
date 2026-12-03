#!/usr/bin/env bash
# Test-only pipeline: small genome set + ref build + optional ASV smoke test.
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

TEST_SPECIES_LIST=${TEST_SPECIES_LIST:-""}
if [[ -z "$TEST_SPECIES_LIST" ]]; then
  echo "ERROR: set TEST_SPECIES_LIST (path to small species list)"
  exit 1
fi

ASV_FASTA=${ASV_FASTA:-""}
TABLE_BIOM=${TABLE_BIOM:-""}

ROOT=$(python - <<'PY'
from pathlib import Path
import os
p = Path(os.environ["PIPELINE_ROOT"]).expanduser().resolve()
print(p)
PY
)

# Marker used to allow safe cleanup for test-only runs
MARKER="$ROOT/.test_only_marker"
echo "test_only_run=$(date -u +%Y%m%dT%H%M%SZ)" > "$MARKER"
echo "test_species_list=$TEST_SPECIES_LIST" >> "$MARKER"

# 0-1: prefilter is skipped for test list; use provided list directly
python "$ROOT/scripts/01_download_ncbi_genomes.py" \
  --pipeline-root "$ROOT" \
  --species-list "$TEST_SPECIES_LIST"

# 01c: CheckM filter (runs CheckM only for genomes missing values)
python "$ROOT/scripts/01c_checkm_filter_downloaded.py" \
  --pipeline-root "$ROOT"

# 01d: prefer sourdough hits (if present) + manual overrides
python "$ROOT/scripts/01d_select_preferred_genomes.py" \
  --pipeline-root "$ROOT"

# 4-9: 16S pipeline
export THREADS=${THREADS:-4}
export PIPELINE_ROOT
bash "$ROOT/scripts/04_run_barrnap.sh"
python "$ROOT/scripts/05_split_16s.py" --pipeline-root "$ROOT"
bash "$ROOT/scripts/06_cluster_multicopy.sh"
python "$ROOT/scripts/07_build_16s_genes.py" --pipeline-root "$ROOT"
bash "$ROOT/scripts/08_cluster_identical.sh"
bash "$ROOT/scripts/09_align_ssu.sh"

# 10: V4 + tiebreak
python "$ROOT/scripts/10a_extract_v4.py" --pipeline-root "$ROOT"
python "$ROOT/scripts/10b_tiebreaker_select.py" --pipeline-root "$ROOT"

# 11-13: tree + ref
python "$ROOT/scripts/11a_prepare_alignment.py" --pipeline-root "$ROOT"
PIPELINE_ROOT="$ROOT" THREADS=${THREADS:-4} bash "$ROOT/scripts/11b_build_tree_hmm.sh"
python "$ROOT/scripts/11c_make_raxml_info.py" --pipeline-root "$ROOT"
PIPELINE_ROOT="$ROOT" bash "$ROOT/scripts/12_assemble_ref.sh"
python "$ROOT/scripts/13_filter_16s_copies.py" --pipeline-root "$ROOT"

# 15: validation
python "$ROOT/scripts/15_validate_reference.py" --pipeline-root "$ROOT"

# 15b: optional smoke test
if [[ -n "$ASV_FASTA" && -n "$TABLE_BIOM" ]]; then
  PIPELINE_ROOT="$ROOT" ASV_FASTA="$ASV_FASTA" TABLE_BIOM="$TABLE_BIOM" \
    bash "$ROOT/scripts/15b_smoketest_picrust2.sh"
fi

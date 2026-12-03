#!/usr/bin/env bash
# Create scratch-backed directories and link them into the tutorial pipeline.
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

PIPELINE_ROOT=${PIPELINE_ROOT:-$TUTORIAL_PIPELINE_ROOT}
if [[ -z "${PIPELINE_ROOT:-}" ]]; then
  echo "ERROR: PIPELINE_ROOT not set"
  exit 1
fi

SCRATCH_ROOT=${TUTORIAL_SCRATCH:-""}
if [[ -z "$SCRATCH_ROOT" ]]; then
  echo "ERROR: TUTORIAL_SCRATCH not set in tutorial_paths.env"
  exit 2
fi

mkdir -p "$SCRATCH_ROOT"

link_dir() {
  local name=$1
  local target="$SCRATCH_ROOT/$name"
  local link="$PIPELINE_ROOT/$name"
  mkdir -p "$target"
  if [[ -L "$link" ]]; then
    return
  fi
  if [[ -e "$link" ]]; then
    echo "ERROR: $link exists and is not a symlink"
    echo "       Move it or delete it before linking."
    exit 3
  fi
  ln -s "$target" "$link"
}

# Large outputs to scratch
link_dir "03_barrnap"
link_dir "04_16s_split"
link_dir "05_16s_clusters"
link_dir "06_16s_genes"
link_dir "07_centroids"
link_dir "08_align"
link_dir "09_v4"
link_dir "10_tiebreaker"
link_dir "11_tree"
link_dir "12_ref"
link_dir "13_copy_counts"
link_dir "14_eggnog"
link_dir "15_validation"

echo "[DONE] Scratch links created under $PIPELINE_ROOT"

#!/usr/bin/env bash
#SBATCH --job-name=tb_11_13_ref
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=12:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/11_13_ref.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/11_13_ref.%j.err

set -euo pipefail
source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db


ROOT=${SLURM_SUBMIT_DIR:-""}
if [[ -z "$ROOT" ]]; then
  echo "ERROR: SLURM_SUBMIT_DIR not set"
  exit 1
fi

if [[ -f "$ROOT/config/paths.env" ]]; then
  set -a
  source "$ROOT/config/paths.env"
  set +a
fi

set -a
source "$ROOT/pipelines/tutorial_based/tutorial_paths.env"
set +a

PIPELINE_ROOT="${PIPELINE_ROOT:-${TUTORIAL_PIPELINE_ROOT:-$ROOT/pipelines/tutorial_based}}"

TREE_DIR="${TREE_DIR:-}"
REF_DIR="${REF_DIR:-}"
ALIGN_INPUT="${ALIGN_INPUT:-}"
SELECTED_LIST="${SELECTED_LIST:-}"

ARGS_11A=(--pipeline-root "$PIPELINE_ROOT")
if [[ -n "$ALIGN_INPUT" ]]; then
  ARGS_11A+=(--input-fasta "$ALIGN_INPUT")
fi
if [[ -n "$SELECTED_LIST" ]]; then
  ARGS_11A+=(--selected-list "$SELECTED_LIST")
fi
if [[ -n "$TREE_DIR" ]]; then
  ARGS_11A+=(--out-dir "$TREE_DIR")
fi

python "$PIPELINE_ROOT/scripts/11a_prepare_alignment.py" "${ARGS_11A[@]}"
PIPELINE_ROOT="$PIPELINE_ROOT" TREE_DIR="$TREE_DIR" THREADS=${SLURM_CPUS_PER_TASK:-8} bash "$PIPELINE_ROOT/scripts/11b_build_tree_hmm.sh"
python "$PIPELINE_ROOT/scripts/11c_make_raxml_info.py" --pipeline-root "$PIPELINE_ROOT" ${TREE_DIR:+--tree-dir "$TREE_DIR"}
PIPELINE_ROOT="$PIPELINE_ROOT" TREE_DIR="$TREE_DIR" REF_DIR="$REF_DIR" bash "$PIPELINE_ROOT/scripts/12_assemble_ref.sh"
python "$PIPELINE_ROOT/scripts/13_filter_16s_copies.py" --pipeline-root "$PIPELINE_ROOT" ${REF_DIR:+--ref-dir "$REF_DIR"}

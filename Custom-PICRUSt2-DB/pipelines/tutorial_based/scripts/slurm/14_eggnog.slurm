#!/usr/bin/env bash
#SBATCH --job-name=tb_14_eggnog
#SBATCH --cpus-per-task=2
#SBATCH --mem-per-cpu=6G
#SBATCH --time=24:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/14_eggnog.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/14_eggnog.%j.err

set -euo pipefail
source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
export xml_catalog_files_libxml2=
conda activate eggnog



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


# Set EGGNOG_DATA in your environment or edit here
: "${EGGNOG_DATA:?Set EGGNOG_DATA to your eggnog data directory}"

EGGNOG_OUT=${EGGNOG_OUT:-/cluster/scratch/neugebam/eggnog_out_tutorial}

EGGNOG_INDEX=${SLURM_ARRAY_TASK_ID:-}
PIPELINE_ROOT="$PIPELINE_ROOT" THREADS=${SLURM_CPUS_PER_TASK:-2} EGGNOG_DATA="$EGGNOG_DATA" EGGNOG_OUT="$EGGNOG_OUT" \
  EGGNOG_INDEX="$EGGNOG_INDEX" bash "$PIPELINE_ROOT/scripts/14_run_eggnog.sh"

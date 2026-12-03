#!/usr/bin/env bash
#SBATCH --job-name=tb_03a_checkm
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=24:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/03a_checkm.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/03a_checkm.%j.err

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


PIPELINE_ROOT="$PIPELINE_ROOT" THREADS=${SLURM_CPUS_PER_TASK:-8} \
  bash "$PIPELINE_ROOT/scripts/03a_run_checkm.sh"

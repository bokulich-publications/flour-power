#!/usr/bin/env bash
#SBATCH --job-name=tb_01d_select
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=4G
#SBATCH --time=00:10:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/01d_select.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/01d_select.%j.err

set -euo pipefail
source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate ncbi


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


python "$PIPELINE_ROOT/scripts/01d_select_preferred_genomes.py" \
  --pipeline-root "$PIPELINE_ROOT"

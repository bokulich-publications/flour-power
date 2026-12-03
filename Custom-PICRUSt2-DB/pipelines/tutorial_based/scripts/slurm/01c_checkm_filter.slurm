#!/usr/bin/env bash
#SBATCH --job-name=tb_01c_checkm
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=02:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/01c_checkm.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/01c_checkm.%j.err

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


python "$PIPELINE_ROOT/scripts/01c_checkm_filter_downloaded.py" \
  --pipeline-root "$PIPELINE_ROOT" \
  --min-completeness 90 \
  --max-contamination 5 \
  --threads "${SLURM_CPUS_PER_TASK:-4}"

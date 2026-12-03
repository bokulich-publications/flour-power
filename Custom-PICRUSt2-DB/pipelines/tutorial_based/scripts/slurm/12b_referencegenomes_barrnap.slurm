#!/usr/bin/env bash
#SBATCH --job-name=tb_12b_ref_barrnap
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=12G
#SBATCH --time=02:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/12b_ref_barrnap.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/12b_ref_barrnap.%j.err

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

python "$PIPELINE_ROOT/scripts/12b_referencegenomes_barrnap.py" \
  --pipeline-root "$PIPELINE_ROOT" \
  --threads "${SLURM_CPUS_PER_TASK:-4}"

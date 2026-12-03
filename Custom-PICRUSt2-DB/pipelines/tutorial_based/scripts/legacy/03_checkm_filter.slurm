#!/usr/bin/env bash
#SBATCH --job-name=tb_03_filter
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=4G
#SBATCH --time=00:30:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/03_filter.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/03_filter.%j.err

set -euo pipefail
source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate ncbi


ROOT=${SLURM_SUBMIT_DIR:-""}
if [[ -z "$ROOT" ]]; then
  echo "ERROR: SLURM_SUBMIT_DIR not set"
  exit 1
fi

PIPELINE_ROOT="$ROOT/pipelines/tutorial_based"

python "$PIPELINE_ROOT/scripts/03_checkm_filter_nonref.py" \
  --pipeline-root "$PIPELINE_ROOT" \
  --checkm-table "$PIPELINE_ROOT/02_checkm/checkm_summary.tsv" \
  --min-completeness 90 \
  --max-contamination 10

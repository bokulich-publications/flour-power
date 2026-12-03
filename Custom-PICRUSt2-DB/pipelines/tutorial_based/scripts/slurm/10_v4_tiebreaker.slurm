#!/usr/bin/env bash
#SBATCH --job-name=tb_10_v4
#SBATCH --cpus-per-task=2
#SBATCH --mem-per-cpu=8G
#SBATCH --time=01:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/10_v4.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/10_v4.%j.err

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


python "$PIPELINE_ROOT/scripts/10a_extract_v4.py" \
  --pipeline-root "$PIPELINE_ROOT" \
  --fwd GTGYCAGCMGCCGCGGTAA \
  --rev GGACTACNVGGGTWTCTAAT

python "$PIPELINE_ROOT/scripts/10b_tiebreaker_select.py" \
  --pipeline-root "$PIPELINE_ROOT"

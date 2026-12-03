#!/usr/bin/env bash
#SBATCH --job-name=tb_01b_sourdough
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=4G
#SBATCH --time=24:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/01b_sourdough.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/01b_sourdough.%j.err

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

CHUNK_SIZE="${CHUNK_SIZE:-100}"
CHUNK_INDEX="${SLURM_ARRAY_TASK_ID:-1}"

python "$PIPELINE_ROOT/scripts/01b_fetch_sourdough_genomes.py" \
  --taxon-chunk-size "$CHUNK_SIZE" \
  --taxon-chunk-index "$CHUNK_INDEX"

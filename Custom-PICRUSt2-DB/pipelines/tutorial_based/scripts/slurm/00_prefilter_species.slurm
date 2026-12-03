#!/usr/bin/env bash
#SBATCH --job-name=tb_00_prefilter
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=4G
#SBATCH --time=00:10:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/00_prefilter.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/00_prefilter.%j.err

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

PREVALENCE_FILE="${PREVALENCE_FILE:-$ROOT/config/full_species_list.tsv}"

python "$PIPELINE_ROOT/scripts/00_prefilter_species_list.py" \
  --pipeline-root "$PIPELINE_ROOT" \
  --species-file "$PREVALENCE_FILE" \
  --threshold 0.01

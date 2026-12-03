#!/usr/bin/env bash
#SBATCH --job-name=tb_15b_smoketest
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=8G
#SBATCH --time=04:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/15b_smoketest.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/15b_smoketest.%j.err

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


# Set ASV_FASTA and TABLE_BIOM in your environment before sbatch
: "${ASV_FASTA:?Set ASV_FASTA to ASV fasta path}"
: "${TABLE_BIOM:?Set TABLE_BIOM to BIOM table path}"

PIPELINE_ROOT="$PIPELINE_ROOT" ASV_FASTA="$ASV_FASTA" TABLE_BIOM="$TABLE_BIOM" \
  bash "$PIPELINE_ROOT/scripts/15b_smoketest_picrust2.sh"

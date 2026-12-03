#!/usr/bin/env bash
#SBATCH --job-name=tb_16_test
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=08:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/16_test_%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/16_test_%j.err

set -euo pipefail
source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

set -a
source /cluster/home/neugebam/data/custom-picrust2-db/config/paths.env
set +a

ROOT=${SLURM_SUBMIT_DIR:-""}
if [[ -z "$ROOT" ]]; then
  echo "ERROR: SLURM_SUBMIT_DIR not set"
  exit 1
fi

set -a
source "$ROOT/pipelines/tutorial_based/tutorial_paths.env"
set +a

PIPELINE_ROOT="${PIPELINE_ROOT:-${TUTORIAL_PIPELINE_ROOT:-$ROOT/pipelines/tutorial_based}}"


# Default to test species list in config (override via env if desired)
TEST_SPECIES_LIST="${TEST_SPECIES_LIST:-$ROOT/config/test_species_list.tsv}"

PIPELINE_ROOT="$PIPELINE_ROOT" \
THREADS=${SLURM_CPUS_PER_TASK:-4} \
TEST_SPECIES_LIST="$TEST_SPECIES_LIST" \
ASV_FASTA="${ASV_FASTA:-}" \
TABLE_BIOM="${TABLE_BIOM:-}" \
  bash "$PIPELINE_ROOT/scripts/16_test_only_pipeline.sh"

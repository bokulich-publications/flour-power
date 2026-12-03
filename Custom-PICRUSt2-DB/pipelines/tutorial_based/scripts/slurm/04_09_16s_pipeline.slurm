#!/usr/bin/env bash
#SBATCH --job-name=tb_04_09_16s
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=12:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/04_09_16s.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/04_09_16s.%j.err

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


export PIPELINE_ROOT
export THREADS=${SLURM_CPUS_PER_TASK:-8}

bash "$PIPELINE_ROOT/scripts/04_run_barrnap.sh"
python "$PIPELINE_ROOT/scripts/05_split_16s.py" --pipeline-root "$PIPELINE_ROOT"
bash "$PIPELINE_ROOT/scripts/06_cluster_multicopy.sh"
python "$PIPELINE_ROOT/scripts/07_build_16s_genes.py" --pipeline-root "$PIPELINE_ROOT"
bash "$PIPELINE_ROOT/scripts/08_cluster_identical.sh"
bash "$PIPELINE_ROOT/scripts/09_align_ssu.sh"

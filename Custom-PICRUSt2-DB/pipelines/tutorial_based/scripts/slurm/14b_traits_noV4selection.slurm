#!/usr/bin/env bash
#SBATCH --job-name=tb_14b_traits_noV4
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=02:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/14b_traits_noV4.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/14b_traits_noV4.%j.err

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

export PYTHONPATH="$PIPELINE_ROOT/patches:${PYTHONPATH:-}"
export PICRUST2_KEEP_TMP=1

python "$PIPELINE_ROOT/scripts/14b_build_traits.py" \
  --emapper-dir "${EGGNOG_OUT:-$PIPELINE_ROOT/14_eggnog/eggnog_out}" \
  --out-ko "$PIPELINE_ROOT/12_ref_noV4selection/bac_ref/ko_counts.tsv" \
  --out-ec "$PIPELINE_ROOT/12_ref_noV4selection/bac_ref/ec_counts.tsv" \
  --out-qc "$PIPELINE_ROOT/12_ref_noV4selection/bac_ref/trait_qc_summary.tsv" \
  --selected-list "$PIPELINE_ROOT/10_tiebreaker/10_noV4selection_fallback.txt" \
  --tree "$PIPELINE_ROOT/12_ref_noV4selection/bac_ref/bac_ref.tre" \
  --filter-on-tree

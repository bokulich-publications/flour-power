#!/usr/bin/env bash
#SBATCH --job-name=picrust_ref
#SBATCH --time=06:00:00
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/picrust_ref_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/picrust_ref_%j.err

set -euo pipefail

# Safety: refuse to run on login nodes (shouldn't happen in sbatch anyway)
host="$(hostname)"
if [[ "$host" == eu-login-* ]]; then
  echo "[ERROR] Refusing to run on login node ($host). Submit with sbatch."
  exit 2
fi

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

set -a
source /cluster/home/neugebam/data/custom-picrust2-db/config/paths.env
set +a

bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/pipeline/01_extract_16s.sh
bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/pipeline/02_pick_one_16s_per_genome.sh
bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/pipeline/03_make_combined_16s.sh
bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/pipeline/04_update_sd_ref_dir.sh
bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/pipeline/04b_rebuild_sd_tree.sh
bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/pipeline/05_finalize_sd_ref_dir.sh

echo "[DONE] Reference build pipeline finished"

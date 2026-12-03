#!/usr/bin/env bash
#SBATCH --job-name=eggnog_agg
#SBATCH --time=01:00:00
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=8G
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/eggnog_agg_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/eggnog_agg_%j.err

set -euo pipefail

host="$(hostname)"
if [[ "$host" == eu-login-* ]]; then
  echo "[ERROR] Refusing to run on login node ($host). Use sbatch."
  exit 2
fi

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate eggnog

python /cluster/home/neugebam/data/custom-picrust2-db/scripts/traits/eggnog_tp_trait_tables.py

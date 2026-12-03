#!/usr/bin/env bash
#SBATCH --job-name=picrust2_place_16s
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=04:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/picrust2_placement16s_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/picrust2_placement16s_%j.err

set -euo pipefail

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/place_custom_refs_bacteria.sh

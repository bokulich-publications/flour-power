#!/usr/bin/env bash
#SBATCH --job-name=picrust2_prep16s
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=4G
#SBATCH --time=06:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/picrust2_prep16s_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/picrust2_prep16s_%j.err

set -euo pipefail

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

bash /cluster/home/neugebam/data/custom-picrust2-db/scripts/run.sh

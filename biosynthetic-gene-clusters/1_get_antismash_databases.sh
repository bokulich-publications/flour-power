#!/bin/bash
#SBATCH --job-name=get_antismash_db
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=24:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/get_antismash_db_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/get_antismash_db_%j.err
set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate antismash

download-antismash-databases

DBSRC="$(python -c "import antismash, os; print(os.path.join(os.path.dirname(antismash.__file__), 'databases'))")"
DBDST="/cluster/work/bokulich/meyeanni/databases/antismash_8"
mkdir -p "$(dirname "$DBDST")"
cp -a "$DBSRC" "$DBDST"

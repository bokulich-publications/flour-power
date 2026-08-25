#!/bin/bash
#SBATCH --job-name=classify_derep_mags2_fungi
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=04:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/classify_derep_mags2_fungi_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/classify_derep_mags2_fungi_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

mosh annotate kraken2-to-features \
    --i-reports /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_reports \
    --p-coverage-threshold 0 \
    --o-table /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_feature_table \
    --o-taxonomy /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_feature_taxonomy \
    --verbose

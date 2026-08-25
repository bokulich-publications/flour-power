#!/bin/bash
#SBATCH --job-name=feature_length_estimation_fungi
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/feature_length_fungi_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/feature_length_fungi_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7



# get feature lengths for the contigs
mosh annotate get-feature-lengths \
    --i-features /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep \
    --o-lengths /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_length \
    --verbose

mosh assembly index-derep-mags \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep \
    --p-threads 8 \
    --p-seed 100 \
    --o-index /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_index \
    --verbose
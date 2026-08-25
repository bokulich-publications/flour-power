#!/bin/bash
#SBATCH --job-name=filter_mags
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=03:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/filter_mags_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/filter_mags_%a_%A.err


set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

# Filter mags based on completeness and contamination

mosh annotate filter-mags \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags \
    --m-metadata-file /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_results-bacteria \
    --p-where 'complete>50 AND contamination<10' \
    --p-no-exclude-ids \
    --p-on mag \
    --o-filtered-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_bact \
    --verbose

mosh annotate filter-mags \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags \
    --m-metadata-file /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_results-fungi \
    --p-where 'complete>50 AND contamination<10' \
    --p-no-exclude-ids \
    --p-on mag \
    --o-filtered-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi \
    --verbose
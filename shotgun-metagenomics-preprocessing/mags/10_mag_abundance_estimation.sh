#!/bin/bash
#SBATCH --job-name=mag_abundance_estimation
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=10
#SBATCH --mem-per-cpu=24G
#SBATCH --time=2-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/mag_abundance_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/mag_abundance_%a_%A.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

mosh annotate estimate-abundance \
    --i-feature-lengths /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_bact_derep_length \
    --i-alignment-maps /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:reads_to_derep_mags_bact_all_samples \
    --p-threads 10 \
    --p-metric tpm \
    --p-min-mapq 42 \
    --o-abundances /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_bact_derep_ft \
    --verbose
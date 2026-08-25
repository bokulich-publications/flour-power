#!/bin/bash
#SBATCH --job-name=classify_derep_mags2_fungi
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=2-00:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/classify_derep_mags2_fungi_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/classify_derep_mags2_fungi_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

# Classify the dereplicated MAGs using Kraken2
mosh annotate classify-kraken2 \
    --i-seqs /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep \
    --i-db /cluster/work/bokulich/DATABASES/QIIME2_CACHE:kraken2_pluspfp \
    --p-threads 40 \
    --p-confidence 0 \
    --p-memory-mapping False \
    --p-report-minimizer-data \
    --o-reports /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_reports \
    --o-outputs /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_hits \
    --verbose

#generate taxonomy for the dereplicated MAGs
mosh annotate kraken2-to-mag-features \
    --i-reports /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_reports \
    --i-outputs /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_hits \
    --p-coverage-threshold 0.0 \
    --o-taxonomy /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_kraken_taxonomy \
    --verbose

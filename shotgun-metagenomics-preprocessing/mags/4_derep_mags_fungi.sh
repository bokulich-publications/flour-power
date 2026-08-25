#!/bin/bash
#SBATCH --job-name=derep_mags_fungi
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=1-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/derep_mags_fungi_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/derep_mags_fungi_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

# 1) Compute MinHash signatures from MAGs
mosh sourmash compute \
  --i-sequence-file /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi \
  --p-ksizes 35 \
  --p-scaled 1000 \
  --o-min-hash-signature /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags-filt05-fungi-minhash \
  --verbose

# 2) Compare signatures → Jaccard DistanceMatrix
mosh sourmash compare \
  --i-min-hash-signature /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags-filt05-fungi-minhash \
  --p-ksize 35 \
  --o-compare-output /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags-filt05-fungi_distance \
  --verbose

# 3) Dereplicate MAGs using the DistanceMatrix (threshold is a similarity)
mosh annotate dereplicate-mags \
  --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi \
  --i-distance-matrix /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags-filt05-fungi_distance \
  --p-threshold 0.99 \
  --o-dereplicated-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep \
  --o-table /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_fungi_derep_table \
  --verbose



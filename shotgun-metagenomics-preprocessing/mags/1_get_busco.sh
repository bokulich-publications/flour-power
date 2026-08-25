#!/bin/bash
#SBATCH --job-name=get_busco_db
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/get_busco_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/get_busco_%a_%A.err

# Use the same activation style as your working script
source activate qiime2-moshpit-2025.7

# ---- Input cache key (must already exist) ----
# /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags
# Fetch BUSCO databases for Bacteria and Fungi
mosh annotate fetch-busco-db \
  --p-lineages bacteria_odb12 fungi_odb12 \
  --o-db /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_db \
  --verbose

# Quick sanity check (non-fatal if it fails)
qiime tools peek /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_db || true

echo "Done at $(date)"

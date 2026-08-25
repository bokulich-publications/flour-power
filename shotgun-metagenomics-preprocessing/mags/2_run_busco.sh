#!/bin/bash
#SBATCH --job-name=run_busco
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/run_busco_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/run_busco_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7


# Evaluate BUSCO completeness for Bacteria
mosh annotate evaluate-busco \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags \
    --i-db /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_db \
    --p-lineage-dataset bacteria_odb12 \
    --p-cpu 16 \
    --o-visualization /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/visuals/busco-mags-bacteria_all.qzv \
    --o-results /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_results-bacteria \
    --verbose
# Evaluate BUSCO completeness for Fungi
mosh annotate evaluate-busco \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags \
    --i-db /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_db \
    --p-lineage-dataset fungi_odb12 \
    --p-cpu 16 \
    --o-visualization /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/visuals/busco-mags-fungi_all.qzv \
    --o-results /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_results-fungi \
    --verbose

mosh annotate evaluate-busco \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags \
    --i-db /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_db_viridiplantae \
    --p-lineage-dataset viridiplantae_odb12 \
    --p-cpu 16 \
    --o-visualization /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/visuals/busco-mags-viridiplantae_all.qzv \
    --o-results /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_results-viridiplantae \
    --verbose

mosh annotate evaluate-busco \
    --i-mags /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags \
    --i-db /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_db_archaea \
    --p-lineage-dataset archaea_odb12 \
    --p-cpu 16 \
    --o-visualization /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/visuals/busco-mags-archaea_all.qzv \
    --o-results /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:busco_results-archaea \
    --verbose
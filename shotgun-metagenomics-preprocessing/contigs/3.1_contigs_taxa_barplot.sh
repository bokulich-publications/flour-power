#!/bin/bash
#SBATCH --job-name=contig_tax_viz
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=20:00:00
#SBATCH --tmp=100G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/contig_tax_viz_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/contig_tax_viz_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

mosh taxa barplot \
    --i-table /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_ft \
    --i-taxonomy /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_kraken_taxonomy \
    --o-visualization /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/visuals/contigs-all-taxa-bar-plot.qzv \
    --verbose
#!/bin/bash
#SBATCH --job-name=contig_features
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=04:00:00
#SBATCH --tmp=100G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/contig_features_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/contig_features_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7


mosh annotate kraken2-to-features \
    --i-reports /cluster/work/bokulich/rhernandez/results/Annina_100/caches/main:Annina_samples_kraken_reports_contigs \
    --p-coverage-threshold 0 \
    --o-table /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_kraken_table \
    --o-taxonomy /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_kraken_taxonomy \
    --verbose
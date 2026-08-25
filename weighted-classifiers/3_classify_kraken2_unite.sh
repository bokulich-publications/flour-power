#!/bin/bash
#SBATCH --job-name=classify_kraken2
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=24:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7



# Classify the dereplicated features using Kraken2
mosh annotate classify-kraken2 \
    --i-seqs /cluster/work/bokulich/meyeanni/databases/UNITE/cache:unite_contigs \
    --i-db /cluster/work/bokulich/DATABASES/QIIME2_CACHE:kraken2_pluspfp \
    --p-threads 8 \
    --p-confidence 0 \
    --p-report-minimizer-data \
    --o-reports /cluster/work/bokulich/meyeanni/databases/UNITE/kraken_reports_unite_10_contigs.qza \
    --o-outputs /cluster/work/bokulich/meyeanni/databases/UNITE/kraken_outputs_unite_10_contigs.qza \
    --verbose
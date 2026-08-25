#!/bin/bash
#SBATCH --job-name=bracken_reads
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/bracken_reads_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/bracken_reads_%a_%A.err


set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

MAIN="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache"
DB_CACHE="/cluster/work/bokulich/DATABASES/QIIME2_CACHE"
DB_KEY="bracken_pluspfp"   # <-- set this after listing keys

qiime annotate estimate-bracken \
  --i-kraken2-reports "${MAIN}:kraken_reports_reads_all_samples" \
  --i-db "${DB_CACHE}:${DB_KEY}" \
  --p-threshold 5 \
  --p-read-len 150 \
  --o-taxonomy "${MAIN}:reads_taxonomy_bracken_all_samples" \
  --o-table "${MAIN}:reads_bracken_all_samples_ft" \
  --o-reports "${MAIN}:reads_bracken_reports_all_samples" \
  --verbose
#!/bin/bash
#SBATCH --job-name=classify_kraken2
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=10
#SBATCH --mem-per-cpu=12G
#SBATCH --time=20:00:00
#SBATCH --tmp=100G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%a_%A.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

# Now BASE is your copied per-sample caches
BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"

for DIR in ${BASE}/SSETHZ-*; do
  PART="$(basename "$DIR")"

  READKEY="Annina_samples_reads_fastp_${PART}"
  [[ -f "${DIR}/keys/${READKEY}" ]] || { echo "Missing reads key for ${PART}, skipping."; continue; }

  OUTREP_KEY="kraken_reports_reads_${PART}"
  OUTHIT_KEY="kraken_hits_reads_${PART}"

  # Resume behaviour: skip if already done in that sample cache
  if [[ -f "${DIR}/keys/${OUTREP_KEY}" && -f "${DIR}/keys/${OUTHIT_KEY}" ]]; then
    echo "Already done: ${PART}. Skipping."
    continue
  fi

  echo "Running Kraken2 for ${PART}..."

  qiime annotate classify-kraken2 \
    --i-seqs "${DIR}:${READKEY}" \
    --i-db /cluster/work/bokulich/DATABASES/QIIME2_CACHE:kraken2_pluspfp \
    --p-threads "${SLURM_CPUS_PER_TASK}" \
    --p-confidence 0 \
    --p-memory-mapping False \
    --p-report-minimizer-data \
    --o-reports "${DIR}:${OUTREP_KEY}" \
    --o-outputs "${DIR}:${OUTHIT_KEY}" \
    --use-cache "${DIR}" \
    --verbose
done
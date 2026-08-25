#!/bin/bash
#SBATCH --job-name=classify_kraken2
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=16:00:00
#SBATCH --tmp=100G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"

# ---- batching controls ----
BATCH_SIZE=25          # number of samples per batch
: "${BATCH_ID:=0}"   # set via sbatch --export=BATCH_ID=...
# --------------------------

# Build a deterministic list of sample cache dirs
mapfile -t DIRS < <(ls -d "${BASE}"/SSETHZ-* 2>/dev/null | sort)

N_TOTAL="${#DIRS[@]}"
if [[ "${N_TOTAL}" -eq 0 ]]; then
  echo "No SSETHZ-* directories found under ${BASE}"
  exit 1
fi

START=$(( BATCH_ID * BATCH_SIZE ))
END=$(( START + BATCH_SIZE ))

if [[ "${START}" -ge "${N_TOTAL}" ]]; then
  echo "BATCH_ID=${BATCH_ID} is out of range for N_TOTAL=${N_TOTAL} (BATCH_SIZE=${BATCH_SIZE})"
  exit 1
fi

echo "Total samples found: ${N_TOTAL}"
echo "Running batch ${BATCH_ID}: indices [${START}, ${END})"

for (( i=START; i<END && i<N_TOTAL; i++ )); do
  DIR="${DIRS[$i]}"
  PART="$(basename "$DIR")"

  READKEY="Annina_samples_reads_fastp_${PART}"
  [[ -f "${DIR}/keys/${READKEY}" ]] || { echo "Missing reads key for ${PART}, skipping."; continue; }

  OUTREP_KEY="kraken_reports_reads_${PART}"
  OUTHIT_KEY="kraken_hits_reads_${PART}"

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

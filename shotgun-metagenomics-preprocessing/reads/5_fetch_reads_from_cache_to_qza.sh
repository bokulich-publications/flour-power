#!/bin/bash
#SBATCH --job-name=fetch_reads_qza
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem-per-cpu=16G
#SBATCH --time=08:00:00
#SBATCH --tmp=50G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/fetch_reads_qza_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/fetch_reads_qza_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"
OUTDIR_QZA="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/reads_qza"
mkdir -p "${OUTDIR_QZA}"

mapfile -t DIRS < <(ls -d "${BASE}"/SSETHZ-* 2>/dev/null | sort)

for DIR in "${DIRS[@]}"; do
    PART="$(basename "$DIR")"
    READKEY="Annina_samples_reads_fastp_${PART}"
    OUTQZA="${OUTDIR_QZA}/${PART}.qza"

    if [[ -f "${OUTQZA}" ]]; then
        echo "Already fetched: ${PART}"
        continue
    fi

    if [[ ! -f "${DIR}/keys/${READKEY}" ]]; then
        echo "Missing key for ${PART}, skipping"
        continue
    fi

    echo "Fetching ${PART}"
    qiime tools cache-fetch \
        --cache "${DIR}" \
        --key "${READKEY}" \
        --output-path "${OUTQZA}"
done
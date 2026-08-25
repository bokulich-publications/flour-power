#!/bin/bash
#SBATCH --job-name=combine_reads_qza
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=64G
#SBATCH --time=16:00:00
#SBATCH --tmp=100G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/combine_reads_qza_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/combine_reads_qza_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

INDIR="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/reads_qza"
OUTQZA="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/exports/reads_fastp_all_samples_combined.qza"

mapfile -t QZAS < <(ls "${INDIR}"/*.qza 2>/dev/null | sort)

if [[ "${#QZAS[@]}" -eq 0 ]]; then
    echo "No qza files found in ${INDIR}"
    exit 1
fi

echo "Combining ${#QZAS[@]} artifacts"

mosh fondue combine-seqs \
    --i-seqs "${QZAS[@]}" \
    --p-on-duplicates error \
    --o-combined-seqs "${OUTQZA}" \
    --verbose
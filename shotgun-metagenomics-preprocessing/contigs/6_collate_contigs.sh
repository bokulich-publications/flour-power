#!/bin/bash
#SBATCH --job-name=collate_contigs
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/collate_contigs_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/collate_contigs_%a_%A.err


#set -euo pipefail

source activate qiime2-moshpit-2025.7





# Base path where all SSETHZ-* directories live
BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/data_import_all_nf_moshpit_outputs/Annina_100_unpacked/Annina_100/caches"

# Output file listing missing samples
MISSING="missing_contigs.txt"
> "$MISSING"   # clear file if exists

# Collect valid inputs
INPUTS=()

for DIR in ${BASE}/SSETHZ-*; do
    SAMPLE=$(basename "$DIR")
    KEYFILE="${DIR}/keys/Annina_samples_contigs_partitioned_${SAMPLE}"

    if [[ -f "$KEYFILE" ]]; then
        INPUTS+=("${DIR}:Annina_samples_contigs_partitioned_${SAMPLE}")
    else
        echo "$SAMPLE" >> "$MISSING"
    fi
done

# Run qiime collate command if we have inputs
if [[ ${#INPUTS[@]} -gt 0 ]]; then
    mosh assembly collate-contigs \
        --i-contigs "${INPUTS[@]}" \
        --o-collated-contigs ${BASE}/main:Annina_samples_contigs \
        --verbose
else
    echo "No valid contigs inputs found. Exiting."
fi

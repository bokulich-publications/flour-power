#!/bin/bash
#SBATCH --job-name=collate_alignments
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=10
#SBATCH --mem-per-cpu=48G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/collate_alignments_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/collate_alignments_%a_%A.err


set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7
# Per-sample caches containing alignment maps
BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"

# Global cache where you want the collated artifact + final table
OUT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache"

# Key names
MAP_KEY="reads_to_derep_mags_bact"
COLLATED_MAP_KEY="reads_to_derep_mags_bact_all_samples2"

LEN_KEY="HF-samples-mags_filt05_bact_derep_length"        # already in OUT cache
OUT_FT_KEY="HF-samples-mags_filt05_bact_derep_ft"         # output table in OUT cache

MAPS=()

# Deterministic list of sample caches
mapfile -t DIRS < <(ls -d "${BASE}"/SSETHZ-* 2>/dev/null | sort)
[[ "${#DIRS[@]}" -gt 0 ]] || { echo "No SSETHZ-* dirs under ${BASE}"; exit 1; }

for DIR in "${DIRS[@]}"; do
  PART="$(basename "$DIR")"

  if [[ -f "${DIR}/keys/${MAP_KEY}" ]]; then
    MAPS+=("${DIR}:${MAP_KEY}")
  else
    echo "Missing alignment-map for ${PART}: ${DIR}/keys/${MAP_KEY}"
  fi
done

echo "Found ${#MAPS[@]} alignment-map artifacts"

# if [[ ${#MAPS[@]} -eq 0 ]]; then
#   echo "ERROR: no alignment maps found to collate."
#   exit 1
# fi

# IMPORTANT: the collate action name may vary slightly by your installed plugins.
# Try this first; if it errors, run:
#   qiime types --help | grep -i alignment
# and pick the collate command that matches AlignmentMap.
qiime assembly collate-alignments \
  --i-alignment-maps "${MAPS[@]}" \
  --o-collated-alignment-maps "${OUT}:${COLLATED_MAP_KEY}" \
  --verbose

# Step 2 — abundance estimation using the collated alignment map artifact
mosh annotate estimate-abundance \
    --i-feature-lengths /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_bact_derep_length \
    --i-alignment-maps /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:reads_to_derep_mags_bact_all_samples2 \
    --p-threads 10 \
    --p-metric tpm \
    --p-min-mapq 42 \
    --o-abundances /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags_filt05_bact_derep_ft \
    --verbose
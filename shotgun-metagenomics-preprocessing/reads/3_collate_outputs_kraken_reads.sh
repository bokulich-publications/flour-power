#!/bin/bash
#SBATCH --job-name=collate_kraken2
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=2-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/collate_kraken2_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/collate_kraken2_%j.err


set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

# Directory that contains per-sample caches SSETHZ-*/{keys,data}
MAIN="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"

# Destination cache where the single collated artifacts should be written
OUT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache"

# Optional skip list (leave empty if you do not want to skip anything)
SKIP_PARTS=( )   # e.g. ("SSETHZ-556" "SSETHZ-343" "SSETHZ-797")

REPORTS=()
OUTPUTS=()

# Deterministic list of sample cache dirs
mapfile -t DIRS < <(ls -d "${MAIN}"/SSETHZ-* 2>/dev/null | sort)

if [[ "${#DIRS[@]}" -eq 0 ]]; then
  echo "ERROR: No SSETHZ-* directories found under ${MAIN}"
  exit 1
fi

for DIR in "${DIRS[@]}"; do
  PART="$(basename "$DIR")"

  # skip if in SKIP_PARTS
  if printf '%s\n' "${SKIP_PARTS[@]}" | grep -qx "$PART"; then
    echo "Skipping ${PART} (in SKIP_PARTS)"
    continue
  fi

  REP_KEY="kraken_reports_reads_${PART}"
  HIT_KEY="kraken_hits_reads_${PART}"

  if [[ -f "${DIR}/keys/${REP_KEY}" ]]; then
    REPORTS+=("${DIR}:${REP_KEY}")
  else
    echo "Missing report key for ${PART}: ${DIR}/keys/${REP_KEY}"
  fi

  if [[ -f "${DIR}/keys/${HIT_KEY}" ]]; then
    OUTPUTS+=("${DIR}:${HIT_KEY}")
  else
    echo "Missing hits key for ${PART}: ${DIR}/keys/${HIT_KEY}"
  fi
done

echo "Found ${#REPORTS[@]} report artifacts"
echo "Found ${#OUTPUTS[@]} output artifacts"

if [[ ${#REPORTS[@]} -eq 0 ]]; then
  echo "ERROR: No kraken report artifacts found across sample caches."
  exit 1
fi

if [[ ${#OUTPUTS[@]} -eq 0 ]]; then
  echo "ERROR: No kraken output artifacts found across sample caches."
  exit 1
fi

# qiime types collate-kraken2-reports \
#   --i-kraken2-reports "${REPORTS[@]}" \
#   --o-collated-kraken2-reports "${OUT}:kraken_reports_reads_all_samples" \
#   --verbose

qiime types collate-kraken2-outputs \
  --i-kraken2-outputs "${OUTPUTS[@]}" \
  --o-collated-kraken2-outputs "${OUT}:kraken_hits_reads_all_samples2" \
  --verbose
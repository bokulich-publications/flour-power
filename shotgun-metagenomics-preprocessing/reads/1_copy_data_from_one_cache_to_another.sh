#!/bin/bash
#SBATCH --job-name=copy_caches
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=03:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/copy_caches_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/copy_caches_%a_%A.err


set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7


SRC_BASE="/cluster/work/bokulich/rhernandez/results/Annina_100/caches"
DST_BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"

KEY_PREFIX="Annina_samples_reads_fastp_"

mkdir -p "${DST_BASE}"

for SOURCE_CACHE in ${SRC_BASE}/SSETHZ-*; do
  SAMPLE="$(basename "${SOURCE_CACHE}")"
  DESTINATION_CACHE="${DST_BASE}/${SAMPLE}"

  # Create destination as a proper MOSH cache
  #mosh tools cache-create --cache "${DESTINATION_CACHE}" 2>/dev/null || true

  # Build list of keys to copy for this sample (restrict to reads keys)
  shopt -s nullglob
  keyfiles=( "${SOURCE_CACHE}/keys/${KEY_PREFIX}${SAMPLE}"* )
  shopt -u nullglob

  if [[ ${#keyfiles[@]} -eq 0 ]]; then
    echo "No keys found for ${SAMPLE} (${SOURCE_CACHE}/keys/${KEY_PREFIX}${SAMPLE}*). Skipping."
    continue
  fi

  echo "==== ${SAMPLE} ===="
  for src_keyfile in "${keyfiles[@]}"; do
    key="$(basename "${src_keyfile}")"

    # Skip if already present
    if [[ -f "${DESTINATION_CACHE}/keys/${key}" ]]; then
      echo "Already present: ${DESTINATION_CACHE}/keys/${key} (skipping)"
      continue
    fi

    # --- yq-first UUID extraction (as you requested) ---
    uuid="$(yq -r '.data' "${src_keyfile}" 2>/dev/null || true)"
    uuid="${uuid//\"/}"
    uuid="$(echo -n "${uuid}" | tr -d ' \n\r\t')"

    # Fallback: treat keyfile as plain UUID
    if [[ -z "${uuid}" || "${uuid}" == "null" ]]; then
      uuid="$(tr -d ' "\n\r\t' < "${src_keyfile}")"
    fi

    src_data="${SOURCE_CACHE}/data/${uuid}"
    if [[ -z "${uuid}" || ! -e "${src_data}" ]]; then
      echo "Could not resolve data for key=${key} (uuid='${uuid}'). Skipping."
      continue
    fi

    echo "Copying ${key} (uuid=${uuid})"
    cp -a "${src_keyfile}" "${DESTINATION_CACHE}/keys/${key}"
    cp -a "${src_data}" "${DESTINATION_CACHE}/data/${uuid}"
  done
done


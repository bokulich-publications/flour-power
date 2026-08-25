#!/bin/bash
#SBATCH --job-name=map_reads_to_mags
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=24:00:00
#SBATCH --tmp=100G
#SBATCH --array=0-99%10
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/map_reads_to_mags_%A_%a.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/map_reads_to_mags_%A_%a.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

# Per-sample caches (reads live here)
BASE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache_251221"

# Global cache that contains the single MAG index artifact
INDEX_CACHE="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache"
INDEX_KEY="HF-samples-mags_filt05_bact_derep_index"   # <-- adjust to your key

# Which reads key to use inside each sample cache
READKEY_PREFIX="Annina_samples_reads_fastp_"          # or "reads_filtered_" etc.

# Output key (same name is fine because each sample has its own cache dir)
OUTKEY="reads_to_derep_mags_bact"

uuid_from_keyfile() { tr -d ' "\n\r\t' < "$1" 2>/dev/null || true; }

# Remove incomplete artifact for a given key in a given cache
# purge_incomplete_key() {
#   local cache="$1"
#   local key="$2"
#   local kf="${cache}/keys/${key}"

#   [[ -f "${kf}" ]] || return 0

#   local uuid datadir
#   uuid="$(uuid_from_keyfile "${kf}")"
#   datadir="${cache}/data/${uuid}"

#   # If uuid missing, or data missing, or metadata.yaml missing -> purge
#   if [[ -z "${uuid}" || "${uuid}" == "null" || ! -d "${datadir}" || ! -f "${datadir}/metadata.yaml" ]]; then
#     echo "Purging incomplete artifact: ${cache}:${key} (uuid='${uuid}')"
#     rm -f "${kf}"
#     [[ -n "${uuid}" && "${uuid}" != "null" ]] && rm -rf "${datadir}" || true
#   fi
# }

# A key is considered complete if keyfile exists and referenced data dir has metadata.yaml
is_complete_key() {
  local cache="$1"
  local key="$2"
  local kf="${cache}/keys/${key}"
  [[ -f "${kf}" ]] || return 1
  local uuid datadir
  uuid="$(uuid_from_keyfile "${kf}")"
  [[ -n "${uuid}" && "${uuid}" != "null" ]] || return 1
  datadir="${cache}/data/${uuid}"
  [[ -d "${datadir}" && -f "${datadir}/metadata.yaml" ]]
}

# Build deterministic list of sample cache dirs
mapfile -t DIRS < <(ls -d "${BASE}"/SSETHZ-* 2>/dev/null | sort)
N_TOTAL="${#DIRS[@]}"
[[ "${N_TOTAL}" -gt 0 ]] || { echo "No SSETHZ-* dirs under ${BASE}"; exit 1; }

i="${SLURM_ARRAY_TASK_ID}"
[[ "${i}" -lt "${N_TOTAL}" ]] || { echo "Array index ${i} out of range (N_TOTAL=${N_TOTAL})"; exit 1; }

DIR="${DIRS[$i]}"
PART="$(basename "${DIR}")"

READKEY="${READKEY_PREFIX}${PART}"
[[ -f "${DIR}/keys/${READKEY}" ]] || { echo "Missing reads key: ${DIR}/keys/${READKEY}"; exit 0; }

# Resume + cleanup logic (only for the mapping output key)
if is_complete_key "${DIR}" "${OUTKEY}"; then
  echo "Already complete: ${PART} -> ${OUTKEY}. Skipping."
  exit 0
fi
# else
#   purge_incomplete_key "${DIR}" "${OUTKEY}"
# fi

echo "Mapping reads for ${PART}..."
echo "  index: ${INDEX_CACHE}:${INDEX_KEY}"
echo "  reads: ${DIR}:${READKEY}"
echo "  out  : ${DIR}:${OUTKEY}"

mosh assembly map-reads \
  --i-index "${INDEX_CACHE}:${INDEX_KEY}" \
  --i-reads "${DIR}:${READKEY}" \
  --p-threads 8 \
  --p-seed 100 \
  --p-mode local \
  --p-sensitivity sensitive \
  --p-mm True \
  --o-alignment-maps "${DIR}:${OUTKEY}" \
  --verbose
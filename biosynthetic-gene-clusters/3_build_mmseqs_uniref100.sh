#!/bin/bash
#SBATCH --job-name=mmseqs_uniref100
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem-per-cpu=6G
#SBATCH --time=24:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/mmseqs_uniref100_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/mmseqs_uniref100_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

DBROOT="/cluster/project/bokulich/meyeanni/databases/mmseqs"
TMPROOT="/cluster/scratch/meyeanni/tmp_mmseqs_db"
DBPREFIX="${DBROOT}/UniRef100"

mkdir -p "${DBROOT}" "${TMPROOT}"

echo "[$(date)] DBPREFIX=${DBPREFIX}"
echo "[$(date)] TMPROOT=${TMPROOT}"

if [[ -s "${DBPREFIX}.dbtype" ]]; then
  echo "[$(date)] UniRef100 MMseqs DB already present: ${DBPREFIX}.dbtype"
  exit 0
fi

UNIREFFILE="$(find "${TMPROOT}" -type f -name "uniref100.fasta.gz" -print -quit || true)"
if [[ -z "${UNIREFFILE}" ]]; then
  echo "[$(date)] No uniref100.fasta.gz found under ${TMPROOT}."
  echo "[$(date)] Falling back to mmseqs databases (will download/build)."
  mmseqs databases UniRef100 "${DBPREFIX}" "${TMPROOT}"
  exit 0
fi

echo "[$(date)] Found existing download: ${UNIREFFILE}"

gzip -t "${UNIREFFILE}"
echo "[$(date)] gzip integrity OK"

# Remove any partial outputs (safe because .dbtype is absent)
rm -f "${DBPREFIX}"* 2>/dev/null || true

mmseqs createdb "${UNIREFFILE}" "${DBPREFIX}" --compressed 0 -v 3

# Robust temp dir for indexing (Euler may not define SLURM_TMPDIR)
INDEX_TMP="${TMPDIR:-/cluster/scratch/meyeanni/tmp_mmseqs_index_${SLURM_JOB_ID}}"
mkdir -p "${INDEX_TMP}"
trap 'rm -rf "${INDEX_TMP}"' EXIT

mmseqs createindex "${DBPREFIX}" "${INDEX_TMP}" --threads "${SLURM_CPUS_PER_TASK}"

echo "[$(date)] DONE. Created: ${DBPREFIX}.dbtype"

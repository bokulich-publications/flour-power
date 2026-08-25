#!/bin/bash
#SBATCH --job-name=mmseqs_uniref90
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem-per-cpu=6G
#SBATCH --time=24:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/mmseqs_uniref90_%j.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/mmseqs_uniref90_%j.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7

DBROOT="/cluster/work/bokulich/meyeanni/databases/mmseqs"
TMPROOT="/cluster/scratch/meyeanni/tmp_mmseqs_db"
DBPREFIX="${DBROOT}/UniRef90"

mkdir -p "${DBROOT}" "${TMPROOT}"

echo "[$(date)] DBPREFIX=${DBPREFIX}"
echo "[$(date)] TMPROOT=${TMPROOT}"

# If already done, exit
if [[ -s "${DBPREFIX}.dbtype" ]]; then
  echo "[$(date)] UniRef90 MMseqs DB already present: ${DBPREFIX}.dbtype"
  exit 0
fi

# Find the downloaded fasta.gz
UNIREFFILE="$(find "${TMPROOT}" -type f -name "uniref90.fasta.gz" -print -quit || true)"
if [[ -z "${UNIREFFILE}" ]]; then
  echo "ERROR: uniref90.fasta.gz not found under ${TMPROOT}"
  exit 1
fi

echo "[$(date)] Found: ${UNIREFFILE}"
gzip -t "${UNIREFFILE}"
echo "[$(date)] gzip integrity OK"

# Clean partial outputs if any (only if dbtype absent)
rm -f "${DBPREFIX}"* 2>/dev/null || true

echo "[$(date)] Running mmseqs createdb..."
mmseqs createdb "${UNIREFFILE}" "${DBPREFIX}" --compressed 0 -v 3

echo "[$(date)] Running mmseqs createindex..."
mmseqs createindex "${DBPREFIX}" "${SLURM_TMPDIR}/mmseqs_index_tmp" \
  --threads "${SLURM_CPUS_PER_TASK}"

echo "[$(date)] DONE: ${DBPREFIX}.dbtype"
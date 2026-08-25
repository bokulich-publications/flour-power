#!/bin/bash
#SBATCH --job-name=metaeuk_as_fun
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/metaeuk_as_fun_%A_%a.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/metaeuk_as_fun_%A_%a.err
#SBATCH --cpus-per-task=16
#SBATCH --mem-per-cpu=6G
#SBATCH --time=5-00:00:00


set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"

# --- FORCE a working TMPDIR on shared scratch (do NOT rely on SLURM's TMPDIR) ---
export TMPDIR="/cluster/scratch/meyeanni/tmp_${SLURM_JOB_ID}_${SLURM_ARRAY_TASK_ID}"
mkdir -p "${TMPDIR}"
# If you want to keep temp for debugging, comment out the trap
trap 'rm -rf "${TMPDIR}"' EXIT

LIST="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/fungi_fa.list"

# NOTE: I recommend NOT writing outputs into "antismash_lists".
# Use e.g. .../antismash/fungi instead. Keeping your path as-is:
OUTROOT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/fungi"
PREDROOT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/metaeuk_preds/fungi"

REF_DB="/cluster/work/bokulich/meyeanni/databases/mmseqs/UniRef100"
MINLEN=500

FA="$(sed -n "${SLURM_ARRAY_TASK_ID}p" "${LIST}")"
[[ -n "${FA}" && -f "${FA}" ]] || { echo "No FASTA for task ${SLURM_ARRAY_TASK_ID}"; exit 1; }

sample="$(basename "${FA}")"
sample="${sample%%_contigs_fungi.fa}"

OUTDIR="${OUTROOT}/${sample}"
PREDDIR="${PREDROOT}/${sample}"
PFX="${PREDDIR}/${sample}"
GFF="${PFX}.gff"

mkdir -p "${OUTDIR}" "${PREDDIR}"

echo "[$(date)] MetaEuk -> antiSMASH fungi: ${sample}"
echo "FA=${FA}"
echo "REF_DB=${REF_DB}"
echo "OUTDIR=${OUTDIR}"
echo "PFX=${PFX}"
echo "MINLEN=${MINLEN}"
echo "TMPDIR=${TMPDIR}"
echo

TMPMETA="${TMPDIR}/metaeuk_${sample}"
mkdir -p "${TMPMETA}"

############################################
# 1) MetaEuk gene calling (resume-safe)
############################################
if [[ -s "${GFF}" ]]; then
  echo "[$(date)] MetaEuk GFF already present, skipping MetaEuk: ${GFF}"
else
  # Activate the env that actually contains metaeuk + mmseqs
  conda activate qiime2-moshpit-2025.7

  [[ -s "${REF_DB}.dbtype" ]] || { echo "ERROR: REF_DB missing .dbtype: ${REF_DB}.dbtype"; exit 1; }

  echo "[$(date)] Running MetaEuk..."
  metaeuk easy-predict "${FA}" "${REF_DB}" "${PFX}" "${TMPMETA}"

  [[ -s "${GFF}" ]] || { echo "ERROR: MetaEuk produced no GFF: ${GFF}"; exit 1; }
fi

############################################
# 2) antiSMASH fungi (resume-safe)
############################################
if [[ -s "${OUTDIR}/index.html" ]]; then
  echo "[$(date)] antiSMASH output already present, skipping: ${OUTDIR}/index.html"
  exit 0
fi

conda activate antismash

echo "[$(date)] Running antiSMASH..."
antismash "${FA}" \
  --taxon fungi \
  --genefinding-gff3 "${GFF}" \
  --genefinding-tool none \
  --minlength 500 \
  --output-dir "${OUTDIR}" \
  --cpus "${SLURM_CPUS_PER_TASK}" \
  --cc-mibig \
  --cb-knownclusters \
  --cb-general \
  --cb-subclusters \
  --asf \
  --rre \
  --fullhmmer

echo "[$(date)] DONE ${sample}"


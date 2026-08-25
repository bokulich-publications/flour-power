#!/bin/bash
#SBATCH --job-name=as_fun_rerun
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/as_fun_rerun_%A_%a.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/as_fun_rerun_%A_%a.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem-per-cpu=8G
#SBATCH --time=3-00:00:00

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"


export TMPDIR="/cluster/scratch/meyeanni/tmp_${SLURM_JOB_ID}_${SLURM_ARRAY_TASK_ID}"
mkdir -p "${TMPDIR}"

LIST="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/fungi_fa.list"
OUTROOT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/fungi"
PREDROOT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/metaeuk_preds/fungi"

MINLEN=500

FA="$(sed -n "${SLURM_ARRAY_TASK_ID}p" "${LIST}")"
[[ -n "${FA}" && -f "${FA}" ]] || { echo "No FASTA for task ${SLURM_ARRAY_TASK_ID}"; exit 1; }

sample="$(basename "${FA}")"
sample="${sample%%_contigs_fungi.fa}"

OUTDIR="${OUTROOT}/${sample}"
PREDDIR="${PREDROOT}/${sample}"
GFF="${PREDDIR}/${sample}.gff"
GFF_CLEAN="${PREDDIR}/${sample}.dedup.gff"

mkdir -p "${OUTDIR}" "${PREDDIR}"

if [[ ! -s "${GFF}" ]]; then
  echo "ERROR: Missing MetaEuk GFF, cannot rerun antiSMASH: ${GFF}"
  exit 1
fi

# If antiSMASH already done, skip
if [[ -s "${OUTDIR}/index.html" ]]; then
  echo "antiSMASH already present, skipping: ${OUTDIR}/index.html"
  exit 0
fi

# Clean/deduplicate the GFF (idempotent)
# (recreate each time to stay safe if you tweak rules later)
conda activate qiime2-moshpit-2025.7  # contains python
python /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/scripts/dedup_gff_cds.py \
  "${GFF}" "${GFF_CLEAN}"

# Optional: sanity check that we now have unique CDS coordinates
# (not required, but useful)
echo "First 5 CDS lines (cleaned):"
grep -P "\tCDS\t" "${GFF_CLEAN}" | head -n 5 || true

conda activate antismash

echo "[$(date)] Running antiSMASH fungi for ${sample}"
antismash "${FA}" \
  --taxon fungi \
  --genefinding-gff3 "${GFF_CLEAN}" \
  --genefinding-tool none \
  --minlength "${MINLEN}" \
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

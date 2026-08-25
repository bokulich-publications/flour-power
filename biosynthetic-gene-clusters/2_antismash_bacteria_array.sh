#!/bin/bash
#SBATCH --job-name=antismash_bac
#SBATCH --ntasks=1
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/antismash_bac_%A_%a.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/antismash_bac_%A_%a.err
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=500G


set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate antismash   # your antiSMASH env (you already have it)

LIST="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/bacteria_fa.list"
OUTROOT="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/bacteria"

FA="$(sed -n "${SLURM_ARRAY_TASK_ID}p" "${LIST}")"
[[ -n "${FA}" && -f "${FA}" ]] || { echo "No FASTA for task ${SLURM_ARRAY_TASK_ID}"; exit 1; }

sample="$(basename "${FA}")"
sample="${sample%%_contigs_bacteria.fa}"
OUTDIR="${OUTROOT}/${sample}"

mkdir -p "${OUTDIR}"

echo "[$(date)] antiSMASH bacteria: ${sample}"
echo "FA=${FA}"
echo "OUTDIR=${OUTDIR}"

# NOTE:
# - prodigal-m is generally preferable for metagenomic/fragmented contigs
# - minlength default is 1000 nt; you can relax (e.g. 500) but expect many partial/edge clusters :contentReference[oaicite:2]{index=2}
antismash "${FA}" \
  --taxon bacteria \
  --genefinding-tool prodigal-m \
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
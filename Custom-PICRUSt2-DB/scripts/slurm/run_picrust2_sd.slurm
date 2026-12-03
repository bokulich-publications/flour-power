#!/usr/bin/env bash
#SBATCH --job-name=picrust2_sd
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=08:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/picrust2_sd_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/picrust2_sd_%j.err

set -euo pipefail

mkdir -p /cluster/scratch/neugebam/HF/log_files

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

THREADS=4

FASTA="/cluster/home/neugebam/data/picrust2_tests/input/picrust_test_2asvs.fasta"
BIOM="/cluster/home/neugebam/data/picrust2_tests/input/picrust_test_2asvs.biom"
BASE_OUTDIR="/cluster/home/neugebam/data/picrust2_tests/output/test_sd_ref"
OUTDIR="${BASE_OUTDIR}_${SLURM_JOB_ID}"

SD_REF_DIR="/cluster/home/neugebam/data/custom-picrust2-db/picrust2_database/reference/sd_ref_dir"

# Verify input files exist
for f in "$FASTA" "$BIOM" "$SD_REF_DIR"; do
  if [[ ! -e "$f" ]]; then
    echo "[ERROR] Required file or directory not found: $f"
    exit 2
  fi
done

picrust2_pipeline.py \
  -s "$FASTA" \
  -i "$BIOM" \
  -o "$OUTDIR" \
  -p "$THREADS" \
  -r1 "$SD_REF_DIR" \
  -r2 "$SD_REF_DIR"

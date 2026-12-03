#!/usr/bin/env bash
#SBATCH --job-name=picrust2_traits
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=6G
#SBATCH --time=08:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/picrust2_traits_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/picrust2_traits_%j.err

set -euo pipefail

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

# REQUIRED: set these 3 in the sbatch command via --export
#   IN_FASTA, IN_BIOM, OUT_DIR
# OPTIONAL:
#   TRAIT_TBL (defaults to merged KO table), SD_REF_DIR, NCPU
SD_REF_DIR="${SD_REF_DIR:-/cluster/home/neugebam/data/custom-picrust2-db/picrust2_database/reference/sd_ref_dir}"
NCPU="${NCPU:-4}"
TRAIT_TBL="${TRAIT_TBL:-/cluster/home/neugebam/data/custom-picrust2-db/traits/ko/ko_counts_merged.tsv}"

# Validate required variables
for var in IN_FASTA IN_BIOM OUT_DIR; do
  if [[ -z "${!var:-}" ]]; then
    echo "[ERROR] Required variable $var is not set"
    exit 2
  fi
done

echo "[INFO] IN_FASTA=$IN_FASTA"
echo "[INFO] IN_BIOM=$IN_BIOM"
echo "[INFO] OUT_DIR=$OUT_DIR"
echo "[INFO] TRAIT_TBL=$TRAIT_TBL"
echo "[INFO] SD_REF_DIR=$SD_REF_DIR"
echo "[INFO] NCPU=$NCPU"

# Verify input files exist
if [[ ! -f "$IN_FASTA" ]]; then
  echo "[ERROR] Input FASTA not found: $IN_FASTA"
  exit 2
fi
if [[ ! -f "$IN_BIOM" ]]; then
  echo "[ERROR] Input BIOM not found: $IN_BIOM"
  exit 2
fi
if [[ ! -f "$TRAIT_TBL" ]]; then
  echo "[ERROR] Trait table not found: $TRAIT_TBL"
  exit 2
fi
if [[ ! -d "$SD_REF_DIR" ]]; then
  echo "[ERROR] SD_REF_DIR not found: $SD_REF_DIR"
  exit 2
fi

# Always make OUT_DIR unique by appending job id
OUT_DIR="${OUT_DIR}_${SLURM_JOB_ID}"
echo "[INFO] Final OUT_DIR=$OUT_DIR"

picrust2_pipeline.py \
  -s "$IN_FASTA" \
  -i "$IN_BIOM" \
  -o "$OUT_DIR" \
  -p "$NCPU" \
  -r1 "$SD_REF_DIR" \
  -r2 "$SD_REF_DIR" \
  --custom_trait_tables_ref1 "$TRAIT_TBL" \
  --custom_trait_tables_ref2 "$TRAIT_TBL" \
  --no_pathways

#!/usr/bin/env bash
#SBATCH --job-name=tb_picrust2_asv
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=08:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/picrust2_asv.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/picrust2_asv.%j.err

# Run PICRUSt2 on ASVs + BIOM using custom bacterial DB and default archaeal DB.
# Required env vars: ASV_FASTA, TABLE_BIOM
set -euo pipefail

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

export TMPDIR=/cluster/home/neugebam/tmp_picrust2_hsp/${SLURM_JOB_ID:-manual}
export TMP="$TMPDIR"
export TEMP="$TMPDIR"
mkdir -p "$TMPDIR"
echo "[INFO] TMPDIR=$TMPDIR"


ROOT=${SLURM_SUBMIT_DIR:-""}
if [[ -z "$ROOT" ]]; then
  echo "ERROR: SLURM_SUBMIT_DIR not set"
  exit 1
fi

if [[ -f "$ROOT/config/paths.env" ]]; then
  set -a
  source "$ROOT/config/paths.env"
  set +a
fi

if [[ -f "$ROOT/pipelines/tutorial_based/tutorial_paths.env" ]]; then
  set -a
  source "$ROOT/pipelines/tutorial_based/tutorial_paths.env"
  set +a
fi

PIPELINE_ROOT="${PIPELINE_ROOT:-${TUTORIAL_PIPELINE_ROOT:-$ROOT/pipelines/tutorial_based}}"

# Patched PICRUSt2 for temp handling in this copy only.
export PYTHONPATH="$PIPELINE_ROOT/patches:${PYTHONPATH:-}"
export PICRUST2_KEEP_TMP=1


INPUT_DIR=${INPUT_DIR:-"$PIPELINE_ROOT/16_final_data"}
ASV_FASTA=${ASV_FASTA:-""}
TABLE_BIOM=${TABLE_BIOM:-""}
RUN_ID=${SLURM_JOB_ID:-manual}
OUT_DIR=${OUT_DIR:-"$PIPELINE_ROOT/17_picrust2_asv/$RUN_ID"}
THREADS=${THREADS:-${SLURM_CPUS_PER_TASK:-4}}

if [[ -z "$ASV_FASTA" ]]; then
  ASV_FASTA=$(ls -1 "$INPUT_DIR"/*.fasta 2>/dev/null | head -n 1 || true)
fi
if [[ -z "$TABLE_BIOM" ]]; then
  TABLE_BIOM=$(ls -1 "$INPUT_DIR"/*.biom 2>/dev/null | head -n 1 || true)
fi
if [[ -z "$ASV_FASTA" || -z "$TABLE_BIOM" ]]; then
  echo "ERROR: set ASV_FASTA and TABLE_BIOM, or place one .fasta and one .biom in $INPUT_DIR"
  exit 1
fi

BAC_REF="$PIPELINE_ROOT/12_ref_noV4selection/bac_ref"
if [[ ! -d "$BAC_REF" ]]; then
  echo "ERROR: missing bac_ref: $BAC_REF"
  exit 2
fi

unset CUSTOM_TRAIT_TABLES_REF2
unset CUSTOM_TRAIT_TABLES_REF1
unset MARKER_GENE_TABLE_REF2

mkdir -p "$(dirname "$OUT_DIR")"

picrust2_pipeline_singleRef.py \
  -s "$ASV_FASTA" \
  -i "$TABLE_BIOM" \
  -o "$OUT_DIR" \
  -p "$THREADS" \
  -m mp \
  -t sepp \
  -r "$BAC_REF" \
  --no_pathways \
  --marker_gene_table "$PIPELINE_ROOT/12_ref_noV4selection/bacteria_16S_copies.txt" \
  --custom_trait_tables "$PIPELINE_ROOT/12_ref_noV4selection/bac_ref/ec_counts.tsv"

echo "[DONE] PICRUSt2 outputs -> $OUT_DIR"

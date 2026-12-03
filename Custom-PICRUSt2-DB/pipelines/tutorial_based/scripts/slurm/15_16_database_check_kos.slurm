#!/usr/bin/env bash
# Wrapper: run PICRUSt2, detect failing traits, filter, and re-run.
# Uses patched PICRUSt2 temp handling only in this job.
# Required env vars: ASV_FASTA, TABLE_BIOM (or place one .fasta and one .biom in INPUT_DIR).
set -euo pipefail

#SBATCH --job-name=tb_15_16_dbcheck_kos
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=24G
#SBATCH --time=08:00:00
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/15_16_dbcheck_kos.%j.out
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/15_16_dbcheck_kos.%j.err

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate picrust2db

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

# Patched temp handling for this wrapper only.
export TMPDIR="/cluster/home/neugebam/tmp_picrust2_hsp/${SLURM_JOB_ID:-manual}"
export TMP="$TMPDIR"
export TEMP="$TMPDIR"
mkdir -p "$TMPDIR"
echo "[INFO] TMPDIR=$TMPDIR"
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

REF_DIR=${REF_DIR:-"$PIPELINE_ROOT/12_ref_noV4selection/bac_ref"}
BAC_REF=${BAC_REF:-"$PIPELINE_ROOT/12_ref/bac_ref"}
MARKER_GENE_TABLE=${MARKER_GENE_TABLE:-"$PIPELINE_ROOT/12_ref_noV4selection/bacteria_16S_copies.txt"}
TRAIT_TABLE=${TRAIT_TABLE:-"$PIPELINE_ROOT/12_ref_noV4selection/bac_ref/ko_counts.tsv"}

if [[ ! -d "$BAC_REF" ]]; then
  echo "ERROR: missing BAC_REF: $BAC_REF"
  exit 2
fi
if [[ ! -f "$TRAIT_TABLE" ]]; then
  echo "ERROR: missing TRAIT_TABLE: $TRAIT_TABLE"
  exit 3
fi

run_picrust() {
  picrust2_pipeline_singleRef.py \
    -s "$ASV_FASTA" \
    -i "$TABLE_BIOM" \
    -o "$1" \
    -p "$THREADS" \
    -m mp \
    -t sepp \
    -r "$BAC_REF" \
    --no_pathways \
    --marker_gene_table "$MARKER_GENE_TABLE" \
    --custom_trait_tables "$2"
}

mkdir -p "$(dirname "$OUT_DIR")"

set +e
run_picrust "$OUT_DIR" "$TRAIT_TABLE"
status=$?
set -e

if [[ "$status" -eq 0 ]]; then
  echo "[DONE] PICRUSt2 finished without trait filtering -> $OUT_DIR"
  exit 0
fi

echo "[WARN] PICRUSt2 failed; detecting failing traits for job $RUN_ID."
bash "$PIPELINE_ROOT/scripts/15d_find_failing_traits.sh" "$RUN_ID"

FAIL_LIST="$TMPDIR/failing_kos_uniq.txt"
if [[ ! -f "$FAIL_LIST" ]]; then
  echo "ERROR: failing list not found: $FAIL_LIST"
  exit 4
fi

python "$PIPELINE_ROOT/scripts/16_drop_failing_traits.py" \
  --ref-dir "$REF_DIR" \
  --fail-list "$FAIL_LIST"

case "$TRAIT_TABLE" in
  *ko_counts.tsv) FILTERED="$REF_DIR/ko_counts.filtered.tsv" ;;
  *ec_counts.tsv) FILTERED="$REF_DIR/ec_counts.filtered.tsv" ;;
  *)
    echo "ERROR: TRAIT_TABLE must be ko_counts.tsv or ec_counts.tsv"
    exit 5
    ;;
esac

OUT_DIR_FILTERED="${OUT_DIR}_filtered"
run_picrust "$OUT_DIR_FILTERED" "$FILTERED"
echo "[DONE] PICRUSt2 finished with filtered traits -> $OUT_DIR_FILTERED"

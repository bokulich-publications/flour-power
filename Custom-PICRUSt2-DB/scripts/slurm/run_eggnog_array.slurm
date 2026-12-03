#!/usr/bin/env bash
#SBATCH --job-name=eggnog
#SBATCH --time=24:00:00
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=12G
#SBATCH --array=1-<N>
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/eggnog_%A_%a.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/eggnog_%A_%a.err

set -euo pipefail

host="$(hostname)"
if [[ "$host" == eu-login-* ]]; then
  echo "[ERROR] Refusing to run on login node ($host). Use sbatch."
  exit 2
fi

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate eggnog

set -a
source /cluster/home/neugebam/data/custom-picrust2-db/config/paths.env
set +a

EGGNOG_DB="/cluster/scratch/neugebam/eggnog_db"
EGGNOG_OUT="/cluster/scratch/neugebam/eggnog_out"
mkdir -p "$EGGNOG_OUT"

mapfile -t GENOMES < <(ls -1 "$CUSTOM_GENOMES_INCOMING"/*.fna "$CUSTOM_GENOMES_INCOMING"/*.fasta 2>/dev/null | sort)

if [[ ${#GENOMES[@]} -eq 0 ]]; then
  echo "[ERROR] No genomes in $CUSTOM_GENOMES_INCOMING"
  exit 2
fi

idx=$((SLURM_ARRAY_TASK_ID - 1))
if (( idx < 0 || idx >= ${#GENOMES[@]} )); then
  echo "[ERROR] SLURM_ARRAY_TASK_ID out of range: $SLURM_ARRAY_TASK_ID (n=${#GENOMES[@]})"
  exit 2
fi

genome="${GENOMES[$idx]}"
base="$(basename "$genome")"
name="${base%.*}"

# Skip if already done (allows reruns)
if [[ -s "$EGGNOG_OUT/${name}.emapper.annotations" ]]; then
  echo "[SKIP] Found existing: $EGGNOG_OUT/${name}.emapper.annotations"
  exit 0
fi

echo "[INFO] Genome: $genome"
echo "[INFO] Output: $EGGNOG_OUT/${name}.emapper.annotations"
echo "[INFO] Eggnog DB: $EGGNOG_DB"

emapper.py \
  -m diamond \
  --itype genome \
  --genepred prodigal \
  --data_dir "$EGGNOG_DB" \
  -i "$genome" \
  -o "$name" \
  --output_dir "$EGGNOG_OUT" \
  --cpu "$SLURM_CPUS_PER_TASK" \
  --scratch_dir "/scratch/tmp.${SLURM_JOB_ID}.${USER}"

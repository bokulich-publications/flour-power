#!/usr/bin/env bash
#SBATCH --job-name=ncbi_download
#SBATCH --time=04:00:00
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=12G
#SBATCH --output=/cluster/scratch/neugebam/HF/log_files/ncbi_download_%j.log
#SBATCH --error=/cluster/scratch/neugebam/HF/log_files/ncbi_download_%j.err

set -euo pipefail

# NOTE: This directory must exist BEFORE sbatch submission, otherwise SLURM may fail to open output/error.
mkdir -p /cluster/scratch/neugebam/HF/log_files

# ETH proxy (needed for some sites)
export http_proxy=http://proxy.ethz.ch:3128
export https_proxy=http://proxy.ethz.ch:3128
export ftp_proxy=http://proxy.ethz.ch:3128

export HTTP_PROXY=$http_proxy
export HTTPS_PROXY=$https_proxy
export FTP_PROXY=$ftp_proxy

# IMPORTANT: do NOT proxy NCBI
export no_proxy=localhost,127.0.0.1,.ethz.ch,.ncbi.nlm.nih.gov,ftp.ncbi.nlm.nih.gov,eutils.ncbi.nlm.nih.gov
export NO_PROXY=$no_proxy

echo "[DEBUG] Proxy environment:"
env | grep -i proxy || true

echo "[DEBUG] Direct NCBI test:"
curl -I https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi || true

# Safety: refuse to run on login node if executed directly
host="$(hostname)"
if [[ "$host" == eu-login-* ]]; then
  echo "[ERROR] Refusing to run on login node ($host). Use sbatch."
  exit 2
fi

source /cluster/home/neugebam/miniconda3/etc/profile.d/conda.sh
conda activate ncbi

export NCBI_EMAIL="neugebam@hest.ethz.ch"
# export NCBI_API_KEY="YOUR_KEY_HERE"

PROJECT_ROOT="/cluster/home/neugebam/data/custom-picrust2-db"

python "$PROJECT_ROOT/scripts/download_ncbi_genomes.py" \
  --project-root "$PROJECT_ROOT"

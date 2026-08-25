#!/bin/bash
#SBATCH --job-name=picrust2
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=2-00:00:00
#SBATCH --tmp=500G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/picrust2_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/picrust2_%a_%A.err

set -euo pipefail

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-amplicon-2024.5



#set working directory
cd /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/artifacts

! qiime picrust2 full-pipeline \
    --i-seq filtered-rep-seqs_2024.5.qza \
    --i-table rarefied_table_2024.5.qza \
    --p-placement-tool sepp \
    --p-threads 8 \
    --o-ko-metagenome ko_16S_ASVs_sourdough.qza \
    --o-ec-metagenome ec_16S_ASVs_sourdough.qza \
    --o-pathway-abundance pathway_abundance_16S_ASVs_sourdough.qza \
    --verbose
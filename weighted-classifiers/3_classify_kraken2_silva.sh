#!/bin/bash
#SBATCH --job-name=classify_kraken2
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/classify_kraken2_%a_%A.err

# Use the same activation style as your working script
source activate qiime2-moshpit-2025.7

# ---- Input cache key (must already exist) ----
# /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-mags

# Classify the dereplicated features using Kraken2
mosh annotate classify-kraken2 \
    --i-seqs /cluster/work/bokulich/meyeanni/databases/SILVA/cache:silva_contigs \
    --i-db /cluster/work/bokulich/DATABASES/QIIME2_CACHE:kraken2_pluspfp \
    --p-threads 8 \
    --p-confidence 0 \
    --p-report-minimizer-data \
    --o-reports /cluster/work/bokulich/meyeanni/databases/SILVA/kraken_reports_silva_138.2_contigs.qza \
    --o-outputs /cluster/work/bokulich/meyeanni/databases/SILVA/kraken_outputs_silva_138.2_contigs.qza \
    --verbose


#generate taxonomy for the dereplicated features from the kraken2 reports
mosh annotate kraken2-to-features \
    --i-reports /cluster/work/bokulich/meyeanni/databases/SILVA/kraken_reports_silva_138.2_contigs.qza \
    --o-table /cluster/work/bokulich/meyeanni/databases/SILVA/kraken_table_silva_138.2_contigs.qza \
    --o-taxonomy /cluster/work/bokulich/meyeanni/databases/SILVA/kraken_taxonomy_silva_138.2_contigs.qza \
    --verbose
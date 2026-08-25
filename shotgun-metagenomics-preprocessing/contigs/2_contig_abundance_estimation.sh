#!/bin/bash
#SBATCH --job-name=contig_abundance_estimation
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=10
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/contig_abundance_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/contig_abundance_%a_%A.err

# Use the same activation style as your working script
source activate qiime2-moshpit-2025.7




mosh annotate estimate-abundance \
    --i-feature-lengths /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_length \
    --i-alignment-maps /cluster/work/bokulich/rhernandez/results/Annina_100/caches/main:Annina_samples_reads_to_contigs \
    --p-threads 10 \
    --p-metric tpm \
    --p-min-mapq 42 \
    --o-abundances /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_ft \
    --verbose
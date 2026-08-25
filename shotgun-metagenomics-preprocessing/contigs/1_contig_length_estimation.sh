#!/bin/bash
#SBATCH --job-name=feature_length_estimation
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=5-00:00:00
#SBATCH --tmp=1000G
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/feature_length_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/feature_length_%a_%A.err

# Use the same activation style as your working script
source activate qiime2-moshpit-2025.7



# get feature lengths for the contigs
mosh annotate get-feature-lengths \
    --i-features /cluster/work/bokulich/rhernandez/results/Annina_100/caches/main:Annina_samples_contigs \
    --o-lengths /cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/cache:HF-samples-contigs_length \
    --verbose




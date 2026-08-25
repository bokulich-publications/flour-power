#!/bin/bash
#SBATCH --job-name=get_unite
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=24G
#SBATCH --time=20:00:00
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/get_unite_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/get_unite_%a_%A.err

set -euo pipefail
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate qiime2-moshpit-2025.7



#set working directory
cd /cluster/work/bokulich/meyeanni/databases/UNITE/

echo "Starting Unite processing at: $(date)"

# qiime rescript get-unite-data \
#     --p-version '2025-02-19' \
#     --p-taxon-group 'eukaryotes' \
#     --p-cluster-id '99' \
#     --o-sequences unite-99-seqs.qza \
#     --o-taxonomy unite-99-tax.qza

# qiime rescript cull-seqs \
#  --i-sequences unite-99-seqs.qza \
#  --o-clean-sequences unite-99-seqs-cleaned.qza

# qiime rescript dereplicate \
#   --i-sequences unite-99-seqs-cleaned.qza \
#   --i-taxa unite-99-tax.qza \
#   --p-mode 'uniq' \
#   --o-dereplicated-sequences unite-10-seqs-derep-uniq.qza \
#   --o-dereplicated-taxa unite-10-tax-derep-uniq.qza

qiime feature-classifier fit-classifier-naive-bayes \
    --i-reference-reads unite-10-seqs-derep-uniq.qza \
    --i-reference-taxonomy unite-10-tax-derep-uniq-reclassified-incertae-sedis.qza \
    --i-class-weight clawback_fungi_class_weights_HF_unite_inc_sedis.qza \
    --o-classifier clawback_unite-10-classifier_incertae-sedis_HF_amplicons.qza
# qiime feature-classifier fit-classifier-naive-bayes \
#     --i-reference-reads unite-10-seqs-derep-uniq.qza \
#     --i-reference-taxonomy unite-10-tax-derep-uniq-reclassified-incertae-sedis.qza \
#     --o-classifier unite-10-classifier_inc_sedis.qza
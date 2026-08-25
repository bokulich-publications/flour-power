#!/bin/bash
#SBATCH --job-name=get_silva
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=8G
#SBATCH --time=4:00:00
#SBATCH --output=/cluster/scratch/meyeanni/HF/log_files/get_silva_%a_%A.log
#SBATCH --error=/cluster/scratch/meyeanni/HF/log_files/get_silva_%a_%A.err

# Use the same activation style as your working script
conda activate qiime2-amplicon-2024.10



#set working directory
cd /cluster/work/bokulich/meyeanni/databases/SILVA/

echo "Starting SILVA processing at: $(date)"

qiime rescript cull-seqs \
 --i-sequences silva-138.2-ssu-nr99-seqs-dna.qza \
 --o-clean-sequences silva-138.2-ssu-nr99-seqs-dna-cleaned.qza

qiime rescript filter-seqs-length-by-taxon \
    --i-sequences silva-138.2-ssu-nr99-seqs-dna-cleaned.qza \
    --i-taxonomy silva-138.2-ssu-nr99-tax.qza \
    --p-labels Archaea Bacteria Eukaryota \
    --p-min-lens 900 1200 1400 \
    --o-filtered-seqs silva-138.2-ssu-nr99-seqs-dna-cleaned-filtered.qza \
    --o-discarded-seqs silva-138.2-ssu-nr99-seqs-dna-cleaned-discarded.qza

qiime rescript dereplicate \
  --i-sequences silva-138.2-ssu-nr99-seqs-dna-cleaned-filtered.qza \
  --i-taxa silva-138.2-ssu-nr99-tax.qza \
  --p-mode 'uniq' \
  --o-dereplicated-sequences silva-138.2-ssu-nr99-seqs-dna-cleaned-filtered-derep.qza \
  --o-dereplicated-taxa silva-138.2-ssu-nr99-tax-derep.qza
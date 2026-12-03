#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

REFDIR="$SD_REF_DIR"
BASE="sd_ref_dir"

FASTA="$REFDIR/$BASE.fna"
MSA="$REFDIR/$BASE.msa.fasta"
TREE_NEW="$REFDIR/$BASE.tre.new"

# sanity
test -f "$FASTA"

# 1) Align
# MAFFT doesn't accept '.' as gap; convert to '-' before alignment
FASTA_CLEAN="$REFDIR/$BASE.fna.clean"
tr '.' '-' < "$FASTA" > "$FASTA_CLEAN"
mafft --thread "$THREADS" --auto "$FASTA_CLEAN" > "$MSA"

# 2) Rebuild HMM from the new alignment
STO="$REFDIR/$BASE.msa.sto"
esl-reformat -o "$STO" stockholm "$MSA"
hmmbuild --dna --cpu "$THREADS" "$REFDIR/$BASE.hmm" "$STO"

# 3) Build tree
FastTree -nt "$MSA" > "$TREE_NEW"

# 3) Swap in
cp -a "$REFDIR/$BASE.tre" "$REFDIR/$BASE.tre.pre_rebuild.$(date +%Y%m%d_%H%M%S)"
mv "$TREE_NEW" "$REFDIR/$BASE.tre"

echo "[04b] Rebuilt HMM + tree from MSA: $MSA"

#!/usr/bin/env bash
set -euo pipefail

# Finalize + QC a PICRUSt2 reference dir by ensuring tree tips == FASTA headers
# Requires: gotree, python, biopython (Biopython is already in picrust2db usually)

REFDIR="${1:-/cluster/home/neugebam/data/custom-picrust2-db/picrust2_database/reference/sd_ref_dir}"
BASENAME="${2:-sd_ref_dir}"

FASTA="${REFDIR}/${BASENAME}.fna"
TREE="${REFDIR}/${BASENAME}.tre"

if [[ ! -f "$FASTA" ]]; then
  echo "[ERROR] Missing FASTA: $FASTA" >&2
  exit 2
fi
if [[ ! -f "$TREE" ]]; then
  echo "[ERROR] Missing TREE:  $TREE" >&2
  exit 2
fi

echo "[INFO] REFDIR=$REFDIR"
echo "[INFO] FASTA=$FASTA"
echo "[INFO] TREE=$TREE"

# 1) Make keep-list from FASTA headers
KEEP="/tmp/${BASENAME}.msa.ids"
grep '^>' "$FASTA" | sed 's/^>//' | sort -u > "$KEEP"
echo "[INFO] Keep-list written: $KEEP ($(wc -l < "$KEEP") IDs)"

# 2) Backup current tree
cp -a "$TREE" "${TREE}.bak.$(date +%Y%m%d_%H%M%S)"

# 3) Prune tree to FASTA IDs
# gotree prune uses:
#   -i input tree
#   -o output tree
#   -f tipfile
#   --revert = keep only taxa in tipfile
TMP_TREE="${TREE}.pruned.tmp"
gotree prune -i "$TREE" -o "$TMP_TREE" -f "$KEEP" --revert

# Replace
mv "$TMP_TREE" "$TREE"
echo "[INFO] Tree pruned and replaced: $TREE"

# 4) Hard QC: tree tips == FASTA headers
python - <<PY
from Bio import Phylo
from pathlib import Path

fasta_path = Path("${FASTA}")
tree_path  = Path("${TREE}")

msa = set()
with fasta_path.open() as f:
    for line in f:
        if line.startswith(">"):
            msa.add(line[1:].strip())

tree = Phylo.read(str(tree_path), "newick")
tips = {t.name for t in tree.get_terminals() if t.name}

missing_in_msa  = sorted(tips - msa)
missing_in_tree = sorted(msa - tips)

print("MSA headers:", len(msa))
print("Tree tips:", len(tips))
print("Tips not in MSA:", len(missing_in_msa))
print("MSA not in tree:", len(missing_in_tree))

if missing_in_msa:
    print("Example tips not in MSA:", missing_in_msa[:10])
if missing_in_tree:
    print("Example MSA not in tree:", missing_in_tree[:10])

if missing_in_msa or missing_in_tree:
    raise SystemExit(1)
PY

echo "[OK] Reference package is consistent: tree tips == FASTA headers"

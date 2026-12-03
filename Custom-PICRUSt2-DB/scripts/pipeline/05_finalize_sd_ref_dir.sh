#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

REFDIR="$SD_REF_DIR"
BASE="sd_ref_dir"

FASTA="$REFDIR/$BASE.fna"
TREE="$REFDIR/$BASE.tre"

KEEP="/tmp/${BASE}.msa.ids"
grep '^>' "$FASTA" | sed 's/^>//' | sort -u > "$KEEP"

cp -a "$TREE" "${TREE}.bak.$(date +%Y%m%d_%H%M%S)"

TMP="${TREE}.pruned.tmp"
gotree prune -i "$TREE" -o "$TMP" -f "$KEEP" --revert || { echo "[05][ERROR] gotree prune failed"; exit 2; }
mv "$TMP" "$TREE"

python - <<PY
from Bio import Phylo
from pathlib import Path

fasta = Path("$FASTA")
treef = Path("$TREE")

msa=set()
for line in fasta.open():
    if line.startswith(">"):
        msa.add(line[1:].strip())

tree = Phylo.read(str(treef), "newick")
tips = {t.name for t in tree.get_terminals() if t.name}

missing_in_msa = sorted(tips - msa)
missing_in_tree = sorted(msa - tips)

print("MSA headers:", len(msa))
print("Tree tips:", len(tips))
print("Tips not in MSA:", len(missing_in_msa))
print("MSA not in tree:", len(missing_in_tree))

if missing_in_msa or missing_in_tree:
    print("Example tips not in MSA:", missing_in_msa[:10])
    print("Example MSA not in tree:", missing_in_tree[:10])
    raise SystemExit(1)
PY

echo "[05] OK: tree tips == FASTA headers"

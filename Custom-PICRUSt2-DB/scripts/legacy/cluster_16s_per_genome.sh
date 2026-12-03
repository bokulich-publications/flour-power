#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

source "$(dirname "$0")/../config/paths.env"

IN16S_DIR="$REFERENCE_ROOT/16s_only_per_genome"
OUT_DIR="$REFERENCE_ROOT/16s_clustered_per_genome"
COMBINED_OUT="$REFERENCE_16S"

mkdir -p "$OUT_DIR" "$REFERENCE_ROOT"

tmp_combined="${COMBINED_OUT}.tmp"
: > "$tmp_combined"

echo "[INFO] Clustering 16S per genome and building combined FASTA"
echo "[INFO] Input:    $IN16S_DIR"
echo "[INFO] Combined: $COMBINED_OUT"

for f in "$IN16S_DIR"/*.16s.fasta; do
  base="$(basename "$f")"
  genome="${base%.16s.fasta}"

  nseq=$(grep -c '^>' "$f" || true)

  if [[ "$nseq" -le 1 ]]; then
    cat "$f" >> "$tmp_combined"
    echo "[KEEP] $genome (n=$nseq)"
    continue
  fi

  out_centroids="$OUT_DIR/${genome}.16s.centroids.fasta"

  vsearch \
    --cluster_fast "$f" \
    --id 0.90 \
    --centroids "$out_centroids" \
    --threads "$THREADS" \
    >/dev/null

  cat "$out_centroids" >> "$tmp_combined"
  echo "[CLUST] $genome (n=$nseq -> centroids=$(grep -c '^>' "$out_centroids" || true))"
done

mv "$tmp_combined" "$COMBINED_OUT"
echo "[DONE] Wrote: $COMBINED_OUT"

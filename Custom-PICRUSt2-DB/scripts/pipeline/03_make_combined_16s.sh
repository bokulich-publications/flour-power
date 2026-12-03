#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

mkdir -p "$REFERENCE_ROOT"
OUT="$REFERENCE_ROOT/combined_16s.fasta"
rm -f "$OUT"

shopt -s nullglob
files=("$PROCESSED_16S"/*.16s.fasta)
if [[ ${#files[@]} -eq 0 ]]; then
  echo "[03][ERROR] No *.16s.fasta found in $PROCESSED_16S"
  exit 2
fi

cat "${files[@]}" > "$OUT"
echo "[03] Wrote $OUT (#seqs=$(grep -c '^>' "$OUT"))"

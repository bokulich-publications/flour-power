#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

mkdir -p "$PROCESSED_GENOMES" "$PROCESSED_16S" "$PROCESSED_LOGS"

shopt -s nullglob
genomes=("$CUSTOM_GENOMES_INCOMING"/*.fna "$CUSTOM_GENOMES_INCOMING"/*.fasta)
if [[ ${#genomes[@]} -eq 0 ]]; then
  echo "[01] No genomes found in $CUSTOM_GENOMES_INCOMING"
  exit 0
fi

for genome in "${genomes[@]}"; do
  base=$(basename "$genome")
  name="${base%.*}"

  if [[ -f "$PROCESSED_GENOMES/$name.done" ]]; then
    echo "[01][SKIP] $name"
    continue
  fi

  echo "[01][INFO] barrnap $name"
  cp "$genome" "$PROCESSED_GENOMES/$name.fna"

  barrnap -q -k bac "$PROCESSED_GENOMES/$name.fna" \
    --outseq "$PROCESSED_16S/$name.all16s.fasta" \
    --threads 4 \
    > "$PROCESSED_LOGS/$name.barrnap.log"

  touch "$PROCESSED_GENOMES/$name.done"
done

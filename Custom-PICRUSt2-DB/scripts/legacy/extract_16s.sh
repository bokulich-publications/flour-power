#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

source "$(dirname "$0")/../config/paths.env"

INCOMING="$CUSTOM_GENOMES_INCOMING"
PROCESSED="$PROCESSED_GENOMES"
OUT16S="$PROCESSED_16S"

mkdir -p "$PROCESSED" "$OUT16S" "$PROCESSED_LOGS"

for genome in "$INCOMING"/*.fna "$INCOMING"/*.fna.gz; do
    base="$(basename "$genome")"
    name="${base%%.*}"

    done_flag="$PROCESSED/$name.done"
    out_16s="$OUT16S/$name.16s.fasta"
    log_file="$PROCESSED_LOGS/$name.barrnap.log"

    if [[ -f "$done_flag" ]]; then
        echo "[SKIP] $name already processed"
        continue
    fi

    echo "[INFO] Processing $name"

    cp "$genome" "$PROCESSED/$base"

    if [[ "$base" == *.gz ]]; then
        gunzip -f "$PROCESSED/$base"
        genome_fna="$PROCESSED/${base%.gz}"
    else
        genome_fna="$PROCESSED/$base"
    fi

    barrnap -q -k bac "$genome_fna" \
        --outseq "$out_16s" \
        --threads "$THREADS" \
        > "$log_file"

    touch "$done_flag"
done

echo "[DONE] 16S extraction finished"

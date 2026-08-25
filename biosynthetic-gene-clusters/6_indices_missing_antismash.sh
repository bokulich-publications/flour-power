#!/usr/bin/env bash
set -euo pipefail
LIST="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/fungi_fa.list"

i=0
while read -r FA; do
  i=$((i+1))
  sample="$(basename "${FA}")"
  sample="${sample%%_contigs_fungi.fa}"

  OUTDIR="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/antismash_lists/fungi/${sample}"
  PREDDIR="/cluster/work/bokulich/meyeanni/HF-shotgun-sd/subset-100s/metaeuk_preds/fungi/${sample}"
  GFF="${PREDDIR}/${sample}.gff"

  if [[ -s "${GFF}" && ! -s "${OUTDIR}/index.html" ]]; then
    echo "${i}"
  fi
done < "${LIST}"

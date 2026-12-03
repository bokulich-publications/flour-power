#!/usr/bin/env bash
set -euo pipefail

set -a
source "$(dirname "$0")/../../config/paths.env"
set +a

mkdir -p "$PROCESSED_16S"

shopt -s nullglob
infiles=("$PROCESSED_16S"/*.all16s.fasta)
if [[ ${#infiles[@]} -eq 0 ]]; then
  echo "[02][ERROR] No *.all16s.fasta found in $PROCESSED_16S"
  exit 2
fi

for f in "${infiles[@]}"; do
  name=$(basename "$f" .all16s.fasta)
  out="$PROCESSED_16S/$name.16s.fasta"

  python - <<PY || { echo "[02][WARN] Failed to pick 16S for $name; skipping"; continue; }
from pathlib import Path

inp = Path(r"$f")
outp = Path(r"$out")
genome_id = r"$name"

seqs = []
h = None
s = []
for line in inp.read_text().splitlines():
    if line.startswith(">"):
        if h is not None:
            seqs.append((h, "".join(s)))
        h = line[1:].strip()
        s = []
    else:
        s.append(line.strip())
if h is not None:
    seqs.append((h, "".join(s)))

if not seqs:
    raise SystemExit("No sequences in " + str(inp))

# Prefer 16S-like headers; otherwise fall back to the longest sequence (barrnap outputs rRNAs)
def looks_like_16s(h: str) -> bool:
    hu = h.upper()
    return ("16S" in hu) or ("SSU" in hu)

seqs_pref = [(h, seq) for (h, seq) in seqs if looks_like_16s(h)]
cand = seqs_pref if seqs_pref else seqs

best_h, best_seq = max(cand, key=lambda x: len(x[1]))

outp.write_text(f">{genome_id}\n{best_seq}\n")
print("Wrote", outp, "len", len(best_seq), "picked_header", best_h)
PY

done

#!/usr/bin/env python3
"""
Step 10a: Extract V4 amplicons from 16S genes (for tie-breaker and reporting).
"""

import argparse
import os
import re
from pathlib import Path
from typing import Dict

from Bio import SeqIO
from Bio.Seq import Seq

IUPAC = {
    "A": "A",
    "C": "C",
    "G": "G",
    "T": "T",
    "U": "T",
    "R": "[AG]",
    "Y": "[CT]",
    "S": "[GC]",
    "W": "[AT]",
    "K": "[GT]",
    "M": "[AC]",
    "B": "[CGT]",
    "D": "[AGT]",
    "H": "[ACT]",
    "V": "[ACG]",
    "N": "[ACGT]",
}


def primer_to_regex(primer: str) -> str:
    return "".join(IUPAC.get(b, b) for b in primer.upper())


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Extract V4 amplicons from 16S genes using primers.")
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument("--fwd", default="GTGYCAGCMGCCGCGGTAA", help="Forward primer.")
    ap.add_argument("--rev", default="GGACTACNVGGGTWTCTAAT", help="Reverse primer.")
    ap.add_argument("--min-len", type=int, default=100, help="Minimum V4 length.")
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    in_fasta = root / "06_16s_genes" / "bacteria_16S_genes.fasta"
    if not in_fasta.exists():
        raise SystemExit(f"ERROR: missing input fasta: {in_fasta}")

    out_root = root / "09_v4"
    out_root.mkdir(parents=True, exist_ok=True)
    out_fasta = out_root / "bacteria_V4_amplicons.fasta"
    out_fail = out_root / "v4_failed.tsv"

    fwd_re = re.compile(primer_to_regex(args.fwd))
    rev_re = re.compile(primer_to_regex(str(Seq(args.rev).reverse_complement())))

    kept = []
    failed = []

    for record in SeqIO.parse(str(in_fasta), "fasta"):
        seq = str(record.seq).upper()
        fwd_m = fwd_re.search(seq)
        if not fwd_m:
            failed.append((record.id, "no_fwd"))
            continue
        rev_m = rev_re.search(seq, fwd_m.end())
        if not rev_m:
            failed.append((record.id, "no_rev"))
            continue

        amplicon = seq[fwd_m.start() : rev_m.end()]
        if len(amplicon) < args.min_len:
            failed.append((record.id, "too_short"))
            continue

        record.seq = Seq(amplicon)
        kept.append(record)

    if kept:
        SeqIO.write(kept, str(out_fasta), "fasta")
    with out_fail.open("w") as f:
        f.write("genome\treason\n")
        for rid, reason in failed:
            f.write(f"{rid}\t{reason}\n")

    print(f"[DONE] V4 amplicons -> {out_fasta} ({len(kept)} seqs)")
    print(f"[DONE] Failures -> {out_fail} ({len(failed)} rows)")


if __name__ == "__main__":
    main()

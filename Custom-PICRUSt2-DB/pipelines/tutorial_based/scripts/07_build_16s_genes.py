#!/usr/bin/env python3
"""
Step 7: Build one 16S sequence per genome from single/multi-copy sets.
"""
import argparse
import os
from pathlib import Path

from Bio import SeqIO
from Bio.SeqRecord import SeqRecord


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Build one 16S per genome from clustered + single sets.")
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    clustered_dir = root / "05_clustered" / "barrnap_bacteria_16S_clustered"
    single_dir = root / "04_16s_split" / "barrnap_bacteria_16S_single"
    out_root = root / "06_16s_genes"
    out_root.mkdir(parents=True, exist_ok=True)

    out_fasta = out_root / "bacteria_16S_genes.fasta"

    singles = []

    # clustered multi-copy (choose one centroid per genome)
    if clustered_dir.exists():
        for genome in sorted(clustered_dir.glob("*.fna")):
            records = []
            for record in SeqIO.parse(str(genome), "fasta"):
                this_record = SeqRecord(record.seq, id=genome.stem, description="")
                records.append(this_record)
            if not records:
                continue
            # Choose the longest 16S/SSU copy per genome (more robust than random).
            best = max(records, key=lambda r: len(r.seq))
            singles.append(best)

    # single-copy
    if single_dir.exists():
        for genome in sorted(single_dir.glob("*.fna")):
            for record in SeqIO.parse(str(genome), "fasta"):
                this_record = SeqRecord(record.seq, id=genome.stem, description="")
                singles.append(this_record)

    if not singles:
        raise SystemExit("ERROR: no 16S sequences found to write")

    SeqIO.write(singles, str(out_fasta), "fasta")
    print(f"[DONE] Wrote {out_fasta} ({len(singles)} seqs)")


if __name__ == "__main__":
    main()

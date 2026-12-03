#!/usr/bin/env python3
"""
Step 5: Split barrnap outputs into single/multi 16S sets and count copies.
"""
import argparse
import os
import re
from pathlib import Path

from Bio import SeqIO


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Split barrnap outputs into single/multiple 16S sets and count copies.")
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
    barrnap_dir = root / "03_barrnap" / "barrnap_bacteria"
    if not barrnap_dir.exists():
        raise SystemExit(f"ERROR: missing barrnap dir: {barrnap_dir}")

    out_root = root / "04_16s_split"
    single_dir = out_root / "barrnap_bacteria_16S_single"
    multi_dir = out_root / "barrnap_bacteria_16S_multiple"
    out_root.mkdir(parents=True, exist_ok=True)
    single_dir.mkdir(parents=True, exist_ok=True)
    multi_dir.mkdir(parents=True, exist_ok=True)

    copies_path = out_root / "bacteria_16S_copies.txt"

    # Select for 16S / SSU
    pattern = re.compile(r"(16S|SSU|small subunit)", re.IGNORECASE)
    copies = []
    for f in sorted(barrnap_dir.glob("*.fna")):
        count = 0
        sequences = []
        for record in SeqIO.parse(str(f), "fasta"):
            header = f"{record.id} {record.description}"
            if pattern.search(header):
                sequences.append(record)
                count += 1
        copies.append((f.stem, count))

        if sequences:
            if len(sequences) == 1:
                out_path = single_dir / f.name
            else:
                out_path = multi_dir / f.name
            if not out_path.exists():
                SeqIO.write(sequences, out_path, "fasta")

    with copies_path.open("w") as f:
        for genome, count in copies:
            f.write(f"{genome}\t{count}\n")

    print(f"[DONE] Wrote copies -> {copies_path}")


if __name__ == "__main__":
    main()

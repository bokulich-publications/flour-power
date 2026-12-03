#!/usr/bin/env python3
"""
Step 13: Filter 16S copy counts to genomes included in bac_ref.
"""

import argparse
import os
import re
from pathlib import Path

import pandas as pd
from Bio import SeqIO


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Filter 16S copy count table to included genomes.")
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--ref-dir",
        default="",
        help="Optional bac_ref directory (default: 12_ref/bac_ref).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    copies_file = root / "04_16s_split" / "bacteria_16S_copies.txt"
    ref_dir = Path(args.ref_dir).expanduser().resolve() if args.ref_dir else (root / "12_ref" / "bac_ref")
    fasta_file = ref_dir / "bac_ref.fna"
    out_file = ref_dir.parent / "bacteria_16S_copies.txt"
    ref_map = root / "12d_barrnap" / "reference_map.tsv"
    ref_barrnap_dir = root / "12d_barrnap" / "barrnap_reference"

    if not copies_file.exists():
        raise SystemExit(f"ERROR: missing copies file: {copies_file}")
    if not fasta_file.exists():
        raise SystemExit(f"ERROR: missing ref fasta: {fasta_file}")

    included = [rec.id for rec in SeqIO.parse(str(fasta_file), "fasta")]

    copies = pd.read_csv(copies_file, sep="\t", header=None, names=["assembly", "16S_rRNA_Count"])
    copies = copies[copies["assembly"].isin(included)]
    copies.loc[copies["16S_rRNA_Count"] > 10, "16S_rRNA_Count"] = 10

    # Override counts using reference genomes for non-complete assemblies (if present)
    if ref_map.exists() and ref_barrnap_dir.exists():
        pattern = re.compile(r"(16S|SSU|small subunit)", re.IGNORECASE)
        ref = pd.read_csv(ref_map, sep="\t")
        for _, row in ref.iterrows():
            selected = Path(str(row.get("selected_genome", ""))).stem
            ref_fna = ref_barrnap_dir / f"{selected}.fna"
            if not ref_fna.exists():
                continue
            count = 0
            for record in SeqIO.parse(str(ref_fna), "fasta"):
                header = f"{record.id} {record.description}"
                if pattern.search(header):
                    count += 1
            if count > 0:
                copies.loc[copies["assembly"] == selected, "16S_rRNA_Count"] = min(count, 10)

    out_file.parent.mkdir(parents=True, exist_ok=True)
    copies.to_csv(out_file, sep="\t", index=False)

    print(f"[DONE] Wrote filtered copies -> {out_file}")


if __name__ == "__main__":
    main()

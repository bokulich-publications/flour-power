#!/usr/bin/env python3
"""
Step 11a: Prepare aligned FASTA and PHYLIP for tree building.
"""

import argparse
import os
from pathlib import Path

from Bio import AlignIO
from Bio.Align import MultipleSeqAlignment


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Convert aligned FASTA to PHYLIP for RAxML-NG.")
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--input-fasta",
        default="",
        help="Optional aligned FASTA input (default: 10_tiebreaker/bacteria_16S_centroids_ssu_align_best.fna).",
    )
    ap.add_argument(
        "--selected-list",
        default="",
        help="Optional selected genomes list to filter alignment (basenames or stems).",
    )
    ap.add_argument(
        "--out-dir",
        default="",
        help="Optional output directory (default: 11_tree).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    in_fasta = Path(args.input_fasta).expanduser().resolve() if args.input_fasta else (root / "10_tiebreaker" / "bacteria_16S_centroids_ssu_align_best.fna")
    if not in_fasta.exists():
        raise SystemExit(f"ERROR: missing input fasta: {in_fasta}")

    out_root = Path(args.out_dir).expanduser().resolve() if args.out_dir else (root / "11_tree")
    out_root.mkdir(parents=True, exist_ok=True)

    out_phy = out_root / "bacteria_16S_aligned.phy"
    out_fasta = out_root / "bacteria_16S_aligned.fna"

    aln = AlignIO.read(str(in_fasta), "fasta")
    if args.selected_list:
        selected_ids = set()
        for line in Path(args.selected_list).read_text().splitlines():
            if not line.strip():
                continue
            name = Path(line.strip()).name
            selected_ids.add(Path(name).stem)
            selected_ids.add(name.replace(".fna", ""))
        kept = [rec for rec in aln if rec.id in selected_ids]
        aln = MultipleSeqAlignment(kept)
    AlignIO.write(aln, str(out_phy), "phylip-relaxed")
    AlignIO.write(aln, str(out_fasta), "fasta")

    print(f"[DONE] Wrote PHYLIP -> {out_phy}")
    print(f"[DONE] Wrote FASTA  -> {out_fasta}")


if __name__ == "__main__":
    main()

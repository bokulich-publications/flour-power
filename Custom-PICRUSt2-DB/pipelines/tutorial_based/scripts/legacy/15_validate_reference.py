#!/usr/bin/env python3
"""
Step 15: Validate tree/FASTA consistency and summarize V4 collapse.
"""

import argparse
import os
from pathlib import Path
from collections import Counter

from Bio import Phylo, SeqIO


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Validate reference files and summarize V4 collapse.")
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
    out_root = root / "15_validation"
    out_root.mkdir(parents=True, exist_ok=True)

    fasta = root / "12_ref" / "bac_ref" / "bac_ref.fna"
    tree = root / "12_ref" / "bac_ref" / "bac_ref.tre"
    v4 = root / "09_v4" / "bacteria_V4_amplicons.fasta"
    selected = root / "10_tiebreaker" / "10_selected_genomes.txt"

    report_path = out_root / "validation_summary.txt"

    if not fasta.exists() or not tree.exists():
        raise SystemExit("ERROR: missing bac_ref.fna or bac_ref.tre")

    msa_ids = {rec.id for rec in SeqIO.parse(str(fasta), "fasta")}
    t = Phylo.read(str(tree), "newick")
    tip_ids = {c.name for c in t.get_terminals() if c.name}

    missing_in_msa = sorted(tip_ids - msa_ids)
    missing_in_tree = sorted(msa_ids - tip_ids)

    v4_summary = "V4 amplicon file not found."
    if v4.exists() and selected.exists():
        v4_seqs = {rec.id: str(rec.seq) for rec in SeqIO.parse(str(v4), "fasta")}
        selected_ids = [line.strip() for line in selected.read_text().splitlines() if line.strip()]
        v4_selected = [v4_seqs.get(Path(x).stem, "") for x in selected_ids if Path(x).stem in v4_seqs]
        counts = Counter(v4_selected)
        dupes = sum(1 for v in counts.values() if v > 1)
        v4_summary = (
            f"Selected genomes: {len(selected_ids)}\n"
            f"V4 sequences available: {len(v4_selected)}\n"
            f"Unique V4 sequences: {len(counts)}\n"
            f"Duplicate V4 groups: {dupes}\n"
        )

    with report_path.open("w") as f:
        f.write("Tree/FASTA consistency\n")
        f.write(f"MSA headers: {len(msa_ids)}\n")
        f.write(f"Tree tips: {len(tip_ids)}\n")
        f.write(f"Tips not in MSA: {len(missing_in_msa)}\n")
        f.write(f"MSA not in tree: {len(missing_in_tree)}\n")
        if missing_in_msa:
            f.write(f"Example tips not in MSA: {missing_in_msa[:10]}\n")
        if missing_in_tree:
            f.write(f"Example MSA not in tree: {missing_in_tree[:10]}\n")
        f.write("\nV4 summary\n")
        f.write(v4_summary)

    print(f"[DONE] Validation report -> {report_path}")


if __name__ == "__main__":
    main()

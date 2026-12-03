#!/usr/bin/env python3
"""
Step 3: Filter non-reference genomes using CheckM summary table.
"""
import argparse
import os
from pathlib import Path
from typing import List

import pandas as pd


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(
        description="Filter non-reference genomes using CheckM (completeness/contamination)."
    )
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--min-completeness",
        type=float,
        default=90.0,
        help="Minimum completeness (default: 90).",
    )
    ap.add_argument(
        "--max-contamination",
        type=float,
        default=10.0,
        help="Maximum contamination (default: 10).",
    )
    ap.add_argument(
        "--checkm-table",
        default="",
        help="Path to CheckM summary table (tsv).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    pipeline_root = Path(args.pipeline_root).expanduser().resolve()
    filt_root = pipeline_root / "01_filter"
    meta_path = filt_root / "filtered_metadata.tsv"
    genomes_dir = filt_root / "genomes"

    if not meta_path.exists():
        raise SystemExit(f"ERROR: missing filtered metadata: {meta_path}")

    if args.checkm_table:
        checkm_path = Path(args.checkm_table).expanduser().resolve()
    else:
        checkm_path = pipeline_root / "02_checkm" / "checkm_summary.tsv"

    if not checkm_path.exists():
        raise SystemExit(f"ERROR: missing CheckM table: {checkm_path}")

    meta = pd.read_csv(meta_path, sep="\t")
    checkm = pd.read_csv(checkm_path, sep="\t")

    # Expect columns: Genome, Completeness, Contamination
    if "Genome" not in checkm.columns:
        raise SystemExit("ERROR: CheckM table must include column 'Genome'")
    if "Completeness" not in checkm.columns or "Contamination" not in checkm.columns:
        raise SystemExit("ERROR: CheckM table must include 'Completeness' and 'Contamination'")

    # Normalize genome IDs to match FASTA basenames if necessary
    checkm["genome_base"] = checkm["Genome"].astype(str).map(lambda x: Path(x).name)

    # Identify non-reference genomes by RefSeq category
    ref_col = "RefSeq_category" if "RefSeq_category" in meta.columns else None
    if ref_col is None:
        # If unknown, treat all as non-reference
        meta["_is_reference"] = False
    else:
        meta["_is_reference"] = meta[ref_col].astype(str).str.contains("reference", case=False, na=False)

    # Only QC filter non-reference genomes
    nonref = meta[~meta["_is_reference"]].copy()
    if nonref.empty:
        print("[INFO] No non-reference genomes found. Skipping CheckM filter.")
        return

    nonref["genome_base"] = nonref["OutputFna"].astype(str).map(lambda x: Path(x).name)

    merged = nonref.merge(checkm, how="left", on="genome_base")
    if merged["Completeness"].isna().any():
        missing = merged[merged["Completeness"].isna()]["genome_base"].tolist()
        raise SystemExit(f"ERROR: Missing CheckM results for {len(missing)} genomes (e.g., {missing[:5]})")

    keep_nonref = merged[
        (merged["Completeness"] >= args.min_completeness)
        & (merged["Contamination"] <= args.max_contamination)
    ]

    # Combine kept non-reference with all reference genomes
    ref = meta[meta["_is_reference"]].copy()
    kept = pd.concat([ref, keep_nonref[meta.columns]], ignore_index=True)

    out_root = pipeline_root / "02_checkm"
    out_root.mkdir(parents=True, exist_ok=True)
    out_meta = out_root / "checkm_filtered_metadata.tsv"
    out_list = out_root / "checkm_filtered_genomes.txt"

    kept.to_csv(out_meta, sep="\t", index=False)
    kept["OutputFna"].to_csv(out_list, index=False, header=False)

    # materialize genomes directory
    out_genomes = out_root / "genomes"
    out_genomes.mkdir(parents=True, exist_ok=True)
    for _, row in kept.iterrows():
        src = Path(row["OutputFna"])
        if not src.exists():
            continue
        dest = out_genomes / src.name
        if dest.exists():
            continue
        dest.symlink_to(src)

    print(f"[INFO] CheckM filter kept: {kept.shape[0]} genomes")
    print(f"[INFO] Wrote metadata -> {out_meta}")
    print(f"[INFO] Wrote manifest -> {out_list}")
    print(f"[INFO] Materialized genomes -> {out_genomes}")


if __name__ == "__main__":
    main()

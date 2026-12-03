#!/usr/bin/env python3
"""
Step 0: Prefilter species list to avoid downloading low-signal genomes.
"""
import argparse
import os
from pathlib import Path
from typing import Optional

import pandas as pd


def guess_sep(path: Path) -> Optional[str]:
    if path.suffix in {".tsv", ".tab"}:
        return "\t"
    if path.suffix in {".csv"}:
        return ","
    return None


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(
        description="Prefilter species list by metrics (>=1%) before NCBI download."
    )
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--species-file",
        default="",
        help="Path to full_species_list.tsv (default: <project-root>/config/full_species_list.tsv).",
    )
    ap.add_argument(
        "--threshold",
        type=float,
        default=0.01,
        help="Threshold for any metric (default: 0.01).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    pipeline_root = Path(args.pipeline_root).expanduser().resolve()
    project_root = pipeline_root.parent.parent

    species_path = Path(args.species_file).expanduser().resolve() if args.species_file else (project_root / "config" / "full_species_list.tsv")
    if not species_path.exists():
        raise SystemExit(f"ERROR: species file not found: {species_path}")

    sep = guess_sep(species_path)
    df = pd.read_csv(species_path, sep=sep)

    required = ["s_name", "mean", "median", "prevalence", "total", "max"]
    missing = [c for c in required if c not in df.columns]
    if missing:
        raise SystemExit(f"ERROR: species file missing columns: {missing}")

    for col in required[1:]:
        df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0.0)

    keep = df[(df[required[1:]] >= args.threshold).any(axis=1)].copy()

    out_root = pipeline_root / "00_inputs"
    out_root.mkdir(parents=True, exist_ok=True)
    out_list = out_root / "species_list.prefiltered.txt"

    keep["s_name"].to_csv(out_list, index=False, header=False)
    print(f"[INFO] Kept species: {keep.shape[0]}")
    print(f"[INFO] Wrote prefiltered list -> {out_list}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Drop failing KO/EC columns from trait tables.
"""

from __future__ import annotations

import argparse
from pathlib import Path

import pandas as pd


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Drop failing KO/EC traits from ref tables.")
    ap.add_argument("--ref-dir", required=True, help="Reference dir containing ko_counts.tsv/ec_counts.tsv.")
    ap.add_argument("--fail-list", required=True, help="Path to failing traits list (one id per line).")
    ap.add_argument(
        "--out-dir",
        default=None,
        help="Output directory (default: same as --ref-dir).",
    )
    ap.add_argument(
        "--suffix",
        default=".filtered",
        help="Suffix for output files when not overwriting (default: .filtered).",
    )
    ap.add_argument(
        "--overwrite",
        action="store_true",
        help="Overwrite ko_counts.tsv/ec_counts.tsv in --out-dir.",
    )
    return ap.parse_args()


def read_fail_list(path: Path) -> set[str]:
    items: set[str] = set()
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line:
            continue
        if line.lower().startswith("failing cols"):
            continue
        items.add(line)
    return items


def drop_columns(in_path: Path, out_path: Path, fail_cols: set[str]) -> tuple[int, int]:
    df = pd.read_csv(in_path, sep="\t")
    cols_before = df.shape[1] - 1
    drop = [c for c in df.columns if c in fail_cols]
    if drop:
        df = df.drop(columns=drop)
    df.to_csv(out_path, sep="\t", index=False)
    cols_after = df.shape[1] - 1
    return cols_before, cols_after


def main() -> None:
    args = parse_args()
    ref_dir = Path(args.ref_dir)
    fail_list = Path(args.fail_list)
    out_dir = Path(args.out_dir) if args.out_dir else ref_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    fail_cols = read_fail_list(fail_list)
    if not fail_cols:
        raise SystemExit("ERROR: fail list is empty.")

    ko_in = ref_dir / "ko_counts.tsv"
    ec_in = ref_dir / "ec_counts.tsv"
    if not ko_in.exists() or not ec_in.exists():
        raise SystemExit("ERROR: ko_counts.tsv or ec_counts.tsv not found in ref dir.")

    if args.overwrite:
        ko_out = out_dir / "ko_counts.tsv"
        ec_out = out_dir / "ec_counts.tsv"
    else:
        ko_out = out_dir / f"ko_counts{args.suffix}.tsv"
        ec_out = out_dir / f"ec_counts{args.suffix}.tsv"

    ko_before, ko_after = drop_columns(ko_in, ko_out, fail_cols)
    ec_before, ec_after = drop_columns(ec_in, ec_out, fail_cols)

    print(f"[DONE] KO: {ko_before} -> {ko_after} columns (out: {ko_out})")
    print(f"[DONE] EC: {ec_before} -> {ec_after} columns (out: {ec_out})")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Step 14b: Build KO/EC trait tables from eggNOG annotations.
"""

import argparse
import os
import re
from pathlib import Path
import shutil

import pandas as pd

KO_RE = re.compile(r"\bK\d{5}\b")
EC_RE = re.compile(r"\b(?:\d+\.){3}\d+\b")


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Build trait tables from emapper annotations.")
    ap.add_argument("--emapper-dir", required=True, help="Directory with *.emapper.annotations files.")
    ap.add_argument("--out-ko", required=True, help="Output KO table (tsv).")
    ap.add_argument("--out-ec", required=True, help="Output EC table (tsv).")
    ap.add_argument("--out-qc", required=True, help="Output QC summary (tsv).")
    ap.add_argument(
        "--bac-ref-dir",
        default="",
        help="Optional bac_ref directory; if set (or inferred), copy KO/EC outputs there.",
    )
    ap.add_argument(
        "--selected-list",
        help="Optional selected genomes list; if set, filter to these basenames (or stems).",
    )
    ap.add_argument(
        "--tree",
        help="Optional Newick tree; if set, filter KO/EC/QC to genomes present in tree tips.",
    )
    ap.add_argument(
        "--filter-on-tree",
        action="store_true",
        help="Apply tree-tip filtering using --tree (optional).",
    )
    return ap.parse_args()


def parse_file(path: Path):
    ko_counts = {}
    ec_counts = {}
    gene_count = 0

    with path.open("r", errors="replace") as f:
        for line in f:
            if not line.strip() or line.startswith("#"):
                continue
            gene_count += 1

            for ko in KO_RE.findall(line):
                ko_counts[ko] = ko_counts.get(ko, 0) + 1
            for ec in EC_RE.findall(line):
                ec_counts[ec] = ec_counts.get(ec, 0) + 1

    return gene_count, ko_counts, ec_counts


def main() -> None:
    args = parse_args()
    in_dir = Path(args.emapper_dir).expanduser().resolve()
    out_ko = Path(args.out_ko).expanduser().resolve()
    out_ec = Path(args.out_ec).expanduser().resolve()
    out_qc = Path(args.out_qc).expanduser().resolve()
    bac_ref_dir = Path(args.bac_ref_dir).expanduser().resolve() if args.bac_ref_dir else None
    selected_list = Path(args.selected_list).expanduser().resolve() if args.selected_list else None
    tree_path = Path(args.tree).expanduser().resolve() if args.tree else None
    filter_on_tree = bool(args.filter_on_tree)
    if filter_on_tree and tree_path is None:
        raise SystemExit("ERROR: --filter-on-tree requires --tree.")

    out_ko.parent.mkdir(parents=True, exist_ok=True)
    out_ec.parent.mkdir(parents=True, exist_ok=True)
    out_qc.parent.mkdir(parents=True, exist_ok=True)

    rows_ko = []
    rows_ec = []
    qc = []

    files = sorted(in_dir.glob("*.emapper.annotations"))
    if not files:
        raise SystemExit(f"ERROR: No annotation files found in {in_dir}")

    selected_ids = None
    if selected_list:
        selected_ids = set()
        for line in selected_list.read_text().splitlines():
            if not line.strip():
                continue
            name = Path(line.strip()).name
            selected_ids.add(name.replace(".emapper.annotations", ""))
            selected_ids.add(Path(name).stem)

    for f in files:
        genome = f.name.replace(".emapper.annotations", "")
        if selected_ids is not None:
            if genome not in selected_ids and Path(genome).stem not in selected_ids:
                continue
        genes, kos, ecs = parse_file(f)

        qc.append(
            {
                "Genome": genome,
                "Genes": genes,
                "Unique_KOs": len(kos),
                "KO_hits": sum(kos.values()),
                "Unique_ECs": len(ecs),
                "EC_hits": sum(ecs.values()),
            }
        )

        rowk = {"assembly": genome}
        rowk.update(kos)
        rows_ko.append(rowk)

        rowe = {"assembly": genome}
        rowe.update(ecs)
        rows_ec.append(rowe)

    ko_df = pd.DataFrame(rows_ko).fillna(0).set_index("assembly")
    ec_df = pd.DataFrame(rows_ec).fillna(0).set_index("assembly")

    if tree_path and filter_on_tree:
        tree_text = tree_path.read_text().strip()
        tree_ids = set(re.findall(r"([^\(\),:]+):", tree_text))
        if not tree_ids:
            raise SystemExit(f"ERROR: No tip labels found in tree: {tree_path}")

        ko_before = set(ko_df.index)
        ec_before = set(ec_df.index)
        qc_before = {row["Genome"] for row in qc}

        ko_df = ko_df.loc[ko_df.index.intersection(tree_ids)]
        ec_df = ec_df.loc[ec_df.index.intersection(tree_ids)]
        qc_df = pd.DataFrame(qc).set_index("Genome")
        qc_df = qc_df.loc[qc_df.index.intersection(tree_ids)].reset_index()

        dropped = sorted((ko_before | ec_before | qc_before) - tree_ids)
        dropped_path = out_qc.parent / "traits_dropped_not_in_tree.txt"
        dropped_path.write_text("\n".join(dropped) + ("\n" if dropped else ""))
    else:
        qc_df = pd.DataFrame(qc)

    if ko_df.shape[1] > 0:
        ko_df = ko_df.astype(int)
        zero_cols = [c for c in ko_df.columns if (ko_df[c] == 0).all()]
        if zero_cols:
            ko_df = ko_df.drop(columns=zero_cols)
        const_cols = [c for c in ko_df.columns if ko_df[c].nunique(dropna=False) == 1]
        if const_cols:
            ko_df = ko_df.drop(columns=const_cols)
        ko_df = ko_df.rename(columns={c: f"ko:{c}" for c in ko_df.columns})
        ko_df = ko_df.reindex(sorted(ko_df.columns), axis=1)
    if ec_df.shape[1] > 0:
        ec_df = ec_df.astype(int)
        zero_cols = [c for c in ec_df.columns if (ec_df[c] == 0).all()]
        if zero_cols:
            ec_df = ec_df.drop(columns=zero_cols)
        const_cols = [c for c in ec_df.columns if ec_df[c].nunique(dropna=False) == 1]
        if const_cols:
            ec_df = ec_df.drop(columns=const_cols)
        ec_df = ec_df.rename(columns={c: f"ec:{c}" for c in ec_df.columns})
        ec_df = ec_df.reindex(sorted(ec_df.columns), axis=1)

    ko_df.to_csv(out_ko, sep="\t")
    ec_df.to_csv(out_ec, sep="\t")

    qc_df = qc_df.sort_values("Genome")
    qc_df.to_csv(out_qc, sep="\t", index=False)

    # Optionally copy into bac_ref for downstream steps.
    if bac_ref_dir is None:
        pipeline_root = Path(os.environ.get("PIPELINE_ROOT", "")).expanduser().resolve() if os.environ.get("PIPELINE_ROOT") else None
        if pipeline_root:
            bac_ref_dir = pipeline_root / "12_ref" / "bac_ref"
        elif out_ko.parent.name == "15_traits":
            bac_ref_dir = out_ko.parent.parent / "12_ref" / "bac_ref"

    if bac_ref_dir:
        bac_ref_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(out_ko, bac_ref_dir / "ko_counts.tsv")
        shutil.copy2(out_ec, bac_ref_dir / "ec_counts.tsv")
        print(f"Copied KO/EC tables to {bac_ref_dir}")

    print(f"Wrote KO table: {out_ko}  (genomes={ko_df.shape[0]}, KOs={ko_df.shape[1]})")
    print(f"Wrote EC table: {out_ec}  (genomes={ec_df.shape[0]}, ECs={ec_df.shape[1]})")
    print(f"Wrote QC:       {out_qc}")


if __name__ == "__main__":
    main()

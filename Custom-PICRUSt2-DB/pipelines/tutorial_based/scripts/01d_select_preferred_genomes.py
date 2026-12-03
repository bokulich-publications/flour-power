#!/usr/bin/env python3
"""
Step 01d: Select preferred genomes (sourdough preferred) after CheckM filtering,
then apply manual overrides, and write selected genomes to a new directory.
"""
import argparse
import os
import re
from pathlib import Path
from typing import Dict, Tuple

import pandas as pd


def norm_name(s: str) -> str:
    return " ".join(str(s).strip().lower().replace("_", " ").split())


def parse_manual_filename(path: Path) -> Tuple[str, str]:
    stem = path.stem
    if "__" in stem:
        species, acc = stem.split("__", 1)
        return species, acc
    return stem, ""


def assembly_rank(level: str) -> int:
    order = {"Complete Genome": 4, "Chromosome": 3, "Scaffold": 2, "Contig": 1}
    return order.get(str(level), 0)


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Select preferred genomes and apply manual overrides.")
    ap.add_argument("--pipeline-root", default=os.environ.get("PIPELINE_ROOT", ""))
    ap.add_argument(
        "--metadata",
        default="",
        help="Input metadata TSV (default: 01c_checkm/checkm_filtered_metadata.tsv).",
    )
    ap.add_argument(
        "--sourdough-csv",
        default="",
        help="Sourdough best-hits CSV (default: 00_inputs/sourdough/ncbi_sourdough_best_hits.csv).",
    )
    ap.add_argument(
        "--manual-dir",
        default="",
        help="Manual genomes dir (default: 00_inputs/manual_genomes).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    meta_path = Path(args.metadata).expanduser().resolve() if args.metadata else (root / "01c_checkm" / "checkm_filtered_metadata.tsv")

    if args.sourdough_csv:
        sourdough_csv = Path(args.sourdough_csv).expanduser().resolve()
    else:
        env_sd = os.environ.get("TUTORIAL_SOURDOUGH_DIR", "").strip()
        if env_sd:
            sourdough_csv = Path(env_sd).expanduser().resolve() / "ncbi_sourdough_best_hits.csv"
        else:
            sourdough_csv = root / "00_inputs" / "sourdough" / "ncbi_sourdough_best_hits.csv"
        if not sourdough_csv.exists():
            alt_sd = root / "01b_output" / "ncbi_sourdough_best_hits.csv"
            if alt_sd.exists():
                sourdough_csv = alt_sd
    manual_dir = Path(args.manual_dir).expanduser().resolve() if args.manual_dir else (root / "00_inputs" / "manual_genomes")

    if not meta_path.exists():
        raise SystemExit(f"ERROR: missing metadata file: {meta_path}")

    meta = pd.read_csv(meta_path, sep="\t")
    if "QuerySpecies" not in meta.columns:
        meta["QuerySpecies"] = meta.get("Organism", "")
    meta["QuerySpecies_norm"] = meta["QuerySpecies"].astype(str).map(norm_name)
    meta["Accession"] = meta.get("AssemblyAccession", meta.get("Accession", "")).astype(str)
    if "SourceBranch" not in meta.columns:
        meta["SourceBranch"] = "ncbi"

    # sourdough map
    sd_map_acc = {}
    sd_map_sp = {}
    if sourdough_csv.exists():
        sd = pd.read_csv(sourdough_csv)
        if "assembly_accession" in sd.columns:
            sd["Accession"] = sd["assembly_accession"].astype(str)
        if "organism" in sd.columns:
            sd["QuerySpecies_norm"] = sd["organism"].astype(str).map(norm_name)
        sd_map_acc = {row["Accession"]: row for _, row in sd.iterrows() if row.get("Accession")}
        sd_map_sp = {row["QuerySpecies_norm"]: row for _, row in sd.iterrows() if row.get("QuerySpecies_norm")}

    selected_rows = []
    for sp, group in meta.groupby("QuerySpecies_norm", dropna=False):
        preferred = None
        group = group.copy()
        group["_rank"] = group.get("AssemblyLevel", "").map(assembly_rank)

        group["is_sourdough"] = (
            (group["SourceBranch"].astype(str) == "sourdough") |
            group["Accession"].astype(str).isin(sd_map_acc.keys())
        )
        if group["is_sourdough"].any():
            preferred = group.sort_values(["is_sourdough", "_rank"], ascending=False).iloc[0]
        elif sp in sd_map_sp:
            preferred = group.sort_values("_rank", ascending=False).iloc[0]
        else:
            preferred = group.sort_values("_rank", ascending=False).iloc[0]

        preferred = preferred.copy()
        preferred["PreferredSourdough"] = bool(preferred.get("is_sourdough", False))
        selected_rows.append(preferred)

    selected = pd.DataFrame(selected_rows).copy()

    # Manual override (highest priority)
    if manual_dir.exists():
        manual_files = sorted(manual_dir.glob("*.fna"))
        accession_map: Dict[str, Path] = {}
        species_map: Dict[str, Path] = {}
        for f in manual_files:
            species, acc = parse_manual_filename(f)
            if acc:
                accession_map[acc] = f
            species_map[norm_name(species)] = f

        for idx, row in selected.iterrows():
            acc = str(row.get("Accession", ""))
            sp = str(row.get("QuerySpecies_norm", ""))
            chosen = None
            match_type = ""
            if acc in accession_map:
                chosen = accession_map[acc]
                match_type = "accession"
            elif sp in species_map:
                chosen = species_map[sp]
                match_type = "species"
            if chosen:
                selected.at[idx, "ManualOverride"] = True
                selected.at[idx, "ManualPath"] = str(chosen)
                selected.at[idx, "ManualMatchType"] = match_type
                selected.at[idx, "OutputFna"] = str(chosen)

    out_root = root / "01d_selected"
    out_root.mkdir(parents=True, exist_ok=True)
    out_meta = out_root / "selected_metadata.tsv"
    out_list = out_root / "selected_genomes.txt"
    out_genomes = out_root / "genomes"
    out_genomes.mkdir(parents=True, exist_ok=True)

    selected.to_csv(out_meta, sep="\t", index=False)
    selected["OutputFna"].to_csv(out_list, index=False, header=False)

    for _, row in selected.iterrows():
        src = Path(str(row.get("OutputFna", "")))
        if src.exists():
            dest = out_genomes / src.name
            if not dest.exists():
                dest.symlink_to(src)

    print(f"[DONE] Selected genomes: {selected.shape[0]}")
    print(f"[DONE] Metadata -> {out_meta}")


if __name__ == "__main__":
    main()

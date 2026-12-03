#!/usr/bin/env python3
"""
Step 01c: Filter downloaded genomes using CheckM values from metadata,
and run CheckM for genomes missing values.
"""
import argparse
import os
import subprocess
from pathlib import Path
from typing import Dict, Tuple

import pandas as pd


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="CheckM filter for downloaded genomes.")
    ap.add_argument("--pipeline-root", default=os.environ.get("PIPELINE_ROOT", ""))
    ap.add_argument("--metadata", default="", help="Metadata TSV (default: ncbi_download_metadata.tsv).")
    ap.add_argument("--sourdough-csv", default="", help="Sourdough best-hits CSV to merge (optional).")
    ap.add_argument("--min-completeness", type=float, default=90.0)
    ap.add_argument("--max-contamination", type=float, default=5.0)
    ap.add_argument("--threads", type=int, default=int(os.environ.get("THREADS", 4)))
    return ap.parse_args()


def run_checkm(genomes_dir: Path, out_dir: Path, threads: int) -> Path:
    out_dir.mkdir(parents=True, exist_ok=True)
    checkm_out = out_dir / "checkm_out"
    checkm_sum = out_dir / "checkm_summary.new.tsv"
    subprocess.check_call([
        "checkm", "lineage_wf", "-x", "fna", "-t", str(threads), str(genomes_dir), str(checkm_out)
    ])
    subprocess.check_call([
        "checkm", "qa", "-o", "2", str(checkm_out / "lineage.ms"), str(checkm_out)], stdout=checkm_sum.open("w"))
    return checkm_sum


def parse_checkm_summary(path: Path) -> Dict[str, Tuple[float, float]]:
    """Parse CheckM QA output (supports space-aligned or tab-delimited)."""
    results: Dict[str, Tuple[float, float]] = {}
    if not path.exists():
        return results

    header_seen = False
    for line in path.read_text().splitlines():
        if not line.strip():
            continue
        if line.startswith("["):
            continue
        if line.startswith("-") and not header_seen:
            continue
        if line.strip().startswith("Bin Id"):
            header_seen = True
            continue
        if line.startswith("-"):
            continue

        # Split on 2+ spaces to handle aligned output
        parts = [p for p in line.strip().split("  ") if p]
        if len(parts) < 7:
            # Try tab split
            parts = line.strip().split("\t")
        if len(parts) < 7:
            continue

        genome = parts[0].strip()
        try:
            comp = float(parts[5])
            cont = float(parts[6])
        except ValueError:
            continue

        genome_base = Path(genome).name
        results[genome_base] = (comp, cont)
        if genome_base.endswith(".fna"):
            results[genome_base[:-4]] = (comp, cont)
    return results


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    meta_path = Path(args.metadata).expanduser().resolve() if args.metadata else (root / "00_inputs" / "metadata" / "ncbi_download_metadata.tsv")
    env_genomes = os.environ.get("TUTORIAL_NCBI_GENOMES_DIR", "").strip()
    genomes_dir = Path(env_genomes).expanduser() if env_genomes else (root / "00_inputs" / "ncbi_genomes")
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

    if not meta_path.exists():
        raise SystemExit(f"ERROR: missing metadata file: {meta_path}")
    if not genomes_dir.exists():
        raise SystemExit(f"ERROR: missing genomes dir: {genomes_dir}")

    meta = pd.read_csv(meta_path, sep="\t")
    meta["SourceBranch"] = meta.get("SourceBranch", "ncbi")
    if "OutputFna" not in meta.columns:
        meta["OutputFna"] = pd.NA
    meta["OutputFna"] = meta["OutputFna"].astype(str)
    meta = meta[meta["OutputFna"].str.len() > 0].copy()

    if sourdough_csv.exists():
        sd = pd.read_csv(sourdough_csv)
        if "assembly_accession" in sd.columns:
            sd["AssemblyAccession"] = sd["assembly_accession"].astype(str)
        if "assembly_level" in sd.columns:
            sd["AssemblyLevel"] = sd["assembly_level"].astype(str)
        if "organism" in sd.columns:
            sd["Organism"] = sd["organism"].astype(str)
        if "query_taxon" in sd.columns:
            sd["QuerySpecies"] = sd["query_taxon"].astype(str)
        if "output_fna" in sd.columns:
            sd["OutputFna"] = sd["output_fna"].astype(str)
        sd["SourceBranch"] = "sourdough"

        keep_cols = [
            "AssemblyAccession",
            "AssemblyLevel",
            "Organism",
            "QuerySpecies",
            "OutputFna",
            "checkm_completeness",
            "checkm_contamination",
            "SourceBranch",
        ]
        missing_cols = [c for c in keep_cols if c not in sd.columns]
        for col in missing_cols:
            sd[col] = pd.NA
        sd = sd[keep_cols]

        if "OutputFna" in sd.columns:
            sd = sd[sd["OutputFna"].astype(str).str.len() > 0]

        if not sd.empty:
            meta = pd.concat([meta, sd], ignore_index=True)

    for col in ["checkm_completeness", "checkm_contamination"]:
        if col not in meta.columns:
            meta[col] = pd.NA
        meta[col] = pd.to_numeric(meta[col], errors="coerce")

    # Apply existing CheckM summary (if present) to avoid re-running
    out_root = root / "01c_checkm"
    out_root.mkdir(parents=True, exist_ok=True)
    existing_sum = out_root / "checkm_summary.tsv"
    cm_existing = parse_checkm_summary(existing_sum)
    if cm_existing:
        for idx, row in meta.iterrows():
            base = Path(str(row.get("OutputFna", ""))).name
            base_noext = base[:-4] if base.endswith(".fna") else base
            key = base if base in cm_existing else base_noext
            if key in cm_existing:
                comp, cont = cm_existing[key]
                meta.at[idx, "checkm_completeness"] = comp
                meta.at[idx, "checkm_contamination"] = cont

    # Identify genomes missing checkm values (skip complete genomes)
    missing = meta[meta["checkm_completeness"].isna() | meta["checkm_contamination"].isna()].copy()
    if "AssemblyLevel" in missing.columns:
        missing = missing[missing["AssemblyLevel"].astype(str).str.lower() != "complete genome"]

    if not missing.empty:
        tmp_dir = root / "01c_checkm" / "missing_genomes"
        tmp_dir.mkdir(parents=True, exist_ok=True)
        # symlink missing genomes
        for _, row in missing.iterrows():
            src = Path(str(row.get("OutputFna", "")))
            if src.exists():
                dest = tmp_dir / src.name
                if not dest.exists():
                    dest.symlink_to(src)
        if any(tmp_dir.glob("*.fna")):
            checkm_sum_new = run_checkm(tmp_dir, root / "01c_checkm", args.threads)
            cm_new = parse_checkm_summary(checkm_sum_new)
            if cm_new:
                for idx, row in meta.iterrows():
                    base = Path(str(row.get("OutputFna", ""))).name
                    base_noext = base[:-4] if base.endswith(".fna") else base
                    key = base if base in cm_new else base_noext
                    if key in cm_new:
                        comp, cont = cm_new[key]
                        meta.at[idx, "checkm_completeness"] = comp
                        meta.at[idx, "checkm_contamination"] = cont

            # Merge new summary into the persistent file (do not overwrite)
            if cm_new:
                merged = dict(cm_existing)
                merged.update(cm_new)
                with existing_sum.open("w") as f:
                    f.write("Genome\tCompleteness\tContamination\n")
                    for genome_base, (comp, cont) in merged.items():
                        f.write(f"{genome_base}\t{comp}\t{cont}\n")

    # Apply hard filter
    keep = meta[
        (meta["checkm_completeness"] >= args.min_completeness) &
        (meta["checkm_contamination"] <= args.max_contamination)
    ].copy()

    out_root = root / "01c_checkm"
    out_root.mkdir(parents=True, exist_ok=True)
    out_meta = out_root / "checkm_filtered_metadata.tsv"
    out_list = out_root / "checkm_filtered_genomes.txt"
    out_genomes = out_root / "genomes"
    out_genomes.mkdir(parents=True, exist_ok=True)

    keep.to_csv(out_meta, sep="\t", index=False)
    keep["OutputFna"].to_csv(out_list, index=False, header=False)

    for _, row in keep.iterrows():
        src = Path(str(row.get("OutputFna", "")))
        if src.exists():
            dest = out_genomes / src.name
            if not dest.exists():
                dest.symlink_to(src)

    print(f"[DONE] CheckM-filtered genomes: {keep.shape[0]}")
    print(f"[DONE] Metadata -> {out_meta}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""
Step 12b: For non-complete genomes in the final selection, run barrnap on a
reference genome (same species) from the general NCBI downloads.
Outputs a mapping file and barrnap results for reference genomes.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
from pathlib import Path
from typing import Dict, List, Optional

import pandas as pd


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Run barrnap on reference genomes for non-complete assemblies.")
    ap.add_argument("--pipeline-root", default=os.environ.get("PIPELINE_ROOT", ""))
    ap.add_argument("--threads", type=int, default=int(os.environ.get("THREADS", 4)))
    return ap.parse_args()


def extract_accession(name: str) -> Optional[str]:
    m = re.search(r"(GCA_\d+\.\d+|GCF_\d+\.\d+)", name)
    return m.group(1) if m else None


def pick_reference_genome(species: str, ncbi_dir: Path) -> Optional[Path]:
    matches = sorted(ncbi_dir.glob(f"{species}__*.fna"))
    return matches[0] if matches else None


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    env_genomes = os.environ.get("TUTORIAL_NCBI_GENOMES_DIR", "").strip()
    ncbi_dir = Path(env_genomes).expanduser() if env_genomes else (root / "00_inputs" / "ncbi_genomes")

    selected_meta = root / "01d_selected" / "selected_metadata.tsv"
    selected_genomes = root / "10_tiebreaker" / "10_selected_genomes.txt"

    if not selected_meta.exists():
        raise SystemExit(f"ERROR: missing metadata file: {selected_meta}")
    if not selected_genomes.exists():
        raise SystemExit(f"ERROR: missing selected genomes list: {selected_genomes}")
    if not ncbi_dir.exists():
        raise SystemExit(f"ERROR: missing NCBI genomes dir: {ncbi_dir}")

    meta = pd.read_csv(selected_meta, sep="\t")
    meta["Accession"] = meta.get("AssemblyAccession", meta.get("Accession", "")).astype(str)
    meta["AssemblyLevel"] = meta.get("AssemblyLevel", "")

    selected_list = [Path(p.strip()) for p in selected_genomes.read_text().splitlines() if p.strip()]
    targets: List[Dict[str, str]] = []

    for p in selected_list:
        acc = extract_accession(p.name)
        if not acc:
            continue
        row = meta[meta["Accession"] == acc]
        if row.empty:
            continue
        assembly_level = str(row.iloc[0].get("AssemblyLevel", ""))
        if assembly_level.lower() == "complete genome":
            continue
        species = p.stem.split("__", 1)[0]
        targets.append({"selected_genome": str(p), "accession": acc, "species": species})

    out_root = root / "12d_barrnap"
    out_barrnap = out_root / "barrnap_reference"
    out_root.mkdir(parents=True, exist_ok=True)
    out_barrnap.mkdir(parents=True, exist_ok=True)
    map_path = out_root / "reference_map.tsv"

    rows = []
    for t in targets:
        ref = pick_reference_genome(t["species"], ncbi_dir)
        if not ref:
            continue
        out_fna = out_barrnap / f"{Path(t['selected_genome']).stem}.fna"
        if not out_fna.exists():
            subprocess.check_call(
                ["barrnap", "-q", "-k", "bac", str(ref), "--outseq", str(out_fna), "--threads", str(args.threads)],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
        rows.append(
            {
                "selected_genome": t["selected_genome"],
                "reference_genome": str(ref),
                "reference_accession": extract_accession(ref.name) or "",
                "reason": "non_complete_assembly",
            }
        )

    if rows:
        pd.DataFrame(rows).to_csv(map_path, sep="\t", index=False)
        print(f"[DONE] Wrote reference map -> {map_path}")
        print(f"[DONE] Barrnap outputs -> {out_barrnap}")
    else:
        print("[INFO] No non-complete genomes found for reference barrnap")


if __name__ == "__main__":
    main()

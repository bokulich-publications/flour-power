#!/usr/bin/env python3
"""
Step 10b: Select one representative per identical 16S cluster,
then apply V4 tie-breaker to collapse identical V4 sequences.
"""

import argparse
import os
from pathlib import Path
from typing import Dict, List, Tuple

import pandas as pd
from Bio import SeqIO


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Select best genomes per 16S cluster with V4 tie-breaker.")
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--prevalence-file",
        default="",
        help="Path to full_species_list.tsv (default: <project-root>/config/full_species_list.tsv).",
    )
    ap.add_argument("--w-prevalence", type=float, default=0.5)
    ap.add_argument("--w-mean", type=float, default=0.4)
    ap.add_argument("--w-median", type=float, default=0.0)
    ap.add_argument("--w-total", type=float, default=0.1)
    return ap.parse_args()


def norm_name(s: str) -> str:
    return " ".join(str(s).strip().lower().replace("_", " ").split())


def safe_name(x: str) -> str:
    out = []
    for c in str(x).strip():
        if c.isalnum() or c in "._-":
            out.append(c)
        else:
            out.append("_")
    return "".join(out)


def load_uc_clusters(uc_path: Path) -> Dict[str, List[str]]:
    clusters: Dict[str, List[str]] = {}
    with uc_path.open() as f:
        for line in f:
            if not line.strip() or line.startswith("#"):
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 10:
                continue
            rec_type = parts[0]
            query = parts[8]
            target = parts[9]
            if rec_type == "S":
                clusters.setdefault(query, []).append(query)
            elif rec_type == "H":
                clusters.setdefault(target, []).append(query)
    return clusters


def assembly_score(meta_row: pd.Series) -> Tuple[int, int, int]:
    level_score = {
        "Complete Genome": 4,
        "Chromosome": 3,
        "Scaffold": 2,
        "Contig": 1,
    }.get(str(meta_row.get("AssemblyLevel", "")), 0)
    refseq = str(meta_row.get("RefSeq_category", "")).lower()
    ref_score = 2 if "reference" in refseq else 1 if "representative" in refseq else 0
    ann = str(meta_row.get("AnnotationStatus", ""))
    ann_score = 1 if ann else 0
    return (level_score, ref_score, ann_score)


def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    project_root = root.parent.parent

    uc_path = root / "07_centroids" / "bacteria_16S_clusters.uc"
    align_fasta = root / "08_align" / "bacteria_16S_centroids_ssu_align.fna"
    v4_fasta = root / "09_v4" / "bacteria_V4_amplicons.fasta"

    if not uc_path.exists():
        raise SystemExit(f"ERROR: missing UC file: {uc_path}")
    if not align_fasta.exists():
        raise SystemExit(f"ERROR: missing alignment fasta: {align_fasta}")

    meta_path = root / "01d_selected" / "selected_metadata.tsv"
    if not meta_path.exists():
        meta_path = root / "01c_checkm" / "checkm_filtered_metadata.tsv"
    if not meta_path.exists():
        meta_path = root / "00_inputs" / "metadata" / "ncbi_download_metadata.tsv"

    prev_path = Path(args.prevalence_file).expanduser().resolve() if args.prevalence_file else (project_root / "config" / "full_species_list.tsv")
    if not prev_path.exists():
        raise SystemExit(f"ERROR: prevalence file not found: {prev_path}")

    prev = pd.read_csv(prev_path, sep="\t")
    required = ["s_name", "mean", "median", "prevalence", "total", "max"]
    missing = [c for c in required if c not in prev.columns]
    if missing:
        raise SystemExit(f"ERROR: prevalence file missing columns: {missing}")

    for col in required[1:]:
        prev[col] = pd.to_numeric(prev[col], errors="coerce").fillna(0.0)
    prev["s_name_norm"] = prev["s_name"].astype(str).map(norm_name)

    meta = pd.read_csv(meta_path, sep="\t")

    if "QuerySpecies" not in meta.columns:
        meta["QuerySpecies"] = meta.get("Organism", meta.get("SpeciesName", "")).astype(str)

    # Ensure OutputFna exists; try to infer if missing
    if "OutputFna" not in meta.columns:
        meta["OutputFna"] = ""

    meta["OutputFna"] = meta["OutputFna"].fillna("").astype(str)
    missing = meta["OutputFna"].str.len() == 0
    if missing.any():
        candidate_dirs = [
            root / "01d_selected" / "genomes",
            root / "01c_checkm" / "genomes",
            root / "00_inputs" / "ncbi_genomes",
            root / "00_inputs" / "sourdough" / "genomes",
        ]
        for idx, row in meta[missing].iterrows():
            acc = str(row.get("AssemblyAccession", row.get("Accession", ""))).strip()
            sp = str(row.get("QuerySpecies", "")).strip()
            if not acc or not sp:
                continue
            fname = f"{safe_name(sp)}__{acc}.fna"
            found = ""
            for d in candidate_dirs:
                candidate = d / fname
                if candidate.exists():
                    found = str(candidate)
                    break
            if found:
                meta.at[idx, "OutputFna"] = found

    if (meta["OutputFna"].str.len() == 0).any():
        raise SystemExit("ERROR: OutputFna missing for one or more rows; check metadata or genome paths.")

    meta["genome_base"] = meta["OutputFna"].astype(str).map(lambda p: Path(p).name)
    meta["genome_stem"] = meta["genome_base"].map(lambda p: Path(p).stem)
    meta["query_species_norm"] = meta.get("QuerySpecies", "").astype(str).map(norm_name)

    merged = meta.merge(prev, how="left", left_on="query_species_norm", right_on="s_name_norm")

    def score_row(r: pd.Series) -> float:
        return (
            args.w_prevalence * float(r.get("prevalence", 0.0))
            + args.w_mean * float(r.get("mean", 0.0))
            + args.w_median * float(r.get("median", 0.0))
            + args.w_total * float(r.get("total", 0.0))
        )

    merged["weighted_score"] = merged.apply(score_row, axis=1)

    clusters = load_uc_clusters(uc_path)

    # Read alignment records
    align_records = {rec.id: rec for rec in SeqIO.parse(str(align_fasta), "fasta")}

    # Optional V4 sequences
    v4_map: Dict[str, str] = {}
    if v4_fasta.exists():
        for rec in SeqIO.parse(str(v4_fasta), "fasta"):
            v4_map[rec.id] = str(rec.seq)

    # Load fallback mapping (selected genome -> fallback genome)
    fallback_map: Dict[str, str] = {}
    fallback_log = root / "03_barrnap" / "fallback_used.tsv"
    if fallback_log.exists():
        with fallback_log.open() as f:
            for line in f:
                if not line.strip() or line.startswith("selected_genome"):
                    continue
                selected, fallback, _reason = line.rstrip("\n").split("\t", 2)
                fallback_map[Path(selected).name] = Path(fallback).name

    selected = {}
    for centroid, members in clusters.items():
        # members are genome ids (alignment ids)
        rows = []
        for m in members:
            row = merged[merged["genome_stem"] == m].head(1)
            if not row.empty:
                rows.append(row.iloc[0])
        if not rows:
            continue

        # pick by weighted score
        rows_sorted = sorted(rows, key=lambda r: (r["weighted_score"], assembly_score(r)), reverse=True)
        selected[centroid] = rows_sorted[0]["genome_base"]

    # V4 tie-breaker: collapse identical V4 sequences (if available)
    pre_v4_keep = set(selected.values())
    if v4_map:
        v4_groups: Dict[str, List[str]] = {}
        for _, genome_base in selected.items():
            stem = Path(genome_base).stem
            if stem in v4_map:
                v4_groups.setdefault(v4_map[stem], []).append(genome_base)

        final_keep = set()
        for _, genome_bases in v4_groups.items():
            if len(genome_bases) == 1:
                final_keep.add(genome_bases[0])
                continue
            rows = merged[merged["genome_base"].isin(genome_bases)]
            if rows.empty:
                continue
            rows_sorted = sorted(rows.to_dict("records"), key=lambda r: (r["weighted_score"], assembly_score(pd.Series(r))), reverse=True)
            final_keep.add(rows_sorted[0]["genome_base"])
    else:
        final_keep = set(selected.values())

    out_root = root / "10_tiebreaker"
    out_root.mkdir(parents=True, exist_ok=True)

    out_fasta = out_root / "bacteria_16S_centroids_ssu_align_best.fna"
    out_list = out_root / "10_selected_genomes.txt"
    out_removed = out_root / "v4_tiebreaker_removed.txt"

    # Apply fallback replacement to selected genomes
    replaced_keep = []
    for gb in sorted(final_keep):
        replaced_keep.append(fallback_map.get(gb, gb))
    final_keep = set(replaced_keep)

    # Write filtered alignment (rename IDs to fallback where needed)
    keep_stems = {Path(x).stem for x in final_keep}
    seen_ids = set()
    kept_records = []
    for rec in SeqIO.parse(str(align_fasta), "fasta"):
        rec_stem = rec.id
        mapped_base = fallback_map.get(f"{rec_stem}.fna")
        mapped_stem = Path(mapped_base).stem if mapped_base else rec_stem
        if mapped_stem in keep_stems and mapped_stem not in seen_ids:
            rec.id = mapped_stem
            rec.description = ""
            kept_records.append(rec)
            seen_ids.add(mapped_stem)
    if kept_records:
        SeqIO.write(kept_records, str(out_fasta), "fasta")

    with out_list.open("w") as f:
        for gb in sorted(final_keep):
            f.write(f"{gb}\n")

    removed = sorted(pre_v4_keep - final_keep)
    with out_removed.open("w") as f:
        for gb in removed:
            f.write(f"{gb}\n")

    print(f"[DONE] Selected genomes -> {out_list} ({len(final_keep)} kept)")
    print(f"[DONE] Wrote best alignment -> {out_fasta}")
    print(f"[DONE] V4 tiebreaker removed -> {out_removed} ({len(removed)} removed)")


if __name__ == "__main__":
    main()

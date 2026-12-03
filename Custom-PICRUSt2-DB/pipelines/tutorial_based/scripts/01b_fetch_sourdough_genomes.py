#!/usr/bin/env python3
"""
Phase A2 (optional): Fetch sourdough-associated genomes using NCBI Assembly + BioSample metadata.
This branch is separate from the main tutorial pipeline and uses an independent taxa list.
"""
import argparse
import csv
import json
import os
import time
import zipfile
from pathlib import Path
from typing import Dict, List, Tuple

from ncbi_utils import (
    search_assembly_uids_all,
    fetch_assembly_summaries,
    get_biosample_attrs,
    source_matches,
    datasets_summary,
    extract_checkm,
    datasets_download,
    fetch_biosample_xml_text,
    biosample_xml_to_text,
)

PRIMARY_KEYWORDS = ["sourdough", "bakery", "levain"]
FALLBACK_KEYWORDS = ["fermentation", "flour", "kimchi", "beer", "starter", "dough"]
EXTENDED_KEYWORDS = [
    "bread",
    "grain",
    "cereal",
    "malt",
    "brew",
    "kefir",
    "kombucha",
    "fermented",
    "ferment",
    "starter culture",
    "probiotic",
]

ASSEMBLY_PREF = ["Complete Genome", "Chromosome", "Scaffold", "Contig"]


def rank_assembly(row: Dict[str, str]) -> Tuple[int, int, float, float, int]:
    comp = float(row.get("checkm_completeness") or 0.0)
    cont = float(row.get("checkm_contamination") or 100.0)
    is_primary = 1 if row.get("matched_primary") else 0
    level = row.get("assembly_level", "")
    level_score = {v: len(ASSEMBLY_PREF) - i for i, v in enumerate(ASSEMBLY_PREF)}.get(level, 0)
    contigs = row.get("contig_count")
    contig_score = -(int(contigs) if contigs is not None else 10**9)
    # Prefer sourdough hits first, then assembly level, then completeness,
    # then contamination, then fewer contigs
    return (is_primary, level_score, comp, -cont, contig_score)


def safe_name(x: str) -> str:
    return "".join([c if c.isalnum() or c in "._-" else "_" for c in x.strip()])


def extract_genomic_fna(zip_path: Path, out_dir: Path, organism: str, accession: str) -> str:
    out_dir.mkdir(parents=True, exist_ok=True)
    out_fna = out_dir / f"{safe_name(organism)}__{accession}.fna"
    if out_fna.exists():
        return str(out_fna)

    with zipfile.ZipFile(zip_path, "r") as zf:
        candidates = [n for n in zf.namelist() if n.endswith("_genomic.fna")]
        if not candidates:
            return ""
        with zf.open(candidates[0]) as src, out_fna.open("wb") as dst:
            dst.write(src.read())
    return str(out_fna)


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Fetch sourdough-associated genomes via NCBI.")
    ap.add_argument(
        "--taxa-list",
        default="pipelines/tutorial_based/00_inputs/species_list.prefiltered.txt",
        help="Taxa list file (one per line).",
    )
    ap.add_argument(
        "--outdir",
        default=os.environ.get("TUTORIAL_SOURDOUGH_DIR", "pipelines/tutorial_based/00_inputs/sourdough"),
        help="Output directory.",
    )
    ap.add_argument(
        "--meta-outdir",
        default="pipelines/tutorial_based/01b_output",
        help="Directory for metadata outputs (CSV/cache).",
    )
    ap.add_argument("--taxon-chunk-size", type=int, default=25, help="Process taxa in chunks of this size.")
    ap.add_argument("--taxon-chunk-index", type=int, default=1, help="1-based chunk index to run.")
    ap.add_argument("--rescan", action="store_true", help="Rescan taxa even if marked complete.")
    ap.add_argument("--max-matches", type=int, default=30, help="Stop after this many matches per taxon (0 = no limit).")
    ap.add_argument("--sleep", type=float, default=0.3)
    ap.add_argument("--mag-completeness", type=float, default=90.0)
    ap.add_argument("--mag-contamination", type=float, default=5.0)
    ap.add_argument("--max-contigs", type=int, default=500, help="Max contigs allowed (if available).")
    ap.add_argument("--keywords", default="", help="Comma-separated keyword list override.")
    ap.add_argument(
        "--debug-accessions",
        default="",
        help="Comma-separated list of accessions to trace (prints skip reasons).",
    )
    return ap.parse_args()


def main() -> None:
    args = parse_args()
    out_root = Path(args.outdir).expanduser().resolve()
    out_root.mkdir(parents=True, exist_ok=True)
    meta_root = Path(args.meta_outdir).expanduser().resolve()
    meta_root.mkdir(parents=True, exist_ok=True)

    all_csv = meta_root / "ncbi_sourdough_genomes.csv"
    best_csv = meta_root / "ncbi_sourdough_best_hits.csv"

    taxa = [l.strip() for l in Path(args.taxa_list).read_text().splitlines() if l.strip()]
    if not taxa:
        raise SystemExit("ERROR: taxa list is empty")
    if args.taxon_chunk_size:
        start = (args.taxon_chunk_index - 1) * args.taxon_chunk_size
        end = start + args.taxon_chunk_size
        taxa = taxa[start:end]

    if args.keywords:
        keywords = [k.strip().lower() for k in args.keywords.split(",") if k.strip()]
        primary_keywords = keywords
        fallback_keywords = []
    else:
        primary_keywords = PRIMARY_KEYWORDS
        fallback_keywords = FALLBACK_KEYWORDS + EXTENDED_KEYWORDS

    biosample_cache: Dict[str, Dict[str, str]] = {}
    biosample_cache_path = out_root / "biosample_cache.json"
    scanned_taxa_path = meta_root / "scanned_taxa.jsonl"
    rows: List[Dict[str, str]] = []
    best_rows: List[Dict[str, str]] = []
    completed_taxa: set[str] = set()
    downloaded_accessions: set[str] = set()
    debug_accessions: set[str] = set()
    if args.debug_accessions:
        debug_accessions = {a.strip() for a in args.debug_accessions.split(",") if a.strip()}

    if all_csv.exists():
        try:
            with all_csv.open(newline="") as f:
                reader = csv.DictReader(f)
                for r in reader:
                    rows.append(r)
        except Exception:
            pass

    if best_csv.exists():
        try:
            with best_csv.open(newline="") as f:
                reader = csv.DictReader(f)
                for r in reader:
                    best_rows.append(r)
                    acc = r.get("assembly_accession")
                    if acc:
                        downloaded_accessions.add(acc)
        except Exception:
            pass

    if biosample_cache_path.exists():
        try:
            biosample_cache = json.loads(biosample_cache_path.read_text())
        except Exception:
            biosample_cache = {}

    scanned_taxa: set[str] = set()
    if scanned_taxa_path.exists():
        try:
            for line in scanned_taxa_path.read_text().splitlines():
                line = line.strip()
                if line:
                    scanned_taxa.add(line)
        except Exception:
            scanned_taxa = set()

    existing_pairs = {
        (r.get("query_taxon", ""), r.get("assembly_accession", "")) for r in rows
    }

    def count_for_taxon(taxon: str) -> int:
        return sum(1 for r in rows if r.get("query_taxon") == taxon)

    downloads_dir = out_root / "downloads"
    downloads_dir.mkdir(parents=True, exist_ok=True)

    for taxon in taxa:
        if not args.rescan and taxon in scanned_taxa:
            time.sleep(args.sleep)
            continue
        if args.max_matches and count_for_taxon(taxon) >= args.max_matches:
            time.sleep(args.sleep)
            continue

        uids = search_assembly_uids_all(taxon)
        summaries = fetch_assembly_summaries(uids)
        summary_accessions = {s.get("AssemblyAccession", "") for s in summaries if s.get("AssemblyAccession")}
        if debug_accessions:
            missing_debug = sorted(a for a in debug_accessions if a not in summary_accessions)
            if missing_debug:
                print(f"[DEBUG] Not in assembly summaries for {taxon}: {', '.join(missing_debug)}")

        candidates = []
        primary_hits = []
        debug_reasons: Dict[str, List[str]] = {a: [] for a in debug_accessions}
        for s in summaries:
            acc = s.get("AssemblyAccession", "")
            biosample = s.get("BioSampleAccn", "")
            if not biosample:
                if acc in debug_reasons:
                    debug_reasons[acc].append("no_biosample")
                continue

            if biosample not in biosample_cache:
                biosample_cache[biosample] = get_biosample_attrs(biosample)
            attrs = biosample_cache[biosample]

            matched_primary, found_primary = source_matches(attrs, primary_keywords)
            matched_any, found_any = source_matches(attrs, primary_keywords + fallback_keywords)
            if not matched_any:
                xml_text = attrs.get("_xml_text", "")
                if not xml_text:
                    xml = fetch_biosample_xml_text(biosample, sleep=args.sleep)
                    xml_text = biosample_xml_to_text(xml)
                    if xml_text:
                        attrs["_xml_text"] = xml_text

                if xml_text:
                    lower = xml_text.lower()
                    found_any = [k for k in (primary_keywords + fallback_keywords) if k in lower]
                    matched_any = bool(found_any)
                    found_primary = [k for k in primary_keywords if k in lower]
                    matched_primary = bool(found_primary)
            if not matched_any:
                if acc in debug_reasons:
                    debug_reasons[acc].append("no_keyword_match")
                continue

            ds = datasets_summary(acc)
            assembly_type, comp, cont = extract_checkm(ds)
            asm_level = s.get("AssemblyLevel", "") or ds.get("assembly_info", {}).get("assembly_level", "")
            asm_stats = ds.get("assembly_stats", {}) or {}
            contig_count = asm_stats.get("number_of_contigs")

            row = {
                "query_taxon": taxon,
                "organism": s.get("Organism", ""),
                "assembly_accession": acc,
                "assembly_level": asm_level,
                "assembly_type": assembly_type,
                "contig_count": contig_count,
                "biosample": biosample,
                "bioproject": s.get("BioProjectAccn", ""),
                "isolation_source": attrs.get("isolation_source", ""),
                "checkm_completeness": comp,
                "checkm_contamination": cont,
                "matched_keywords": ";".join(found_any),
                "matched_primary": bool(matched_primary),
            }
            candidates.append(row)
            if matched_primary:
                primary_hits.append(row)


        # Prefer sourdough-specific (primary) hits if any exist
        candidates_all = candidates
        if primary_hits:
            candidates = primary_hits
            if debug_accessions:
                primary_accs = {r.get("assembly_accession") for r in primary_hits}
                all_accs = {r.get("assembly_accession") for r in candidates_all}
                for acc in sorted(debug_accessions):
                    if acc in all_accs and acc not in primary_accs:
                        debug_reasons[acc].append("dropped_non_primary")

        if not candidates:
            time.sleep(args.sleep)
            continue

        # Select best by sourdough first, then assembly level, then CheckM, then contigs
        eligible = []
        for r in candidates:
            contigs = r.get("contig_count")
            if contigs is not None and int(contigs) > args.max_contigs:
                continue
            eligible.append(r)

        if not eligible:
            if debug_accessions:
                for acc in sorted(debug_accessions):
                    if acc in debug_reasons and debug_reasons[acc]:
                        print(f"[DEBUG] {acc} skipped: {', '.join(sorted(set(debug_reasons[acc])))}")
            time.sleep(args.sleep)
            continue

        candidates_sorted = sorted(eligible, key=rank_assembly, reverse=True)
        best = candidates_sorted[0]
        acc = best["assembly_accession"]

        # Download best assembly
        out_zip = downloads_dir / f"{acc}.zip"
        if acc in downloaded_accessions and out_zip.exists():
            best["download_path"] = str(out_zip)
        else:
            # datasets CLI: genome includes the FASTA; keep only FASTA to reduce size
            datasets_download(acc, include=["genome"], outpath=str(out_zip))
            best["download_path"] = str(out_zip)
            downloaded_accessions.add(acc)

        best["output_fna"] = extract_genomic_fna(
            out_zip,
            out_root / "genomes",
            best.get("organism", "unknown"),
            acc,
        )

        for r in candidates_sorted:
            key = (r.get("query_taxon", ""), r.get("assembly_accession", ""))
            if key in existing_pairs:
                continue
            rows.append(r)
            existing_pairs.add(key)

        # Ensure only one best row per taxon (latest best replaces previous)
        best_rows = [r for r in best_rows if r.get("query_taxon") != taxon]
        best_rows.append(best)

        # Write CSVs after each taxon to allow resume after failures
        if rows:
            with all_csv.open("w", newline="") as f:
                writer = csv.DictWriter(f, fieldnames=rows[0].keys())
                writer.writeheader()
                writer.writerows(rows)
        if best_rows:
            with best_csv.open("w", newline="") as f:
                writer = csv.DictWriter(f, fieldnames=best_rows[0].keys())
                writer.writeheader()
                writer.writerows(best_rows)
        # Persist biosample cache to avoid re-fetching XML across runs
        try:
            biosample_cache_path.write_text(json.dumps(biosample_cache, indent=2))
        except Exception:
            pass
        try:
            with scanned_taxa_path.open("a") as f:
                if taxon not in scanned_taxa:
                    f.write(f"{taxon}\n")
                    scanned_taxa.add(taxon)
        except Exception:
            pass

        time.sleep(args.sleep)

    print(f"[DONE] Wrote {all_csv}")
    print(f"[DONE] Wrote {best_csv}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
import argparse
import gzip
import io
import json
import os
import re
import time
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import pandas as pd
import requests

BASE = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"

EMAIL = os.environ.get("NCBI_EMAIL")
if not EMAIL:
    raise SystemExit(
        "ERROR: NCBI_EMAIL environment variable is not set.\n"
        "       This is required for NCBI API access.\n"
        "       Set it: export NCBI_EMAIL='your.email@example.com'"
    )

API_KEY = os.environ.get("NCBI_API_KEY", None)

session = requests.Session()


def safe_name(x: str) -> str:
    """Make a filesystem-safe name, keep dots/underscores/dashes."""
    return re.sub(r"[^A-Za-z0-9._-]+", "_", x.strip())


def _get(url: str, params: Optional[dict] = None, retries: int = 3, timeout: int = 30) -> str:
    params = dict(params or {})
    params["email"] = EMAIL
    if API_KEY:
        params["api_key"] = API_KEY

    last_err = None
    for _ in range(retries):
        try:
            r = session.get(url, params=params, timeout=timeout)
            r.raise_for_status()
            return r.text
        except Exception as e:
            last_err = e
            time.sleep(1.0)
    raise last_err


def esearch_assembly_ids(species: str, retmax: int = 200) -> List[str]:
    term = f'"{species}"[Organism]'
    xml = _get(BASE + "esearch.fcgi", {"db": "assembly", "term": term, "retmax": retmax})
    return re.findall(r"<Id>(\d+)</Id>", xml)


def esummary_assembly(ids: List[str]) -> List[Dict[str, str]]:
    if not ids:
        return []

    xml = _get(BASE + "esummary.fcgi", {"db": "assembly", "id": ",".join(ids)})
    blocks = re.findall(r"<DocumentSummary.*?</DocumentSummary>", xml, re.S)

    def grab(tag: str, block: str) -> str:
        m = re.search(rf"<{tag}>(.*?)</{tag}>", block, re.S)
        return m.group(1).strip() if m else ""

    out: List[Dict[str, str]] = []
    for b in blocks:
        out.append(
            {
                "AssemblyAccession": grab("AssemblyAccession", b),
                "AssemblyLevel": grab("AssemblyLevel", b),
                "RefSeq_category": grab("RefSeq_category", b),
                "FtpPath_RefSeq": grab("FtpPath_RefSeq", b),
                "FtpPath_GenBank": grab("FtpPath_GenBank", b),
                "SpeciesName": grab("SpeciesName", b),
                "Organism": grab("Organism", b),
            }
        )
    return out


def score(a: Dict[str, str]) -> Tuple[int, int, int]:
    """Prefer RefSeq FTP, higher assembly level, then ref/rep category."""
    level_score = {"Complete Genome": 4, "Chromosome": 3, "Scaffold": 2, "Contig": 1}.get(a.get("AssemblyLevel", ""), 0)
    has_refseq = 1 if a.get("FtpPath_RefSeq") else 0
    cat = (a.get("RefSeq_category") or "").lower()
    cat_score = 2 if "reference" in cat else 1 if "representative" in cat else 0
    return (has_refseq, level_score, cat_score)


def download_genomic_fna(ftp: str, out_fna: Path, timeout: int = 120) -> bool:
    """Download *_genomic.fna.gz from FTP path and write decompressed .fna."""
    if not ftp:
        return False

    base = ftp.rstrip("/").split("/")[-1]
    url = f"{ftp}/{base}_genomic.fna.gz".replace("ftp://", "https://")

    r = session.get(url, timeout=timeout)
    if r.status_code != 200:
        return False

    with gzip.GzipFile(fileobj=io.BytesIO(r.content)) as gz:
        out_fna.write_bytes(gz.read())
    return True


def load_species_list(path: Path) -> List[str]:
    lines = []
    with path.open() as f:
        for l in f:
            l = l.strip()
            if not l:
                continue
            if l.startswith("#"):
                continue
            lines.append(l)
    return lines


def main() -> None:
    ap = argparse.ArgumentParser(description="Download best NCBI assembly genomes for a species list into custom PICRUSt2 folder structure.")
    ap.add_argument("--project-root", default=os.environ.get("PROJECT_ROOT", ""), help="Path to custom-picrust2-db root (default: $PROJECT_ROOT).")
    ap.add_argument("--species-list", default="", help="Path to species_list.txt (default: <project-root>/config/species_list.txt).")
    ap.add_argument("--retmax", type=int, default=200, help="NCBI esearch retmax.")
    ap.add_argument("--sleep", type=float, default=0.5, help="Sleep between species queries (seconds).")
    ap.add_argument("--overwrite", action="store_true", help="Overwrite existing .fna files.")
    args = ap.parse_args()

    if not args.project_root:
        raise SystemExit("ERROR: --project-root not set and $PROJECT_ROOT is empty.")

    project_root = Path(args.project_root).expanduser().resolve()

    # Folder structure targets
    incoming_dir = project_root / "picrust2_database" / "custom_genomes" / "incoming"
    metadata_dir = project_root / "picrust2_database" / "custom_genomes" / "metadata"
    incoming_dir.mkdir(parents=True, exist_ok=True)
    metadata_dir.mkdir(parents=True, exist_ok=True)

    species_list = Path(args.species_list) if args.species_list else (project_root / "config" / "species_list.txt")
    if not species_list.exists():
        raise SystemExit(f"ERROR: species list not found at: {species_list}")

    species = load_species_list(species_list)
    if not species:
        raise SystemExit(f"ERROR: species list is empty: {species_list}")

    print(f"[INFO] Project root: {project_root}")
    print(f"[INFO] Species list: {species_list} ({len(species)} species)")
    print(f"[INFO] Incoming dir:  {incoming_dir}")
    print(f"[INFO] Metadata dir:  {metadata_dir}")

    meta_rows: List[Dict[str, str]] = []

    for sp in species:
        print(f"\n{sp}")
        ids = esearch_assembly_ids(sp, retmax=args.retmax)
        summaries = esummary_assembly(ids)

        if not summaries:
            print("  no assemblies found")
            meta_rows.append(
                {
                    "QuerySpecies": sp,
                    "Downloaded": False,
                    "Reason": "no_assemblies",
                }
            )
            time.sleep(args.sleep)
            continue

        best = sorted(summaries, key=score, reverse=True)[0]
        ftp = best.get("FtpPath_RefSeq") or best.get("FtpPath_GenBank") or ""
        acc = best.get("AssemblyAccession", "")

        out_fna = incoming_dir / f"{safe_name(sp)}__{acc}.fna"

        if out_fna.exists() and not args.overwrite:
            ok = True
            downloaded_now = False
            print(f"  exists -> {out_fna.name} (skip; use --overwrite to redownload)")
        else:
            ok = download_genomic_fna(ftp, out_fna)
            downloaded_now = True
            print(f"  -> {acc} | {best.get('AssemblyLevel','')} | downloaded={ok}")

        best["QuerySpecies"] = sp
        best["OutputFna"] = str(out_fna)
        best["Downloaded"] = bool(ok)
        best["DownloadedNow"] = bool(downloaded_now and ok)
        best["NCBI_EmailUsed"] = EMAIL
        best["NCBI_ApiKeyUsed"] = bool(API_KEY)
        meta_rows.append(best)

        time.sleep(args.sleep)

    out_csv = metadata_dir / "selected_assemblies_metadata.csv"
    pd.DataFrame(meta_rows).to_csv(out_csv, index=False)
    print(f"\n[DONE] Wrote metadata: {out_csv}")


if __name__ == "__main__":
    main()

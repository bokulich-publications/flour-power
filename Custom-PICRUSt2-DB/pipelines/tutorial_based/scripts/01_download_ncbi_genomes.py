#!/usr/bin/env python3
"""
Step 1: Download NCBI genomes + expanded metadata for tutorial-based pipeline.
"""
import argparse
import gzip
import io
import json
import os
import re
import subprocess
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
                "AssemblyName": grab("AssemblyName", b),
                "InfraspecificName": grab("InfraspecificName", b),
                "SubmitterOrganization": grab("SubmitterOrganization", b),
                "SubmissionDate": grab("SubmissionDate", b),
                "ReleaseDate": grab("ReleaseDate", b),
                "BioSampleAccn": grab("BioSampleAccn", b),
                "BioProjectAccn": grab("BioProjectAccn", b),
                "AnnotationDate": grab("AnnotationDate", b),
                "AnnotationProvider": grab("AnnotationProvider", b),
                "AnnotationMethod": grab("AnnotationMethod", b),
                "AnnotationPipeline": grab("AnnotationPipeline", b),
            }
        )
    return out


def score(a: Dict[str, str]) -> Tuple[int, int, int]:
    """Prefer RefSeq FTP, higher assembly level, then ref/rep category."""
    level_score = {
        "Complete Genome": 4,
        "Chromosome": 3,
        "Scaffold": 2,
        "Contig": 1,
    }.get(a.get("AssemblyLevel", ""), 0)
    has_refseq = 1 if a.get("FtpPath_RefSeq") else 0
    cat = (a.get("RefSeq_category") or "").lower()
    cat_score = 2 if "reference" in cat else 1 if "representative" in cat else 0
    return (has_refseq, level_score, cat_score)


def datasets_summary(accession: str) -> Dict[str, object]:
    """Fetch datasets summary JSON for a single assembly accession."""
    cmd = ["datasets", "summary", "genome", "accession", accession, "--as-json-lines"]
    try:
        out = subprocess.check_output(cmd, text=True)
    except FileNotFoundError:
        return {}
    except subprocess.CalledProcessError:
        return {}

    for line in out.splitlines():
        if line.strip():
            try:
                return json.loads(line)
            except json.JSONDecodeError:
                return {}
    return {}


def extract_datasets_fields(ds: Dict[str, object]) -> Dict[str, object]:
    """Extract useful fields from datasets summary JSON."""
    if not ds:
        return {}

    assembly_info = ds.get("assembly_info", {}) or {}
    annotation_info = ds.get("annotation_info", {}) or {}
    checkm_info = ds.get("checkm_info", {}) or {}
    biosample = assembly_info.get("biosample", {}) or {}

    return {
        "datasets_assembly_level": assembly_info.get("assembly_level", ""),
        "datasets_assembly_type": assembly_info.get("assembly_type", ""),
        "datasets_assembly_status": assembly_info.get("assembly_status", ""),
        "datasets_assembly_name": assembly_info.get("assembly_name", ""),
        "datasets_assembly_method": assembly_info.get("assembly_method", ""),
        "datasets_release_date": assembly_info.get("release_date", ""),
        "datasets_submitter": assembly_info.get("submitter", ""),
        "datasets_biosample": biosample.get("accession", ""),
        "datasets_annotation_pipeline": annotation_info.get("pipeline", ""),
        "datasets_annotation_provider": annotation_info.get("provider", ""),
        "datasets_annotation_method": annotation_info.get("method", ""),
        "datasets_annotation_release_date": annotation_info.get("release_date", ""),
        "checkm_completeness": checkm_info.get("completeness"),
        "checkm_contamination": checkm_info.get("contamination"),
        "checkm_version": checkm_info.get("checkm_version", ""),
        "checkm_marker_set": checkm_info.get("checkm_marker_set", ""),
        "checkm_marker_set_rank": checkm_info.get("checkm_marker_set_rank", ""),
    }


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
    lines: List[str] = []
    with path.open() as f:
        first = True
        for l in f:
            l = l.strip()
            if not l:
                continue
            if l.startswith("#"):
                continue
            # If TSV/CSV with header, take first column and skip header row
            if "\t" in l or "," in l:
                parts = l.split("\t") if "\t" in l else l.split(",")
                if first and parts and parts[0].lower() in {"s_name", "species", "organism"}:
                    first = False
                    continue
                lines.append(parts[0])
            else:
                lines.append(l)
            first = False
    return lines


def parse_genus_species(name: str) -> Tuple[str, str]:
    parts = name.split()
    if len(parts) >= 2:
        return parts[0], parts[1]
    if len(parts) == 1:
        return parts[0], ""
    return "", ""


def main() -> None:
    ap = argparse.ArgumentParser(
        description="Download NCBI genomes for tutorial-based PICRUSt2 pipeline and write expanded metadata."
    )
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--species-list",
        default="",
        help="Path to species list (default: <pipeline-root>/00_inputs/species_list.prefiltered.txt).",
    )
    ap.add_argument("--retmax", type=int, default=200, help="NCBI esearch retmax.")
    ap.add_argument("--sleep", type=float, default=0.5, help="Sleep between species queries (seconds).")
    ap.add_argument("--overwrite", action="store_true", help="Overwrite existing .fna files.")
    args = ap.parse_args()

    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    pipeline_root = Path(args.pipeline_root).expanduser().resolve()
    project_root = pipeline_root.parent.parent

    inputs_root = pipeline_root / "00_inputs"
    env_genomes = os.environ.get("TUTORIAL_NCBI_GENOMES_DIR", "").strip()
    genomes_dir = Path(env_genomes).expanduser() if env_genomes else (inputs_root / "ncbi_genomes")
    meta_dir = inputs_root / "metadata"
    genomes_dir.mkdir(parents=True, exist_ok=True)
    meta_dir.mkdir(parents=True, exist_ok=True)

    species_list = Path(args.species_list) if args.species_list else (pipeline_root / "00_inputs" / "species_list.prefiltered.txt")
    if not species_list.exists():
        raise SystemExit(f"ERROR: species list not found at: {species_list}")

    species = load_species_list(species_list)
    if not species:
        raise SystemExit(f"ERROR: species list is empty: {species_list}")

    print(f"[INFO] Pipeline root: {pipeline_root}")
    print(f"[INFO] Species list: {species_list} ({len(species)} species)")
    print(f"[INFO] Genomes dir:  {genomes_dir}")
    print(f"[INFO] Metadata dir: {meta_dir}")

    out_tsv = meta_dir / "ncbi_download_metadata.tsv"
    existing_rows: List[Dict[str, str]] = []
    completed_species: set[str] = set()
    if out_tsv.exists():
        try:
            existing_df = pd.read_csv(out_tsv, sep="\t")
            existing_rows = existing_df.to_dict(orient="records")
            completed_species = set(existing_df.get("QuerySpecies", pd.Series([])).dropna().astype(str))
            print(f"[INFO] Resuming from existing metadata: {out_tsv} ({len(completed_species)} species)")
        except Exception as exc:
            print(f"[WARN] Could not read existing metadata at {out_tsv}: {exc}")

    meta_rows: List[Dict[str, str]] = list(existing_rows)

    for sp in species:
        if sp in completed_species:
            print(f"\n{sp}")
            print("  already in metadata -> skip")
            time.sleep(args.sleep)
            continue
        print(f"\n{sp}")
        ids = esearch_assembly_ids(sp, retmax=args.retmax)
        summaries = esummary_assembly(ids)

        if not summaries:
            print("  no assemblies found")
            meta_rows.append({"QuerySpecies": sp, "Downloaded": False, "Reason": "no_assemblies"})
            time.sleep(args.sleep)
            continue

        best = sorted(summaries, key=score, reverse=True)[0]
        ftp = best.get("FtpPath_RefSeq") or best.get("FtpPath_GenBank") or ""
        acc = best.get("AssemblyAccession", "")

        genus, species_name = parse_genus_species(best.get("Organism", "") or best.get("SpeciesName", ""))

        out_fna = genomes_dir / f"{safe_name(sp)}__{acc}.fna"

        if out_fna.exists() and not args.overwrite:
            ok = True
            downloaded_now = False
            print(f"  exists -> {out_fna.name} (skip; use --overwrite to redownload)")
        else:
            ok = download_genomic_fna(ftp, out_fna)
            downloaded_now = True
            print(f"  -> {acc} | {best.get('AssemblyLevel','')} | downloaded={ok}")

        ds = datasets_summary(acc)
        ds_fields = extract_datasets_fields(ds)
        if ds_fields.get("datasets_assembly_level") and not best.get("AssemblyLevel"):
            best["AssemblyLevel"] = ds_fields["datasets_assembly_level"]

        best["QuerySpecies"] = sp
        best["OutputFna"] = str(out_fna)
        best["Downloaded"] = bool(ok)
        best["DownloadedNow"] = bool(downloaded_now and ok)
        best["NCBI_EmailUsed"] = EMAIL
        best["NCBI_ApiKeyUsed"] = bool(API_KEY)
        best["Genus"] = genus
        best["Species"] = species_name
        best["Accession"] = acc
        best["assembly_type"] = ds_fields.get("datasets_assembly_type", "")
        best["checkm_completeness"] = ds_fields.get("checkm_completeness")
        best["checkm_contamination"] = ds_fields.get("checkm_contamination")
        best.update(ds_fields)

        meta_rows.append(best)
        # Write progress after each species to avoid losing work on timeouts.
        df = pd.DataFrame(meta_rows)
        df.to_csv(out_tsv, sep="\t", index=False)
        completed_species.add(sp)

        time.sleep(args.sleep)

    print(f"\n[INFO] Wrote metadata -> {out_tsv}")


if __name__ == "__main__":
    main()

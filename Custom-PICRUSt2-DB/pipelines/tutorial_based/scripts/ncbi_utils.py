#!/usr/bin/env python3
"""
NCBI utilities for Phase A2 (sourdough-specific genome download).
Note: This is an optional branch separate from the main tutorial pipeline.
"""
import json
import os
import time
import urllib.parse
from typing import Dict, List, Optional, Tuple
from xml.etree import ElementTree as ET

import requests

BASE = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"
EMAIL = os.environ.get("NCBI_EMAIL", "")
API_KEY = os.environ.get("NCBI_API_KEY", "")

session = requests.Session()


def _get(url: str, params: Optional[dict] = None, retries: int = 3, timeout: int = 30) -> str:
    params = dict(params or {})
    if EMAIL:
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


def search_assembly_uids(taxon: str, retmax: int = 500) -> List[str]:
    term = f'"{taxon}"[Organism]'
    xml = _get(BASE + "esearch.fcgi", {"db": "assembly", "term": term, "retmax": retmax})
    return [e.text for e in ET.fromstring(xml).iterfind(".//Id") if e.text]


def search_assembly_uids_all(taxon: str, retmax: int = 500) -> List[str]:
    term = f'"{taxon}"[Organism]'
    start = 0
    uids: List[str] = []
    total = None
    while True:
        xml = _get(
            BASE + "esearch.fcgi",
            {"db": "assembly", "term": term, "retmax": retmax, "retstart": start},
        )
        root = ET.fromstring(xml)
        if total is None:
            count_node = root.find(".//Count")
            if count_node is not None and count_node.text:
                try:
                    total = int(count_node.text)
                except ValueError:
                    total = None
        batch = [e.text for e in root.iterfind(".//Id") if e.text]
        if not batch:
            break
        uids.extend(batch)
        start += retmax
        if total is not None and start >= total:
            break
    return uids


def fetch_assembly_summaries(uids: List[str], chunk_size: int = 200) -> List[dict]:
    if not uids:
        return []
    out: List[dict] = []
    for i in range(0, len(uids), chunk_size):
        chunk = uids[i : i + chunk_size]
        xml = _get(BASE + "esummary.fcgi", {"db": "assembly", "id": ",".join(chunk), "report": "full"})
        root = ET.fromstring(xml)
        for doc in root.iterfind(".//DocumentSummary"):
            item = {child.tag: (child.text or "") for child in doc}

            # robust: grab key fields regardless of nesting depth
            for tag in ["AssemblyAccession", "BioSampleAccn", "BioProjectAccn", "Organism", "AssemblyLevel"]:
                val = doc.findtext(f".//{tag}")
                if val and not item.get(tag):
                    item[tag] = val

            out.append(item)
    return out



def get_biosample_attrs(biosample_acc: str) -> Dict[str, str]:
    if not biosample_acc:
        return {}
    try:
        xml = _get(BASE + "efetch.fcgi", {"db": "biosample", "id": biosample_acc, "retmode": "xml"})
    except Exception:
        return {}
    root = ET.fromstring(xml)
    attrs = {}
    for attr in root.iterfind(".//Attribute"):
        key = attr.get("attribute_name", "") or attr.get("harmonized_name", "")
        if key:
            attrs[key] = (attr.text or "")
    return attrs


def fetch_biosample_xml_text(biosample_acc: str, sleep: float = 0.0) -> str:
    if not biosample_acc:
        return ""
    try:
        xml = _get(BASE + "efetch.fcgi", {"db": "biosample", "id": biosample_acc, "retmode": "xml"})
    except Exception:
        return ""
    if sleep:
        time.sleep(sleep)
    return xml


def biosample_xml_to_text(xml: str) -> str:
    if not xml:
        return ""
    try:
        root = ET.fromstring(xml)
    except Exception:
        return xml
    parts: List[str] = []
    for attr in root.iterfind(".//Attribute"):
        key = attr.get("attribute_name", "") or attr.get("harmonized_name", "")
        val = (attr.text or "").strip()
        if key and val:
            parts.append(f"{key}:{val}")
    # Include a few high-level fields as extra text
    for tag in ["Title", "Organism", "Description", "Comment"]:
        for node in root.iterfind(f".//{tag}"):
            if node.text:
                parts.append(node.text.strip())
    return " ".join(parts)


def source_matches(attrs: Dict[str, str], keywords: List[str]) -> Tuple[bool, List[str]]:
    text = " ".join([f"{k}:{v}" for k, v in attrs.items()]).lower()
    found = [kw for kw in keywords if kw.lower() in text]
    return (len(found) > 0, found)


def datasets_summary(assembly_acc: str) -> dict:
    import subprocess

    cmd = ["datasets", "summary", "genome", "accession", assembly_acc, "--as-json-lines"]
    try:
        out = subprocess.check_output(cmd, text=True)
    except FileNotFoundError:
        raise SystemExit("ERROR: 'datasets' CLI not found. Install NCBI Datasets CLI.")
    except subprocess.CalledProcessError as e:
        raise SystemExit(f"ERROR: datasets summary failed for {assembly_acc}: {e}")

    # datasets returns JSON lines
    for line in out.splitlines():
        if line.strip():
            return json.loads(line)
    return {}


def extract_checkm(report: dict) -> Tuple[str, Optional[float], Optional[float]]:
    assembly_type = ""
    comp = None
    cont = None

    # Datasets JSON can vary by version
    assembly = (
        report.get("assembly", {})
        or report.get("assembly_report", {})
        or report.get("assembly_info", {})
    )
    assembly_type = assembly.get("assembly_type", "") or report.get("assembly_type", "")

    checkm = (
        report.get("checkm", {})
        or report.get("checkm_stats", {})
        or report.get("checkm_metadata", {})
        or report.get("checkm_info", {})
    )
    comp = checkm.get("completeness")
    cont = checkm.get("contamination")

    return assembly_type, comp, cont


def datasets_download(assembly_acc: str, include: List[str], outpath: str) -> str:
    import subprocess

    args = ["datasets", "download", "genome", "accession", assembly_acc, "--include", ",".join(include), "--filename", outpath]
    try:
        subprocess.check_call(args)
    except FileNotFoundError:
        raise SystemExit("ERROR: 'datasets' CLI not found. Install NCBI Datasets CLI.")
    except subprocess.CalledProcessError as e:
        raise SystemExit(f"ERROR: datasets download failed for {assembly_acc}: {e}")
    return outpath

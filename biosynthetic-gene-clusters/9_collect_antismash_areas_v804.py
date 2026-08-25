#!/usr/bin/env python3
from __future__ import annotations

import argparse
import glob
import json
import os
from typing import Any, Dict, List, Optional, Tuple

def find_sample_json(sample_dir: str) -> Optional[str]:
    # Your observed naming: <sample>_contigs_<kingdom>.json
    # Fallback: any *.json in root of sample dir
    cand = sorted(glob.glob(os.path.join(sample_dir, "*.json")))
    return cand[0] if cand else None

def load_json(path: str) -> Dict[str, Any]:
    with open(path, "r") as f:
        return json.load(f)

def extract_areas(payload: Dict[str, Any]) -> List[Dict[str, Any]]:
    records = payload.get("records", [])
    if not isinstance(records, list):
        return []
    out: List[Dict[str, Any]] = []
    for rec in records:
        if not isinstance(rec, dict):
            continue
        rec_id = rec.get("id", "")
        rec_name = rec.get("name", "")
        areas = rec.get("areas", [])
        if not isinstance(areas, list):
            continue
        for a in areas:
            if isinstance(a, dict):
                a["_record_id"] = rec_id
                a["_record_name"] = rec_name
                out.append(a)
    return out

def get_area_span(a: Dict[str, Any]) -> Tuple[str, str]:
    # antiSMASH areas typically carry coordinates; keys differ slightly across releases
    # Try common ones, else blank.
    for k1, k2 in (("start", "end"), ("start_pos", "end_pos"), ("from", "to")):
        if k1 in a and k2 in a:
            return str(a.get(k1, "")), str(a.get(k2, ""))
    # sometimes nested in "location"
    loc = a.get("location")
    if isinstance(loc, dict):
        return str(loc.get("start", "")), str(loc.get("end", ""))
    return "", ""

def get_area_products(a: Dict[str, Any]) -> str:
    # often "products" is a list; sometimes "product"
    v = a.get("products", a.get("product", ""))
    if isinstance(v, list):
        return ",".join(str(x) for x in v)
    if isinstance(v, str):
        return v
    return ""

def known_hit_flag(a: Dict[str, Any]) -> Tuple[int, str]:
    # In antiSMASH, “known” is typically derived from KnownClusterBlast/MIBiG hits.
    # Depending on output settings, this may be recorded in area annotations or per-module results.
    # We search a few likely keys; extend after you inspect one “known” sample.
    for k in ("knownclusterblast", "known_cluster_blast", "mibig", "mibig_hits", "known_hits"):
        v = a.get(k)
        if isinstance(v, list) and len(v) > 0:
            return 1, k
        if isinstance(v, dict) and len(v) > 0:
            return 1, k

    # fallback: scan nested dicts one level deep
    for container_key in ("modules", "annotations", "results", "hits"):
        v = a.get(container_key)
        if isinstance(v, dict):
            for kk, vv in v.items():
                lk = str(kk).lower()
                if "mibig" in lk or "knowncluster" in lk:
                    if isinstance(vv, (list, dict)) and len(vv) > 0:
                        return 1, f"{container_key}.{kk}"

    return 0, ""

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True, help="antiSMASH root dir with per-sample subdirs")
    ap.add_argument("--kingdom", required=True, choices=["bacteria", "fungi"])
    ap.add_argument("--outdir", required=True)
    args = ap.parse_args()

    os.makedirs(args.outdir, exist_ok=True)
    out_samples = os.path.join(args.outdir, f"{args.kingdom}.samples_status.tsv")
    out_areas   = os.path.join(args.outdir, f"{args.kingdom}.areas_long.tsv")

    sample_dirs = sorted([d for d in glob.glob(os.path.join(args.root, "*")) if os.path.isdir(d)])

    with open(out_samples, "w") as fs, open(out_areas, "w") as fa:
        fs.write("\t".join(["kingdom","sample","status","n_areas","has_index_html","json_file","version"]) + "\n")
        fa.write("\t".join([
            "kingdom","sample","record_id","record_name","area_idx",
            "start","end","products","known_hit","known_source","json_file"
        ]) + "\n")

        for sd in sample_dirs:
            sample = os.path.basename(sd)
            idx_html = os.path.join(sd, "index.html")
            has_index = os.path.isfile(idx_html)

            js = find_sample_json(sd)
            if not js or not os.path.isfile(js):
                fs.write("\t".join([args.kingdom, sample, "FAILED", "0", str(int(has_index)), "NA", "NA"]) + "\n")
                continue

            try:
                payload = load_json(js)
                version = str(payload.get("version", "NA"))
                areas = extract_areas(payload)
            except Exception:
                fs.write("\t".join([args.kingdom, sample, "FAILED", "0", str(int(has_index)), js, "NA"]) + "\n")
                continue

            n = len(areas)
            if n == 0:
                fs.write("\t".join([args.kingdom, sample, "NO_REGIONS", "0", str(int(has_index)), js, version]) + "\n")
                continue

            fs.write("\t".join([args.kingdom, sample, "OK", str(n), str(int(has_index)), js, version]) + "\n")

            for i, a in enumerate(areas, start=1):
                start, end = get_area_span(a)
                prod = get_area_products(a)
                known, ksrc = known_hit_flag(a)
                fa.write("\t".join([
                    args.kingdom, sample,
                    str(a.get("_record_id","")), str(a.get("_record_name","")),
                    str(i), start, end, prod,
                    str(known), str(ksrc), js
                ]) + "\n")

if __name__ == "__main__":
    main()
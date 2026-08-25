#!/usr/bin/env python3
from __future__ import annotations

import argparse
import glob
import json
from pathlib import Path
from typing import Dict, Optional, Tuple

def load_taxid_taxon(tsv: Path) -> Dict[str, str]:
    m: Dict[str, str] = {}
    with tsv.open("r") as f:
        _ = f.readline()  # header
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 2:
                continue
            taxid = parts[0].strip()
            taxon = parts[1].strip()
            if taxid:
                m[taxid] = taxon
    return m

def find_kraken_file(kraken_dir: Path, sample: str) -> Optional[Path]:
    # your files look like: SSETHZ-232.output.txt
    pats = [f"{sample}.output.txt", f"{sample}*.output.txt", f"{sample}*.txt", f"{sample}*.out"]
    for pat in pats:
        hits = sorted(kraken_dir.glob(pat))
        if hits:
            return hits[0]
    return None

def parse_kraken_contig_taxids(path: Path) -> Dict[str, str]:
    m: Dict[str, str] = {}
    with path.open("r", errors="replace") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            parts = line.split()  # whitespace split handles tabs/spaces
            if len(parts) < 3 or parts[0] != "C":
                continue
            contig = parts[1]
            taxid = parts[2]
            if taxid != "0":
                m[contig] = taxid
    return m

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--antismash-root", required=True)      # .../antismash_lists/bacteria
    ap.add_argument("--kraken-dir", required=True)          # dir with SSETHZ-*.output.txt
    ap.add_argument("--taxid-taxonomy", required=True)      # taxonomy.tsv (taxid -> taxstring)
    ap.add_argument("--out", required=True)
    ap.add_argument("--json-suffix", default="_contigs_bacteria.json")
    ap.add_argument("--record-field", choices=["id","name"], default="id")
    args = ap.parse_args()

    anti_root = Path(args.antismash_root)
    kraken_dir = Path(args.kraken_dir)
    taxmap = load_taxid_taxon(Path(args.taxid_taxonomy))

    sample_dirs = sorted([p for p in anti_root.glob("*") if p.is_dir()])

    outp = Path(args.out)
    outp.parent.mkdir(parents=True, exist_ok=True)

    with outp.open("w") as out:
        out.write("\t".join(["sample","feature id","taxid","Taxon","kraken_file","json_file"]) + "\n")

        for sd in sample_dirs:
            sample = sd.name
            js = sd / f"{sample}{args.json_suffix}"
            if not js.is_file():
                # fallback: first json file in dir
                cands = list(sd.glob("*.json"))
                if not cands:
                    continue
                js = cands[0]

            kf = find_kraken_file(kraken_dir, sample)
            if not kf:
                continue

            try:
                payload = json.load(open(js))
                records = payload.get("records", [])
            except Exception:
                continue

            contig2taxid = parse_kraken_contig_taxids(kf)

            for r in records:
                if not isinstance(r, dict):
                    continue
                rid = str(r.get(args.record_field, "")).strip()
                if not rid:
                    continue

                taxid = contig2taxid.get(rid)
                if not taxid:
                    continue

                taxon = taxmap.get(taxid, "NA")
                out.write("\t".join([sample, rid, f"taxid_{taxid}", taxon, str(kf), str(js)]) + "\n")

if __name__ == "__main__":
    main()

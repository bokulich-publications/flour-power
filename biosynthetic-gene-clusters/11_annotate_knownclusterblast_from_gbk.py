#!/usr/bin/env python3
from __future__ import annotations

import argparse
import os
import re
from pathlib import Path
from typing import Dict, Tuple, Optional

# region GBK name: <record>.region001.gbk
REGION_GBK_RE = re.compile(r"^(?P<rec>.+)\.region(?P<rno>\d+)\.gbk$")

# locus_tag line inside gbk, e.g. /locus_tag="ctg60_1"
LOCUS_RE = re.compile(r'locus_tag="(?P<tag>[^"]+)"')

# KnownClusterBlast html file: ctg60_3_mibig_hits.html
HTML_RE = re.compile(r"mibig\.secondarymetabolites\.org/go/(BGC\d{7}\.\d+)")

def extract_ctg_prefix_from_gbk(gbk_path: Path) -> Optional[str]:
    # read only a small chunk; locus_tag appears early
    with gbk_path.open("r", errors="replace") as f:
        for _ in range(2000):
            line = f.readline()
            if not line:
                break
            m = LOCUS_RE.search(line)
            if m:
                tag = m.group("tag")
                # tag like ctg60_1 -> prefix ctg60
                return tag.split("_")[0]
    return None

def html_has_mibig(html_path: Path) -> Tuple[int, int]:
    # returns (has_hit, n_links)
    if not html_path.is_file():
        return 0, 0
    txt = html_path.read_text(errors="replace")
    hits = HTML_RE.findall(txt)
    return (1 if hits else 0), len(hits)

def build_record_region_to_ctg(sample_dir: Path) -> Dict[Tuple[str, int], str]:
    """
    Map (record_id, region_idx) -> ctg_prefix using *.regionXXX.gbk.
    """
    m: Dict[Tuple[str, int], str] = {}
    for gbk in sample_dir.glob("*.region*.gbk"):
        mm = REGION_GBK_RE.match(gbk.name)
        if not mm:
            continue
        rec = mm.group("rec")
        rno = int(mm.group("rno"))  # 001 -> 1
        ctg = extract_ctg_prefix_from_gbk(gbk)
        if ctg:
            m[(rec, rno)] = ctg
    return m

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--areas-tsv", required=True, help="Input: kingdom.areas_long.tsv")
    ap.add_argument("--antismash-root", required=True, help="Root containing per-sample antiSMASH dirs for that kingdom")
    ap.add_argument("--out", required=True, help="Output TSV with knownclusterblast hits")
    args = ap.parse_args()

    areas_tsv = Path(args.areas_tsv)
    root = Path(args.antismash_root)

    with areas_tsv.open("r") as fin, Path(args.out).open("w") as fout:
        header = fin.readline().rstrip("\n").split("\t")
        # expected columns in your file:
        # kingdom sample record_id record_name area_idx start end products known_hit known_source json_file
        # We will append:
        # ctg_prefix mibig_html mibig_has_hit mibig_n_links
        fout.write("\t".join(header + ["ctg_prefix","mibig_html","mibig_has_hit","mibig_n_links"]) + "\n")

        current_sample = None
        mapping: Dict[Tuple[str, int], str] = {}

        for line in fin:
            cols = line.rstrip("\n").split("\t")
            if len(cols) < 7:
                continue
            kingdom = cols[0]
            sample = cols[1]
            record = cols[2]
            area_idx = int(cols[4])

            if sample != current_sample:
                current_sample = sample
                sample_dir = root / sample
                mapping = build_record_region_to_ctg(sample_dir)

            ctg = mapping.get((record, area_idx))
            mibig_html = "NA"
            has_hit = 0
            n_links = 0

            if ctg:
                # knownclusterblast/region1/ctgXX_<area_idx>_mibig_hits.html
                html = root / sample / "knownclusterblast" / "region1" / f"{ctg}_{area_idx}_mibig_hits.html"
                mibig_html = str(html)
                has_hit, n_links = html_has_mibig(html)

            fout.write("\t".join(cols + [ctg or "NA", mibig_html, str(has_hit), str(n_links)]) + "\n")

if __name__ == "__main__":
    main()

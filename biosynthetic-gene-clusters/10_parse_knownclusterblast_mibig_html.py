#!/usr/bin/env python3
from __future__ import annotations

import argparse
import glob
import os
import re
from typing import List, Tuple

# filename pattern: ctg60_1_mibig_hits.html
FN_RE = re.compile(r"^(?P<contig>.+)_(?P<region>\d+)_mibig_hits\.html$")

# detect MiBiG cluster IDs in links like BGC0001042.5
BGC_RE = re.compile(r"\bBGC\d{7}\.\d+\b")

# detect MiBiG link
MIBIG_LINK_RE = re.compile(r"mibig\.secondarymetabolites\.org/go/(BGC\d{7}\.\d+)")

def parse_html(path: str) -> Tuple[int, List[str]]:
    with open(path, "r", errors="replace") as f:
        txt = f.read()

    # count MiBiG links (rows of hits)
    bgcs = MIBIG_LINK_RE.findall(txt)
    # de-duplicate while preserving order
    seen = set()
    uniq = []
    for b in bgcs:
        if b not in seen:
            seen.add(b)
            uniq.append(b)

    return (1 if len(bgcs) > 0 else 0), uniq

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True, help="antiSMASH root dir with per-sample subdirs")
    ap.add_argument("--kingdom", required=True, choices=["bacteria", "fungi"])
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    sample_dirs = sorted([d for d in glob.glob(os.path.join(args.root, "*")) if os.path.isdir(d)])

    with open(args.out, "w") as out:
        out.write("\t".join([
            "kingdom","sample","contig_id","region_idx",
            "has_mibig_hit","n_mibig_links","mibig_clusters","html_file"
        ]) + "\n")

        for sd in sample_dirs:
            sample = os.path.basename(sd)
            kdir = os.path.join(sd, "knownclusterblast")
            if not os.path.isdir(kdir):
                continue

            # antiSMASH output: knownclusterblast/region1/*.html
            htmls = sorted(glob.glob(os.path.join(kdir, "region*", "*.html")))
            for hp in htmls:
                fn = os.path.basename(hp)
                m = FN_RE.match(fn)
                if not m:
                    continue

                contig = m.group("contig")
                region = m.group("region")

                has_hit, bgcs = parse_html(hp)
                out.write("\t".join([
                    args.kingdom, sample, contig, region,
                    str(has_hit), str(len(bgcs)),
                    ",".join(bgcs) if bgcs else "NA",
                    hp
                ]) + "\n")

if __name__ == "__main__":
    main()

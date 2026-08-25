#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import re
from pathlib import Path
from typing import Tuple

# Parse first hit row in MiBiG hits HTML (antiSMASH sorts by score)
TR_RE = re.compile(r"<tr>(.*?)</tr>", re.IGNORECASE | re.DOTALL)
TD_RE = re.compile(r"<td>(.*?)</td>", re.IGNORECASE | re.DOTALL)
BGC_RE = re.compile(r"(BGC\d{7}\.\d+)")

def strip_tags(s: str) -> str:
    s = re.sub(r"<.*?>", "", s, flags=re.DOTALL)
    return re.sub(r"\s+", " ", s).strip()

def parse_best_hit(html_path: Path) -> Tuple[int, str, str, str, str, str]:
    """
    Returns:
      has_hit, best_bgc, best_product, best_pid, best_cov, best_evalue
    """
    txt = html_path.read_text(errors="replace")
    rows = TR_RE.findall(txt)

    for row in rows:
        tds = [strip_tags(x) for x in TD_RE.findall(row)]
        # Expect at least 8 columns in the hits table
        if len(tds) < 8:
            continue
        # columns: protein, description, cluster, product, %ID, %Coverage, score, evalue
        m = BGC_RE.search(row)
        best_bgc = m.group(1) if m else "NA"
        best_product = tds[3] if len(tds) > 3 else "NA"
        best_pid = tds[4] if len(tds) > 4 else "NA"
        best_cov = tds[5] if len(tds) > 5 else "NA"
        best_eval = tds[7] if len(tds) > 7 else "NA"
        return (1, best_bgc, best_product, best_pid, best_cov, best_eval)

    # No hit rows
    return (0, "NA", "NA", "NA", "NA", "NA")

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--region-map", required=True, help="bacteria.region_to_ctg.tsv")
    ap.add_argument("--antismash-root", required=True, help=".../antismash_lists/bacteria")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    region_map = Path(args.region_map)
    anti_root = Path(args.antismash_root)
    outp = Path(args.out)
    outp.parent.mkdir(parents=True, exist_ok=True)

    with region_map.open("r", newline="") as f, outp.open("w", newline="") as out:
        r = csv.DictReader(f, delimiter="\t")
        w = csv.writer(out, delimiter="\t")
        w.writerow([
            "sample","record_id","area_idx","ctg_label",
            "mibig_has_hit","mibig_best_bgc","mibig_best_product",
            "mibig_best_pid","mibig_best_cov","mibig_best_evalue",
            "mibig_html"
        ])

        for row in r:
            sample = row["sample"]
            record_id = row["record_id"]
            area_idx = row["area_idx"]
            ctg = row["ctg_label"]

            html = anti_root / sample / "knownclusterblast" / "region1" / f"{ctg}_mibig_hits.html"
            if html.is_file():
                has_hit, bgc, prod, pid, cov, ev = parse_best_hit(html)
                w.writerow([sample, record_id, area_idx, ctg, has_hit, bgc, prod, pid, cov, ev, str(html)])
            else:
                # If html missing, treat as no-hit but keep provenance
                w.writerow([sample, record_id, area_idx, ctg, 0, "NA", "NA", "NA", "NA", "NA", "NA"])

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
from pathlib import Path
from typing import Dict, Tuple, List

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--master", required=True)
    ap.add_argument("--mibig", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    master = Path(args.master)
    mibig = Path(args.mibig)
    outp = Path(args.out)
    outp.parent.mkdir(parents=True, exist_ok=True)

    # Load MiBiG table into dict keyed by (sample, record_id, area_idx)
    mib: Dict[Tuple[str,str,str], Dict[str,str]] = {}
    with mibig.open("r", newline="") as f:
        r = csv.DictReader(f, delimiter="\t")
        for row in r:
            key = (row["sample"], row["record_id"], row["area_idx"])
            mib[key] = row

    with master.open("r", newline="") as f_in, outp.open("w", newline="") as f_out:
        r = csv.DictReader(f_in, delimiter="\t")
        master_fields: List[str] = r.fieldnames or []

        add_fields = [
            "ctg_label",
            "mibig_has_hit","mibig_best_bgc","mibig_best_product",
            "mibig_best_pid","mibig_best_cov","mibig_best_evalue","mibig_html"
        ]
        w = csv.DictWriter(f_out, delimiter="\t", fieldnames=master_fields + add_fields)
        w.writeheader()

        for row in r:
            key = (row["sample"], row["record_id"], row["area_idx"])
            m = mib.get(key)
            if m is None:
                # no mapping found (should be rare given your mapping completeness)
                for f in add_fields:
                    row[f] = "NA"
            else:
                row["ctg_label"] = m.get("ctg_label", "NA")
                row["mibig_has_hit"] = m.get("mibig_has_hit", "NA")
                row["mibig_best_bgc"] = m.get("mibig_best_bgc", "NA")
                row["mibig_best_product"] = m.get("mibig_best_product", "NA")
                row["mibig_best_pid"] = m.get("mibig_best_pid", "NA")
                row["mibig_best_cov"] = m.get("mibig_best_cov", "NA")
                row["mibig_best_evalue"] = m.get("mibig_best_evalue", "NA")
                row["mibig_html"] = m.get("mibig_html", "NA")
            w.writerow(row)

if __name__ == "__main__":
    main()
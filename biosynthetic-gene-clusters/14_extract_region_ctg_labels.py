#!/usr/bin/env python3
from __future__ import annotations
import argparse
import csv
import re
from pathlib import Path
from typing import Optional

CTG_RE = re.compile(r"\b(ctg\d+_\d+)\b", re.IGNORECASE)

def find_ctg_label(gbk: Path) -> Optional[str]:
    txt = gbk.read_text(errors="replace")
    m = CTG_RE.search(txt)
    return m.group(1) if m else None

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--antismash-root", required=True)  # .../antismash_lists/bacteria
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    root = Path(args.antismash_root)
    outp = Path(args.out)
    outp.parent.mkdir(parents=True, exist_ok=True)

    w = csv.writer(outp.open("w", newline=""), delimiter="\t")
    w.writerow(["sample","record_id","area_idx","region_gbk","ctg_label"])

    for sample_dir in sorted([p for p in root.glob("*") if p.is_dir()]):
        sample = sample_dir.name
        for gbk in sorted(sample_dir.glob("*.region*.gbk")):
            # filename: <record_id>.regionNNN.gbk
            name = gbk.name
            if ".region" not in name:
                continue
            record_id = name.split(".region")[0]
            reg = name.split(".region")[1].split(".gbk")[0]
            try:
                area_idx = str(int(reg))  # "001" -> "1"
            except Exception:
                continue
            ctg = find_ctg_label(gbk) or "NA"
            w.writerow([sample, record_id, area_idx, str(gbk), ctg])

if __name__ == "__main__":
    main()

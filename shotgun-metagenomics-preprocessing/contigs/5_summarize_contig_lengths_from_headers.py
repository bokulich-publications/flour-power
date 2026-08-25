#!/usr/bin/env python3
from __future__ import annotations

import argparse
import glob
import os
import re
import statistics
from typing import Dict, List

LEN_RE = re.compile(r"\blen=(\d+)\b")

def quantile(sorted_vals: List[int], q: float) -> float:
    if not sorted_vals:
        return float("nan")
    n = len(sorted_vals)
    if n == 1:
        return float(sorted_vals[0])
    pos = (n - 1) * q
    lo = int(pos)
    hi = min(lo + 1, n - 1)
    frac = pos - lo
    return sorted_vals[lo] * (1 - frac) + sorted_vals[hi] * frac

def summarize(vals: List[int], thresholds: List[int]) -> Dict[str, float]:
    if not vals:
        out = {k: float("nan") for k in ["n","min","p10","p25","median","mean","p75","p90","max"]}
        out |= {f"frac_ge_{t}": float("nan") for t in thresholds}
        return out
    s = sorted(vals)
    n = len(s)
    out: Dict[str, float] = {
        "n": float(n),
        "min": float(s[0]),
        "p10": quantile(s, 0.10),
        "p25": quantile(s, 0.25),
        "median": quantile(s, 0.50),
        "mean": float(statistics.mean(s)),
        "p75": quantile(s, 0.75),
        "p90": quantile(s, 0.90),
        "max": float(s[-1]),
    }
    for t in thresholds:
        out[f"frac_ge_{t}"] = sum(1 for x in s if x >= t) / n
    return out

def collect_lengths(fa_path: str) -> List[int]:
    lens: List[int] = []
    with open(fa_path, "r") as f:
        for line in f:
            if not line.startswith(">"):
                continue
            m = LEN_RE.search(line)
            if m:
                lens.append(int(m.group(1)))
    return lens

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--bac-dir", required=True)
    ap.add_argument("--fun-dir", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--thresholds", default="200,500,1000,2000,5000")
    args = ap.parse_args()

    thresholds = [int(x) for x in args.thresholds.split(",") if x.strip()]

    layers = {
        "bacteria": (args.bac_dir, "*_contigs_bacteria.fa"),
        "fungi": (args.fun_dir, "*_contigs_fungi.fa"),
    }

    header = [
        "layer","scope","n","min","p10","p25","median","mean","p75","p90","max",
        *[f"frac_ge_{t}" for t in thresholds],
        "source"
    ]

    with open(args.out, "w") as out:
        out.write("\t".join(header) + "\n")

        for layer, (d, pat) in layers.items():
            files = sorted(glob.glob(os.path.join(d, pat)))

            all_vals: List[int] = []
            per_file: Dict[str, List[int]] = {}
            for fp in files:
                vals = collect_lengths(fp)
                per_file[os.path.basename(fp)] = vals
                all_vals.extend(vals)

            # all-samples row
            s = summarize(all_vals, thresholds)
            out.write("\t".join([
                layer, "all_samples",
                f"{int(s['n']) if s['n']==s['n'] else 'NA'}",
                f"{int(s['min']) if s['min']==s['min'] else 'NA'}",
                f"{s['p10']:.1f}" if s['p10']==s['p10'] else "NA",
                f"{s['p25']:.1f}" if s['p25']==s['p25'] else "NA",
                f"{s['median']:.1f}" if s['median']==s['median'] else "NA",
                f"{s['mean']:.1f}" if s['mean']==s['mean'] else "NA",
                f"{s['p75']:.1f}" if s['p75']==s['p75'] else "NA",
                f"{s['p90']:.1f}" if s['p90']==s['p90'] else "NA",
                f"{int(s['max']) if s['max']==s['max'] else 'NA'}",
                *[f"{s[f'frac_ge_{t}']:.4f}" if s[f'frac_ge_{t}']==s[f'frac_ge_{t}'] else "NA" for t in thresholds],
                "ALL_FILES"
            ]) + "\n")

            # per-file rows
            for fn, vals in per_file.items():
                s = summarize(vals, thresholds)
                out.write("\t".join([
                    layer, "per_file",
                    f"{int(s['n']) if s['n']==s['n'] else 'NA'}",
                    f"{int(s['min']) if s['min']==s['min'] else 'NA'}",
                    f"{s['p10']:.1f}" if s['p10']==s['p10'] else "NA",
                    f"{s['p25']:.1f}" if s['p25']==s['p25'] else "NA",
                    f"{s['median']:.1f}" if s['median']==s['median'] else "NA",
                    f"{s['mean']:.1f}" if s['mean']==s['mean'] else "NA",
                    f"{s['p75']:.1f}" if s['p75']==s['p75'] else "NA",
                    f"{s['p90']:.1f}" if s['p90']==s['p90'] else "NA",
                    f"{int(s['max']) if s['max']==s['max'] else 'NA'}",
                    *[f"{s[f'frac_ge_{t}']:.4f}" if s[f'frac_ge_{t}']==s[f'frac_ge_{t}'] else "NA" for t in thresholds],
                    fn
                ]) + "\n")

if __name__ == "__main__":
    main()

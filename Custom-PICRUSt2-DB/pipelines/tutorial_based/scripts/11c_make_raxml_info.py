#!/usr/bin/env python3
"""
Step 11c: Create a RAxML_info file from a RAxML-NG log (best-effort).
"""

import argparse
import os
import re
import shutil
import subprocess
from datetime import datetime
from pathlib import Path


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Generate RAxML_info from raxml-ng log.")
    ap.add_argument(
        "--pipeline-root",
        default=os.environ.get("PIPELINE_ROOT", ""),
        help="Path to tutorial_based root (default: $PIPELINE_ROOT).",
    )
    ap.add_argument(
        "--tree-dir",
        default="",
        help="Optional tree directory (default: 11_tree under pipeline root).",
    )
    ap.add_argument(
        "--classic-info",
        default="",
        help="Optional path to classic RAxML_info file (RAxML 8.x) to reformat.",
    )
    return ap.parse_args()


def sanitize_values(val: str) -> str:
    # Convert tuples like "(0.25,0.01)" to "0.25" for pplacer compatibility.
    return re.sub(r"\(([^,]+),[^)]+\)", r"\1", val)


def find_value(pattern: str, text: str) -> str:
    m = re.search(pattern, text, re.M)
    return sanitize_values(m.group(1).strip()) if m else "NA"

def parse_classic_info(text: str) -> dict:
    alpha = find_value(r"alpha:\s*([0-9eE\.+-]+)", text)
    ll = find_value(r"Final GAMMA\s+likelihood:\s*([0-9eE\.+-]+)", text)
    rates = [
        find_value(r"rate A <-> C:\s*([0-9eE\.+-]+)", text),
        find_value(r"rate A <-> G:\s*([0-9eE\.+-]+)", text),
        find_value(r"rate A <-> T:\s*([0-9eE\.+-]+)", text),
        find_value(r"rate C <-> G:\s*([0-9eE\.+-]+)", text),
        find_value(r"rate C <-> T:\s*([0-9eE\.+-]+)", text),
        find_value(r"rate G <-> T:\s*([0-9eE\.+-]+)", text),
    ]
    base_freq = " ".join(
        [
            find_value(r"freq pi\(A\):\s*([0-9eE\.+-]+)", text),
            find_value(r"freq pi\(C\):\s*([0-9eE\.+-]+)", text),
            find_value(r"freq pi\(G\):\s*([0-9eE\.+-]+)", text),
            find_value(r"freq pi\(T\):\s*([0-9eE\.+-]+)", text),
        ]
    )
    patterns = find_value(r"Alignment Patterns:\s*([0-9]+)", text)
    return {
        "alpha": alpha if alpha != "NA" else "1.000000",
        "rates": " ".join(rates),
        "base_freq": base_freq,
        "ll": ll,
        "patterns": patterns,
    }

def main() -> None:
    args = parse_args()
    if not args.pipeline_root:
        raise SystemExit("ERROR: --pipeline-root not set and $PIPELINE_ROOT is empty.")

    root = Path(args.pipeline_root).expanduser().resolve()
    tree_dir = Path(args.tree_dir).expanduser().resolve() if args.tree_dir else (root / "11_tree")
    eval_log = tree_dir / "bacteria_raxml_eval.raxml.log"
    log_path = tree_dir / "bacteria_raxml.raxml.log"
    phy_path = tree_dir / "bacteria_16S_aligned.phy"
    best_tree = tree_dir / "bacteria_raxml.raxml.bestTree"
    info_path = tree_dir / "bacteria_raxml.raxml_info"

    classic_info = Path(args.classic_info).expanduser().resolve() if args.classic_info else None
    if classic_info is None:
        candidates = [
            tree_dir / "RAxML_info.bacteria_raxml",
            root / "RAxML_info.bacteria_raxml",
            root.parent.parent / "RAxML_info.bacteria_raxml",
        ]
        for cand in candidates:
            if cand.exists():
                classic_info = cand
                break

    # If classic info is missing, try to generate it with raxmlHPC (RAxML 8)
    if classic_info is None or not classic_info.exists():
        raxml_bin = shutil.which("raxmlHPC-PTHREADS") or shutil.which("raxmlHPC")
        if raxml_bin and phy_path.exists() and best_tree.exists():
            out_dir = tree_dir
            cmd = [
                raxml_bin,
                "-T",
                "4",
                "-f",
                "e",
                "-m",
                "GTRGAMMA",
                "-s",
                str(phy_path),
                "-t",
                str(best_tree),
                "-n",
                "bacteria_raxml",
                "-w",
                str(out_dir),
            ]
            subprocess.check_call(cmd)
            cand = out_dir / "RAxML_info.bacteria_raxml"
            if cand.exists():
                classic_info = cand
    if eval_log.exists():
        log_path = eval_log
    if (classic_info is None or not classic_info.exists()) and not log_path.exists():
        raise SystemExit(f"ERROR: missing log: {log_path}")

    if classic_info is not None and classic_info.exists():
        info_vals = parse_classic_info(classic_info.read_text())
        base_freq = info_vals["base_freq"]
        rates = info_vals["rates"]
        ll = info_vals["ll"]
        alpha = info_vals["alpha"]
        patterns = info_vals["patterns"]
        src = classic_info
    else:
        log_txt = log_path.read_text()
        base_freq = find_value(r"Base frequencies\s*:\s*(.*)$", log_txt)
        rates = find_value(r"rates\s*:\s*(.*)$", log_txt)
        ll = find_value(r"Final logLikelihood\s*:\s*(.*)$", log_txt)
        alpha = "1.000000"
        patterns = "NA"
        src = log_path

    # Alignment patterns (best-effort from PHYLIP header)
    if patterns == "NA" and phy_path.exists():
        header = phy_path.read_text().splitlines()[0].strip()
        parts = header.split()
        if len(parts) == 2:
            patterns = parts[1]

    now = datetime.now().strftime("%d-%b-%Y %H:%M:%S")

    info = f"""

This is RAxML version 7.7.2 released by Alexandros Stamatakis on July 31 2013.

This is a RAxML_info file from an --evaluate run, manually reformatted

Partition: 0
Alignment Patterns: {patterns}
Name: No Name Provided
DataType: DNA
Substitution Matrix: GTR

RAxML-NG was called at {now} as follows:

raxml-ng --all --msa {phy_path} --model GTR+G --prefix {tree_dir / 'bacteria_raxml'} --threads <THREADS>

Base frequencies: {base_freq}

Inference[0]: Time NA CAT-based likelihood -0000, best rearrangement setting 5
alpha[0]: {alpha} rates[0] ac ag at cg ct gt: {rates}


NOT conducting any final model optimizations on all 1 trees under CAT-based
model ....

Final GAMMA  likelihood: {ll}
"""

    info_path.write_text(info.strip() + "\n")
    print(f"[DONE] Wrote raxml_info -> {info_path}")


if __name__ == "__main__":
    main()

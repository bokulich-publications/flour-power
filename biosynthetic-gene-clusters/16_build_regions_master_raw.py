#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import json
import re
from pathlib import Path
from typing import Dict, Optional, List, Tuple

LEN_RE = re.compile(r"\blen=(\d+)\b", re.IGNORECASE)

# ----------------------------
# JSON: record_id -> contig length
# ----------------------------
def parse_contig_len_from_json(json_path: Path) -> Dict[str, int]:
    d = json.loads(json_path.read_text(errors="replace"))
    out: Dict[str, int] = {}
    for r in d.get("records", []):
        rid = str(r.get("id") or r.get("name") or "").strip()
        desc = str(r.get("description") or "")
        m = LEN_RE.search(desc)
        if rid and m:
            out[rid] = int(m.group(1))
    return out

# ----------------------------
# GBK: count CDS features in region file
# ----------------------------
def count_cds_in_region_gbk(gbk_path: Path) -> int:
    n = 0
    with gbk_path.open("r", errors="replace") as f:
        for line in f:
            # antiSMASH region GBKs usually have fixed-width feature keys
            if line.startswith("     CDS"):
                n += 1
    return n

def find_region_gbk(sample_dir: Path, record_id: str, area_idx: str) -> Optional[Path]:
    try:
        i = int(area_idx)
    except Exception:
        return None
    p = sample_dir / f"{record_id}.region{i:03d}.gbk"
    return p if p.is_file() else None

# ----------------------------
# ClusterBlast/SubClusterBlast: rich parsing from *_c1.txt
# Metrics are under "Details:" blocks (often prefixed by ">>")
# ----------------------------
_CUM_RE = re.compile(r"Cumulative BLAST score:\s*([0-9]+(?:\.[0-9]+)?)", re.IGNORECASE)
_NPROT_RE = re.compile(r"Number of proteins with BLAST hits to this cluster:\s*(\d+)", re.IGNORECASE)
_ACCESSION_RE = re.compile(r"^\s*\d+\.\s+(\S+)")
_EVAL_TOKEN = re.compile(r"^[0-9]+(?:\.[0-9]+)?(?:e-?\d+)?$", re.IGNORECASE)

def _blank_blast_dict() -> Dict[str, str]:
    return {
        "has_hits": "0",
        "n_hits": "0",
        "top_accession": "NA",
        "top_source": "NA",
        "top_type": "NA",
        "top_n_proteins": "NA",
        "top_cum_score": "NA",
        "top_gene_hits_n": "0",
        "pid_max": "NA",
        "pid_mean": "NA",
        "score_max": "NA",
        "score_sum": "NA",
        "cov_max": "NA",
        "cov_mean": "NA",
        "evalue_min": "NA",
    }

def parse_clusterblast_txt_rich(txt_path: Path) -> Dict[str, str]:
    """
    Returns dict:
      has_hits, n_hits,
      top_accession, top_source, top_type, top_n_proteins, top_cum_score,
      top_gene_hits_n,
      pid_max, pid_mean, score_max, score_sum, cov_max, cov_mean, evalue_min
    """
    lines = txt_path.read_text(errors="replace").splitlines()

    # Locate Details:
    idx_details = None
    for i, ln in enumerate(lines):
        if ln.strip().lower().startswith("details"):
            idx_details = i
            break
    if idx_details is None:
        return _blank_blast_dict()

    # Block starts: prefer ">>", else fall back to first "1. <accession>"
    block_starts: List[int] = []
    for i in range(idx_details, len(lines)):
        if lines[i].strip().startswith(">>"):
            block_starts.append(i)

    if not block_starts:
        for i in range(idx_details, len(lines)):
            if _ACCESSION_RE.match(lines[i]):
                block_starts = [i]
                break

    if not block_starts:
        return _blank_blast_dict()

    # Determine block ends (next start or EOF)
    blocks: List[Tuple[int, int]] = []
    for bi, st in enumerate(block_starts):
        en = block_starts[bi + 1] if bi + 1 < len(block_starts) else len(lines)
        blocks.append((st, en))

    # Parse each block’s cumulative score to identify the top hit robustly
    # (antiSMASH usually ranks them, but we use max cum-score for safety)
    per_block = []
    for st, en in blocks:
        blk = lines[st:en]
        cum = None
        for ln in blk:
            m = _CUM_RE.search(ln)
            if m:
                try:
                    cum = float(m.group(1))
                except Exception:
                    cum = None
                break
        per_block.append((st, en, cum if cum is not None else float("-inf")))

    # choose top block by cumulative score if available, else first
    per_block_sorted = sorted(per_block, key=lambda x: x[2], reverse=True)
    top_st, top_en, top_cum = per_block_sorted[0]

    # helper to parse one block
    blk = lines[top_st:top_en]
    out = _blank_blast_dict()
    out["has_hits"] = "1"
    out["n_hits"] = str(len(blocks))

    # accession
    for ln in blk:
        m = _ACCESSION_RE.match(ln)
        if m:
            out["top_accession"] = m.group(1)
            break

    # source/type/n_proteins/cum_score
    for ln in blk:
        if ln.startswith("Source:"):
            out["top_source"] = ln.split("Source:", 1)[1].strip() or "NA"
        elif ln.startswith("Type:"):
            out["top_type"] = ln.split("Type:", 1)[1].strip() or "NA"
        else:
            m = _NPROT_RE.search(ln)
            if m:
                out["top_n_proteins"] = m.group(1)
            m = _CUM_RE.search(ln)
            if m:
                out["top_cum_score"] = m.group(1)

    # If top_cum_score not found in block but we computed top_cum from scanning:
    if out["top_cum_score"] == "NA" and top_cum != float("-inf"):
        out["top_cum_score"] = str(top_cum)

    # Parse gene hit table summary stats (query gene, subject gene, %id, score, %cov, e-value)
    table_start = None
    for i, ln in enumerate(blk):
        if ln.strip().lower().startswith("table of blast hits"):
            table_start = i
            break

    pids: List[float] = []
    scores: List[float] = []
    covs: List[float] = []
    evals: List[float] = []

    if table_start is not None:
        for ln in blk[table_start + 1:]:
            ln = ln.strip()
            if not ln:
                continue
            # stop if another big section begins
            low = ln.lower()
            if low.startswith("table of genes") or (low.startswith("table of") and not low.startswith("table of blast hits")):
                break

            parts = re.split(r"\t+", ln)
            if len(parts) < 6:
                continue
            # columns: 0=query,1=subject,2=%id,3=score,4=%cov,5=evalue
            try:
                pid = float(parts[2])
                sc = float(parts[3])
                cov = float(parts[4])
                ev = float(parts[5])  # handles 0.0 and scientific notation
            except Exception:
                continue
            pids.append(pid)
            scores.append(sc)
            covs.append(cov)
            evals.append(ev)

    if pids:
        out["top_gene_hits_n"] = str(len(pids))
        out["pid_max"] = f"{max(pids)}"
        out["pid_mean"] = f"{sum(pids) / len(pids)}"
        out["score_max"] = f"{max(scores)}"
        out["score_sum"] = f"{sum(scores)}"
        out["cov_max"] = f"{max(covs)}"
        out["cov_mean"] = f"{sum(covs) / len(covs)}"
        out["evalue_min"] = f"{min(evals)}"

    return out

# ----------------------------
# Main
# ----------------------------
def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--areas", required=True, help="areas_with_mibig.tsv (coords/products)")
    ap.add_argument("--antismash-root", required=True)
    ap.add_argument("--json-suffix", required=True, help="e.g. _contigs_bacteria.json")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    areas = Path(args.areas)
    anti_root = Path(args.antismash_root)
    outp = Path(args.out)
    outp.parent.mkdir(parents=True, exist_ok=True)

    contiglen_cache: Dict[str, Dict[str, int]] = {}

    with areas.open("r", newline="") as f_in, outp.open("w", newline="") as f_out:
        r = csv.DictReader(f_in, delimiter="\t")
        fields = r.fieldnames or []

        kingdom_col = "kingdom" if "kingdom" in fields else fields[0]
        sample_col = "sample" if "sample" in fields else fields[1]
        record_col = "record_id" if "record_id" in fields else fields[2]
        area_col = "area_idx" if "area_idx" in fields else fields[4]
        start_col = "start" if "start" in fields else fields[5]
        end_col = "end" if "end" in fields else fields[6]
        prod_col = "products" if "products" in fields else ("product" if "product" in fields else "")

        header = [
            "kingdom","sample","record_id","area_idx",
            "region_start","region_end","region_len",
            "contig_len","dist_left","dist_right","edge_min_dist","region_len_frac",
            "n_cds","products",
            # clusterblast (record-level)
            "clusterblast_record_has_hits","clusterblast_record_n_hits",
            "clusterblast_top_accession","clusterblast_top_source","clusterblast_top_type",
            "clusterblast_top_n_proteins","clusterblast_top_cum_score",
            "clusterblast_top_gene_hits_n",
            "clusterblast_top_pid_max","clusterblast_top_pid_mean",
            "clusterblast_top_score_max","clusterblast_top_score_sum",
            "clusterblast_top_cov_max","clusterblast_top_cov_mean",
            "clusterblast_top_evalue_min",
            # subclusterblast (record-level)
            "subclusterblast_record_has_hits","subclusterblast_record_n_hits",
            "subclusterblast_top_accession","subclusterblast_top_source","subclusterblast_top_type",
            "subclusterblast_top_n_proteins","subclusterblast_top_cum_score",
            "subclusterblast_top_gene_hits_n",
            "subclusterblast_top_pid_max","subclusterblast_top_pid_mean",
            "subclusterblast_top_score_max","subclusterblast_top_score_sum",
            "subclusterblast_top_cov_max","subclusterblast_top_cov_mean",
            "subclusterblast_top_evalue_min",
            "json_file","region_gbk"
        ]

        w = csv.writer(f_out, delimiter="\t")
        w.writerow(header)

        for row in r:
            kingdom = row.get(kingdom_col, "NA")
            sample = row.get(sample_col, "NA")
            record_id = row.get(record_col, "NA")
            area_idx = row.get(area_col, "NA")
            start = row.get(start_col, "NA")
            end = row.get(end_col, "NA")
            products = row.get(prod_col, "NA")

            sd = anti_root / sample
            js = sd / f"{sample}{args.json_suffix}"
            if not js.is_file():
                cands = sorted(sd.glob("*.json"))
                js = cands[0] if cands else Path("")

            if sample not in contiglen_cache:
                contiglen_cache[sample] = parse_contig_len_from_json(js) if js and js.is_file() else {}
            contig_len = contiglen_cache[sample].get(record_id)

            # region length & distances
            try:
                s0 = int(float(start))
                e0 = int(float(end))
                region_len = e0 - s0
            except Exception:
                s0 = e0 = -1
                region_len = -1

            contig_len_str = "NA"
            dist_left = "NA"
            dist_right = "NA"
            edge_min_dist = "NA"
            region_len_frac = "NA"

            if contig_len is not None and s0 >= 0 and e0 >= 0:
                contig_len_str = str(contig_len)
                dist_left_int = s0
                dist_right_int = contig_len - e0
                dist_left = str(dist_left_int)
                dist_right = str(dist_right_int)
                edge_min_dist = str(min(dist_left_int, dist_right_int))
                region_len_frac = f"{(region_len / contig_len):.6f}" if contig_len > 0 and region_len >= 0 else "NA"

            # CDS count
            gbk = find_region_gbk(sd, record_id, area_idx)
            n_cds = str(count_cds_in_region_gbk(gbk)) if gbk and gbk.is_file() else "NA"

            # record-level blast outputs
            cb_file = sd / "clusterblast" / f"{record_id}_c1.txt"
            scb_file = sd / "subclusterblast" / f"{record_id}_c1.txt"

            cb = parse_clusterblast_txt_rich(cb_file) if cb_file.is_file() else _blank_blast_dict()
            scb = parse_clusterblast_txt_rich(scb_file) if scb_file.is_file() else _blank_blast_dict()

            w.writerow([
                kingdom, sample, record_id, area_idx,
                start, end, str(region_len if region_len >= 0 else "NA"),
                contig_len_str, dist_left, dist_right, edge_min_dist, region_len_frac,
                n_cds, products,
                cb["has_hits"], cb["n_hits"],
                cb["top_accession"], cb["top_source"], cb["top_type"],
                cb["top_n_proteins"], cb["top_cum_score"],
                cb["top_gene_hits_n"],
                cb["pid_max"], cb["pid_mean"],
                cb["score_max"], cb["score_sum"],
                cb["cov_max"], cb["cov_mean"],
                cb["evalue_min"],
                scb["has_hits"], scb["n_hits"],
                scb["top_accession"], scb["top_source"], scb["top_type"],
                scb["top_n_proteins"], scb["top_cum_score"],
                scb["top_gene_hits_n"],
                scb["pid_max"], scb["pid_mean"],
                scb["score_max"], scb["score_sum"],
                scb["cov_max"], scb["cov_mean"],
                scb["evalue_min"],
                str(js) if js else "NA",
                str(gbk) if gbk else "NA"
            ])

if __name__ == "__main__":
    main()

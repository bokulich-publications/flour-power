#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import math
import re
from collections import defaultdict
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Tuple

# ----------------------------
# Taxonomy rank extractors
# ----------------------------
RANK_PAT = {
    "domain":  re.compile(r"(?:^|;)d__([^;]+)"),
    "kingdom": re.compile(r"(?:^|;)k__([^;]+)"),
    "phylum":  re.compile(r"(?:^|;)p__([^;]+)"),
    "class":   re.compile(r"(?:^|;)c__([^;]+)"),
    "order":   re.compile(r"(?:^|;)o__([^;]+)"),
    "family":  re.compile(r"(?:^|;)f__([^;]+)"),
    "genus":   re.compile(r"(?:^|;)g__([^;]+)"),
    "species": re.compile(r"(?:^|;)s__([^;]+)"),
}
RANKS = ["domain","kingdom","phylum","class","order","family","genus","species"]

def get_rank(taxon: str, rank: str) -> str:
    if not taxon:
        return "NA"
    m = RANK_PAT[rank].search(taxon)
    v = m.group(1).strip() if m else "NA"
    return v if v else "NA"

def split_products(prod: str) -> Iterable[str]:
    if not prod:
        yield "NA"
        return
    for p in prod.split(","):
        p = (p or "").strip()
        yield p if p else "NA"

def norm(x: Optional[str]) -> str:
    return (x or "").strip()

def to_int(x: str) -> Optional[int]:
    x = norm(x)
    if not x or x == "NA":
        return None
    try:
        return int(float(x))
    except Exception:
        return None

def to_float(x: str) -> Optional[float]:
    x = norm(x)
    if not x or x == "NA":
        return None
    try:
        return float(x)
    except Exception:
        return None

def load_taxonomy_by_sample_feature(path: Path) -> Dict[Tuple[str, str], Tuple[str, str]]:
    """
    Mapping: (sample, feature_id) -> (taxid, Taxon string)

    Supports headers:
      - sample, feature id, taxid, Taxon, ...
      - feature id, taxid, Taxon
    """
    m: Dict[Tuple[str, str], Tuple[str, str]] = {}
    with path.open("r", newline="") as f:
        reader = csv.DictReader(f, delimiter="\t")
        fns = reader.fieldnames or []

        # feature id column variants
        fid_col = "feature id" if "feature id" in fns else (
            "Feature ID" if "Feature ID" in fns else (
                "feature_id" if "feature_id" in fns else None
            )
        )
        if fid_col is None:
            raise SystemExit(f"ERROR: taxonomy file missing 'feature id'. Headers: {fns}")

        sample_col = "sample" if "sample" in fns else None
        taxid_col = "taxid" if "taxid" in fns else ("TaxID" if "TaxID" in fns else None)
        taxon_col = "Taxon" if "Taxon" in fns else ("taxon" if "taxon" in fns else ("taxonomy" if "taxonomy" in fns else None))
        if taxon_col is None:
            raise SystemExit("ERROR: taxonomy file lacks Taxon/taxon/taxonomy column.")

        for row in reader:
            fid = norm(row.get(fid_col))
            if not fid:
                continue
            sample = norm(row.get(sample_col)) if sample_col else "NA"
            taxid = norm(row.get(taxid_col)) if taxid_col else "NA"
            taxon = norm(row.get(taxon_col)) or "NA"
            m[(sample, fid)] = (taxid or "NA", taxon)
    return m


# ----------------------------
# Classification logic
# ----------------------------
def is_fragmented(edge_min_dist: Optional[int],
                  region_len: Optional[int],
                  region_len_frac: Optional[float],
                  edge_near_bp: int,
                  min_frac_complete: float,
                  min_len_complete: int,
                  min_len_any: int) -> bool:
    """
    Fragmented iff:
      - region is "near edge" (edge_min_dist <= edge_near_bp)
      AND
      - NOT "complete-like" (region_len_frac < min_frac_complete AND region_len < min_len_complete)
    Also treat very short regions as low-confidence fragments (region_len < min_len_any).
    """
    if region_len is None:
        return True  # cannot assess -> conservative
    if region_len < min_len_any:
        return True

    near_edge = (edge_min_dist is not None and edge_min_dist <= edge_near_bp)

    frac_ok = (region_len_frac is not None and region_len_frac >= min_frac_complete)
    len_ok = (region_len >= min_len_complete)

    complete_like = frac_ok or len_ok

    return bool(near_edge and (not complete_like))

def is_known_mibig(mibig_has_hit: str,
                   mibig_pid: Optional[float],
                   mibig_cov: Optional[float],
                   mibig_evalue: Optional[float],
                   pid_thr: float,
                   cov_thr: float,
                   evalue_thr: float) -> bool:
    """
    Known MiBiG if:
      - mibig_has_hit==1
      - and (pid, cov, evalue) meet thresholds (thresholds are tunable; you can set very permissive to start).
    """
    if norm(mibig_has_hit) != "1":
        return False
    # if any metric missing, treat as not passing threshold (conservative)
    if mibig_pid is None or mibig_cov is None or mibig_evalue is None:
        return False
    return (mibig_pid >= pid_thr) and (mibig_cov >= cov_thr) and (mibig_evalue <= evalue_thr)

def blast_evidence_strong(has_hits: str,
                          pid_mean: Optional[float],
                          cov_mean: Optional[float],
                          cum_score: Optional[float],
                          pid_thr: float,
                          cov_thr: float,
                          cum_thr: float) -> bool:
    """
    Strong evidence to known genomes (not necessarily MiBiG):
      - has_hits==1
      - and metrics exceed thresholds.
    """
    if norm(has_hits) != "1":
        return False
    if pid_mean is None or cov_mean is None or cum_score is None:
        return False
    return (pid_mean >= pid_thr) and (cov_mean >= cov_thr) and (cum_score >= cum_thr)

def classify_row(row: Dict[str, str], cfg: Dict[str, float]) -> str:
    """
    Returns status:
      fragmented | known_mibig | known_like_uncurated | dark_matter
    """
    edge_min_dist = to_int(row.get("edge_min_dist", "NA"))
    region_len = to_int(row.get("region_len", "NA"))
    region_len_frac = to_float(row.get("region_len_frac", "NA"))

    frag = is_fragmented(
        edge_min_dist=edge_min_dist,
        region_len=region_len,
        region_len_frac=region_len_frac,
        edge_near_bp=int(cfg["edge_near_bp"]),
        min_frac_complete=float(cfg["min_frac_complete"]),
        min_len_complete=int(cfg["min_len_complete"]),
        min_len_any=int(cfg["min_len_any"])
    )
    if frag:
        return "fragmented"

    # MiBiG known
    mibig_pid = to_float(row.get("mibig_best_pid","NA"))
    mibig_cov = to_float(row.get("mibig_best_cov","NA"))
    mibig_evalue = to_float(row.get("mibig_best_evalue","NA"))

    if is_known_mibig(
        mibig_has_hit=row.get("mibig_has_hit","0"),
        mibig_pid=mibig_pid,
        mibig_cov=mibig_cov,
        mibig_evalue=mibig_evalue,
        pid_thr=float(cfg["mibig_pid_thr"]),
        cov_thr=float(cfg["mibig_cov_thr"]),
        evalue_thr=float(cfg["mibig_evalue_thr"])
    ):
        return "known_mibig"

    # Known-like uncurated: strong clusterblast or subclusterblast evidence
    cb_strong = blast_evidence_strong(
        has_hits=row.get("clusterblast_record_has_hits","0"),
        pid_mean=to_float(row.get("clusterblast_top_pid_mean","NA")),
        cov_mean=to_float(row.get("clusterblast_top_cov_mean","NA")),
        cum_score=to_float(row.get("clusterblast_top_cum_score","NA")),
        pid_thr=float(cfg["cb_pid_thr"]),
        cov_thr=float(cfg["cb_cov_thr"]),
        cum_thr=float(cfg["cb_cum_thr"])
    )
    scb_strong = blast_evidence_strong(
        has_hits=row.get("subclusterblast_record_has_hits","0"),
        pid_mean=to_float(row.get("subclusterblast_top_pid_mean","NA")),
        cov_mean=to_float(row.get("subclusterblast_top_cov_mean","NA")),
        cum_score=to_float(row.get("subclusterblast_top_cum_score","NA")),
        pid_thr=float(cfg["scb_pid_thr"]),
        cov_thr=float(cfg["scb_cov_thr"]),
        cum_thr=float(cfg["scb_cum_thr"])
    )

    if cb_strong or scb_strong:
        return "known_like_uncurated"

    return "dark_matter"

# ----------------------------
# Aggregation
# ----------------------------
STATUSES = ["fragmented","known_mibig","known_like_uncurated","dark_matter"]

def agg_add(agg: Dict[Tuple[str, ...], Dict[str, int]], key: Tuple[str, ...], status: str) -> None:
    if key not in agg:
        agg[key] = {s: 0 for s in STATUSES}
    agg[key][status] += 1

def write_agg(out_path: Path, key_cols: List[str], agg: Dict[Tuple[str, ...], Dict[str, int]]) -> None:
    header = key_cols + [f"n_{s}" for s in STATUSES] + ["n_total"] + [f"frac_{s}" for s in STATUSES]
    with out_path.open("w", newline="") as f:
        w = csv.writer(f, delimiter="\t")
        w.writerow(header)
        for key, counts in sorted(agg.items(), key=lambda x: (x[0], -sum(x[1].values()))):
            total = sum(counts.values())
            fracs = [(counts[s] / total) if total else 0.0 for s in STATUSES]
            w.writerow(list(key) + [counts[s] for s in STATUSES] + [total] + [f"{v:.6f}" for v in fracs])

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--master", required=True, help="master TSV with MiBiG + blast metrics + ctg_label")
    ap.add_argument("--taxonomy", required=True, help="taxonomy TSV with ctg_label -> Taxon")
    ap.add_argument("--out-prefix", required=True)

    # Fragmentation parameters
    ap.add_argument("--edge-near-bp", type=int, default=0,
                    help="Distance to contig edge considered 'near edge' (bp). 0 = touches edge.")
    ap.add_argument("--min-frac-complete", type=float, default=0.80,
                    help="If region_len_frac >= this, do NOT call fragmented even if near edge.")
    ap.add_argument("--min-len-complete", type=int, default=15000,
                    help="If region_len >= this, do NOT call fragmented even if near edge.")
    ap.add_argument("--min-len-any", type=int, default=2000,
                    help="Regions shorter than this are treated as fragmented/low-confidence.")

    # MiBiG thresholds (start permissive; you will sweep later)
    ap.add_argument("--mibig-pid-thr", type=float, default=0.0)
    ap.add_argument("--mibig-cov-thr", type=float, default=0.0)
    ap.add_argument("--mibig-evalue-thr", type=float, default=1e300)

    # ClusterBlast thresholds for known-like uncurated
    ap.add_argument("--cb-pid-thr", type=float, default=60.0)
    ap.add_argument("--cb-cov-thr", type=float, default=60.0)
    ap.add_argument("--cb-cum-thr", type=float, default=1000.0)

    # SubClusterBlast thresholds (can differ)
    ap.add_argument("--scb-pid-thr", type=float, default=60.0)
    ap.add_argument("--scb-cov-thr", type=float, default=60.0)
    ap.add_argument("--scb-cum-thr", type=float, default=500.0)

    args = ap.parse_args()

    master = Path(args.master)
    tax = Path(args.taxonomy)
    out_prefix = Path(args.out_prefix)
    out_prefix.parent.mkdir(parents=True, exist_ok=True)

    taxmap = load_taxonomy_by_sample_feature(tax)

    cfg = {
        "edge_near_bp": float(args.edge_near_bp),
        "min_frac_complete": float(args.min_frac_complete),
        "min_len_complete": float(args.min_len_complete),
        "min_len_any": float(args.min_len_any),
        "mibig_pid_thr": float(args.mibig_pid_thr),
        "mibig_cov_thr": float(args.mibig_cov_thr),
        "mibig_evalue_thr": float(args.mibig_evalue_thr),
        "cb_pid_thr": float(args.cb_pid_thr),
        "cb_cov_thr": float(args.cb_cov_thr),
        "cb_cum_thr": float(args.cb_cum_thr),
        "scb_pid_thr": float(args.scb_pid_thr),
        "scb_cov_thr": float(args.scb_cov_thr),
        "scb_cum_thr": float(args.scb_cum_thr),
    }

    # Aggregators
    overall: Dict[Tuple[str], Dict[str, int]] = {}
    by_rank: Dict[str, Dict[Tuple[str, str], Dict[str, int]]] = {rk: {} for rk in RANKS}
    by_product: Dict[Tuple[str, str], Dict[str, int]] = {}

    # Classified table output
    classified_path = Path(str(out_prefix) + ".classified.tsv")

    with master.open("r", newline="") as f_in, classified_path.open("w", newline="") as f_out:
        reader = csv.DictReader(f_in, delimiter="\t")
        fns = reader.fieldnames or []
        required = ["kingdom", "sample", "record_id", "mibig_has_hit", "edge_min_dist", "region_len", "region_len_frac"]
        for req in required:
            if req not in fns:
                raise SystemExit(f"ERROR: master missing required column '{req}'")

        # write output header = original + taxonomy + ranks + status
        out_fields = fns + ["taxid","Taxon"] + [f"rank_{rk}" for rk in RANKS] + ["status"]
        w = csv.DictWriter(f_out, fieldnames=out_fields, delimiter="\t", extrasaction="ignore")
        w.writeheader()

        for row in reader:
            kingdom = norm(row.get("kingdom","NA")) or "NA"
            sample = norm(row.get("sample","NA")) or "NA"
            record_id = norm(row.get("record_id",""))
            if not record_id:
                continue

            taxid, taxon = taxmap.get((sample, record_id), ("NA","NA"))


            status = classify_row(row, cfg)

            # ranks
            ranks = {f"rank_{rk}": get_rank(taxon, rk) for rk in RANKS}

            # write row
            out_row = dict(row)
            out_row["taxid"] = taxid
            out_row["Taxon"] = taxon
            out_row.update(ranks)
            out_row["status"] = status
            w.writerow(out_row)

            # aggregate
            agg_add(overall, (kingdom,), status)
            for rk in RANKS:
                agg_add(by_rank[rk], (kingdom, ranks[f"rank_{rk}"]), status)

            for p in split_products(row.get("products","")):
                agg_add(by_product, (kingdom, p), status)

    # write aggregates
    write_agg(Path(str(out_prefix) + ".overall.tsv"), ["kingdom"], overall)
    for rk in RANKS:
        write_agg(Path(str(out_prefix) + f".by_{rk}.tsv"), ["kingdom", rk], by_rank[rk])
    write_agg(Path(str(out_prefix) + ".by_product.tsv"), ["kingdom", "product"], by_product)

    # write a small config record for reproducibility
    cfg_path = Path(str(out_prefix) + ".params.tsv")
    with cfg_path.open("w", newline="") as f:
        w = csv.writer(f, delimiter="\t")
        w.writerow(["param","value"])
        for k in sorted(cfg.keys()):
            w.writerow([k, cfg[k]])

if __name__ == "__main__":
    main()

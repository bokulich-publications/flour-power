#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import re
from collections import defaultdict
from pathlib import Path
from typing import Dict, Tuple, Optional, Iterable

# rank extractors from strings like: d__Bacteria;...;g__Lactobacillus;s__Lactobacillus plantarum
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

def get_rank(taxon: str, rank: str) -> str:
    if not taxon:
        return "NA"
    m = RANK_PAT[rank].search(taxon)
    return m.group(1) if m else "NA"

def split_products(prod: str) -> Iterable[str]:
    if not prod:
        yield "NA"
        return
    # products are typically comma-separated in your areas table
    for p in prod.split(","):
        p = p.strip()
        yield p if p else "NA"

def load_contig_taxonomy(path: Path) -> Dict[str, Tuple[str, str]]:
    """
    Returns mapping: record_id -> (taxid, taxonomy_string)
    Accepts headers like:
      feature id    taxid    Taxon
    """
    m: Dict[str, Tuple[str, str]] = {}
    with path.open("r", newline="") as f:
        # sniff delimiter (tab)
        reader = csv.DictReader(f, delimiter="\t")
        # normalize possible header variants
        # expected keys might be exactly "feature id", "taxid", "Taxon"
        for row in reader:
            rid = row.get("feature id") or row.get("Feature ID") or row.get("feature_id") or row.get("record_id")
            taxid = row.get("taxid") or row.get("TaxID") or row.get("tax_id")
            taxon = row.get("Taxon") or row.get("taxon") or row.get("taxonomy")
            if not rid:
                continue
            m[rid] = (taxid or "NA", taxon or "NA")
    return m

def write_table(out_path: Path, header: Iterable[str], rows: Iterable[Iterable[str]]) -> None:
    with out_path.open("w", newline="") as f:
        w = csv.writer(f, delimiter="\t")
        w.writerow(list(header))
        for r in rows:
            w.writerow(list(r))

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--areas", required=True, help="Input: *.areas_with_mibig.tsv")
    ap.add_argument("--contig-tax", required=True, help="Input: contig_taxonomy_all.tsv")
    ap.add_argument("--out-prefix", required=True)
    ap.add_argument("--filter", choices=["none", "bacteria", "fungi"], default="none",
                    help="Optional taxonomy filter based on taxonomy string: d__Bacteria or k__Fungi")
    args = ap.parse_args()

    areas_path = Path(args.areas)
    tax_path = Path(args.contig_tax)
    out_prefix = Path(args.out_prefix)

    taxmap = load_contig_taxonomy(tax_path)

    # Aggregators: key -> [known_count, unknown_count]
    overall = defaultdict(lambda: [0, 0])                    # (kingdom_label,) -> counts
    by_genus = defaultdict(lambda: [0, 0])                   # (kingdom_label, genus) -> counts
    by_species = defaultdict(lambda: [0, 0])                 # (kingdom_label, species) -> counts
    by_product = defaultdict(lambda: [0, 0])                 # (kingdom_label, product) -> counts
    by_phylum = defaultdict(lambda: [0, 0])                  # (kingdom_label, phylum) -> counts
    by_class = defaultdict(lambda: [0, 0])                   # (kingdom_label, class) -> counts
    by_order = defaultdict(lambda: [0, 0])                   # (kingdom_label, order) -> counts
    by_family = defaultdict(lambda: [0, 0])                  # (kingdom_label, family) -> counts


    # Input areas table: your columns include kingdom, sample, record_id, record_name, area_idx, start, end, products, ... mibig_has_hit ...
    with areas_path.open("r", newline="") as f:
        reader = csv.DictReader(f, delimiter="\t")

        # identify columns robustly
        # record id column could be "record_id" or the 3rd column name
        fieldnames = reader.fieldnames or []
        # required
        if "mibig_has_hit" not in fieldnames:
            raise SystemExit("ERROR: areas file does not contain 'mibig_has_hit'. Use the annotated table.")

        # attempt to find record_id
        record_col = "record_id" if "record_id" in fieldnames else fieldnames[2]
        products_col = "products" if "products" in fieldnames else ("product" if "product" in fieldnames else None)
        kingdom_col = "kingdom" if "kingdom" in fieldnames else fieldnames[0]

        for row in reader:
            record_id = row.get(record_col, "")
            kingdom_label = row.get(kingdom_col, "NA")
            prod = row.get(products_col, "") if products_col else ""

            mibig = row.get("mibig_has_hit", "0")
            is_known = (str(mibig).strip() == "1")

            taxid, taxon = taxmap.get(record_id, ("NA", "NA"))

            # optional filtering
            if args.filter == "bacteria":
                if "d__Bacteria" not in (taxon or ""):
                    continue
            elif args.filter == "fungi":
                if "k__Fungi" not in (taxon or ""):
                    continue
            phylum = get_rank(taxon, "phylum")
            class_ = get_rank(taxon, "class")
            order = get_rank(taxon, "order")
            family = get_rank(taxon, "family")
            genus = get_rank(taxon, "genus")
            species = get_rank(taxon, "species")


            # update counts
            tgt = 0 if is_known else 1  # index: 0=known, 1=unknown
            overall[(kingdom_label,)][tgt] += 1
            by_phylum[(kingdom_label, phylum)][tgt] += 1
            by_class[(kingdom_label, class_)][tgt] += 1
            by_order[(kingdom_label, order)][tgt] += 1
            by_family[(kingdom_label, family)][tgt] += 1
            by_genus[(kingdom_label, genus)][tgt] += 1
            by_species[(kingdom_label, species)][tgt] += 1

            for p in split_products(prod):
                by_product[(kingdom_label, p)][tgt] += 1

    def rows_with_fracs(dct, key_cols):
        # output: key_cols + known, unknown, total, frac_unknown, frac_known
        for key, (known, unknown) in sorted(dct.items(), key=lambda x: (x[0], -(x[1][0]+x[1][1]))):
            total = known + unknown
            if total == 0:
                fu = 0.0
                fk = 0.0
            else:
                fu = unknown / total
                fk = known / total
            yield [*key, str(known), str(unknown), str(total), f"{fu:.6f}", f"{fk:.6f}"]

    # Write outputs
    write_table(
        Path(str(out_prefix) + ".overall_known_unknown.tsv"),
        ["kingdom", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(overall, 1)
    )
    write_table(
        Path(str(out_prefix) + ".by_genus_known_unknown.tsv"),
        ["kingdom", "genus", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_genus, 2)
    )
    write_table(
        Path(str(out_prefix) + ".by_species_known_unknown.tsv"),
        ["kingdom", "species", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_species, 2)
    )
    write_table(
        Path(str(out_prefix) + ".by_phylum_known_unknown.tsv"),
        ["kingdom", "phylum", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_phylum, 2)
    )
    write_table(
        Path(str(out_prefix) + ".by_class_known_unknown.tsv"),
        ["kingdom", "class", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_class, 2)
    )
    write_table(
        Path(str(out_prefix) + ".by_order_known_unknown.tsv"),
        ["kingdom", "order", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_order, 2)
    )
    write_table(
        Path(str(out_prefix) + ".by_family_known_unknown.tsv"),
        ["kingdom", "family", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_family, 2)
    )
    write_table(
        Path(str(out_prefix) + ".by_product_known_unknown.tsv"),
        ["kingdom", "product", "known_mibig", "unknown_predicted", "total", "frac_unknown", "frac_known"],
        rows_with_fracs(by_product, 2)
    )

if __name__ == "__main__":
    main()


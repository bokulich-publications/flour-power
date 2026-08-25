#!/usr/bin/env python3
import sys
from collections import defaultdict

"""
1) Remove duplicate CDS features that have identical (seqid, start, end, strand).
2) Ensure unique CDS identifiers for antiSMASH mapping:
   - Make CDS "ID" unique (and also "Name" if present).
   - If ID missing, create one based on coordinates.
   - If duplicate ID occurs, append a suffix.

Preserves comments and non-CDS features unchanged.
"""

def parse_attrs(attr_str: str):
    d = {}
    order = []
    if not attr_str or attr_str == ".":
        return d, order
    for item in attr_str.split(";"):
        item = item.strip()
        if not item:
            continue
        if "=" in item:
            k, v = item.split("=", 1)
            k = k.strip()
            v = v.strip()
            d[k] = v
            order.append(k)
        else:
            # malformed; keep as a pseudo-key
            k = item.strip()
            d[k] = ""
            order.append(k)
    return d, order

def format_attrs(d, order):
    # Keep original order where possible; append any new keys at end.
    seen = set()
    parts = []
    for k in order:
        if k in d and k not in seen:
            seen.add(k)
            if d[k] == "":
                parts.append(k)
            else:
                parts.append(f"{k}={d[k]}")
    for k in d:
        if k not in seen:
            if d[k] == "":
                parts.append(k)
            else:
                parts.append(f"{k}={d[k]}")
    return ";".join(parts) if parts else "."

def main(gff_in: str, gff_out: str) -> None:
    # For coordinate-dedup
    seen_coords = set()

    # For ID dedup
    id_counts = defaultdict(int)

    kept_cds = 0
    dropped_dup_coords = 0
    renamed_ids = 0
    created_ids = 0

    with open(gff_in, "r") as fin, open(gff_out, "w") as fout:
        for line in fin:
            if not line.strip() or line.startswith("#"):
                fout.write(line)
                continue

            parts = line.rstrip("\n").split("\t")
            if len(parts) < 9:
                fout.write(line)
                continue

            seqid, source, ftype, start, end, score, strand, phase, attrs = parts

            if ftype != "CDS":
                fout.write(line)
                continue

            # 1) drop exact duplicate CDS coordinates
            coord_key = (seqid, start, end, strand)
            if coord_key in seen_coords:
                dropped_dup_coords += 1
                continue
            seen_coords.add(coord_key)

            # 2) ensure unique mapping name/ID
            d, order = parse_attrs(attrs)

            # antiSMASH most commonly uses ID; some GFFs rely on Name
            # We will enforce uniqueness of ID and also Name (if present).
            base_id = d.get("ID", "").strip()
            if not base_id:
                # Create a stable ID using coordinates
                base_id = f"cds|{seqid}:{start}-{end}:{strand}"
                d["ID"] = base_id
                if "ID" not in order:
                    order.append("ID")
                created_ids += 1

            # If duplicate, rename with suffix
            id_counts[base_id] += 1
            if id_counts[base_id] > 1:
                new_id = f"{base_id}__dup{id_counts[base_id]}"
                d["ID"] = new_id
                renamed_ids += 1

            # Also harmonise Name: make it exist + unique (helps if antiSMASH uses Name)
            # If Name exists, keep base but make unique; if missing, set to ID.
            base_name = d.get("Name", "").strip()
            if not base_name:
                d["Name"] = d["ID"]
                if "Name" not in order:
                    order.append("Name")
            else:
                # ensure uniqueness of Name similarly
                # track separately using id_counts on "NAME::<name>"
                nk = f"NAME::{base_name}"
                id_counts[nk] += 1
                if id_counts[nk] > 1:
                    d["Name"] = f"{base_name}__dup{id_counts[nk]}"
                    renamed_ids += 1

            parts[8] = format_attrs(d, order)
            fout.write("\t".join(parts) + "\n")
            kept_cds += 1

    sys.stderr.write(
        "[dedup_gff_cds] "
        f"kept_CDS={kept_cds} "
        f"dropped_duplicate_coords={dropped_dup_coords} "
        f"created_missing_ID={created_ids} "
        f"renamed_duplicate_ID_or_Name={renamed_ids}\n"
    )

if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.stderr.write("Usage: dedup_gff_cds.py input.gff output.gff\n")
        sys.exit(2)
    main(sys.argv[1], sys.argv[2])

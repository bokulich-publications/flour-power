#!/usr/bin/env python3
import argparse
from pathlib import Path
import pandas as pd

FASTA_SUFFIXES = (".fna", ".fasta", ".fa")

def read_tsv(path):
    # pandas handles .gz via compression="infer"
    return pd.read_csv(path, sep="\t", index_col=0, compression="infer")

def normalize_index(df, strip_fasta_suffix: bool):
    if not strip_fasta_suffix:
        return df
    idx = df.index.astype(str)
    for suf in FASTA_SUFFIXES:
        idx = idx.str.removesuffix(suf)
    df.index = idx
    return df

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--old", required=True, help="Old trait TSV (existing DB)")
    ap.add_argument("--new", required=True, help="New trait TSV (just built from eggNOG)")
    ap.add_argument("--out", required=True, help="Output merged TSV")
    ap.add_argument("--prefer", choices=["new", "old", "sum"], default="new",
                    help="If genome ID exists in both: take new, old, or sum")
    ap.add_argument("--ref-fasta", default="", help="Optional FASTA to filter rows to included genomes")
    ap.add_argument("--strip-fasta-suffix", action="store_true", help="Strip .fna/.fasta/.fa from genome IDs")
    ap.add_argument("--report", default="", help="Write merge summary to this file")
    args = ap.parse_args()

    old = read_tsv(args.old)
    new = read_tsv(args.new)

    old = normalize_index(old, args.strip_fasta_suffix)
    new = normalize_index(new, args.strip_fasta_suffix)

    # align columns (outer union)
    old, new = old.align(new, join="outer", axis=1, fill_value=0)

    overlap = old.index.intersection(new.index)
    if len(overlap) > 0:
        if args.prefer == "new":
            old = old.drop(index=overlap)
        elif args.prefer == "old":
            new = new.drop(index=overlap)
        elif args.prefer == "sum":
            old.loc[overlap] = old.loc[overlap] + new.loc[overlap]
            new = new.drop(index=overlap)

    merged = pd.concat([old, new], axis=0)
    merged = merged.fillna(0)

    if args.ref_fasta:
        from Bio import SeqIO
        ref_ids = {rec.id for rec in SeqIO.parse(args.ref_fasta, "fasta")}
        means = merged.index.isin(ref_ids)
        merged = merged.loc[means]

    # enforce integer-ish output (counts)
    merged = merged.astype("int64", errors="ignore")

    merged.to_csv(args.out, sep="\t")
    msg = f"[OK] merged rows={merged.shape[0]} cols={merged.shape[1]} -> {args.out}"
    print(msg)
    if args.report:
        outp = Path(args.report)
        outp.parent.mkdir(parents=True, exist_ok=True)
        with outp.open("w") as f:
            f.write(msg + "\n")
            f.write(f"old_rows={old.shape[0]}\n")
            f.write(f"new_rows={new.shape[0]}\n")
            f.write(f"overlap={len(overlap)}\n")

if __name__ == "__main__":
    main()

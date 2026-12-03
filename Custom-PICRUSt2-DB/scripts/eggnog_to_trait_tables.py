#!/usr/bin/env python3
import re
from pathlib import Path
import pandas as pd

IN_DIR = Path("/cluster/scratch/neugebam/eggnog_out")

OUT_KO = Path("/cluster/home/neugebam/data/custom-picrust2-db/traits/ko/ko_counts.tsv")
OUT_EC = Path("/cluster/home/neugebam/data/custom-picrust2-db/traits/ec/ec_counts.tsv")
qc_out = Path("/cluster/home/neugebam/data/custom-picrust2-db/traits/trait_qc_summary.tsv")

# ensure output dirs exist
OUT_KO.parent.mkdir(parents=True, exist_ok=True)
OUT_EC.parent.mkdir(parents=True, exist_ok=True)
qc_out.parent.mkdir(parents=True, exist_ok=True)

KO_RE = re.compile(r"\bK\d{5}\b")
EC_RE = re.compile(r"\b(?:\d+\.){3}\d+\b")

def parse_file(path: Path):
    ko_counts = {}
    ec_counts = {}
    gene_count = 0

    with path.open("r", errors="replace") as f:
        for line in f:
            if not line.strip():
                continue
            if line.startswith("#"):
                continue
            gene_count += 1

            for ko in KO_RE.findall(line):
                ko_counts[ko] = ko_counts.get(ko, 0) + 1
            for ec in EC_RE.findall(line):
                ec_counts[ec] = ec_counts.get(ec, 0) + 1

    return gene_count, ko_counts, ec_counts

rows_ko = []
rows_ec = []
qc = []

for f in sorted(IN_DIR.glob("*.emapper.annotations")):
    genome = f.name.replace(".emapper.annotations", "")
    genes, kos, ecs = parse_file(f)

    qc.append({
        "Genome": genome,
        "Genes": genes,
        "Unique_KOs": len(kos),
        "KO_hits": sum(kos.values()),
        "Unique_ECs": len(ecs),
        "EC_hits": sum(ecs.values()),
    })

    rowk = {"Genome": genome}
    rowk.update(kos)
    rows_ko.append(rowk)

    rowe = {"Genome": genome}
    rowe.update(ecs)
    rows_ec.append(rowe)

ko_df = pd.DataFrame(rows_ko).fillna(0).set_index("Genome")
ec_df = pd.DataFrame(rows_ec).fillna(0).set_index("Genome")

if ko_df.shape[1] > 0:
    ko_df = ko_df.astype(int).reindex(sorted(ko_df.columns), axis=1)
if ec_df.shape[1] > 0:
    ec_df = ec_df.astype(int).reindex(sorted(ec_df.columns), axis=1)

ko_df.to_csv(OUT_KO, sep="\t")
ec_df.to_csv(OUT_EC, sep="\t")

qc_df = pd.DataFrame(qc).sort_values("Genome")
qc_df.to_csv(qc_out, sep="\t", index=False)

print(f"Wrote KO table: {OUT_KO}  (genomes={ko_df.shape[0]}, KOs={ko_df.shape[1]})")
print(f"Wrote EC table: {OUT_EC}  (genomes={ec_df.shape[0]}, ECs={ec_df.shape[1]})")
print(f"Wrote QC:       {qc_out}")

#!/bin/bash
#SBATCH -J copy_fastq
#SBATCH -o copy_fastq_%j.out
#SBATCH -e copy_fastq_%j.err
#SBATCH -p vm-small
#SBATCH -N 1
#SBATCH -n 1
#SBATCH -t 01:00:00

# ---- settings ----
META=/scratch/019196/reneem/DOX_ChIP/p53_sample_metadata.tsv      # <-- where you uploaded it
SRC=/scratch/09196/reneem/DOX_ChIP/fastq_files/merged_files
DEST=/scratch/09196/reneem/Geodataset/p53_chip
DRY_RUN=0    # 1 = only print what would happen, 0 = actually copy
# ------------------

mkdir -p "$DEST"

# Pull sample_ID and new_name by column *name*, so column order doesn't matter
tr -d '\r' < "$META" | awk -F'\t' '
  NR==1 { for (i=1; i<=NF; i++) h[$i]=i; next }
  { print $h["sample_ID"] "\t" $h["new_name"] }' > copy_map.tsv

echo "Samples in map: $(wc -l < copy_map.tsv)  (expect 16)"

missing=0; mismatch=0
while IFS=$'\t' read -r id new; do
  for r in R1 R2; do
    src="$SRC/${id}_${r}.fastq.gz"
    dst="$DEST/${new}_${r}.fastq.gz"

    if [[ ! -f "$src" ]]; then
      echo "MISSING: $src"; missing=$((missing+1)); continue
    fi

    if [[ $DRY_RUN -eq 1 ]]; then
      echo "[dry run] $(basename "$src") -> $(basename "$dst")"
    else
      rsync -av --partial --ignore-existing "$src" "$dst"
      cmp -s "$src" "$dst" || { echo "MISMATCH: $dst"; mismatch=$((mismatch+1)); }
    fi
  done
done < copy_map.tsv

echo "Done. Missing sources: $missing   Mismatched copies: $mismatch"

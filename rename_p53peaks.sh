#!/bin/bash
# ---- settings ----
META=/scratch/09196/reneem/DOX_ChIP/DOX_p53_sample_metadata.tsv      # <-- where you uploaded it
DIR=/scratch/09196/reneem/Geodataset/p53_chip
DRY_RUN=0    # 1 = only print, 0 = actually move
# file types to move; add "_q0.05_peaks.xls" and/or "_q0.05_summits.bed" if you want them too
SUFFIXES=("_q0.05_peaks.narrowPeak")
# ------------------

# sample_ID + new_name for the p53 ChIPs only (inputs have no peak calls)
tr -d '\r' < "$META" | awk -F'\t' '
  NR==1 { for (i=1; i<=NF; i++) h[$i]=i; next }
  $h["antibody"]=="p53" { print $h["sample_ID"] "\t" $h["new_name"] }' > peak_map.tsv

echo "p53 samples in map: $(wc -l < peak_map.tsv)  (expect 8)"

while IFS=$'\t' read -r id new; do
  # old directory, e.g. MCW_SP_ChIP33_VEH_p53_Ind2
  mapfile -t found < <(find "$DIR" -maxdepth 1 -type d -name "${id}_*")
  if [[ ${#found[@]} -ne 1 ]]; then
    echo "PROBLEM: found ${#found[@]} directories for $id"; continue
  fi
  olddir=${found[0]}; oldbase=$(basename "$olddir")

  for suf in "${SUFFIXES[@]}"; do
    src="$olddir/${oldbase}${suf}"
    dst="$DIR/${new}${suf}"
    if [[ ! -f "$src" ]]; then echo "MISSING: $src"; continue; fi
    if [[ -e "$dst" ]];   then echo "EXISTS, skipping: $dst"; continue; fi
    if [[ $DRY_RUN -eq 1 ]]; then
      echo "[dry run] $oldbase/$(basename "$src") -> $(basename "$dst")"
    else
      mv "$src" "$dst"
    fi
  done
done < peak_map.tsv

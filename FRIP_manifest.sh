#!/bin/bash

BASE="/scratch/09196/reneem/DOX_ChIP"

OUT="${BASE}/FRiP_manifest.tsv"

echo -e "pipeline\tbam\tpeaks" > "$OUT"


# ------------------------------------------------------------
# MAPQ30 BAMs + q0.05 MACS3 peaks
# ------------------------------------------------------------
PEAK_DIR="${BASE}/macs3_out_q05"
BAM_DIR="${BASE}/bam_folder"

find "$PEAK_DIR" -type f -name "*_peaks.narrowPeak" | sort | while read -r PEAK; do

    # Extract e.g. MCW_SP_ChIP27
    SAMPLE=$(basename "$PEAK" | grep -o '^MCW_SP_ChIP[0-9]\+')

    BAM="${BAM_DIR}/${SAMPLE}.proper_MAPQ30.canonical.dedup.noblack.sorted.bam"

    if [[ -f "$BAM" ]]; then
        echo -e "MAPQ30_q05\t${BAM}\t${PEAK}" >> "$OUT"
    else
        echo "WARNING: BAM not found for $SAMPLE" >&2
        echo "Expected: $BAM" >&2
    fi

done


# ------------------------------------------------------------
# MAPQ1 BAMs + MAPQ1 MACS3 peaks
# ------------------------------------------------------------
PEAK_DIR="${BASE}/macs3_out_MAPQ1"
BAM_DIR="${BASE}/bam_folder_MAPQ1"

find "$PEAK_DIR" -type f -name "*_peaks.narrowPeak" | sort | while read -r PEAK; do

    SAMPLE=$(basename "$PEAK" | grep -o '^MCW_SP_ChIP[0-9]\+')

    BAM="${BAM_DIR}/${SAMPLE}.proper_MAPQ1.canonical.dedup.noblack.sorted.bam"

    if [[ -f "$BAM" ]]; then
        echo -e "MAPQ1\t${BAM}\t${PEAK}" >> "$OUT"
    else
        echo "WARNING: BAM not found for $SAMPLE" >&2
        echo "Expected: $BAM" >&2
    fi

done


# ------------------------------------------------------------
# MAPQ10 BAMs + MAPQ10 MACS3 peaks
# ------------------------------------------------------------
PEAK_DIR="${BASE}/macs3_out_MAPQ10"
BAM_DIR="${BASE}/bam_folder_MAPQ10"

find "$PEAK_DIR" -type f -name "*_peaks.narrowPeak" | sort | while read -r PEAK; do

    SAMPLE=$(basename "$PEAK" | grep -o '^MCW_SP_ChIP[0-9]\+')

    BAM="${BAM_DIR}/${SAMPLE}.proper_MAPQ10.canonical.dedup.noblack.sorted.bam"

    if [[ -f "$BAM" ]]; then
        echo -e "MAPQ10\t${BAM}\t${PEAK}" >> "$OUT"
    else
        echo "WARNING: BAM not found for $SAMPLE" >&2
        echo "Expected: $BAM" >&2
    fi

done


echo
echo "Manifest written to:"
echo "$OUT"

echo
echo "Number of BAM/peak pairs:"
tail -n +2 "$OUT" | wc -l

###thanks to chat gpt

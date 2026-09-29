#!/bin/bash
#SBATCH -J bam_to_bw
#SBATCH -o bam_to_bw.%j.out
#SBATCH -p vm-small
#SBATCH -N 1
#SBATCH -n 1
#SBATCH --cpus-per-task=8
#SBATCH -t 04:00:00


module load tacc-apptainer

set -euo pipefail

BASE_DIR="/scratch/09196/reneem/DOX_ChIP/bam_folder"
CONTAINER="/scratch/09196/reneem/DOX_ChIP/deeptools_3.5.5.sif"
BW_BASE="/scratch/09196/reneem/DOX_ChIP/big_wig_MAPQ30"

SAMPLE_INFO="/scratch/09196/reneem/DOX_ChIP/DOX_ChIP_samplenames.txt"

THREADS=8

mkdir -p "$BW_BASE"

find "$BASE_DIR" -name "*.bam" | while read -r bam; do

    # Get sample name from BAM filename
    # Example: MCW_SP_ChIP27.proper_MAPQ1.canonical.dedup.noblack.sorted.bam
    bam_base=$(basename "$bam")
    sample_name=$(echo "$bam_base" | cut -d "." -f 1)

    echo "Processing BAM: $bam"
    echo "Sample name: $sample_name"

    # Pull metadata from sample info file
    individual=$(awk -v s="$sample_name" 'BEGIN{FS=OFS="\t"} NR>1 && $1==s {print $3}' "$SAMPLE_INFO")
    treatment=$(awk -v s="$sample_name" 'BEGIN{FS=OFS="\t"} NR>1 && $1==s {print $4}' "$SAMPLE_INFO")
    antibody=$(awk -v s="$sample_name" 'BEGIN{FS=OFS="\t"} NR>1 && $1==s {print $5}' "$SAMPLE_INFO")

    # Check that metadata was found
    if [[ -z "$individual" || -z "$treatment" || -z "$antibody" ]]; then
        echo "WARNING: Metadata not found for $sample_name. Skipping."
        continue
    fi

    # Build cleaner output name
    outfile="${BW_BASE}/${individual}_${treatment}_${antibody}_${sample_name}.CPM.bw"

    echo "Output bigWig: $outfile"

    # Skip if already converted
    if [[ -f "$outfile" ]]; then
        echo "Skipping existing file: $outfile"
        continue
    fi

    apptainer exec "$CONTAINER" bamCoverage \
        -b "$bam" \
        -o "$outfile" \
        --normalizeUsing CPM \
        --binSize 10 \
        --extendReads \
        -p "$THREADS"

    echo "Finished: $outfile"
    echo

done

echo "All BAM files converted to bigWig."

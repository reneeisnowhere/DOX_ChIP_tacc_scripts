#!/bin/bash

#SBATCH -J FRiP
#SBATCH -o FRiP.%A.%a.out
#SBATCH -e FRiP.%A.%a.err
#SBATCH -p vm-small
#SBATCH -N 1
#SBATCH -n 1
#SBATCH --cpus-per-task=2
#SBATCH -t 12:00:00
#SBATCH --array=1-16%4

module unload xalt
module load tacc-apptainer
module load biocontainers
module load bedtools


BASE="/scratch/09196/reneem/DOX_ChIP"
TMP_COLLATE="${BASE}/frip_tmp"
SAMTOOLS_IMG="/scratch/09196/reneem/DOX_ChIP/samtools_1.9--h91753b0_5.sif"
MANIFEST="${BASE}/FRiP_manifest.tsv"
OUTDIR="${BASE}/FRiP_results"

mkdir -p "$OUTDIR" "$TMP_COLLATE"


N_ARRAY_TASKS=16


TOTAL_SAMPLES=$(( $(wc -l < "$MANIFEST") - 1 ))
# Account for header line

echo "FRiP ARRAY JOB"
echo "SLURM Job ID:       $SLURM_JOB_ID"
echo "Array Task ID:      $SLURM_ARRAY_TASK_ID"
echo "Manifest entries:   $TOTAL_SAMPLES"

INDEX=$SLURM_ARRAY_TASK_ID

while [[ $INDEX -le $TOTAL_SAMPLES ]]; do

    echo
    echo "#########################################"
    echo "Processing manifest entry $INDEX"
    echo "#########################################"


    # Manifest line 1 is the header, so data entry 1
    # corresponds to line 2.
    LINE=$((INDEX + 1))


    # --------------------------------------------------------
    # Read manifest entry
    # --------------------------------------------------------

    IFS=$'\t' read -r PIPELINE BAM PEAKS < <(
        sed -n "${LINE}p" "$MANIFEST"
    )


    # Check that manifest entry was successfully read
    if [[ -z "$PIPELINE" || -z "$BAM" || -z "$PEAKS" ]]; then

        echo "ERROR: Invalid manifest entry at data row $INDEX"
        echo "Skipping this entry."

        INDEX=$((INDEX + N_ARRAY_TASKS))
        continue

    fi


    # --------------------------------------------------------
    # Extract sample ID
    # --------------------------------------------------------

    SAMPLE=$(basename "$BAM" | grep -o '^MCW_SP_ChIP[0-9]\+')


    echo
    echo "Sample:   $SAMPLE"
    echo "Pipeline: $PIPELINE"
    echo "BAM:      $BAM"
    echo "Peaks:    $PEAKS"
    echo


    # --------------------------------------------------------
    # Check input files
    # --------------------------------------------------------

    if [[ ! -f "$BAM" ]]; then

        echo "ERROR: BAM does not exist:"
        echo "$BAM"

        INDEX=$((INDEX + N_ARRAY_TASKS))
        continue

    fi


    if [[ ! -f "$PEAKS" ]]; then

        echo "ERROR: Peak file does not exist:"
        echo "$PEAKS"

        INDEX=$((INDEX + N_ARRAY_TASKS))
        continue

    fi


# Temporary fragment BED file
TMPBED="${TMP_COLLATE}/${SAMPLE}_${PIPELINE}_${SLURM_JOB_ID}_${SLURM_ARRAY_TASK_ID}_${INDEX}.fragments.bed"
COLLATE_PREFIX="${TMP_COLLATE}/${SAMPLE}_${PIPELINE}_${SLURM_JOB_ID}_${SLURM_ARRAY_TASK_ID}_${INDEX}.collate"

# ------------------------------------------------------------
# Convert paired-end BAM to one BED interval per fragment.
#
# samtools collate places mates together without requiring
# creation of a permanent name-sorted BAM.
#
# For each pair:
# fragment start = leftmost mate start
# fragment end   = rightmost mate end
# ------------------------------------------------------------
echo "Creating fragment BED.."

apptainer exec "$SAMTOOLS_IMG" samtools collate \
    -O \
    "$BAM" \
    "$COLLATE_PREFIX" |
bedtools bamtobed \
    -bedpe \
    -i stdin |
awk 'BEGIN{OFS="\t"}
     $1 == $4 {
         start = ($2 < $5 ? $2 : $5)
         end   = ($3 > $6 ? $3 : $6)

         if (end > start)
             print $1, start, end
     }' \
> "$TMPBED"

if [[ ! -s "$TMPBED" ]]; then

        echo "ERROR: Fragment BED is empty for $SAMPLE"

        rm -f "$TMPBED"
        rm -f "${COLLATE_PREFIX}"*

        INDEX=$((INDEX + N_ARRAY_TASKS))
        continue

    fi


# ------------------------------------------------------------
# Total number of fragments
# ------------------------------------------------------------

TOTAL=$(wc -l < "$TMPBED")


# ------------------------------------------------------------
# Number of fragments overlapping at least one peak
#
# -u = report each fragment only once even if it overlaps
#      multiple peaks
# ------------------------------------------------------------

IN_PEAKS=$(
    bedtools intersect \
        -u \
        -a "$TMPBED" \
        -b "$PEAKS" |
    wc -l
)


# ------------------------------------------------------------
# Calculate FRiP
# ------------------------------------------------------------

FRIP=$(awk -v x="$IN_PEAKS" -v n="$TOTAL" \
    'BEGIN {
        if (n > 0)
            printf "%.6f", x/n;
        else
            print "NA"
    }')


echo
echo "Total fragments:        $TOTAL"
echo "Fragments within peaks: $IN_PEAKS"
echo "FRiP:                   $FRIP"


# Individual result file
RESULT="${OUTDIR}/${SAMPLE}_${PIPELINE}_FRiP.tsv"

echo -e "sample\tpipeline\ttotal_fragments\tfragments_in_peaks\tFRiP\tbam\tpeaks" > "$RESULT"

echo -e "${SAMPLE}\t${PIPELINE}\t${TOTAL}\t${IN_PEAKS}\t${FRIP}\t${BAM}\t${PEAKS}" \
    >> "$RESULT"


rm -f "$TMPBED"
rm -f "$COLLATE_PREFIX"
echo
echo "Finished $SAMPLE $PIPELINE"

 # --------------------------------------------------------
    # Move this array task to its next manifest entry.
    #
    # Example:
    # Task 1:  1 -> 17 -> 33 -> 49...
    # Task 16: 16 -> 32 -> 48 -> 64...
    # --------------------------------------------------------

    INDEX=$((INDEX + N_ARRAY_TASKS))

done


echo
echo "========================================="
echo "Array task $SLURM_ARRAY_TASK_ID complete."
echo "========================================="

#!/bin/bash
#SBATCH -J count_frags
#SBATCH -o count_frags_%j.out
#SBATCH -e count_frags_%j.err
#SBATCH -p vm-small
#SBATCH -N 1
#SBATCH -n 4
#SBATCH -t 01:00:00

module load tacc-apptainer              # on LS6 you may need: module load biocontainers samtools


SIF=/scratch/09196/reneem/DOX_ChIP/samtools_1.9--h91753b0_5.sif

BAMDIR=/scratch/09196/reneem/DOX_ChIP/bam_folder_MAPQ10
OUT=fragment_counts_MAPQ10.tsv

printf "sample_ID\ttotal_fragments_bam\n" > "$OUT"

# 8 p53 ChIPs (for validation) then 8 inputs
for id in 33 34 41 42 53 54 57 58  37 38 47 48 59 60 61 62; do
  s=MCW_SP_ChIP${id}
  bam=${BAMDIR}/${s}.proper_MAPQ10.canonical.dedup.noblack.sorted.bam
  # fragments = properly paired read 1s, primary alignments only
  n=$(apptainer exec --bind /scratch "$SIF" samtools view -@ 4 -c -f 66 -F 2304 "$bam")
  printf "%s\t%s\n" "$s" "$n" >> "$OUT"
done

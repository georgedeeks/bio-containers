#!/usr/bin/env bash
#SBATCH --job-name=phenix-resolve
#SBATCH --partition=tsl-short
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=16G
#SBATCH --time=02:00:00
#SBATCH --output=%x-%j.out
# The site header reads unset variables and uses cat | head pipelines. Load it
# before enabling strict flags; preserve the site's generated loader unchanged.
source /tsl/software/testing/bin/Phenix-2.3.6249 || exit $?
set -euo pipefail
cd "$SLURM_SUBMIT_DIR"
# Supply two unmasked half maps and a sequence file. Submit from their project
# directory under /tsl or /hpc-home. Resources are an example, not a benchmark.
# Keep child processes within this allocation; do not submit nested queue jobs.
phenix.resolve_cryo_em half_map_1.mrc half_map_2.mrc seq_file=sequence.fasta \
    multiprocessing=multiprocessing nproc="$SLURM_CPUS_PER_TASK" \
    density_modify_with_model=False

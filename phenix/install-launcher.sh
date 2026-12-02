#!/usr/bin/env bash
# The downloaded launcher and run.slurm must be alongside this script.
set -euo pipefail
source_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
install_dir="${1:-/tsl/software/testing/phenix/2.3.6249/x86_64}"
[[ "$install_dir" == /* && -r "$install_dir/phenix.sif" ]] || {
    printf 'Pass the absolute installation directory containing phenix.sif.\n' >&2
    exit 2
}
launcher="$source_dir/phenix-cli"
[[ -r "$launcher" ]] || launcher="$source_dir/bin/phenix-cli"
[[ -r "$launcher" && -r "$source_dir/run.slurm" ]] || {
    printf 'Download phenix-cli and run.slurm alongside this script first.\n' >&2
    exit 2
}
install -d "$install_dir/bin" "$install_dir/examples"
install -m 755 "$launcher" "$install_dir/bin/phenix-cli"
install -m 644 "$source_dir/run.slurm" "$install_dir/examples/run.slurm"
for program in phenix.resolve_cryo_em phenix.python phenix.refine phenix.real_space_refine phenix.molprobity phenix.pdbtools; do
    target="$install_dir/bin/$program"
    if [[ -L "$target" && "$(readlink "$target")" == phenix-cli ]]; then
        continue
    fi
    # Refuse to replace another executable or link.
    ln -s phenix-cli "$target"
done
printf 'Installed Phenix launchers in %s/bin\n' "$install_dir"
printf 'Register phenix-2.3.6249 with the site wrapper creator; see README.\n'

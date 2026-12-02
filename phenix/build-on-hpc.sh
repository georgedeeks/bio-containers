#!/usr/bin/env bash
# Build on software23 without root, fakeroot, custom binds or a registry upload.
# The installer is obtained separately with download-installer.py.
set -euo pipefail
source_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
installer=${1:?Pass the absolute path to the verified Phenix installer}
output=${2:-/tsl/software/testing/phenix/2.3.6249/x86_64/phenix.sif}
[[ $(hostname -s) == software23 ]] || { echo 'Run this TSL build on software23.' >&2; exit 2; }
[[ "$installer" == /* && -r "$installer" && "$output" == /tsl/* && -d "$(dirname "$output")" && ! -e "$output" ]] || {
    echo 'Use a readable absolute installer path and a new SIF path in an existing directory under /tsl.' >&2
    exit 2
}
command -v apptainer >/dev/null || { echo 'First run: ml load apptainer' >&2; exit 2; }
command -v mksquashfs >/dev/null || { echo 'The site mksquashfs command is required.' >&2; exit 2; }
python3 - <<'PY'
import shutil
free = shutil.disk_usage('/tmp').free / 1024**3
if free < 50:
    raise SystemExit(f'Only {free:.1f} GiB free in node-local /tmp; require 50 GiB for this build.')
PY
build_dir=$(mktemp -d /tmp/phenix-local-build.XXXXXX)
printf 'Build files and logs: %s\n' "$build_dir"
# Retain the task directory on failure for diagnosis; remove it after verifying
# the deployed SIF. No unrelated build or cache directories are touched.
export APPTAINER_TMPDIR="$build_dir/tmp"
export APPTAINER_DISABLE_CACHE=true
mkdir -p "$APPTAINER_TMPDIR" "$build_dir/install-tmp"
base=$(awk '$1 == "FROM" {print $2; exit}' "$source_dir/Dockerfile")
[[ "$base" == *@sha256:* ]] || { echo 'A digest-pinned base is required.' >&2; exit 2; }
rootfs="$build_dir/rootfs"
apptainer build --sandbox "$rootfs" "docker://$base"
# These are mount points for existing site binds, not additional user binds.
mkdir -p "$rootfs"/{hpc-home,jic,nbi,ei,tsl,qib}
cp "$installer" "$build_dir/Phenix-2.3-6249-Linux-x86_64.sh"
cp "$source_dir/installer.sha256" "$build_dir/SHA256SUMS"
(cd "$build_dir" && sha256sum --check SHA256SUMS)
mount_options=()
[[ -e /usr/local/lib64/rc_preload.so ]] || mount_options+=(--no-mount /usr/local/lib64/rc_preload.so)
export APPTAINERENV_TMPDIR="$build_dir/install-tmp"
export APPTAINERENV_OMP_NUM_THREADS=1
export APPTAINERENV_OPENBLAS_NUM_THREADS=1
apptainer exec --writable --cleanenv --no-eval "${mount_options[@]}" \
    --pwd "$build_dir" "$rootfs" bash "$build_dir/Phenix-2.3-6249-Linux-x86_64.sh" \
    -b -m -p /opt/phenix-2.3-6249 > "$build_dir/install.log" 2>&1
mkdir -p "$rootfs/opt/container-info"
cp "$build_dir/SHA256SUMS" "$rootfs/opt/container-info/installer-SHA256SUMS"
cp "$rootfs/opt/phenix-2.3-6249/conda-meta/initial-state.explicit.txt" "$rootfs/opt/container-info/conda-explicit.txt"
install -m 755 "$source_dir/container-cli" "$rootfs/usr/local/bin/phenix-cli"
install -m 644 "$source_dir/smoke-test.py" "$rootfs/opt/container-info/phenix-smoke-test.py"
printf '%s\n' 'export PHENIX_INSTALL=/opt/phenix-2.3-6249' 'export PYTHONDONTWRITEBYTECODE=1' \
    > "$rootfs/.singularity.d/env/91-phenix.sh"
printf '%s\n' '#!/bin/sh' 'exec phenix-cli --check-install "$@"' > "$rootfs/.singularity.d/runscript"
chmod 755 "$rootfs/.singularity.d/runscript"
chmod -R a+rX "$rootfs/opt/phenix-2.3-6249" "$rootfs/opt/container-info"
printf 'Base: %s\nInstaller: %s\n' "$base" "$(cat "$source_dir/installer.sha256")" \
    > "$rootfs/opt/container-info/hpc-build.txt"
apptainer exec --cleanenv --no-eval "${mount_options[@]}" --pwd "$build_dir" \
    "$rootfs" phenix-cli --check-install
# Pack directly to avoid Apptainer's extra full sandbox copy. These SIF flags
# describe a primary amd64 SquashFS system partition; .singularity.d retains
# the runtime environment, labels and runscript imported above.
mksquashfs "$rootfs" "$build_dir/rootfs.squashfs" -comp gzip -Xcompression-level 1 \
    -processors 2 -mem 2G -noappend -all-root -no-progress > "$build_dir/sif-build.log" 2>&1
apptainer sif new "$build_dir/phenix.sif"
apptainer sif add --datatype 4 --parttype 2 --partfs 1 --partarch 2 --groupid 1 \
    "$build_dir/phenix.sif" "$build_dir/rootfs.squashfs"
apptainer exec --cleanenv --no-eval "${mount_options[@]}" --pwd "$build_dir" \
    "$build_dir/phenix.sif" phenix-cli --check-install
[[ ! -e "$output" ]] || { echo 'Destination appeared during build; refusing overwrite.' >&2; exit 2; }
cp --no-clobber "$build_dir/phenix.sif" "$output"
cmp "$build_dir/phenix.sif" "$output"
sha256sum "$output" > "$output.sha256"
printf 'Installed SIF: %s\nRetained build directory: %s\n' "$output" "$build_dir"

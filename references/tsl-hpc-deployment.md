# TSL HPC deployment runbook

Recorded 2026-12-03 from the Phenix installation conversation and command results
on 2026-12-02. This is an operational shortcut for the next installer, not a new
HPC inspection. Examples replace the old task's temporary paths with placeholders;
create fresh directories and use the returned paths. Passwords and tokens are
deliberately omitted.

## 1. Choose the route and names before building

Read the [cluster profile](../HPC_COMPATIBILITY.md) and the tool README. Reuse an
installed, tested SIF when only paths, launchers or documentation need changing.

| Situation | Route |
| --- | --- |
| Suitable upstream image, or software authorised for public distribution | Use the existing [CI → exact registry digest → Apptainer pull](../ADDING_NEW_CONTAINER_GUIDE.md#4-pull-and-run-on-the-hpc) procedure. Pull on software23. |
| Phenix or another restricted installer with no verified private delivery route | Download and build on software23. Phenix's proven commands are recorded in [build-on-hpc.sh](../phenix/build-on-hpc.sh); another tool needs its own adapted recipe and checks. |
| Existing SIF with a loader/path problem | Repair the host installation and test its commands. Keep the SIF. |

For new shared installs, George's confirmed preference is lowercase library names
and a separate version directory. Preserve upstream spelling for vendor filenames.
The **installation directory** and **sourced loader** have different formats:

| Purpose | Confirmed Phenix name |
| --- | --- |
| Installation | `/tsl/software/testing/phenix/2.3.6249/x86_64/` |
| Container | `phenix.sif` inside that directory |
| Executables | `bin/phenix.resolve_cryo_em`, `bin/phenix.python`, `bin/phenix-cli` |
| Site loader | `/tsl/software/testing/bin/phenix-2.3.6249` |
| User command | `source phenix-2.3.6249` |

This uses the site's sourced wrappers, not a newly created Lmod module. Dots in
the site version avoid the template's hyphen parsing; upstream remains `2.3-6249`.
See [wrapper maintenance](tsl-software-wrappers.md) for the template details.

**Ready to proceed:** the intended executable, installation name/version, build
route and support scope are settled. Phenix's agreed scope was CPU CLI and its
bundled Python; the requester owns script integration and real-data analysis.

### Private delivery is a prerequisite for restricted uploads

For licensed/restricted software or an installation the user requires to remain
private, establish the delivery route **before uploading software, build layers,
caches or artifacts**. A private source repository, successful registry login or
`packages: write` permission does not establish GHCR package privacy. The generic
workflow template publishes images and exports build caches; it is not a private
delivery template.

- Prefer the proven software23 build and shared SIF route for Phenix; its workflow
  deliberately has no GHCR publication. Keep that restriction.
- For another tool requiring private registry delivery, require an authenticated
  check of the exact destination package returning `private` before each content
  upload. Put the check in the workflow before publication; recheck afterward as
  a detection measure. A post-upload check alone cannot prevent exposure.
- A missing package, failed lookup, insufficient token scope or unexpected
  visibility is **unverified**, not permission to upload. Use the local route or
  resolve private provisioning separately without restricted content. Keep any
  exported caches/artifacts within an independently verified private boundary.
- Private CI artifacts require verified repository privacy before downloading
  restricted content and before uploading artifacts, as in the Phenix workflow.

GitHub documents that GHCR visibility is separate from repository access
inheritance and that public packages cannot be changed back to private. Package
settings expose visibility; organization Settings → Packages → Package Creation
also lets administrators restrict allowed creation visibilities. These controls
and preflight checks do not prevent a privileged administrator changing settings
later. [GitHub visibility documentation](https://docs.github.com/en/packages/learn-github-packages/configuring-a-packages-access-control-and-visibility)
(checked 2026-12-03).

## 2. Reuse interactive SSH authentication

The working route was Mac over VPN → `deeks@hpc.nbi.ac.uk` → `software23`.
The first connection landed on sub03; a later reconnection landed on sub01.
Submission nodes handle Slurm and shared-file edits; software23 handles downloads
and builds. A path-only correction did not need a second connection to software23.

George enters his SSH password in his terminal. The agent reuses that connection
through a private control socket; a plain noninteractive SSH login was rejected.

**Agent on the Mac:** create a private directory and show the user the printed
command with its actual path:

```bash
local_control_dir=$(mktemp -d /private/tmp/hpc-install-ssh.XXXXXX)
printf 'ssh -M -S %s/control -o ControlPersist=20m deeks@hpc.nbi.ac.uk\n' "$local_control_dir"
```

The user runs that command, enters the password and leaves the terminal connected.
Record the socket path in the task's working notes. Variables set in one tool
shell do not automatically exist in another shell or the user's terminal.

**Agent on the Mac**, with the actual path substituted:

```bash
mac_socket=/private/tmp/REPLACE_WITH_RETURNED_DIRECTORY/control
ssh -S "$mac_socket" -o BatchMode=yes deeks@hpc.nbi.ac.uk 'hostname'
ssh -S "$mac_socket" -o BatchMode=yes deeks@hpc.nbi.ac.uk \
  'mktemp -d /tmp/hpc-software-ssh.XXXXXX'
```

For downloads/builds, give the user this second command with the returned remote
directory. They run it **in their submission-node terminal**, enter the password,
and leave that connection open:

```bash
ssh -M -S /tmp/REPLACE_WITH_REMOTE_DIRECTORY/control -o ControlPersist=20m software23
```

**Agent on the Mac:** reuse both connections. A quoted heredoc keeps the remote
script's variables from expanding on the Mac:

```bash
software_socket=/tmp/REPLACE_WITH_REMOTE_DIRECTORY/control
ssh -S "$mac_socket" -o BatchMode=yes deeks@hpc.nbi.ac.uk \
  "ssh -S '$software_socket' -o BatchMode=yes software23 bash -l -s" <<'HPC'
hostname
ml load apptainer
apptainer --version
df -h /tmp /tsl/scratch /tsl/software/testing
HPC
```

If authentication expires, ask the user to reconnect rather than asking for their
password. Check `hostname` again: a different submission node does not have the
old node's `/tmp` control socket. Re-establish the second hop there if needed.
Computer Use could not open Terminal in this session; manual terminal login plus
socket reuse was sufficient.

**Ready to proceed:** the reused connection prints the intended hostname, and
software23 can load the recorded Apptainer version when that hop is needed.

## 3. Transfer small recipes; download large installers on software23

Small source files were transferred successfully with **tar over the first SSH
hop** into shared scratch. No HPC Git checkout was required. From the repository
root on the Mac, after creating a fresh staging directory on the HPC:

```bash
ssh -S "$mac_socket" -o BatchMode=yes deeks@hpc.nbi.ac.uk \
  'mktemp -d /tsl/scratch/deeks/phenix-source.XXXXXX'
remote_stage=/tsl/scratch/deeks/REPLACE_WITH_RETURNED_DIRECTORY
COPYFILE_DISABLE=1 tar --no-xattrs -C phenix -cf - \
  Dockerfile build-on-hpc.sh download-installer.py installer.sha256 \
  container-cli smoke-test.py bin/phenix-cli install-launcher.sh run.slurm |
  ssh -S "$mac_socket" -o BatchMode=yes deeks@hpc.nbi.ac.uk \
    "tar -xf - -C '$remote_stage'"
```

Direct HTTPS downloads of small recipe files from a pinned Git commit are another
documented option in the [Phenix guide](../phenix/README.md#build-directly-on-software23).

**On software23**, using the actual staging path:

```bash
stage=/tsl/scratch/deeks/REPLACE_WITH_RETURNED_DIRECTORY
python3 "$stage/download-installer.py"
```

The downloader prompts for credentials and verifies the pinned SHA256. The agent
also ran this interactively through SSH with `-tt` on **both** hops and a PTY in
its command tool; that allowed the hidden password prompt to work. Use terminal
prompts for credentials, not saved commands or repository files.

For a **new** Phenix installation, create the target directory, load Apptainer,
check capacity, and use the recorded build helper:

```bash
install_dir=/tsl/software/testing/phenix/2.3.6249/x86_64
mkdir -p "$install_dir"
ml load apptainer
df -h /tmp /tsl/software/testing
bash "$stage/build-on-hpc.sh" \
  "$stage/installer/Phenix-2.3-6249-Linux-x86_64.sh" "$install_dir/phenix.sif"
```

The helper refuses an existing SIF and requires 50 GiB free in software23's local
`/tmp`. Its constituent commands were executed successfully in the session; the
consolidated helper was subsequently syntax-checked, not rerun as another full
build. Current capacity and the node-specific exception to older `/tmp` notes
belong in the [cluster profile](../HPC_COMPATIBILITY.md#tsl--nbi-cluster-profile).

The working sequence was: import the pinned base as a writable sandbox, install
the vendor package without root, preserve its environment/metadata, test it, then
pack directly. The key packing commands, already in the helper, were:

```bash
mksquashfs "$rootfs" "$build_dir/rootfs.squashfs" -comp gzip -Xcompression-level 1 \
  -processors 2 -mem 2G -noappend -all-root -no-progress
apptainer sif new "$build_dir/phenix.sif"
apptainer sif add --datatype 4 --parttype 2 --partfs 1 --partarch 2 --groupid 1 \
  "$build_dir/phenix.sif" "$build_dir/rootfs.squashfs"
```

These flags describe a primary amd64 SquashFS partition. The prepared sandbox
already contains `.singularity.d` environment, labels and runscript; packing an
arbitrary directory is not a substitute for preparing a working container.
Phenix contained 469,172 files. Packaging took roughly twenty minutes, with much
of the delay in small chemical-dictionary files. Check process activity, output
growth and logs before treating a quiet build as stalled.

**Ready to deploy:** the final SIF itself passes startup, not just the writable
sandbox. Record its checksum. The existing Phenix helper includes this check and
the shared copy; do not repeat deployment if it already succeeded.

## 4. Install the SIF, launchers and site loader

For a SIF produced separately in local build storage, this staged-copy pattern
worked on software23. Substitute its actual local path and a new destination:

```bash
(
  set -e
  test ! -e "$install_dir/phenix.sif"
  test ! -e "$install_dir/phenix.sif.partial"
  cp "$build_dir/phenix.sif" "$install_dir/phenix.sif.partial"
  cmp "$build_dir/phenix.sif" "$install_dir/phenix.sif.partial"
  mv "$install_dir/phenix.sif.partial" "$install_dir/phenix.sif"
  cd "$install_dir"
  sha256sum phenix.sif > phenix.sif.sha256
)
```

Install the staged launchers, compare the maintained/shared creator copies, and
register a **new** loader from a submission-node shell or software23:

```bash
bash "$stage/install-launcher.sh" "$install_dir"
cmp "$HOME/my-software-wrapper/bin/create-tsl-testing-wrapper" \
  /tsl/software/testing/bin/create-tsl-testing-wrapper
/tsl/software/testing/bin/create-tsl-testing-wrapper phenix-2.3.6249 \
  --desc 'Phenix CPU CLI, including resolve_cryo_em and Phenix Python' \
  --categories 'structural-biology,cryo-EM'
```

Keep the generated header/footer and `source hpccore-5`. In the loader's
application-specific section, add:

```bash
ml load apptainer || return 1
export PATH="/tsl/software/testing/phenix/2.3.6249/x86_64/bin:$PATH"
```

Use the [wrapper maintenance notes](tsl-software-wrappers.md) for existing loaders,
metadata, permission probes and failure recovery. The creator's initial sourcing
test happens before this application-specific edit, so test the actual commands
afterward. Keep the creator's implementation in its own project.

**Ready to test:** the SIF copy matches, the site catalogue/loader exists, and the
launcher/example use the same lowercase library and dotted site version.

## 5. Verify through Slurm and record the result

Run this on a **submission node**. It is the short test later pasted back by
George with successful output. Source the site loader before enabling strict
Bash flags; its CPU-detection pipelines can otherwise exit 141 (SIGPIPE).

```bash
srun -p tsl-short -N1 -n1 -c1 --mem=4G -t 00:05:00 bash -l <<'EOF'
source phenix-2.3.6249 || exit $?
set -euo pipefail
command -v phenix.resolve_cryo_em
phenix.resolve_cryo_em --show-defaults
phenix.python -c 'from phenix.programs.resolve_cryo_em import Program; print("PASS: Python import works")'
EOF
```

Expect the executable under the lowercase installation, a parameter listing and
the final `PASS`. `--show-defaults` was exercised successfully; it does not run a
cryo-EM analysis. Use the absolute loader path if the short source name is absent
from PATH. For a bounded allocation attempt, `--immediate=10` also worked; a queue
failure is not an application failure. Confirm the printed job ID with:

```bash
sacct -j JOB_ID --format=JobID,State,ExitCode,NodeList,Elapsed -n
```

Keep the final SIF checksum, recipe commit and logs under the installation's
`build-info/`; link them from the tool README. The Phenix evidence is:

- `25564567`: full numerical/model I/O/import/CLI smoke check on t384n6, exit 0.
- `25565661`: lowercase loader and executable-path recheck on t384n6, exit 0.
- `25566016`: George's pasted short test, showing correct path, settings and PASS.

The [tool README](../phenix/README.md#verification-record) holds the detailed
coverage, checksum and limitations. Help/import success establishes installation
startup, not a scientific result or access under another user's account. GPU
workload validation remains with the requester under the repository's agreed scope.

## Failed routes and warnings worth remembering

| Observed in this conversation | Next-time response |
| --- | --- |
| Local Docker engine was unavailable and the Mac had about 15 GB free | Check build capacity early; use the established software23 route for Phenix. |
| GHCR publication unexpectedly produced a public package; a harmless empty-marker experiment also returned public | The cause was not established. Verify privacy before licensed content is uploaded. The final Phenix route uses no registry publication; its public workflow runs syntax checks only. |
| Private CI repository was genuinely private, but its default runner had only 12 GiB free | It failed before downloading Phenix. That optional route needs a larger approved runner; creating another private repo does not solve disk capacity. |
| Registry login with `apptainer registry login --authfile ... --username georgedeeks docker://ghcr.io` succeeded | Authentication was usable, but **no Phenix SIF was pulled through that route**. The temporary task auth file was removed. Never describe the abandoned pull as a successful deployment. |
| Local `gh` package lookup returned 403 because its token lacked `read:packages` | A token-scope error is not evidence about package visibility. Use authorised package access when inspecting it. |
| Remote `rsync` was unavailable; `scp` closed the connection | Tar over the existing SSH connection worked for small files. These failures do not establish a permanent site-wide ban. |
| A raw installer transfer over the VPN was slow | Stop only that task's transfer; download the large installer directly on software23 and verify its checksum there. |
| Sandbox extraction into shared scratch was slow | Use fresh, capacity-checked software23-local build storage; keep the final SIF under `/tsl`. |
| `apptainer build final.sif sandbox/` spent time duplicating the entire tree | Direct SquashFS packing plus SIF assembly worked, with a final runtime check. The helper preserves the prepared container metadata. |
| Shared storage rejected an attempted group/mode change despite allowing file writes | Use the existing site convention and real write probes; do not report ACLs repaired. See the profile and wrapper notes. |
| Missing `rc_preload.so` system bind | The launcher conditionally excludes that single missing mount. Keep shared-data mounts enabled. |
| `remote.yaml` mode warning persisted during successful commands | Record it as non-fatal in those tests; success did not establish a persistent permissions fix. |
| `APPTAINERENV_HOME` override was refused | The final helper omits that override and uses task-specific temporary storage. |
| Loader failed before Phenix with exit 141 | Load the site wrapper before `set -euo pipefail`; preserve the protected site code. |
| Initial installation used uppercase `Phenix` | George corrected it to lowercase `phenix/version`, with `source phenix-version`. Rename/re-register host paths and retest; the SIF inode and contents were retained. |

Continue within the user's current authorisation. This history is evidence of
working methods, not blanket future permission to publish licensed content,
transfer credentials or submit unrelated workloads. Record fresh temporary paths
and clean up only this task's credentials/resources when they are no longer needed.

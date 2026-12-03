# Phenix 2.3-6249 — CPU command-line installation for TSL

Status: **installed — ready for requester testing** (2026-12-02).
The shared SIF, site loader, CLI and Python environment passed a CPU Slurm check
on `t384n6` (job `25564567`, 1 CPU, 4 GiB RAM). Kun's own script integration and
real-data analysis remain with her.

```bash
source phenix-2.3.6249
# Within a Slurm job:
phenix.resolve_cryo_em half_map_1.mrc half_map_2.mrc seq_file=sequence.fasta
phenix.python your_script.py
```

The installed example is
`/tsl/software/testing/phenix/2.3.6249/x86_64/examples/run.slurm`.
The SIF is `/tsl/software/testing/phenix/2.3.6249/x86_64/phenix.sif`
(5,308,973,056 bytes, about 4.94 GiB), with SHA256:

```text
bcf5f4c5a88c7b169c2302b751d458998e24256cfa8fd91cde7334e95eabca74
```

The checksum is also stored beside the SIF in `phenix.sif.sha256`; build logs,
recipe files and the successful Slurm log are in `x86_64/build-info/`.

## Scope and requirements

Use for internal, non-commercial research at TSL. The requester selected the
standard CPU command-line installation shared across TSL. Kun confirmed non-industrial use of `resolve_cryo_em`, without the agent pipeline.
Her own script integration is outside the installation support scope. No remote GUI setup,
CUDA/AQuaRef, AlphaFold integration or optional Rosetta installation is included
in the supported scope. The upstream standard installer may contain GUI
components; these are retained, but graphical operation is not configured/tested.

| Item | Evidence / decision |
| --- | --- |
| Upstream release | Official release 2.3-6249, checked on the authenticated download page on 2026-12-02 |
| Installer | `Phenix-2.3-6249-Linux-x86_64.sh`, 3,797,177,697 bytes; Linux x86-64 CPU variant, without bundled Coot |
| Installation | Upstream prebuilt installer, batch mode `-b -m -p /opt/phenix-2.3-6249`; `-m` skips desktop shortcuts |
| Runtime entry | `phenix-cli PROGRAM [arguments...]`, sourcing the vendor's `phenix_env.sh`; examples: `phenix.resolve_cryo_em` and `phenix.python script.py` |
| Base | Same digest-pinned Linux Miniforge base as the repository template; Phenix supplies its own environment rather than using the base Python |
| CPU flags | x86-64 installer confirmed; exact instruction-set baseline is not stated on the release page. CPU startup/numerical checks passed on software23 and `tsl-short` node `t384n6`; other CPU types were not tested |
| GPU / MPI | The selected release page says CUDA installers are for `phenix.aquaref`, and other programs do not use GPUs. This installation targets one-node CPU jobs; no MPI integration is configured |
| Disk | Installer's own installation-space check requires 18,684,327 KiB (about 17.8 GiB). General upstream documentation estimates 15 GB installed and 25 GB temporary space. Reserve at least 30 GiB free on the build machine when using the Docker daemon builder (50 GiB is preferable) for installer, installation, layers and test image; the deployed SIF is 4.94 GiB. The software23 build helper requires 50 GiB free for staging |
| CPU / RAM | Workload-dependent. Example requests 1 CPU and 16 GB RAM, not a measured requirement. The basic density-modification workflow defaults to one process; model-building options can cost substantially more. Set `nproc` from Slurm and keep multiprocessing within one allocation |
| Data / network | No external databases needed for the proposed smoke test. Real workflows may need reference structures, maps or optional dependencies: stage them on software23 before jobs, since compute nodes have no internet |
| Licence | Installer grants internal non-commercial research use and prohibits third-party redistribution. Keep installer, images and build caches restricted to authorised institutional use; retain the vendor notices. Shared hardware alone does not authorise use by other institutions or for commercial work |

See [HPC_COMPATIBILITY.md](../HPC_COMPATIBILITY.md) for the checked/older/unknown
cluster facts. A Docker build alone will not establish TSL compatibility.

## Installer integrity and private build

`installer.sha256` records the SHA256 calculated from the installer downloaded
over verified HTTPS. It is a reproducibility pin, **not a separately published
vendor SHA256**. The download also passed the constructor header's embedded
payload MD5 (`4e209d06007cb2be2e4c47243d1d817c`) and exact payload length check.

The local installer is under ignored `installer/`, which must never be committed.
For an authorised fresh download, run:

```bash
python3 phenix/download-installer.py
```

The downloader prompts for the username and password without saving them. CI may
instead supply `PHENIX_DOWNLOAD_USER` and `PHENIX_DOWNLOAD_PASSWORD` as secrets.
The checksum is checked before the file is accepted. No installer execution is
performed by the downloader. Python 3.8+ is required.

On an approved Linux x86-64 Docker builder with sufficient disk space:

```bash
docker build --platform linux/amd64 -t phenix:2.3-6249 phenix
docker run --rm --network none --read-only --user 10001:10001 \
  --tmpfs /tmp:rw,exec,size=1g --workdir /tmp --env HOME=/tmp phenix:2.3-6249
```

The Dockerfile adapts `templates/Dockerfile.tmpl`. The installation and build-time
smoke check have no network access; the base image still needs to be fetched.
The installer is a read-only BuildKit context mount and is not retained in a final
image layer. The application itself remains licensed software. Never export its
build cache or image as a public artifact.

### Build directly on software23

This is the deployment route used for TSL. The source files are small and public;
the licensed installer and resulting SIF remain on authorised HPC storage.
Download the files from a pinned recipe commit, then run the helper:

```bash
ml load apptainer
stage=$(mktemp -d "/tsl/scratch/$USER/phenix-source.XXXXXX")
recipe=RECIPE_COMMIT
base="https://raw.githubusercontent.com/georgedeeks/bio-containers/$recipe/phenix"
for file in Dockerfile build-on-hpc.sh download-installer.py installer.sha256 container-cli smoke-test.py; do
    curl --fail --location "$base/$file" -o "$stage/$file"
done
python3 "$stage/download-installer.py"
bash "$stage/build-on-hpc.sh" "$stage/installer/Phenix-2.3-6249-Linux-x86_64.sh"
```

`build-on-hpc.sh` requires software23, Apptainer, a new SIF destination under
`/tsl`, and at least 50 GiB free in node-local `/tmp`. The script imports the pinned
base into a writable sandbox, verifies and installs Phenix, runs the smoke test,
then packs it directly with `mksquashfs` and Apptainer SIF tools using two
compression threads, and checks that SIF before
copying it to shared storage. It records the SIF checksum and retains its task
build directory for inspection. Direct packing avoids an extra full filesystem copy by `apptainer build`. The
installed container does not contain the installer or download credentials. Runtime uses no writable sandbox.

The older 5 GB `/tmp` note did not describe software23's current storage: a live
check on 2026-12-02 found a separate 512 GB filesystem with 487 GB free. Do not
assume other nodes share this capacity. Shared scratch remains suitable for the
installer and user job files, but unpacking the base there was slow; the stopped
attempt was replaced by a node-local build. See the cluster profile for scope.

### Optional private CI build

The workflow retains path triggers, manual runs, `linux/amd64` and offline,
read-only, arbitrary-UID testing. The public recipe repository runs syntax checks
only. Licensed CI builds require a private repository and recheck visibility
before download and artifact upload. Artifacts expire after one day; no images
or caches are published to GHCR. The private repository
`georgedeeks/phenix-private-build` was verified private, but its default runner had
only 12 GiB free and stopped at the 30 GiB space check before downloading Phenix.
A larger approved runner would be needed for that optional route.

The original GHCR upload unexpectedly created a public package, which the user
removed; an authenticated lookup confirmed HTTP 404. A subsequent empty-marker
experiment also returned public visibility, and the improved guard stopped
before downloading Phenix. No licensed content was uploaded in that experiment.
The cause remains unknown. Both vendor secrets were removed from the public
repository, and the task's temporary registry login on software23 was removed.
Do not restore registry publication for this licensed installation.

The local Mac could not build: Docker's engine was not running and only about
15 GB was free before downloading, below the installer/build requirements.

## Shared TSL deployment

Use `/tsl/software/testing/phenix/2.3.6249/x86_64/` for the approved shared
installation. The site version uses dots because the generated loader parses
hyphens as name/version separators; upstream remains 2.3-6249. Restrict access according to the institution's licensed user group.
On **software23**, load Apptainer and use the scratch cache/temp paths documented
in the [adding guide](../ADDING_NEW_CONTAINER_GUIDE.md#4-pull-and-run-on-the-hpc).
Build the SIF with the helper above. No registry credentials or Docker daemon are
needed on the HPC. The final image path is `x86_64/phenix.sif`.

After the SIF is present, download the small launcher files directly (no HPC
Git checkout is needed). Replace `RECIPE_COMMIT` with the full commit recorded
for the successful build:

```bash
install_dir=/tsl/software/testing/phenix/2.3.6249/x86_64
staging=$(mktemp -d "/tsl/scratch/$USER/phenix-launcher.XXXXXX")
recipe=RECIPE_COMMIT
base="https://raw.githubusercontent.com/georgedeeks/bio-containers/$recipe/phenix"
curl --fail --location "$base/bin/phenix-cli" -o "$staging/phenix-cli"
curl --fail --location "$base/install-launcher.sh" -o "$staging/install-launcher.sh"
curl --fail --location "$base/run.slurm" -o "$staging/run.slurm"
bash "$staging/install-launcher.sh" "$install_dir"
```

The script installs the launcher and example, and creates direct command aliases
including `phenix.resolve_cryo_em` and `phenix.python`. It refuses to overwrite
aliases pointing elsewhere. The launcher preserves argument boundaries and the
program's exit status. Users only need access to the deployed SIF, not registry
or Phenix download credentials.

Register `phenix-2.3.6249` using the site's `create-software-testing-wrapper` or
the documented `create-tsl-testing-wrapper` alternative. Preserve its generated
loader, metadata, header/footer and `source hpccore-5`. In the application-specific
loader section, add:

```bash
ml load apptainer || return 1
export PATH="/tsl/software/testing/phenix/2.3.6249/x86_64/bin:$PATH"
```

Follow the [tested wrapper notes](../references/tsl-software-wrappers.md),
including real write probes on shared storage. Direct launcher/example downloads
can be supplied after the recipe is committed and pushed; no HPC Git checkout is
required. Host-loader changes do not require a container rebuild.

Users then run:

```bash
source phenix-2.3.6249
phenix-cli --check-install
# In a Slurm allocation, from a writable /tsl or /hpc-home project directory:
phenix.resolve_cryo_em half_map_1.mrc half_map_2.mrc seq_file=sequence.fasta
```

`run.slurm` is a basic density-modification job, with optional model building
disabled and multiprocessing kept inside the Slurm allocation. Adjust inputs and
resources to the workload. For custom code, run `phenix-cli phenix.python script.py`
inside the same allocation. This does not expose Phenix imports to host Python;
Kun is responsible for her import/calling code and any additional dependencies. The launcher
uses per-invocation scratch temporary directories and per-user Phenix caches. It
sets BLAS/OpenMP threads to 1 to avoid multiplying each `nproc` worker's threads.
No custom user bind mounts or GPU allocation are needed. It applies the recorded
missing `rc_preload.so` mount exclusion only when that host file is absent.

## Verification record

- Passed: official installer download; constructor embedded payload MD5 and
  exact length checks; SHA256 recorded for future downloads.
- Passed: Python AST parsing, Bash syntax checks and workflow YAML parsing.
- Passed on 2026-12-02: actual Linux x86-64 installation and offline checks during
  the build and as arbitrary UID 10001 with a read-only image and no network.
  [Actions run 46948858949](https://github.com/georgedeeks/bio-containers/actions/runs/46948858949)
  failed subsequently at its package-visibility check, not the installation test.
- Smoke test passed: generate crystallographic reflections with cctbx, round-trip
  a four-atom model through mmtbx/iotbx, import `phenix.programs.resolve_cryo_em`,
  and start `phenix.resolve_cryo_em --show-defaults`.
- Failed publication record: recipe `eb2d9563f429c6758eaa5d7bd5df32a31844f3f4`,
  image digest `sha256:bb94d8e1e302b0d0695c08ac9c5d180e7b48da4be60a5123c41dd7abbc3afa25`.
  This records the incident, not an approved deployment reference. The version
  and latest tags were not pushed because the privacy check stopped the workflow.
- Passed: user removed the original public package; authenticated lookup returned
  HTTP 404 on 2026-12-02.
- Passed: verified installer download on software23 and writable sandbox/default
  TSL mount test.
- Passed on software23: local installation and final SIF smoke tests. The
  SquashFS contains 469,172 files and uses gzip compression with two threads.
- Passed: anonymous access to the deleted original GHCR package returned HTTP 403.
- Passed: shared SIF copy compared byte-for-byte with the local tested image;
  its SHA256 matched after copying. Launchers and the site loader/catalogue were
  installed through `create-tsl-testing-wrapper`, preserving `hpccore-5` and the
  site header/footer.
- Passed: Slurm job `25564567` on `t384n6`, `tsl-short`, 1 CPU and 4 GiB RAM:
  numerical/model I/O smoke test, Python import, direct CLI alias and visibility
  of `/tsl/software/testing` and `/hpc-home`. The main smoke command took 29.445 s;
  Python reported 3.11.18. The job returned exit 0.
- Passed after the lowercase path correction: Slurm job `25565661` on `t384n6`
  loaded with `source phenix-2.3.6249`, resolved the commands under
  `/tsl/software/testing/phenix/2.3.6249/x86_64/bin`, and passed Python import and
  `resolve_cryo_em` CLI startup. The directory rename preserved the SIF inode,
  size and contents; its recorded checksum remains unchanged.
- Corrected: first job `25564553` stopped in the site header with exit 141 before
  Phenix started. The job example now sources the loader before strict Bash flags;
  the rerun above passed. No protected site code or image rebuild was needed.
- Non-fatal: Apptainer reports the existing `~/.apptainer/remote.yaml` mode as 700
  instead of 600. Commands succeeded despite that site-storage warning; persistent
  permission behaviour was not repaired. Shared paths retain site-inherited ACLs.
  Access from a different user's account has not been tested.
- Pending with the requester: her import/calling code and real-data cryo-EM analysis.
- Before a full workload: run a small bundled example from a writable project
  directory inside a CPU Slurm allocation. `phenix-cli phenix.run_example --help`
  lists available examples; choose one suitable for the requester's workflow and
  check its output/exit status. No real-data analysis was run during installation.

For the reusable SSH, transfer, deployment and troubleshooting commands recovered
from this installation, see the [TSL deployment runbook](../references/tsl-hpc-deployment.md).

## Sources

- [Official download page](https://phenix-online.org/download)
- [Authenticated release selection](https://phenix-online.org/download/phenix/release/)
- [Installation requirements](https://phenix-online.org/documentation/install-setup-run.html)
- [Published licence](https://phenix-online.org/passreq/); licence also inspected in the downloaded installer header
- [Refinement parallelism](https://phenix-online.org/documentation/reference/refinement.html)
- [Bundled examples](https://phenix-online.org/documentation/faqs/index.html)

- [ResolveCryoEM inputs and multiprocessing](https://phenix-online.org/documentation/reference/resolve_cryo_em.html)
- [Apptainer writable sandboxes and SIF builds](https://apptainer.org/docs/user/1.4/build_a_container.html)
- [Apptainer SIF data objects](https://apptainer.org/docs/user/1.4/cli/apptainer_sif_add.html)

---
name: tsl-hpc-install
description: "Install or update software from a URL for shared TSL/NBI HPC use through the bio-containers repository, Apptainer and Slurm. Use for requests to carry an HPC installation through to shared commands and verification."
---

# TSL HPC install

Turn the supplied software URL into a usable shared HPC installation. Continue
through the available build, deployment and verification work; a feasibility
assessment alone is complete only when that is what the user requested.

## Start from the maintained repository

This skill depends on the **bio-containers** checkout. Resolve this skill's real
filesystem path first (the installed copy may be a symlink); the repository is
two directories above this folder. If moved independently, look in the current
workspace, then `$HOME/Local_Documents/coding/local_github/bio-containers`.
Verify the checkout exists before using its paths. Use the current machine's
home directory, not a remembered macOS username.

Read [AGENTS.md](../../AGENTS.md), [README.md](../../README.md),
[the adding guide](../../ADDING_NEW_CONTAINER_GUIDE.md),
[the cluster profile](../../HPC_COMPATIBILITY.md), and
[the deployment runbook](../../references/tsl-hpc-deployment.md).
Inspect Git status and any existing recipe for the requested tool. Those files
are the source of truth; preserve unrelated work and reuse completed installs.

## Resolve only consequential unknowns

Open the supplied URL and check official Linux installation requirements,
available packages/images, licensing and required assets. Prefer an upstream
image or prebuilt package. Pin the requested version, or a supported stable
release when unspecified. State the chosen version and route.

For a request to install on this HPC, use shared TSL command access and the site's
sourced-wrapper convention unless the user specifies otherwise. Choose CLI when
it supports the requested workflow. Determine CPU/GPU/MPI needs from upstream
requirements and intended usage; Phenix's CPU choice is not a universal default.
Ask about usage only when it changes the package, hardware, licence or interface.
Continue independent preparation while awaiting an answer.

## Get access and execute

Reuse an authenticated SSH control socket from the current task after checking
it. Otherwise follow the runbook to create fresh private socket directories and
give the user the exact terminal commands, normally one for the submission node
and one for software23. The user enters passwords in their terminal. Record
current socket paths and hostnames in task notes; historical paths are examples.
Request reconnection only when needed. Use hidden prompts for installer/registry
credentials; keep secrets out of chat, source files and logs.

Use the runbook for transfers and restricted local builds, and the adding guide
for normal CI/image delivery. Check current capacity before a large build. For
restricted software or user-required privacy, apply the runbook's
[private-delivery prerequisites](../../references/tsl-hpc-deployment.md#private-delivery-is-a-prerequisite-for-restricted-uploads)
before any content/cache upload. If privacy cannot be verified, use local HPC
delivery or resolve the blocker; a post-upload check is insufficient. Existing
user authorisation governs commits, pushes, publication and cluster jobs; this
skill adds none.

Deploy under the agreed lowercase library/version layout. Before creating or
editing shared loaders, read [wrapper maintenance](../../references/tsl-software-wrappers.md).
Preserve site metadata and protected template code. Use existing helpers where
appropriate and adapt tool-specific recipes rather than copying Phenix blindly.

## Finish with evidence and a usable handover

Run the relevant available checks required by the repo instructions, including
sourcing the actual loader and exercising the installed command through Slurm
when authorised. Follow the profile's agreed GPU validation scope. Distinguish
successful startup/import checks from scientific workload validation. If blocked,
finish independent work and identify the concrete missing requirement.

Save the version, image digest or SIF checksum, installation/loader paths, source
references and actual verification results in the tool README. Update shared
instructions only for newly established cluster facts or reusable lessons.
Hand over the exact source command, a short test or job example, and outstanding
limitations. Keep the user's required actions to credentials, consequential
choices and access changes the agent cannot perform.

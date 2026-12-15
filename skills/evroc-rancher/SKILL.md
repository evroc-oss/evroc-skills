---
name: evroc-rancher
description: "Use when the user wants to deploy, inspect, or destroy Rancher Manager on evroc cloud using Terraform. Covers K3s provisioning, cloud-init automation, and full lifecycle management. Do NOT trigger for bare VM creation (see evroc-compute), networking resources (see evroc-networking), IAM tasks (evroc-iam), or Think model deployment (evroc-think)."
license: Apache-2.0
compatibility: "Requires Terraform, evroc CLI authenticated with evroc login, curl, git, jq, and SSH. macOS or Linux. Requires 1 public IP for the Rancher server plus 1 per workload node (org-level quota — check availability with scripts/check-public-ip-quota.sh). On first run, terraform init downloads the evroc provider binary (~20 MB) from registry.terraform.io."
metadata:
  author: evroc
  version: "1.5"
  category: orchestration
allowed-tools: terminal, read_file
---

# evroc-rancher

Deploy Rancher Manager on evroc cloud. Provisions a Rancher server node (K3s +
cert-manager + Rancher) and downstream workload nodes (K3s agents) via the evroc
Terraform provider. Cloud-init automates the full software stack.

For troubleshooting, read: [`references/troubleshooting.md`](references/troubleshooting.md).

## Scope and upstream paths

This skill's Terraform + K3s deployment suits small/test clusters. Docs call CAPE
(Cluster API for evroc) "the recommended path for production clusters"
(docs/products/kubernetes/deploy-self-managed.md, cape.md): CAPE manages the full
cluster lifecycle declaratively (scaling, rolling upgrades, VM replacement). Point
production workloads at CAPE (docs /products/kubernetes/cape.html). This skill does
NOT manage CAPE.

## When to Use

- User wants to deploy Rancher on evroc
- User wants to destroy an evroc Rancher deployment
- User wants to check the status of a Rancher deployment on evroc
- User mentions "rancher" and "evroc" together in a deployment context
- User wants Rancher to provision downstream clusters that delegate infrastructure
  creation to evroc via CAPE, the CCM, and the CSI driver

**Supported topologies** (docs/products/kubernetes.md):

- Rancher **inside** evroc, running on an evroc VM — what this skill's deployment creates
- Rancher **outside** evroc, provisioning and managing clusters on evroc

**Do NOT use for:** bare VM creation without Rancher, networking (public IPs,
security groups, subnets, VPCs), IAM tasks, storage buckets, or Think models.

## Prerequisites

Run the prerequisite checker:

```bash
bash scripts/prerequisites.sh
```

The checker is read-only by default: it reports what is missing and never
installs or changes anything. If a prerequisite is missing, the script exits
non-zero and prints what is needed.

HALT: If the checker reports a missing tool (Terraform or the evroc CLI), you MUST:

1. Show the user exactly what is missing and what installing it would do:
   Terraform via `brew install terraform`; the evroc CLI via the official
   installer (`curl -fsSL https://docs.evroc.com/install.sh | bash`)
2. Ask: "Install the missing tools now? Type 'yes' to confirm."
3. Wait for the user to explicitly type 'yes'

Only then run `bash scripts/prerequisites.sh --install`.
Do NOT pass `--install` without explicit confirmation.
A silence or ambiguous response is NOT confirmation.
If the user declines, stop and give them the manual install instructions the
script printed.

The checker never changes evroc configuration. If it reports "No project set",
show the user the projects it listed, ask which one to use, and run
`evroc config set-project <project-id>` with their choice.

**Completion criterion:** Script exits 0 with "✓ All prerequisites met."

**Note:** On first run, `terraform init` downloads the evroc Terraform provider
(~20 MB) from `registry.terraform.io`. This requires network access. Subsequent
runs use the local plugin cache.

CLI upgrade confirmation: if any command output reports "UPGRADE AVAILABLE"
(the evroc CLI has a newer release), ask the user first: show the
`evroc upgrade --dry-run` report and "Upgrade the evroc CLI now? Type 'yes'
to confirm." Only run `evroc upgrade` after an explicit 'yes'.
A silence or ambiguous response is NOT confirmation.

## Operations

Three operations, each with a dedicated script. Collect required inputs from the
user before running any script.

### Deploy

**Required inputs** (collect via `clarify` if not provided):

1. **SSH public key** — If `prerequisites.sh` found one, confirm it. Otherwise ask
   the user to paste it or generate one with `ssh-keygen -t ed25519`.
2. **Rancher admin password** — Must be at least 14 characters.
3. **Number of workload nodes** — If not specified, ask via `clarify`. Default: 1.
   Each needs a public IP (see IP quota pitfall).

**Optional inputs** (offer defaults):

| Parameter | Default |
|-----------|---------|
| evroc region | `se-sto` |
| evroc zone | `a` |
| resource prefix | `rancher` |

**Deploy workflow** (copy this checklist and track progress):

```
[ ] 1. Prerequisites pass (prerequisites.sh exits 0)
[ ] 2. Inputs collected (SSH key, password, node count)
[ ] 3. Run deploy.sh
[ ] 4. terraform apply exits 0
[ ] 5. VMs provisioned (~5–8 min)
[ ] 6. cloud-init completes (~5–10 min)
[ ] 7. Rancher URL returns 200
[ ] 8. Report URL + credentials to user
```

Run:

```bash
bash scripts/deploy.sh \
  <workdir> \
  "<ssh_public_key>" \
  "<rancher_password>" \
  [region] [zone] [prefix] [workload_node_count]
```

**Completion criterion:** `terraform apply` exits 0 and outputs the Rancher URL.
Report the URL, node IPs, and admin password to the user.

### Status

```bash
bash scripts/status.sh <rancher_node_ip>
```

Checks: cloud-init status, K3s nodes, Rancher pods, cert-manager pods.

**Completion criterion:** All checks show Ready/Running state. If any fail, read
[`references/troubleshooting.md`](references/troubleshooting.md).

### Destroy

HALT: Before running `bash scripts/destroy.sh`, you MUST output this
message to the user VERBATIM before doing anything else:

"This will permanently destroy the entire Rancher deployment and all
associated resources (VMs, disks, public IPs, security groups, networks)
and cannot be undone."

Then:
1. List ALL specific resources that will be destroyed (VM names, disk names,
   public IPs, security groups, networks — everything Terraform manages)
2. Ask the user to confirm: "Type 'yes' to confirm destruction of the entire deployment."
3. Wait for the user to explicitly type 'yes'

Do NOT run the destroy command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
bash scripts/destroy.sh <workdir>
```

**Completion criterion:** `terraform destroy` exits 0 with "Destroy complete."
Confirm all resources are removed.

## Git Init

After a successful deploy:

```bash
cd <workdir>
git init
git add -A
git commit -m "Rancher evroc deployment"
```

The user manages remotes and pushes themselves.

## Quick Reference

| Script | Purpose | Usage |
|---|---|---|
| `scripts/prerequisites.sh` | Check prerequisites (read-only; `--install` only with user consent) | `bash scripts/prerequisites.sh` |
| `scripts/deploy.sh` | Provision VMs + Rancher | `bash scripts/deploy.sh <workdir> "<ssh_key>" "<password>" [region] [zone] [prefix] [count]` |
| `scripts/destroy.sh` | Tear down everything | `bash scripts/destroy.sh <workdir>` |
| `scripts/status.sh` | Check deployment health | `bash scripts/status.sh <rancher_ip>` |

## Assets

The `assets/` directory contains the Terraform module files. `deploy.sh` copies them
into the work directory at deploy time:

| File | Role |
|---|---|
| `main.tf` | Provider, security groups, VMs, disks, public IPs, outputs |
| `variables.tf` | Input variable definitions |
| `terraform.tfvars.example` | Example variable file |
| `cloud-init-rancher.yaml` | Cloud-init: K3s server + cert-manager + Rancher Helm |
| `cloud-init-workload.yaml` | Cloud-init: K3s agent joining the server cluster |

## Cloud integration components (CCM and CSI driver)

Downstream clusters integrate with the evroc platform via two components (not
installed by this skill's templates — users install them per
docs/products/kubernetes/):

- **CCM** (evroc Cloud Controller Manager): backs `type: LoadBalancer` services
  with evroc load balancers and public IPs; labels nodes with topology, sets
  provider IDs. The node-port range 30000-32767 must be open in the security group
  for the load balancer to reach nodes (opened in `main.tf`).
- **CSI driver**: provisions PersistentVolumes backed by evroc Disks. ext4-only;
  no volume snapshots, cloning, or expansion yet; requires Kubernetes v1.28+.
- Both authenticate with evroc service accounts bound to the `kubernetesCCMAgent`
  and `kubernetesCSIAgent` roles (create via the **evroc-iam** skill).

## Pitfalls

- **CLI upgrade, never silent**: `evroc upgrade` replaces the CLI binary. `check-cli.sh` reports
  "UPGRADE AVAILABLE" via `evroc upgrade --dry-run` — the agent must ask the user and receive an
  explicit 'yes' before running `evroc upgrade` (see Prerequisites HALT). Version flag trap:
  the CLI reports its version with the `evroc version` subcommand (this always exists);
  `evroc --version` and `evroc -v` do NOT exist on the CLI root. The only valid `--version` flag is
  on the upgrade subcommand — `evroc upgrade --version <release-name>` installs exactly that named
  published release (e.g. `--version 20261019-1792428909-root-3d363240`).
- **Public IP quota**: The public IP quota is org-level (commonly 3 by default, raisable).
  The deployment needs 1 IP for the Rancher server + 1 IP per workload node. Run
  `bash scripts/check-public-ip-quota.sh <needed>` before deploying (or use the
  **evroc-networking** skill). If the user hits a 403 quota error (`InsufficientQuota`),
  run `evroc quotas orgquotas get` to show real usage, then either free IPs via
  evroc-networking (`evroc networking publicip list` + `evroc networking publicip delete <id>`)
  or contact support@evroc.com to request a quota increase.
- **Bootstrap time**: Rancher takes 5–10 minutes to become ready after VMs are
  provisioned. A 404 at the Rancher URL during this window is normal.
- **SSH key mismatch**: The SSH key in `terraform.tfvars` must match the key used
  to SSH into the VMs.
- **Password requirements**: The Rancher admin password must be at least 14
  characters. Shorter passwords cause the Helm install to fail silently.
- **K3s version**: Pinned to `v1.35.7+k3s1` in `variables.tf` for Rancher chart
  compatibility (requires `kubeVersion < 1.36.0`). The pin also satisfies the CSI
  driver's Kubernetes v1.28+ floor. Do not override to v1.36.x
  without also bumping the Rancher chart version.
- **Terraform provider**: The `.terraform/` directory is NOT committed. On first
  deploy, `terraform init` downloads the evroc provider from
  `registry.terraform.io`. Requires internet access for the first run.
- **Terraform tooling**: OpenTofu 1.9+ works as a drop-in replacement for Terraform
  with this configuration. For shared/team deployments, use the evroc S3-compatible
  bucket remote state backend. Resources created via the Console or CLI can be
  imported into Terraform (`terraform import`).

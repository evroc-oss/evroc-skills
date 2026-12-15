---
name: evroc-compute
description: "Use when the user wants to create, list, inspect, update, or delete evroc VMs, disks, snapshots, or placement groups. Requires the evroc CLI. Do NOT trigger for networking, IAM, storage buckets, load balancers, or Think model operations."
license: Apache-2.0
compatibility: "Requires evroc CLI authenticated with evroc login. macOS or Linux."
metadata:
  author: evroc
  version: "1.7"
  category: infrastructure
allowed-tools: terminal, read_file
---

# evroc-compute

Manage evroc compute resources through the `evroc compute` CLI. Covers VMs, disks,
snapshots, and placement groups.

Read the full CLI reference when needed: [`references/cli-reference.md`](references/cli-reference.md).

## When to Use

- User wants to create, list, inspect, update, or delete a VM on evroc
- User wants to create or manage disks on evroc
- User wants to take or manage disk snapshots
- User wants to create placement groups for VM scheduling
- User mentions "evroc" with "VM", "instance", "disk", "snapshot", or "compute"

**Do NOT use for:** networking (public IPs, security groups, subnets, VPCs), IAM,
storage (buckets), load balancers, or Think models.

## Prerequisites

Check that the evroc CLI is installed:

```bash
bash scripts/check-cli.sh
```

`check-cli.sh` is read-only by default: it reports whether the CLI is present
and never installs or changes anything. If the CLI is missing it prints
"MISSING" and exits 1.

HALT: If check-cli.sh reports "MISSING", you MUST:

1. Tell the user the evroc CLI is not installed and that installing it runs the
   official installer (`curl -fsSL https://docs.evroc.com/install.sh | bash`),
   which writes the binary to `~/.local/bin`
2. Ask: "Install the evroc CLI now? Type 'yes' to confirm."
3. Wait for the user to explicitly type 'yes'

Only then run `bash scripts/check-cli.sh --install`.
Do NOT pass `--install` without explicit confirmation.
A silence or ambiguous response is NOT confirmation.
If the user declines, stop and give them the manual install command.

CLI upgrade confirmation: `check-cli.sh` also runs `evroc upgrade --dry-run` and
prints "UPGRADE AVAILABLE" when a newer CLI release exists. Upgrading replaces
the binary mid-session, so it requires explicit user consent.

HALT: If check-cli.sh (or any command output) reports "UPGRADE AVAILABLE", you MUST:

1. Show the user the dry-run report (current release, newer release, install path)
2. Ask: "Upgrade the evroc CLI now? Type 'yes' to confirm."
3. Wait for the user to explicitly type 'yes'

Only then run `evroc upgrade` (it verifies checksums, backs up the previous
binary, and rolls back automatically if the new binary fails its self-test).
Do NOT run `evroc upgrade` without explicit confirmation.
A silence or ambiguous response is NOT confirmation.
If the user declines, continue with the current CLI version.

Then authenticate:

```bash
bash scripts/check-auth.sh
```

If it fails, authenticate:

```bash
evroc login
```

## Virtual Machines

Requires: a pre-existing boot disk, a flavor, a subnet, and a zone.
If the subnet or security group does not exist yet, create them via
evroc-networking first.

Read networking details (subnets, security group rules, public IPs) via the
**evroc-networking** skill.

### List VMs

```bash
# Names only
evroc compute vm list

# YAML output with full details
evroc compute vm list -o yaml

# Filter by label
evroc compute vm list -l "team in (frontend,backend)"
```

### Get VM details

```bash
evroc compute vm get <vm-name> -o yaml
```

### Create a VM

Requires: a pre-existing boot disk, a flavor, a subnet, and a zone.

**Before creating the boot disk, ask the user which OS image they want.**
List the live catalog with `evroc compute diskimage list` and present the
options (e.g. `ubuntu-minimal.24-04.1`, `ubuntu.24-04.1`, `rocky.9-6.1`). Do
not guess — confirm the user's choice. Per-image details:
`evroc compute diskimage get <image-name>`. The offline cache in
[`references/cli-reference.md`](references/cli-reference.md#available-disk-images)
mirrors the catalog.

```bash
# 1. Create boot disk (ask user which image — see references/cli-reference.md)
evroc compute disk create my-boot-disk \
  --image=<image-name> \
  --size-amount=50 \
  --size-unit=GB \
  --zone=a

# 2. Create VM
evroc compute vm create my-vm \
  --compute-profile-ref=a1a.m \
  --disk=my-boot-disk \
  --boot-from=true \
  --subnet=default-se-sto-a \
  --security-group=my-sg \
  --ssh-authorized-key="ssh-ed25519 AAAA... user@example.com" \
  --zone=a \
  --running=true
```

**Security groups are mandatory (v1beta2):** VMs are NOT auto-added to
`default-allow-egress`. Every `vm create` must pass at least one `--security-group`
(e.g. `--security-group=default-allow-egress --security-group=default-allow-ssh`) —
without it the VM has no network connectivity at all.

**Stack type:** `--stack-type` defaults to the subnet's stack type; `dual-stack` and
`ipv6-only` are valid for new VMs, `ipv4-only` is deprecated and invalid for new VMs.
To migrate a pre-v1beta2 `ipv4-only` VM: stop it (`evroc compute vm update MYVM
--running=false`), run `evroc compute vm update MYVM --stack-type=dual-stack`, start it.

**Completion criterion:** The VM has a `Ready` condition with `status: "True"` **and**
`virtualMachineStatus: "Running"`. The VM goes through several conditions before Ready
(`SecurityGroupsReady`, `NetworkingReady`, `VMIsRunning`, `Ready`), so checking just
`reason:` or grepping `status:` returns intermediate states like `SecurityGroupsReady`.

### Poll for VM readiness:

- Checking readiness — prefer Python, with jq only as last resort: The status: key appears at both the top level and nested under conditions[] in the YAML/JSON output. Grepping for status: matches the wrong field and returns the condition's status ("True") instead of the condition's type ("Ready"). Prefer a robust parser — try Python first, and fall back to jq only when you know the JSON does not contain unescaped control characters:

#### Preferred — Python using YAML output (avoids unescaped JSON control chars)
evroc compute vm get <vm-name> -o yaml | python3 -c "import sys, yaml; d=yaml.safe_load(sys.stdin); print([c['status'] for c in d['status']['conditions'] if c['type']=='Ready'][0])"

#### Alternative — jq when JSON is clean
evroc compute vm get <vm-name> -o json | jq -r '.status.conditions[] | select(.type=="Ready") | .status'
For VM running state, use .status.virtualMachineStatus.
Why Python first? The evroc output can contain unescaped control characters inside string fields such as cloudInitUserData; these make the JSON technically invalid and break jq with:
jq: parse error: Invalid string: control characters from U+0000 through U+001F must be escaped.
YAML mode plus python3 + pyyaml handles this gracefully.

Do NOT grep for `status:` or `reason:` in YAML — there are multiple condition entries
and grep matches the first one (e.g. `SecurityGroupsReady`), not the overall Ready state.

> **Note on cloud-init timing:** The `Ready` and `Running` conditions indicate the VM
> is up, but cloud-init may still be executing `runcmd` blocks (package installs,
> downloads, service setup). These can take several minutes after the VM becomes
> `Ready`. An application service may not be available even though the VM reports
> `Running`. If the user expects a service to be reachable, wait and probe the
> application port rather than relying solely on the VM's `Ready` condition.

To probe whether an application port is open and accepting connections:

```bash
# Poll the application port — redirect nc output to /dev/null so the
# comparison variable only contains OPEN/CLOSED, not nc's stdout.
for i in $(seq 1 30); do
  if nc -z -w3 <ip> <port> >/dev/null 2>&1; then
    echo "Port <port> is OPEN (attempt $i)"
    break
  fi
  echo "Port <port> closed (attempt $i), waiting..."
  sleep 10
done
```

> **Warning:** Do NOT capture `nc` output into the comparison variable without
> redirecting to `/dev/null`. `nc` prints "Connection to ... succeeded!" to stdout,
> which contaminates the variable and breaks string comparisons — the loop never
> breaks even when the port is open.

### Create a VM with cloud-init

```bash
evroc compute vm create my-vm \
  --compute-profile-ref=a1a.m \
  --disk=my-boot-disk \
  --boot-from=true \
  --subnet=default-se-sto-a \
  --security-group=default-allow-egress \
  --security-group=default-allow-ssh \
  --zone=a \
  --cloud-init-user-data="#cloud-config
packages:
  - nginx
runcmd:
  - systemctl enable nginx
  - systemctl start nginx"
```

**Base64 avoids formatting issues** (recommended for complex configs — special
characters and line breaks survive): pass
`--cloud-init-user-data="$(base64 cloud-config.yaml)"`.

**Combining `--ssh-authorized-key` with custom userdata — Jinja2:** keys passed via
`--ssh-authorized-key` are exposed to the template as `public_ssh_keys`:

```jinja
## template: jinja
#cloud-config
users:
  - name: evroc-user
{% if public_ssh_keys %}
    ssh_authorized_keys:
{% for pubkey in public_ssh_keys %}
      - {{ pubkey }}
{% endfor %}
{% endif %}
```

**`customCloudInitUserData` cannot be changed after VM creation.** To fix a bad
config: delete the VM **and its boot disk** (a reused boot disk can make cloud-init
skip initialization on the recreated VM), then recreate both.

**SSH users and cloud-init interaction:**

If you do not provide custom cloudInit userdata, the platform creates an
`evroc-user` for you and attaches the `--ssh-authorized-key` to it.

When you provide custom cloudInit with a `users:` block, `evroc-user`
is **NOT** created automatically, and the `--ssh-authorized-key` passed
via CLI or API is **NOT** automatically attached to your custom users.

To get SSH access with custom users, you must include the SSH key in
that user's `ssh_authorized_keys` field within the cloudInit config
itself.

**Alternative:** omit the `users:` block from your cloudInit, let the
platform create `evroc-user`, and SSH as that user.

**Cloud-init `write_files` ordering:** The `write_files` module runs **before**
`users` and `runcmd`. Do **not** use it to create files in directories that are
created by `runcmd` (e.g., `mkdir -p /opt/app`), and do **not** set `owner` to a
user defined in the `users:` block because that user does not exist yet when
`write_files` executes. To avoid silently failed files, use `runcmd` with `tee`
or `cat` instead, or use `bootcmd` to create directories early and
let `write_files` create files in those directories.


**Runtime version compatibility:** When the user's application has runtime
dependencies (Java, Python, Node.js, Go, etc.), verify that the runtime version. **do NOT** assume
installed in the cloud-init `packages:` or `runcmd:` block is compatible with
the application version before deploying. A version mismatch causes the service
to crash silently — the VM is `Ready`, the port probe shows `CLOSED`, but there's
no obvious error without SSH access.


HALT: Before running ANY evroc compute create/update command, you MUST complete the following 6 steps in order. Do NOT proceed to disk/VM creation until the user has explicitly confirmed the compatibility message in Step 4.

1. Identify the application's runtime requirement (e.g. Java xx for an application,
   Python 3.11 for a specific framework, Node 20 for an app) - NOTE: These are only examples. 
 
2. **Web search** the application's official documentation to find the exact **minimum runtime version** required for that application version. Treat
system knowledge as potentially stale — documentation is the source of truth
**You MUST cite the exact URL and the verbatim text/quote from that documentation
that states the runtime requirement. NEVER proceed from just memory.**


3. Once you have the runtime requirement, check the **OS image's package manager**
    (e.g. `openjdk-21-jre-headless` for Ubuntu 24.04, `python3.11` for
    Ubuntu 22.04, `nodejs` from NodeSource). Present the exact package name
    (or alternative installation method if apt does not provide it) to the user.
4. If the OS image's default package manager cannot satisfy the required
    version, add a step in `runcmd` to install the correct runtime (e.g.
    Adoptium tarball, NodeSource repo, deadsnakes PPA, `pyenv`, `rustup`,
    language-specific version managers).
5. Present the compatibility check to the user in this exact format:
       "**[INSERT APPLICATION]** requires **[INSERT RUNTIME] [VERSION]**.
       **[INSERT OS IMAGE]** provides **[INSERT PACKAGE]** which gives
       **[INSERT INSTALLED VERSION]** — confirm this is what you want?"
6. **Only proceed with the cloud-init config once the user confirms.**


Common runtime version pitfalls:
>
> | Runtime | Issue | Fix |
> |---|---|---|
> | **Python** | App needs 3.11+ but image has 3.10 | Install via `deadsnakes` PPA, `pyenv`, or official Python source tarball |
> | **Node.js** | App needs Node 20 but image has Node 18 | Use NodeSource setup script, `nvm`, or official Node.js binaries |
> | **Go** | Binary compiled for wrong arch | Ensure `GOARCH` matches VM arch (amd64 vs arm64) |
> | **Ruby** | App needs Ruby 3.3 but image has 3.0 | Use `rvm` or `rbenv` in `runcmd` |
> | **Rust** | App needs recent cargo/rustc | Install via `rustup` in `runcmd` |


### Update a VM

```bash
# Attach an additional disk
evroc compute vm update my-vm --append --disk=extra-disk --boot-from=false

# Attach a security group
evroc compute vm update my-vm --append --security-group=additional-sg

# Stop / start
evroc compute vm update my-vm --running=false
evroc compute vm update my-vm --running=true

# Assign a public IP
evroc compute vm update my-vm --public-ip=my-public-ip-name
```

### Console logs

First-line diagnostic when a VM fails to boot or is unreachable (especially
custom-disk-image VMs):

```bash
evroc compute vm console-logs <vm-name> -o yaml
```

`-o yaml|json|list`. Check console logs before deeper debugging of boot failures.

### Resize a VM

Profile changes require the VM stopped; the new profile applies on start:

```bash
evroc compute vm update my-vm --running=false
evroc compute vm update my-vm --compute-profile-ref=a1a.l
evroc compute vm update my-vm --running=true
```

**Caveat:** resizing to a smaller profile is possible but not recommended — the VM
may become unstable or fail to boot without enough resources. Verify `Ready` and
`Running` on the new profile with `evroc compute vm get my-vm`.

### GPU VMs

Same creation flow as CPU VMs, but with a GPU profile in `--compute-profile-ref`.
`evroc compute computeprofile list` is the authoritative list.

- **Profiles:** `gn-l40s.s|m|l` (NVIDIA L40S), `gn-b200.s|m|l|xl` (NVIDIA B200).
- **Ephemeral local NVMe** (3.8-32 TB, scales with profile): data is **LOST** on API
  stop (`--running=false`), VM delete, or host failure — but **NOT** on a guest reboot
  (e.g. `sudo reboot`). Never store persistent data only on the local disk.
- **Drivers install at first boot via cloud-init** — NVIDIA drivers and container
  toolkit require outbound HTTPS to `developer.download.nvidia.com` (plus
  `nvidia.github.io` and APT repos). When using non-default security groups, ensure
  egress to these endpoints or driver installation silently fails.
- **OS:** GPU VMs support only Ubuntu 24.04 (e.g. `ubuntu.24-04.1`) or custom disk
  images.
- GPU usage counts against the separate GPU quota (`bash scripts/check-quota.sh gpus`).

## Security Groups

VMs require explicitly assigned security groups for network access — since v1beta2
VMs are NOT auto-added to `default-allow-egress`. Without at least one
`--security-group`, the VM's firewall drops all traffic. Every `vm create` must
pass at least one `--security-group`.

### Default security groups

Each project includes four preconfigured security groups:

| Security Group | Allows |
|---|---|
| `default-allow-egress` | All outbound traffic (IPv4 + IPv6). Must be explicitly assigned — VMs are never auto-added (v1beta2). |
| `default-allow-intra-vpc` | All inbound + outbound traffic within the default VPC (inter-VM communication). |
| `default-allow-web-protocols` | HTTP (TCP 80) + HTTPS (TCP 443) from any IP. |
| `default-allow-ssh` | SSH (TCP 22) from any IP. Must be explicitly added. |

### List existing security groups

Before creating a new security group, check what already exists:

```bash
evroc networking securitygroup list
```

### Create a security group

```bash
evroc networking securitygroup create my-sg
```

### Add rules to a security group

```bash
# Allow SSH from anywhere (IPv4)
evroc networking securitygroup addrule my-sg \
  --name=allow-ssh-ipv4 \
  --direction=Ingress \
  --remote-ip-or-cidr=0.0.0.0/0 \
  --port=22 \
  --protocol=TCP

# Allow HTTPS from anywhere (IPv6)
evroc networking securitygroup addrule my-sg \
  --name=allow-https-ipv6 \
  --direction=Ingress \
  --remote-ip-or-cidr=::/0 \
  --port=443 \
  --protocol=TCP
```

> **Note:** IPv4 and IPv6 rules are separate — create one rule per protocol if you need both.

> **Application ports:** In addition to SSH (22), the user's application likely needs
> its own ingress rule for the port it listens on. The default security groups only
> cover SSH (22), HTTP (80), and HTTPS (443) — any other port requires a custom rule.
>
> **Port lookup workflow:** When the user mentions an application by name (e.g.
> PostgreSQL, Redis, Minecraft, Grafana), look up its default port(s) and confirm
> with the user before creating security group rules:
>
> | Common application | Default port(s) | Protocol |
> |---|---|---|
> | PostgreSQL | 5432 | TCP |
> | MySQL | 3306 | TCP |
> | Redis | 6379 | TCP |
> | MongoDB | 27017 | TCP |
> | Elasticsearch | 9200 | TCP |
> | Grafana | 3000 | TCP |
> | Prometheus | 9090 | TCP |
> | Node.js / Express | 3000 | TCP |
> | Django / Flask | 8000 | TCP |
> | FastAPI | 8000 | TCP |
> | Nginx (non-default) | 8080 | TCP |
> | RabbitMQ | 5672 (AMQP), 15672 (mgmt) | TCP |
> | Kafka | 9092 | TCP |
> | MinIO | 9000, 9001 (console) | TCP |
> | etcd | 2379 | TCP |
> | Consul | 8500 (HTTP), 8300 (RPC) | TCP |
>
> This table is not exhaustive. If the application isn't listed or the user has
> customized the port, **ask the user to confirm the exact port(s)** rather than
> assuming the default. Present what you found and get explicit confirmation:
> "PostgreSQL typically listens on port 5432 — is that correct for your setup?"
>
> If the application isn't in the table above and the user doesn't know the port,
> use a web search to look up the application's default port(s), then confirm
> the findings with the user before creating the rule.

### Attach a security group to a VM

```bash
# Append (keeps existing groups)
evroc compute vm update my-vm --append --security-group=my-sg

# Replace all security groups (must specify ALL groups the VM should have)
evroc compute vm update my-vm \
  --security-group=default-allow-egress \
  --security-group=my-sg
```

> **Warning:** Without `--append`, the update replaces all existing security groups. You must specify the complete list.

### Pre-flight checklist before VM creation

Before creating a VM, verify or create these prerequisites:

1. **Boot disk** — create and wait for `Ready` condition (see [Disks](#disks))
2. **Security group** — either use a default (e.g. `default-allow-ssh`) or create one with
   `evroc networking securitygroup create` + `addrule`. If the user needs SSH access,
   ensure a rule allows TCP 22. If they need web traffic, allow 80/443. If their
   application uses a custom port, create an ingress rule for it.
3. **Subnet** — use the default `default-<region>-<zone>` or create one
4. **SSH key** — confirm or ask the user for their SSH public key. Without custom
   cloudInit, the platform creates `evroc-user` and attaches the key. With custom
   cloudInit containing a `users:` block, `evroc-user` is not created and the key
   is not automatically attached — the user must embed the key in the cloudInit
   `ssh_authorized_keys` field for the intended user.

### Delete a VM

HALT: Before running ANY `evroc compute vm delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Virtual Machine '<vm-name>' and cannot be
undone. Deleting a Virtual Machine does NOT delete its attached Disks or
Public IPs — they remain in the project and must be deleted separately."

Then:
1. Run a pre-deletion inspection to identify what's running on the VM:

```bash
bash scripts/inspect-vm-services.sh <vm-name> [ssh-user] [ssh-key-path]
```

- If the agent is running ON the VM, the script detects this automatically
  and warns: "SELF-DESTRUCTION DETECTED — this session will be terminated."
- If the agent is remote, the script SSHes into the VM and lists running
  systemd services and Docker containers.
- If the VM is stopped or SSH fails, the script exits 0 with a note —
  non-blocking, proceed with the standard warning.

2. Present the inspection results to the user alongside the resource list
   (name, type, project). Include any services/containers that will be lost.
3. If the inspection detected self-destruction, output this additional
   warning VERBATIM:

"WARNING: This agent is running on the VM you are about to delete. Deleting
it will terminate this session immediately and any unsaved work will be lost.
Consider migrating the agent to another VM before proceeding."

4. Ask the user to confirm: "Type 'yes' to confirm deletion of '<vm-name>'."
5. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

6. After the VM is deleted, list the surviving attached resources (Disks, and
   the Public IP if one was attached — they are NOT deleted with the VM) and
   ask which to clean up. Each follows its own delete HALT gate
   (`evroc compute disk delete`, `evroc networking publicip delete`). A disk
   must be detached before it can be deleted.

```bash
evroc compute vm delete my-vm --force
```

**Completion criterion:** `evroc compute vm get <vm-name>` returns `not found`.

## Disks

### List disks

```bash
evroc compute disk list

evroc compute disk list -o yaml
evroc compute disk list -l "environment=production"
```

### Get disk details

```bash
evroc compute disk get <disk-name> -o yaml
```

### Create a disk

From an image (ask the user which one — see [`references/cli-reference.md`](references/cli-reference.md#available-disk-images)):

```bash
evroc compute disk create my-disk \
  --image=<image-name> \
  --size-amount=100 \
  --size-unit=GB \
  --zone=a
```

**Completion criterion:** Wait for the disk's `Ready` condition to be `True` before
creating a VM from it. Poll with:

```bash
evroc compute disk get <disk-name> -o json | jq -r '.status.conditions[] | select(.type=="Ready") | .status'
# Returns "True" when ready. Do NOT grep for "status:" in YAML output —
# the top-level status: field and the nested condition status: field both
# match, causing false readings.
```

From a snapshot:

```bash
evroc compute disk create my-disk \
  --snapshot=my-snapshot \
  --zone=a
```

### Custom disk images

Users can register their own OS images (stored as objects in an evroc storage
bucket) as custom disk images, then boot disks and VMs from them. Requires a
storage bucket (see the **evroc-storage** skill). Read access is granted to the
evroc-managed importer service account — the create command has NO
`--service-account` flag.

```bash
# 1. Grant the importer service account read access (evroc-managed, per project).
#    Scope --resource to the whole bucket (below), or a single object path
#    .../buckets/BUCKET/objects/<path>/<file> for one image only
evroc iam rolebinding assign \
  --principal /iam/projects/compute-custom-disk-image-importer/serviceAccounts/PROJECT_ID \
  --role /iam/roles/storageViewer \
  --resource /storage/projects/PROJECT_ID/regions/REGION/buckets/BUCKET

# 2. Register the image from a bucket object
evroc compute customdiskimage create my-image \
  --bucket=my-bucket \
  --path=path/to/image.qcow2 \
  --architecture=amd64 \
  --size-amount=50 \
  --size-unit=GB

# 3. Create a disk from it — NOTE: --custom-image, NOT --image
evroc compute disk create my-boot-disk \
  --custom-image=my-image \
  --size-amount=50 \
  --size-unit=GB \
  --zone=a
```

If a VM booted from a custom disk image won't start, check its console logs first:
`evroc compute vm console-logs <vm-name>`.

Manage the catalog with `evroc compute customdiskimage list`, `get`, `update`,
and `label` — see [`references/cli-reference.md`](references/cli-reference.md).

#### Delete a custom disk image

HALT: Before running ANY `evroc compute customdiskimage delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Custom Disk Image '<image-name>' and cannot
be undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<image-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc compute customdiskimage delete my-image --force
```

**Completion criterion:** `evroc compute customdiskimage get my-image` returns `not found`.

### Delete a disk

HALT: Before running ANY `evroc compute disk delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your Disk '<disk-name>' and cannot be undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<disk-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc compute disk delete <disk-name> --force
```

**Completion criterion:** `evroc compute disk get <disk-name>` returns `not found`.

## Hotswap Disk Attachments

Hotswap disk attachments allow attaching a disk to a running VM without rebooting.
See [`references/cli-reference.md`](references/cli-reference.md#hotswap-disk-attachments) for full flag details.

### Create a hotswap disk attachment

```bash
evroc compute hotswapdiskattachment create my-hda \
  --disk-ref=my-disk \
  --vm-ref=my-vm
```

### List hotswap disk attachments

```bash
evroc compute hotswapdiskattachment list
```

### Hotswap pitfalls

- **Unmount and strip `/etc/fstab` before detaching**: unmount the disk inside the
  guest to prevent data corruption; remove its `/etc/fstab` entry or the VM may fail
  to boot after a restart.
- **One attachment mode**: a disk cannot be both permanently attached and
  hotswap-attached to the same VM; a disk attaches to only one VM at a time.
- **Blocked disk delete**: a hotswap-attached disk cannot be deleted until its
  attachment is deleted.
- **Limit**: up to 255 hotswap attachments per VM.
- **Guest device path**: `/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_<SERIAL>` — read
  `<SERIAL>` from `evroc compute hotswapdiskattachment get <attachment-name>`.

### Delete a hotswap disk attachment

HALT: Before running ANY `evroc compute hotswapdiskattachment delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Disk Attachment '<attachment-name>' and
cannot be undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<attachment-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc compute hotswapdiskattachment delete my-hda --force
```

## Snapshots

### Create a snapshot

```bash
evroc compute snapshot create my-snapshot --disk-ref=my-disk
```

### Snapshot pitfalls

- **fsfreeze data disks before snapshotting a running VM** (`sudo fsfreeze -f /mnt/disk`,
  take the snapshot, `sudo fsfreeze -u /mnt/disk`). NEVER fsfreeze the boot disk —
  it can break the VM.
- **Restore size**: a disk created with `disk create --snapshot` defaults to the
  snapshot's `restoreSize`; any explicit size must be >= `restoreSize`.
- **Blocked snapshot delete**: deleting a snapshot fails while a never-attached disk
  created from it exists — delete that disk first.
- **No cross-disk consistency**: simultaneous snapshots of multiple disks on the
  same VM are not guaranteed to be point-in-time consistent.

### List snapshots

```bash
evroc compute snapshot list
```

### Get snapshot details

```bash
evroc compute snapshot get <snapshot-name> -o yaml
```

### Delete a snapshot

HALT: Before running ANY `evroc compute snapshot delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your Snapshot '<snapshot-name>' and cannot be
undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<snapshot-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc compute snapshot delete <snapshot-name> --force
```

### Restore a VM from a snapshot

Replaces the boot disk; the VM keeps its name, IPs, and security groups:

```bash
# 1. Stop the VM
evroc compute vm update my-vm --running=false

# 2. Create the replacement disk from the snapshot
evroc compute disk create restored-boot-disk --snapshot=my-snapshot --zone=a

# 3. Re-point the VM. --disk/--boot-from pair POSITIONALLY: boot disk first,
#    then every data disk with --boot-from=false (omitting one detaches it —
#    include ALL data disks without --append)
evroc compute vm update my-vm \
  --disk=restored-boot-disk --boot-from=true

# 4. Start; delete the old boot disk (its own delete HALT gate) once verified
evroc compute vm update my-vm --running=true
```

**Completion criterion:** `evroc compute vm get my-vm` shows `Ready` with
`status: "True"` and `virtualMachineStatus: "Running"`, booting from the
restored disk.

## Placement Groups

### Create a placement group

```bash
evroc compute placementgroup create my-pg \
  --strategy-type=spread \
  --zone=a
```

### List placement groups

```bash
evroc compute placementgroup list
```

### Assign a VM to a placement group

```bash
evroc compute vm create my-vm \
  --compute-profile-ref=a1a.m \
  --disk=my-boot-disk \
  --boot-from=true \
  --subnet=default-se-sto-a \
  --security-group=my-sg \
  --placement-group=my-pg \
  --zone=a
```

### Placement group rules

- Max 5 VMs per placement group.
- Changing a VM's `--placement-group` (via `vm update`) requires the VM stopped.
- The group must be empty before it can be deleted.
- The group and all its VMs must share a zone.

### Delete a placement group

HALT: Before running ANY `evroc compute placementgroup delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Placement Group '<pg-name>' and cannot be
undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<pg-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc compute placementgroup delete my-pg --force
```

## Quota errors (InsufficientQuota)

VM `create`/`update` and disk `create` fail with HTTP 403 when the organization quota is exhausted. The API response contains `reason: "InsufficientQuota"` and the text `not enough quota to perform request` (e.g. for vCPUs, memory, block storage, or GPUs).

Committed quotas are org-wide: current usage in ANY project of the organization counts against the same limit. A 403 on an empty project usually means another project consumed the quota.

HALT: When a `create` or `update` command fails with HTTP 403 and a body containing
"InsufficientQuota" (or the text "not enough quota to perform request"), you MUST:

1. Run: `evroc quotas orgquotas get` (or `bash scripts/check-quota.sh <resource>` for compute fields)
2. Report to the user VERBATIM which resource is at its limit, its current usage, and
   its limit — e.g. "vCPUs: 250/250 used — at limit"
3. State: "To request a quota increase, contact support@evroc.com"
4. Do NOT retry the command or attempt to free other resources until the
   user decides (delete unused resources from the same quota, reduce the
   requested size, or contact support). A silence or ambiguous response
   is NOT confirmation to retry.

Quota resources for compute and where they surface:

| Quota field | Consumed by | Check with |
|---|---|---|
| `compute.vCPUs` | Any VM flavor | `bash scripts/check-quota.sh vcpus [needed]` |
| `compute.memory` | Any VM flavor | `bash scripts/check-quota.sh memory [needed_GB]` |
| `compute.blockStorage` | Disks | `bash scripts/check-quota.sh blockstorage [needed_GB]` |
| `compute.gpus.<model>` | GPU flavors / Think dedicated instances | `bash scripts/check-quota.sh gpus [needed]` |

The numeric usage helper fields (`memoryInKiBs`, `blockStorageInMBs`) are what the checker compares on; the display strings ("932.5GB", "7.7TB") are shown as the API renders them. If the org has no GPU quota rows at all and `[needed]` is set, the checker exits 1 with "no GPU quota is configured".

## Limits

- Max 4 TB per disk (boot or data). Disk size can only increase.
- Max 9 data disks per VM (plus the boot disk).
- Max 10 SSH keys per VM.

## Pitfalls

- **CLI upgrade, never silent**: `evroc upgrade` replaces the CLI binary. `check-cli.sh` reports
  "UPGRADE AVAILABLE" via `evroc upgrade --dry-run` — the agent must ask the user and receive an
  explicit 'yes' before running `evroc upgrade` (see Prerequisites HALT). Version flag trap:
  the CLI reports its version with the `evroc version` subcommand (this always exists);
  `evroc --version` and `evroc -v` do NOT exist on the CLI root. The only valid `--version` flag is
  on the upgrade subcommand — `evroc upgrade --version <release-name>` installs exactly that named
  published release (e.g. `--version 20261019-1792428909-root-3d363240`).
- **Disk images — ask, don't guess**: List the live catalog with
  `evroc compute diskimage list` (the API-backed `bash scripts/get-disk-images.sh`
  fetches the same catalog using your current `evroc login` token). The
  [`references/cli-reference.md`](references/cli-reference.md#available-disk-images)
  table is a cache — use it for offline reference or quick browsing only.
  Always have the user confirm their choice from the live list or cache.
  Image names use format `<distro>.<version>.1` (dot before version,
  hyphen within). e.g. `ubuntu-minimal.24-04.1`, not `ubuntu-minimal-24.04.1` — wrong
  separators silently create a disk that never becomes Ready (`DiskImageInvalid`).
- **Checking readiness — use JSON + jq, not YAML grep**: The `status:` key appears at both
  the top level and nested under `conditions[]` in the YAML/JSON output. Grepping for
  `status:` matches the wrong field and returns the condition's status (`"True"`) instead
  of the condition's type (`"Ready"`). Always use:
  `evroc compute <resource> get <name> -o json | jq -r '.status.conditions[] | select(.type=="Ready") | .status'`
  to check readiness. For VM running state, use `.status.virtualMachineStatus`.
- **Wait for disk Ready before VM create**: A disk that is not yet Ready will cause VM
  creation to fail with "disk is not ready". Always poll the disk's Ready condition first.
- **Deleting a VM does NOT delete its Disks or Public IP**: Disks and Public IPs are
  independent resources — they survive VM deletion and keep consuming quota
  (verified live Nov 2026; docs: "Deleting a VM doesn't delete attached disks
  or Public IPs"). After a VM delete, list the surviving disks/attached IP and
  clean them up separately — each goes through its own delete HALT gate. A disk
  or Public IP must be detached before it can be deleted.
- **Security groups — mandatory on every VM create**: Since v1beta2, VMs are NOT
  auto-added to `default-allow-egress` — without at least one explicitly assigned
  `--security-group` the VM's firewall drops all traffic. Before creating a VM, check
  existing groups with `evroc networking securitygroup list`. If the user needs SSH access,
  ensure `default-allow-ssh` is attached or create a custom group with a TCP 22 ingress
  rule. If the user needs web traffic, ensure 80/443 are allowed. The VM's
  `SecurityGroupsReady` condition will show `True` once groups are resolved.
- **Application ports need ingress rules**: Default security groups only cover SSH (22),
  HTTP (80), and HTTPS (443). If the user's application listens on a different port, you
  must create a custom ingress rule for it before the VM can receive traffic on that port.
  When the user mentions an application by name, look up its default port(s) (see the
  table in [Security Groups](#security-groups)) and confirm with the user before creating
  the rule — do not assume the default port is correct.
- **Security group rules — max 50, ports TCP/UDP-only**: A security group holds a
  maximum of 50 rules. Port/port-range is only valid for `TCP` and `UDP` rules —
  disallowed for `All`/`ICMP` rules.
- **`evroc-user` and custom cloud-init**: When you do not provide custom
  cloudInit userdata, the platform creates `evroc-user` and `--ssh-authorized-key`
  attaches to it. When you provide custom cloudInit with a `users:` block,
  `evroc-user` is NOT created, and the key is NOT automatically attached to your
  custom users. Embed the key in each custom user's `ssh_authorized_keys` in the
  cloud-init config, or omit the `users:` block to keep the default `evroc-user`.
- **SSH troubleshooting — may be locked out**: If SSH fails, check VM status with
  `evroc compute vm get <name> -o json`. If you are locked out, use cloud-init
  `write_files` to set up monitoring scripts that run without SSH, or redeploy with a
  corrected cloud-init config that attaches the SSH key to the intended user.
- **cloud-init runs after `Ready`**: The VM reports `Ready` and `Running` before
  cloud-init finishes. Package installs, downloads, and service setup in `runcmd` can
  take several minutes after the VM is `Ready`. If the user expects a service to be
  reachable, wait and probe the application port rather than relying on the VM's
  `Ready` condition alone.
- **Runtime version compatibility**: If the application has runtime dependencies (Java,
  Python, Node.js, etc.), verify the runtime version matches the application's
  requirements before deploying. A mismatch causes the service to crash silently — the
  VM is `Ready` but the port stays `CLOSED` and there's no obvious error without SSH.
  Look up the app's minimum runtime version (web search if needed), confirm the correct
  package name in the OS image, and get user confirmation before writing the cloud-init
  config (see [Runtime version compatibility](#create-a-vm-with-cloud-init)).
  - **Post-deployment cloud-init validation:** If the application port is closed
  even though the VM is `Ready`, first check `cloud-init status` via SSH. If it
  returns `error`, inspect `/var/log/cloud-init-output.log` for the actual failure
  (common causes: missing parent directories for `write_files`, failed package
  installs, or missing systemd units started in `runcmd` before they were
  created).

  - **SSH host key change warning**: Every new evroc VM generates a fresh SSH host
  key pair. If the assigned public IP was previously used for a different VM, your
  local `~/.ssh/known_hosts` will contain the old key and SSH will refuse to
  connect with a `REMOTE HOST IDENTIFICATION HAS CHANGED` error. This is normal,
  not a man-in-the-middle attack. Fix it by removing the stale entry before the
  next connection:
  ```bash
  ssh-keygen -R <vm-public-ip>
 

- **Recreating a VM on a reused boot disk**: the new VM gets a new MAC address and
  instance-id; if the boot disk persisted the old MAC (or disabled DHCP/cloud-init),
  networking can end up unrecoverable. Recovery: attach the disk to a healthy VM as a
  data disk, fix the in-guest config, unmount, detach.
- **Disk before VM**: Always create the boot disk first. The VM references it by name.
- **Quota**: Run `bash scripts/check-quota.sh vcpus` (or `memory [GB]`, `blockstorage [GB]`, `gpus [N]`) to see real org quota usage. Quota is org-wide across all projects.
- **Boot-from flag**: Every disk attachment must specify `--boot-from` (`true` for boot,
  `false` for data).
- **Permanent disk attach/detach needs a stop/start cycle**: `--disk`/`--boot-from`
  changes via `vm update` require the VM stopped. Without `--append`,
  `--disk`/`--boot-from` replace the entire disk list — a disk you omit is detached.
  Strip the disk's `/etc/fstab` entry inside the guest before detaching, or the VM
  may fail to boot next start.
- **Subnet naming**: Pattern is `default-<region>-<zone>`. The zone in the subnet name must
  match `--zone`.
- **Flavor format**: `<series>.<size>` — e.g. `a1a.m`, `c1a.l`, `gn-l40s.s`. Series:
  `a1a` (general, xs-2xl), `c1a` (compute-optimized, s-2xl), `m1a` (memory-optimized,
  s-xl), `gn-l40s`/`gn-b200` (GPU). `evroc compute computeprofile list` is authoritative.
- **Delete order**: Delete VMs before their attached disks. Disks must be detached before
  deletion.
- **Output formats**: `-o yaml` (default for `get`), `-o json`, `-o list` (default for `list`,
  shows names only). Use `yaml` or `json` when you need full resource details.
- **Label selectors**: Kubernetes-style syntax: `key=value`, `key in (val1,val2)`, `!key`.
  Works with user labels and system labels. Add or remove labels with the `label`
  subcommand (see [`references/cli-reference.md`](references/cli-reference.md)):
  `evroc compute vm label <name> --add key=value`, `evroc compute disk label <name> --remove key`.
  Works on VMs, disks, snapshots, and placement groups.
- **Name rules**: Max 63 chars, lowercase alphanumeric plus '-' and '.',
  starting/ending alphanumeric.

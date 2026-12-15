---
name: evroc-networking
description: "Use when the user wants to create, list, inspect, update, or delete evroc networking resources — public IPv4 and IPv6 addresses, security groups (dual-stack), subnets, or VPCs. Requires the evroc CLI. Do NOT trigger for compute VMs, disks, IAM, storage buckets, load balancers, or Think models."
license: Apache-2.0
compatibility: "Requires evroc CLI authenticated with evroc login. macOS or Linux."
metadata:
  author: evroc
  version: "1.4"
  category: networking
allowed-tools: terminal, read_file
---

# evroc-networking

Manage evroc networking resources through the `evroc networking` CLI.
Covers public IPs, security groups, subnets, and VPCs.

These resources are **prerequisites** for compute (VMs need subnets and security
groups), load balancers (need public IPs), and Rancher deployments (need public IPs
and security groups). Create networking resources first, then reference them in
other skills.

Read the full CLI reference when needed: [`references/cli-reference.md`](references/cli-reference.md).

## When to Use

- User wants to create, list, inspect, or delete an evroc public IP
- User wants to create or manage security groups and their rules
- User wants to create or manage subnets
- User wants to create or manage VPCs
- User mentions "evroc" with "public IP", "security group", "subnet", "VPC", or "network"

**Do NOT use for:** compute VMs, IAM, storage (buckets), load balancers,
or Think models.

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

If it fails:

```bash
evroc login
```

## Public IPs

Public IPv4 addresses are a scarce resource. The quota is org-level, commonly
small — read the live value with `evroc quotas orgquotas get`. Public IPv4s
are required for load balancers, Rancher server nodes, and any VM that needs
fixed inbound internet access over IPv4.

Public IPs are regional resources — attachable to VMs in any zone in the
region. When attached, outbound traffic from the VM uses the Public IP as its
source address.

IPv6 is end-to-end by design: each VM in an IPv6-enabled subnet receives a
globally routable address without NAT, because every IPv6 subnet allocation is
a /64 and individual addresses are globally unique by default (see RFC 4291,
Section 2.5.1 on Global Unicast addresses). This eliminates the need for
public IP allocation, NAT gateways, or port forwarding that IPv4 requires.

### List public IPs

```bash
evroc networking publicip list

evroc networking publicip list -o yaml
```

### Get public IP details

```bash
evroc networking publicip get <ip-name> -o yaml
```

### Create a public IP

```bash
evroc networking publicip create my-ip
```

**Completion criterion:** `evroc networking publicip get my-ip` returns the IP
with an assigned address.

### Delete a public IP

HALT: Before running ANY `evroc networking publicip delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your Public IP '<ip-name>' and cannot be undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<ip-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc networking publicip delete <ip-name> --force
```

**Completion criterion:** `evroc networking publicip get <ip-name>` returns
`not found`.

## Security Groups

Security groups are stateful firewalls attached to VM network interfaces. The default
deny model means any traffic not explicitly allowed is blocked.

### Default security groups

Every project is created with four default security groups (dual-stack — their
rules cover both IPv4 and IPv6):

- `default-allow-egress` — all outbound traffic to the internet
- `default-allow-intra-vpc` — all in/out traffic within the default VPC
- `default-allow-web-protocols` — HTTP (TCP 80) and HTTPS (TCP 443) from any IP
- `default-allow-ssh` — SSH (TCP 22) from any IP

VMs get these defaults unless custom security groups are assigned. Assigning
custom groups to a VM **replaces** (not extends) the default association.
Defaults are re-creatable if deleted (e.g. recreate `default-allow-egress`
with `securitygroup create` plus Egress `--protocol=All` rules for `0.0.0.0/0`
and `::/0`).

### List security groups

```bash
evroc networking securitygroup list

evroc networking securitygroup list -o yaml
```

### Get security group details

```bash
evroc networking securitygroup get <sg-name> -o yaml
```

### Create a security group

```bash
evroc networking securitygroup create my-sg
```

**Flags:**
- `--vpc <vpc-name>`: Optional — VPC the security group belongs to (defaults apply
  when omitted, as in the docs example above). Accepts a `/`-prefixed full
  reference ID for a VPC in another project.

**Completion criterion:** `evroc networking securitygroup get my-sg` returns the group.

### Add a rule

**IPv4 / IPv6 side-by-side:**

```bash
# IPv4 rule
evroc networking securitygroup addrule my-sg \
  --name=allow-ssh \
  --direction=Ingress \
  --protocol=TCP \
  --port=22 \
  --remote-ip-or-cidr=0.0.0.0/0

# IPv6 rule
evroc networking securitygroup addrule my-sg \
  --name=allow-ssh-v6 \
  --direction=Ingress \
  --protocol=TCP \
  --port=22 \
  --remote-ip-or-cidr=::/0
```

**Flags:**
- `--port <int>`: Single port for the rule (used as both start and end port).
- `--end-port <int>`: End of a port range; use with `--port` (as start) to open a range (e.g. `--port=8000 --end-port=8100`).
- `--security-group <sg-name>`: Name of the security group that traffic is allowed to/from — the rule's traffic source/destination (peer security group).
- `--vpc <vpc-name>`: Name or full reference ID of the VPC that traffic is allowed to/from; must match the security group's own VPC. The `/`-prefixed full reference ID form is required for a VPC in another project. Do not combine with `--remote-ip-or-cidr`, `--security-group`, or `--subnet`.
- `--subnet <subnet-name>`: Restrict the rule to traffic from a specific subnet instead of a CIDR.

### Allow VM-to-VM traffic (self-referential security group)

VMs in the same security group cannot talk to each other by default. The
best-practice fix is a self-referential group — its members can then reach
each other, across zones:

```bash
evroc networking securitygroup create internal
evroc networking securitygroup addrule internal --security-group=internal --protocol=All
```

A VM in multiple security groups gets the union of all their rules.

### Remove a rule

```bash
evroc networking securitygroup removerule my-sg \
  --name=allow-ssh
```

### Delete a security group

HALT: Before running ANY `evroc networking securitygroup delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your Security Group '<sg-name>' and cannot be
undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<sg-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc networking securitygroup delete <sg-name> --force
```

**Completion criterion:** `evroc networking securitygroup get <sg-name>` returns
`not found`.

## Subnets

Subnets are scoped to a region-zone pair. The default subnet follows the pattern
`default-<region>-<zone>` (e.g. `default-se-sto-a`).

### List subnets

```bash
evroc networking subnet list

evroc networking subnet list -o yaml
```

### Get subnet details

```bash
evroc networking subnet get <subnet-name> -o yaml
```

### Create a subnet

```bash
# Dual-stack subnet (IPv4 + IPv6)
evroc networking subnet create my-subnet-dual \
  --zone=a \
  --ipv4-cidr-block=10.0.1.0/24 \
  --stack-type=dual-stack \
  --vpc=default-se-sto
```

**CIDR notes:**
- **IPv4:** `--ipv4-cidr-block=10.0.1.0/24` (RFC1918 private range; a /24 provides 252 usable addresses — 4 are reserved)
- **IPv6:** IPv6 addressing is automatic in dual-stack mode; the service allocates a `/64` from the parent VPC's IPv6 block — no separate IPv6 CIDR flag is needed.
- **Constraints:** IPv4 CIDR size must be between `/16` and `/29`, sit within the parent VPC's IPv4 CIDR block, and not overlap any other subnet in the same VPC.
- **Stack types:** A dual-stack VPC can contain dual-stack or IPv6-only subnets; an IPv6-only VPC only IPv6-only subnets. A VM's stack type must be compatible with its subnet.
- **VPC:** `--vpc=default-se-sto` attaches the subnet to the default VPC for the `se-sto` region.

### Delete a subnet

HALT: Before running ANY `evroc networking subnet delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your Subnet '<subnet-name>' and cannot be
undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<subnet-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc networking subnet delete <subnet-name> --force
```

**Completion criterion:** `evroc networking subnet get <subnet-name>` returns
`not found`.

## VPCs

VPCs are isolated, **regional** network containers: a VPC spans all availability
zones in one region (not multiple regions). Subnets live inside VPCs; VMs in
different zones communicate over the VPC's private network.

### List VPCs

```bash
evroc networking vpc list

evroc networking vpc list -o yaml
```

### Get VPC details

```bash
evroc networking vpc get <vpc-name> -o yaml
```

### Create a VPC

```bash
# Dual-stack VPC (IPv4 + IPv6)
evroc networking vpc create my-vpc-dual \
  --ipv4-cidr-block=10.0.0.0/16 \
  --stack-type=dual-stack
```

**Defaults:** a bare `vpc create NAME` yields a dual-stack VPC with an
auto-assigned IPv4 CIDR of `10.0.0.0/16` plus a `/56` IPv6 block from the
service pool.

**CIDR notes:**
- **IPv4:** `--ipv4-cidr-block=10.0.0.0/16` (RFC1918, ~65k addresses across all subnets). A custom IPv4 block must be one of the RFC 1918 root ranges: `10.0.0.0/8`, `172.16.0.0/12`, or `192.168.0.0/16`.
- **IPv6:** allocated automatically in dual-stack mode (`/56` for the VPC, carved into `/64` per subnet); no separate IPv6 CIDR flag is needed.

**Limits and MTU:** Up to 5 VPCs per project. MTU is 8900 bytes within the VPC
and 1500 bytes for egress traffic (TCP connections are MSS-clamped
automatically).

### Delete a VPC

HALT: Before running ANY `evroc networking vpc delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your VPC '<vpc-name>' and cannot be undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<vpc-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc networking vpc delete <vpc-name> --force
```

**Precondition:** the VPC must contain no subnets — delete all subnets in the
VPC first.

**Completion criterion:** `evroc networking vpc get <vpc-name>` returns `not found`.

## Quota Check Helper (Public IPs)

Pre-flight check (before creating resources that need public IPv4 addresses —
load balancers, VMs with fixed IPv4, Rancher deployments):

```bash
bash scripts/check-public-ip-quota.sh <needed>
bash scripts/check-quota.sh publicips <needed>   # same info, newer script
```

Both read the REAL public IP quota from the API (`evroc quotas orgquotas get`),
not a hardcoded limit, so they are correct even for organizations with raised
quotas. Exits non-zero if insufficient.

For the post-failure path (a create that already returned 403 `InsufficientQuota`),
see [Quota errors (InsufficientQuota)](#quota-errors-insufficientquota) below.

**Not needed for IPv6.** Every VM in an IPv6-enabled subnet receives a
public address automatically without quota tracking.

## Quota errors (InsufficientQuota)

Public IP creation fails with HTTP 403 when the organization's public IP quota is exhausted. The API response contains `reason: "InsufficientQuota"` and the text `not enough quota to perform request`.

Committed quotas are org-wide: current usage in ANY project of the organization counts against the same limit. A 403 from an empty project usually means another project consumed the quota.

HALT: When a `create` command fails with HTTP 403 and a body containing
"InsufficientQuota" (or the text "not enough quota to perform request"), you MUST:

1. Run: `bash scripts/check-quota.sh publicips` (or `evroc quotas orgquotas get`)
2. Report to the user VERBATIM: current public IP usage and limit — e.g.
   "Public IPs: 70/70 used — at limit"
3. State: "To request a quota increase, contact support@evroc.com"
4. Do NOT retry the command until the user decides (free unused IPs with
   `evroc networking publicip delete <id>`, or contact support). A silence or
   ambiguous response is NOT confirmation to retry.

## Pitfalls

- **CLI upgrade, never silent**: `evroc upgrade` replaces the CLI binary. `check-cli.sh` reports
  "UPGRADE AVAILABLE" via `evroc upgrade --dry-run` — the agent must ask the user and receive an
  explicit 'yes' before running `evroc upgrade` (see Prerequisites HALT). Version flag trap:
  the CLI reports its version with the `evroc version` subcommand (this always exists);
  `evroc --version` and `evroc -v` do NOT exist on the CLI root. The only valid `--version` flag is
  on the upgrade subcommand — `evroc upgrade --version <release-name>` installs exactly that named
  published release (e.g. `--version 20261019-1792428909-root-3d363240`).
- **Default-deny model**: evroc security groups block all traffic not explicitly
  allowed. If a VM can't be reached, check the security group rules (not just the VM).
- **Subnet naming**: Default subnets follow `default-<region>-<zone>` (e.g.
  `default-se-sto-a`). Custom subnets follow the same zone-scoping rules.
- **Security group scope**: Security groups are project-scoped. A security group in
  one project cannot be attached to a VM in another project.
- **Rule direction**: `Ingress` = inbound to the VM. `Egress` = outbound from the VM.
  The default-deny applies to both directions independently.
- **Ports require TCP/UDP**: `--port`/`--end-port` are only valid with
  `--protocol=TCP` or `UDP`, and explicitly disallowed with `All` or `ICMP`.
  Omit them (or use `0`) to mean all ports.
- **Rule limit**: A security group holds at most 50 rules. Split further traffic
  across a second security group — a VM in multiple groups gets the union of
  all rules.
- **IPv4-only VMs are deprecated**: New VMs must be `dual-stack` or `ipv6-only`.
  Migrate an existing VM: `evroc compute virtualmachine update <vm> --running=false`,
  then `--stack-type=dual-stack` (or `ipv6-only`), then `--running=true`.
- **No NAT64/DNS64**: IPv6-only VMs cannot reach IPv4-only internet destinations.
  Use a dual-stack VM with a Public IP when IPv4 destinations must be reachable.
- **Public IP lifecycle**: At most ONE Public IP per VM. No direct swap — detach
  with `evroc compute virtualmachine update <vm> --public-ip=""`, then attach
  the new one. A Public IP must not be attached to any VM before it can be
  deleted. Attach/detach does not require stopping the VM.
- **Security group delete/replace**: A security group must not be attached to
  any VM before deletion. `evroc compute virtualmachine update <vm>
  --security-group ...` without `--append` replaces the VM's entire security
  group list.
- **IPv4 quota**: The public IPv4 quota is org-level, commonly small — read the live value
  with `evroc quotas orgquotas get`. IPv6 has no per-address
  quota. Check REAL usage and limit with `evroc quotas orgquotas get` or
  `bash scripts/check-public-ip-quota.sh`. Free unused IPv4 addresses before
  creating new ones. To request a quota increase, contact support@evroc.com.
- **IPv6 connectivity on custom security groups**: Default security groups already
  include IPv4 and IPv6 rules, so default-group VMs have IPv6 connectivity without
  extra rules. For custom security groups on migrated VMs, add an IPv6 rule to
  restore connectivity (e.g. `--protocol=All --remote-ip-or-cidr=::/0`). An IPv4
  CIDR rule only applies to IPv4 traffic and an IPv6 CIDR rule only to IPv6 —
  write separate rules per family.
- **Delete order**: Delete VMs and load balancers before deleting the security
  groups, public IPs, and subnets they reference. Resources with active references
  cannot be deleted.
- **Name rules**: Max 63 chars, lowercase alphanumeric with hyphens, starting/ending
  alphanumeric.
- **Labeling**: All networking resources (public IPs, security groups, subnets, VPCs)
  support the `label` subcommand for adding/removing labels. It takes flags only —
  no resource-name positional:
  `evroc networking <resource> label --add key=value --remove key`.
  See [`references/cli-reference.md`](references/cli-reference.md) for details.
- **CLI aliases**: `sg` for `securitygroup`, `vpc` for `virtualprivatecloud`, `ls` for `list`,
  `rm`/`del` for `delete`, `new` for `create`.

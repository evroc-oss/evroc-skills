---
name: evroc-loadbalancer
description: "Use when the user wants to create, configure, or delete evroc load balancers, listeners, L4 routes, HTTP(S) routes, TLS routes (SNI-based TLS pass-through routing), certificates, backend pools, backend services, or health checks. Requires the evroc CLI and a pre-existing public IP (managed via evroc-networking). Do NOT trigger for compute VMs, IAM, storage buckets, networking resources, or Think models."
license: Apache-2.0
compatibility: "Requires evroc CLI authenticated with evroc login. macOS or Linux. The CLI currently reports the loadbalancer command group as beta — syntax may change between releases. HTTP(S) routes and certificates require CLI release 20261211 or newer (check with `evroc version`). TLS routes (`tlsroute`) and `--listener-protocol=TLS` require CLI release 20261216 or newer; on older builds `evroc loadbalancer --help` lists only backendpool, backendservice, l4route, and loadbalancer, and the tlsroute commands do not exist."
metadata:
  author: evroc
  version: "1.7"
  category: networking
allowed-tools: terminal, read_file
---

# evroc-loadbalancer

Manage evroc load balancers through the `evroc loadbalancer` CLI.
Covers backend pools, backend services, health checks, L4 routes, HTTP(S) (L7) routes, certificates, and listeners.

Read the full CLI reference when needed: [`references/cli-reference.md`](references/cli-reference.md).

## When to Use

- User wants to create or manage a load balancer on evroc
- User wants to configure backend pools with VM backends
- User wants to set up health checks (HTTP or TCP) for backend services
- User wants to configure L4 (TCP pass-through) routes and listeners
- User wants HTTPS load balancing with TLS termination, certificate management, or renewal
- User wants TLS pass-through (SNI routing) — the load balancer routes by the TLS ClientHello hostname without terminating TLS; backend VMs serve the certificates themselves
- User wants L7 routing — route HTTP requests by hostname, path, method, header, or query parameter to different backend services
- User mentions "evroc" with "load balancer", "LB", "backend pool", "health check", or "certificate"

**Do NOT use for:** compute VMs, networking (public IPs, security groups, subnets, VPCs), IAM, storage, or Think models.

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

If an `httproute` or `certificate` subcommand reports an unknown command, the
CLI is older than release 20261211 — offer the upgrade gate above.

Then authenticate:

```bash
bash scripts/check-auth.sh
```

A public IP must exist before creating a load balancer. Create it via **evroc-networking**:

```bash
evroc networking publicip create my-lb-ip
```

Network placement: by default, the load balancer joins the default VPC and is
deployed to every zone, attaching to the default subnet in each zone. To use a
specific VPC, pass `--vpc` plus one `--subnet` per zone in `zone:subnet` form
(e.g. `--subnet=a:my-subnet-a`); both flags must be provided together and the
configuration is immutable after creation (VPC/subnets managed via evroc-networking).

## Model

Load balancer configuration is listener-protocol-driven:

- A `LoadBalancer` consumes a PublicIP and defines listeners (protocol + port pairs).
- Listener protocol `TCP`: accepts at most ONE `L4Route` reference (TCP pass-through).
- Listener protocol `HTTP` or `HTTPS`: accepts up to 32 `HTTPRoute` references.
  `HTTPS` terminates TLS at the load balancer and additionally requires one
  certificate reference (`--listener-certificate-ref`).
- L4 routes and HTTP routes forward to a `BackendService` (port + optional health
  check), which serves traffic from a `BackendPool` of VM backends.
- Listener protocol `TLS`: accepts up to 32 `TLSRoute` references. TLS is NOT
  terminated at the load balancer — `TLSRoute` matches the SNI hostname sent
  in the client's TLS ClientHello and forwards the intact TLS stream to one
  BackendService, whose backend VMs terminate TLS and serve the certificates.
  Managed by `evroc loadbalancer tlsroute` commands (CLI release 20261216+,
  see the compatibility note).
- All these resources are regional (created once per region, not per zone) and
  can be referenced by multiple load balancers.

## Load Balancer Lifecycle (TCP / L4)

Create bottom-up; delete top-down.

### 1. Create backend pool

```bash
evroc loadbalancer backendpool create my-pool \
  --backend-ref my-vm-1 \
  --backend-ref my-vm-2
```

### 2. Create backend service

```bash
evroc loadbalancer backendservice create my-service \
  --backend-pool-ref my-pool \
  --port 8080 \
  --ip-protocol-selection IPv4
```

### 3. Set health check

Setting a health check REPLACES any existing health check on the backend service (add-loadbalancer-healthchecks guide). Defaults when omitted: `--interval 5s`, `--timeout 2s`, `--healthy-threshold 1`, `--unhealthy-threshold 2`, `--target-port` = the backend service port (HTTP checks additionally default to method `GET` and expected status `200`).

HTTP:

```bash
evroc loadbalancer backendservice sethealthcheckhttp my-service \
  --path /health \
  --target-port 8080 \
  --interval 10s \
  --timeout 5s \
  --healthy-threshold 2 \
  --unhealthy-threshold 3 \
  --expected-statuses 200 \
  --method GET
```

TCP:

```bash
evroc loadbalancer backendservice sethealthchecktcp my-service \
  --target-port 8080 \
  --interval 10s \
  --timeout 5s \
  --healthy-threshold 2 \
  --unhealthy-threshold 3
```

### 4. Create L4 route

```bash
evroc loadbalancer l4route create my-route \
  --backend-service-ref my-service
```

### 5. Create load balancer

```bash
evroc loadbalancer loadbalancer create my-lb \
  --public-ip-ref my-lb-ip
```

### 6. Add listener

```bash
evroc loadbalancer loadbalancer addlistener my-lb \
  --listener-name my-listener \
  --listener-port 443 \
  --listener-protocol TCP \
  --listener-route-ref my-route
```

**Completion criterion:** `evroc loadbalancer loadbalancer get my-lb -o yaml` shows the listener attached AND the load balancer's `Ready` condition is `True`. The public IPv4 address is in `status.networking.publicIPv4Address`.

## HTTPS Load Balancer (L7) Lifecycle

Route HTTP(S) by hostname, path, method, header, or query parameter. TLS terminates at the load balancer.

### 1. Backend pools, services, and health checks

Per application: one pool + one backend service (see steps 1-3 above), e.g. `web-backend` and `api-backend` each on their app's port with an HTTP health check on a served path.

### 2. Create and upload a certificate

Certificates are two-step: `create` makes an EMPTY resource; `upload` makes it usable.

```bash
evroc loadbalancer certificate create web-cert
evroc loadbalancer certificate upload web-cert \
  --certificate-file=fullchain.pem \
  --private-key-file=privkey.pem
```

**Completion criterion:** `evroc loadbalancer certificate get web-cert -o yaml` shows `Ready: True`.

### 3. Create one HTTP route per hostname

```bash
evroc loadbalancer httproute create web-route \
  --hostname=web.example.com \
  --backend-service-ref=web-backend
evroc loadbalancer httproute create api-route \
  --hostname=api.example.com \
  --backend-service-ref=api-backend
```

Each route gets one catch-all rule named `default` restricted to its hostname. Repeat `--hostname` to match multiple names; an empty `--hostname=` clears hostname restrictions (the route then matches every hostname its listener accepts).

### 4. Advanced rules (paths, methods, headers, query params)

Save rules as YAML (or JSON) — for example `rules.yaml`:

```yaml
- name: api
  backendServiceRef: api-backend
  matches:
    - path:
        type: PathPrefix
        value: /api
      method: GET
      headers:
        - name: x-version
          value: v2
      queryParams:
        - name: preview
          value: "true"
- name: default
  backendServiceRef: web-backend
```

Each rule needs a unique `name` and a `backendServiceRef`. Fields within one
match entry must all match; multiple match entries are OR'ed; a rule without
`matches` is a catch-all. Path types: `Exact` or `PathPrefix`.

Apply:

```bash
evroc loadbalancer httproute update web-route --rules-file=rules.yaml
```

### 5. Create the load balancer and HTTPS listener

```bash
evroc loadbalancer loadbalancer create web-lb --public-ip-ref=web-ip
evroc loadbalancer loadbalancer addlistener web-lb \
  --listener-name=https \
  --listener-port=443 \
  --listener-protocol=HTTPS \
  --listener-route-ref=web-route \
  --listener-route-ref=api-route \
  --listener-certificate-ref=web-cert
```

Route refs are repeatable or comma-separated. For plaintext HTTP routing use
`--listener-protocol=HTTP` and omit the certificate ref. One HTTPS listener uses
one certificate, which must cover all hostnames served through it.

**Completion criterion:** the load balancer, routes, certificate, and backend services all show `Ready: True` (via their respective `get -o yaml`); read the public IPv4 address from `status.networking.publicIPv4Address`. Verify with `curl --resolve HOST:443:PUBLIC_IP https://HOST/`.

## TLS Pass-Through (SNI Routing) Lifecycle

Route by SNI hostname without terminating TLS: the load balancer reads the
Server Name Indication in the TLS ClientHello, matches it against a
`TLSRoute`'s hostnames, and forwards the intact TLS stream to that route's
BackendService. Backends terminate TLS themselves and serve the certificates.
Requires CLI release 20261216 or newer (see compatibility note).

### 1. Backend pools and services

Create backend pools and backend services exactly as in the HTTPS lifecycle,
but point the backend service target port at the port where the backend VMs
serve TLS (usually 443). No load-balancer-managed certificate is involved.

### 2. Create the TLS route

```bash
evroc loadbalancer tlsroute create web-tlsroute \
  --backend-service-ref=web-bs \
  --hostname=api.example.com \
  --hostname=www.example.com
```

`--backend-service-ref` and `--hostname` are repeatable-or-comma-separated
flag forms of the underlying `strings` type; `--hostname` is required and
must match the server names clients send in the TLS ClientHello.

**Completion criterion:** `evroc loadbalancer tlsroute get web-tlsroute`
shows the backendServiceRef and every intended hostname.

### 3. Create the load balancer and TLS listener

```bash
evroc loadbalancer loadbalancer create web-lb --public-ip-ref=web-ip
evroc loadbalancer loadbalancer addlistener web-lb \
  --listener-name=tls \
  --listener-port=443 \
  --listener-protocol=TLS \
  --listener-route-ref=web-tlsroute
```

`--listener-route-ref` is repeatable or comma-separated (up to 32 TLSRoute
refs per listener). A TLS listener takes NO certificate ref — TLS is
terminated at the backends, not the load balancer.

**Completion criterion:** the load balancer, TLS route, and backend service
all show `Ready: True` (via their respective `get -o yaml`). Verify SNI
routing with `openssl s_client -connect PUBLIC_IP:443 -servername api.example.com`
(the backend's own certificate is served) or
`curl --resolve api.example.com:443:PUBLIC_IP https://api.example.com/`.

### 4. Update a TLS route

```bash
evroc loadbalancer tlsroute update web-tlsroute \
  --hostname=api.example.com \
  --hostname=new.example.com
```

`tlsroute update` REPLACES the route's hostnames (and backend service ref when
given) — it never appends. Always pass the complete intended set, including
hostnames you want to keep.

## Manage certificates

- **Create is empty**: `certificate create` makes an empty resource; upload the chain and key (or renew later) to make it usable.
- **Chain format**: leaf certificate followed by required intermediates, WITHOUT the root CA. Keys: RSA at least 2048 bits, or ECDSA.
- **Readiness**: check `Ready: True` via `certificate get`. Certificates also expose `notAfter` — issuance and renewal scheduling are YOUR responsibility; no managed renewal.
- **Renew with the same key**: `certificate renew NAME --certificate-file=fullchain.pem` (chain only — the stored private key is kept). **Replace the key**: run `certificate upload` again with both files. Either way listener references stay valid — no listener changes needed.
- **Uploaded material is never returned** by `get` or `list` — keep the source files.
- **Delete requires cleanup first**: remove all listeners that reference the certificate before deleting it.
- CLI alias: `cert` for `certificate` (e.g. `evroc loadbalancer cert create web-cert`).

## List and Inspect

```bash
# List all
evroc loadbalancer loadbalancer list

# With details
evroc loadbalancer loadbalancer list -o yaml

# Get specific
evroc loadbalancer loadbalancer get my-lb -o yaml

# List related resources
evroc loadbalancer backendpool list
evroc loadbalancer backendservice list
evroc loadbalancer l4route list
evroc loadbalancer httproute list
evroc loadbalancer certificate list
```

## Remove a Listener

```bash
evroc loadbalancer loadbalancer removelistener my-lb \
  --listener-name my-listener
```

## Delete Resources

Delete in reverse order: listeners → load balancer → routes (L4 routes, HTTP
routes, and TLS routes) → backend services → backend pools → certificates last (only after no
listener references remain).

HALT: Before running ANY `evroc loadbalancer ... delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

For load balancers: "This will permanently delete your Load Balancer
'<lb-name>' and cannot be undone."
For L4 routes: "This will permanently delete your L4 Route '<route-name>'
and cannot be undone."
For HTTP routes: "This will permanently delete your HTTP Route '<route-name>'
and cannot be undone."
For TLS routes: "This will permanently delete your TLS Route '<route-name>'
and cannot be undone."
For backend services: "This will permanently delete your Backend Service
'<service-name>' and cannot be undone."
For backend pools: "This will permanently delete your Backend Pool
'<pool-name>' and cannot be undone."
For certificates: "This will permanently delete your Certificate
'<certificate-name>' and cannot be undone. Remove all listeners that reference
it first."

Then:
1. List ALL specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of the listed resources."
3. Wait for the user to explicitly type 'yes'

Do NOT run any delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc loadbalancer loadbalancer delete my-lb --force
evroc loadbalancer l4route delete my-route --force
evroc loadbalancer httproute delete my-route --force
evroc loadbalancer tlsroute delete my-route --force
evroc loadbalancer backendservice delete my-service --force
evroc loadbalancer backendpool delete my-pool --force
evroc loadbalancer certificate delete web-cert --force
```

**Completion criterion:** the resource's `get` command returns `not found`.

## Quota errors (InsufficientQuota)

Load balancer creation fails with HTTP 403 when the organization's load balancer quota is exhausted. The API response contains `reason: "InsufficientQuota"` and the text `not enough quota to perform request`. The load balancer count quota is separate from the public IP quota — a load balancer also needs a free public IP (see **evroc-networking**). Docs state a default quota of 10 load balancers per organization; read the real value rather than assuming.

Committed quotas are org-wide: current usage in ANY project of the organization counts against the same limit.

HALT: When a `create` command fails with HTTP 403 and a body containing
"InsufficientQuota" (or the text "not enough quota to perform request"), you MUST:

1. Run: `bash scripts/check-quota.sh lbs` (or `evroc quotas orgquotas get`)
2. Report to the user VERBATIM: current load balancer usage and limit — e.g.
   "Load Balancers: 40/40 used — at limit"
3. State: "To request a quota increase, contact support@evroc.com"
4. Do NOT retry the command until the user decides (delete unused load balancers
   top-down following the resource hierarchy, or contact support).
   A silence or ambiguous response is NOT confirmation to retry.

## Constraints

- Org quota: 10 load balancers by default (check the live value).
- Max 32 listeners per load balancer; listener ports must be unique within a load balancer.
- TCP listener: at most 1 L4Route reference. HTTP/HTTPS listener: up to 32 HTTPRoute references.
- No auto-scaling of backend pools — add/remove VM backends yourself as load changes.

## Pitfalls

- **CLI upgrade, never silent**: `evroc upgrade` replaces the CLI binary. `check-cli.sh` reports
  "UPGRADE AVAILABLE" via `evroc upgrade --dry-run` — the agent must ask the user and receive an
  explicit 'yes' before running `evroc upgrade` (see Prerequisites HALT). Version flag trap:
  the CLI reports its version with the `evroc version` subcommand (this always exists);
  `evroc --version` and `evroc -v` do NOT exist on the CLI root. The only valid `--version` flag is
  on the upgrade subcommand — `evroc upgrade --version <release-name>` installs exactly that named
  published release (e.g. `--version 20261019-1792428909-root-3d363240`).
- **L7 commands need a recent CLI**: `httproute` and `certificate` subcommands require CLI release 20261211 or newer. If the subcommand is unknown, check `evroc version` and offer the upgrade gate — never guess at alternative syntax.
- **TLS routes need CLI release 20261216+**: `tlsroute` subcommands and `--listener-protocol=TLS` are absent from older builds (older CLIs list only backendpool, backendservice, l4route, loadbalancer under `evroc loadbalancer --help`). If the subcommand is unknown, check `evroc version` and offer the upgrade gate — never guess at alternative syntax.
- **tlsroute update replaces hostnames**: `--hostname` on `tlsroute update` replaces the ENTIRE hostname set (and `--backend-service-ref` replaces the backend service) — an update that omits an existing hostname deletes it. Always pass the complete intended set.
- **Backends terminate TLS on TLS listeners**: the load balancer never terminates TLS for `--listener-protocol=TLS` listeners — backend VMs must listen on the backend service's port and serve certificates covering the TLSRoute's hostnames. A load-balancer-managed certificate is never involved in SNI pass-through (unlike HTTPS listeners).
- **Public IP required**: A load balancer requires a pre-existing public IP referenced by `--public-ip-ref`. Create it via **evroc-networking**.
- **Immutable network placement**: `--vpc` and `--subnet` on `lb create` cannot be changed after creation; defaults are the default VPC + default subnet per zone.
- **Hierarchy order**: Create bottom-up (pool → service → route → load balancer → listener). Delete top-down.
- **Listener protocol**: Allowed values are `TCP`, `HTTP`, `HTTPS`, `TLS` (default `TCP`). HTTPS requires `--listener-certificate-ref`; TLS takes NO certificate ref (pass-through — backends terminate TLS). TCP listeners take at most one L4 route ref; HTTP/HTTPS listeners take up to 32 HTTP route refs; TLS listeners take up to 32 TLSRoute refs.
- **Health check replace-on-set**: setting a health check unsets any existing health check on the backend service; re-supply all parameters each time (defaults: interval 5s, timeout 2s, healthy 1, unhealthy 2, target-port = service port).
- **Health check target-port**: The `--target-port` on a health check is the port on the backend VM, not the listener port. These can differ.
- **httproute update replaces all rules**: `--rules-file` replaces the ENTIRE rules array — an update that omits an existing rule deletes it. Hostnames are preserved unless `--hostname` is also passed (empty value clears them). For a single-rule route, `--backend-service-ref` swaps the backend while preserving the rule; `--rules-file` and `--backend-service-ref` cannot be combined.
- **Certificate lifecycle**: create makes an empty resource — upload chain+key before use; RSA >= 2048 bits or ECDSA; chain = leaf + intermediates WITHOUT the root CA; uploaded material is never returned by get/list; remove listener references before deleting; renew keeps the stored key (chain only), re-upload replaces the key. Renewal scheduling is your responsibility (watch `notAfter`).
- **Backend references**: `--backend-ref` on a backend pool refers to VM names. Repeatable for multiple VMs.
- **Beta service**: the CLI still reports "This command group is currently in beta" for `evroc loadbalancer`; command syntax and resource semantics may change between releases.
- **Labeling**: All load balancer resources support the `label` subcommand for adding/removing labels:
  `evroc loadbalancer <resource> label <name> --add key=value --remove key`.
  See [`references/cli-reference.md`](references/cli-reference.md) for details.
- **Load balancer quota (org-level)**: Load balancer count is limited by an org quota (default 10). Check real usage with
  `bash scripts/check-quota.sh lbs` or `evroc quotas orgquotas get`. To request an increase,
  contact support@evroc.com.
- **CLI aliases**: `lb` for `loadbalancer`, `bp` for `backendpool`, `bs` for `backendservice`, `l4r` for `l4route`, `tlsr` for `tlsroute`, `cert` for `certificate`, `ls` for `list`, `rm`/`del` for `delete`, `new` for `create`.
- **Regional resources**: routes, backend services, pools, and certificates are regional (per project + region) and can be referenced by multiple load balancers; short names resolve in the selected project and region, and full resource references are also accepted.

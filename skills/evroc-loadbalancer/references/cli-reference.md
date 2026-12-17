# CLI Reference

Full flag reference for `evroc loadbalancer` commands. All commands inherit `--config string` (path to evroc config file, default `~/.evroc/config.yaml`).

## Load Balancers

### evroc loadbalancer lb create

```
evroc loadbalancer loadbalancer create <name> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--public-ip-ref` | string | Public IP reference (required). |
| `--subnet` | strings | Backend subnet as `zone:subnet` (e.g. `a:my-subnet`). Repeatable, one per zone. Required when `--vpc` is set. Immutable after creation. |
| `--vpc` | string | VPC the load balancer attaches to. Required when `--subnet` is set. Immutable after creation. |

### evroc loadbalancer lb list

```
evroc loadbalancer loadbalancer list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer lb get

```
evroc loadbalancer loadbalancer get <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc loadbalancer lb delete

```
evroc loadbalancer loadbalancer delete <name> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

### evroc loadbalancer lb update

```
evroc loadbalancer loadbalancer update <name> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--public-ip-ref` | string | Public IP reference for the load balancer. |

### evroc loadbalancer lb addlistener

```
evroc loadbalancer loadbalancer addlistener <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--listener-certificate-ref` | string | Certificate reference for HTTPS TLS termination (required for HTTPS). |
| `--listener-name` | string | Name of the listener, unique per LB (required). |
| `--listener-port` | int | Listening port 1-65535 (required). |
| `--listener-protocol` | string | Protocol. Allowed: `TCP`, `HTTP`, `HTTPS` (default: `TCP`). TCP listeners accept at most one L4 route ref; HTTP/HTTPS listeners up to 32 HTTP route refs. |
| `--listener-route-ref` | strings | Route references for the listener; repeatable or comma-separated. |

### evroc loadbalancer lb removelistener

```
evroc loadbalancer loadbalancer removelistener <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--listener-name` | string | Name of the listener to remove (required). |

### evroc loadbalancer lb label

Add or remove labels on a load balancer.

```
evroc loadbalancer loadbalancer label <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (e.g. `key=value`). Default `[]`. |
| `-r, --remove` | strings | Label key to remove. Repeatable for multiple labels. |

## Backend Pools

### evroc loadbalancer bp create

```
evroc loadbalancer backendpool create <name> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--backend-ref` | strings | Reference to a backend VM (repeatable). |

### evroc loadbalancer bp list

```
evroc loadbalancer backendpool list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer bp get

```
evroc loadbalancer backendpool get <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc loadbalancer bp delete

```
evroc loadbalancer backendpool delete <name> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

### evroc loadbalancer bp update

```
evroc loadbalancer backendpool update <name> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--append` | bool | Additive changes to backend refs. |
| `--backend-ref` | strings | Reference to a backend VM (repeatable). |

### evroc loadbalancer bp label

Add or remove labels on a backend pool.

```
evroc loadbalancer backendpool label <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (e.g. `key=value`). Default `[]`. |
| `-r, --remove` | strings | Label key to remove. Repeatable for multiple labels. |

## Backend Services

### evroc loadbalancer bs create

```
evroc loadbalancer backendservice create <name> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--backend-pool-ref` | string | Reference to the backend pool. |
| `--ip-protocol-selection` | string | IP protocol: `IPv4` or `IPv6`. |
| `--port` | int | Listening port 1-65535. |
| `--proxy-protocol` | bool | Enable proxy protocol. |

### evroc loadbalancer bs list

```
evroc loadbalancer backendservice list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer bs get

```
evroc loadbalancer backendservice get <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc loadbalancer bs delete

```
evroc loadbalancer backendservice delete <name> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

### evroc loadbalancer bs update

```
evroc loadbalancer backendservice update <name> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--backend-pool-ref` | string | Reference to the backend pool. |
| `--ip-protocol-selection` | string | Backend IP protocol: `IPv4` or `IPv6`. |
| `--port` | int | Listening port 1-65535. |
| `--proxy-protocol` | bool | Enable proxy protocol. |

### evroc loadbalancer bs sethealthcheckhttp

```
evroc loadbalancer backendservice sethealthcheckhttp <name> [flags]
```

Setting a health check replaces any existing health check on the service. Defaults: interval `5s`, timeout `2s`, healthy-threshold `1`, unhealthy-threshold `2`, target-port = backend service port, method `GET`, expected-statuses `200`.

| Flag | Type | Description |
|---|---|---|
| `--disable-proxy-protocol` | bool | Omit Proxy Protocol headers from health check connections. |
| `--expected-statuses` | uints | HTTP status codes considered healthy (repeatable). Default `[]` (CLI applies `200` when unset). |
| `--healthy-threshold` | uint32 | Successes required to mark healthy. Default `1`. |
| `--host` | string | HTTP Host header value. |
| `--interval` | duration | Time between checks. Default `5s`. |
| `--method` | string | HTTP method: `GET` or `HEAD` (default: `GET`). |
| `--path` | string | Request path (required). |
| `--target-port` | uint32 | Backend port to check. Defaults to the backend service port. |
| `--timeout` | duration | Time allowed per check. Default `2s`. |
| `--unhealthy-threshold` | uint32 | Failures required to mark unhealthy. Default `2`. |

### evroc loadbalancer bs sethealthchecktcp

```
evroc loadbalancer backendservice sethealthchecktcp <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--disable-proxy-protocol` | bool | Omit Proxy Protocol headers from health check connections. |
| `--healthy-threshold` | uint32 | Successes required to mark healthy. Default `1`. |
| `--interval` | duration | Time between checks. Default `5s`. |
| `--receive` | string | Expected response payload. |
| `--send` | string | Payload to send after connecting. |
| `--target-port` | uint32 | Backend port to check. Defaults to the backend service port. |
| `--timeout` | duration | Time allowed per check. Default `2s`. |
| `--unhealthy-threshold` | uint32 | Failures required to mark unhealthy. Default `2`. |

### evroc loadbalancer bs clearhealthcheck

```
evroc loadbalancer backendservice clearhealthcheck <name> [flags]
```

### evroc loadbalancer bs label

Add or remove labels on a backend service.

```
evroc loadbalancer backendservice label <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (e.g. `key=value`). Default `[]`. |
| `-r, --remove` | strings | Label key to remove. Repeatable for multiple labels. |

## L4 Routes

### evroc loadbalancer l4r create

```
evroc loadbalancer l4route create <name> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--backend-service-ref` | string | Reference to the default backend service (required). |

### evroc loadbalancer l4r list

```
evroc loadbalancer l4route list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer l4r get

```
evroc loadbalancer l4route get <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc loadbalancer l4r delete

```
evroc loadbalancer l4route delete <name> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

### evroc loadbalancer l4r update

```
evroc loadbalancer l4route update <name> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--backend-service-ref` | string | Reference to the default backend service. |

### evroc loadbalancer l4r label

Add or remove labels on an L4 route.

```
evroc loadbalancer l4route label <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (e.g. `key=value`). Default `[]`. |
| `-r, --remove` | strings | Label key to remove. Repeatable for multiple labels. |

## TLS Routes (SNI pass-through)

`TLSRoute` matches the SNI hostname from the client's TLS ClientHello and forwards the intact TLS stream to a backend service; TLS is terminated at the backends. Requires CLI release 20261216 or newer; on older builds these commands do not exist. Attach routes to a listener created with `--listener-protocol=TLS`.

### evroc loadbalancer tlsroute create

Create a TLS route.

```
evroc loadbalancer tlsroute create <name> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--backend-service-ref` | string | Backend service that receives the route's traffic (required). |
| `--hostname` | strings | SNI hostname to match against the TLS server name sent by the client; repeat or comma-separate (required). |

### evroc loadbalancer tlsroute list

List TLS routes.

```
evroc loadbalancer tlsroute list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector over user- and system labels. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer tlsroute get

Get a TLS route.

```
evroc loadbalancer tlsroute get <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `yaml`). |

### evroc loadbalancer tlsroute update

Update a TLS route. Both flags REPLACE the existing values — pass the complete intended set.

```
evroc loadbalancer tlsroute update <name> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--backend-service-ref` | string | New backend service for the route. |
| `--hostname` | strings | SNI hostnames; replaces the route's existing hostnames. |

### evroc loadbalancer tlsroute label

Add or remove labels on a TLS route.

```
evroc loadbalancer tlsroute label <name> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (e.g. `key=value`). Default `[]`. |
| `-r, --remove` | strings | Label key to remove. Repeatable for multiple labels. |

### evroc loadbalancer tlsroute delete

Delete a TLS route (destructive — HALT gate applies, see SKILL.md).

```
evroc loadbalancer tlsroute delete <name> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skips interactive prompts and executes the deletion (default `false`). |

## HTTP Routes (L7)

`--backend-service-ref` and `--hostname` accept short names (resolved in the selected project and region) or full resource references.

### evroc loadbalancer httproute create

```
evroc loadbalancer httproute create <httproute_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--backend-service-ref` | string | Backend service reference for a single rule. |
| `--hostname` | strings | Hostnames to match (repeatable). An empty value clears hostnames. |
| `--rules-file` | string | JSON or YAML file containing the API rules array. |

### evroc loadbalancer httproute update

```
evroc loadbalancer httproute update <httproute_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--backend-service-ref` | string | Backend service reference for a single rule — only valid for single-rule routes; preserves the rule's name and matches. Cannot be combined with `--rules-file`. |
| `--hostname` | strings | Hostnames to match (repeatable). An empty value clears hostnames. Hostnames are preserved on update unless this flag is supplied. |
| `--rules-file` | string | JSON or YAML file containing the API rules array. Replaces the ENTIRE rules array. |

### evroc loadbalancer httproute list

```
evroc loadbalancer httproute list [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer httproute get

```
evroc loadbalancer httproute get <httproute_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc loadbalancer httproute delete

```
evroc loadbalancer httproute delete <httproute_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skips interactive prompts and executes the destructive action. |

### evroc loadbalancer httproute label

```
evroc loadbalancer httproute label [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (e.g. `key=value`). Default `[]`. |
| `-r, --remove` | strings | Label key to remove. Repeatable for multiple labels. |

## Certificates

`certificate` has the `cert` alias (e.g. `evroc loadbalancer cert create my-cert`).

### evroc loadbalancer certificate create

```
evroc loadbalancer certificate create <certificate_id> [flags]
```

Creates an EMPTY certificate resource — upload the chain and key (or material via `renew`/`upload`) to make it usable.

### evroc loadbalancer certificate upload

```
evroc loadbalancer certificate upload <certificate_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--certificate-file` | string | File containing the PEM certificate chain (required). Leaf certificate followed by required intermediates, WITHOUT the root CA. |
| `--private-key-file` | string | File containing the PEM private key (required). RSA at least 2048 bits, or ECDSA. |

### evroc loadbalancer certificate renew

```
evroc loadbalancer certificate renew <certificate_id> [flags]
```

Renews with the STORED private key; listener references stay unchanged.

| Flag | Type | Description |
|---|---|---|
| `--certificate-file` | string | File containing the new PEM certificate chain (required). |

### evroc loadbalancer certificate list

```
evroc loadbalancer certificate list [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc loadbalancer certificate get

```
evroc loadbalancer certificate get <certificate_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

Uploaded material is never returned by `get`/`list`. Check the `Ready` condition and `notAfter` via `get -o yaml`.

### evroc loadbalancer certificate delete

```
evroc loadbalancer certificate delete <certificate_id> [flags]
```

Remove all listeners that reference the certificate before deleting it.

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skips interactive prompts and executes the destructive action. |

## Resource Hierarchy

All resources below are regional (per project + region) and can be referenced by multiple load balancers, except the listener which belongs to a specific load balancer.

```
Load Balancer (public IP + listeners)          [regional]
├── Listener (protocol: TCP | HTTP | HTTPS + port)
│    ├── TCP:      at most 1 × L4 Route
│    └── HTTP/HTTPS: up to 32 × HTTP Routes (+ 1 × certificate for HTTPS; TLS termination)
├── L4 Route          → Backend Service [regional]
├── HTTP Route        → Backend Service [regional]
└── Certificate      (referenced by HTTPS listeners) [regional]

Backend Service (port + optional health check) → Backend Pool → Backends (VMs)
```

Create bottom-up, delete top-down (listeners first, certificates last).


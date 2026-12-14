# CLI Reference

Full flag reference for `evroc iam` commands. All commands inherit `--config string` (path to evroc config file, default `~/.evroc/config.yaml`).

## Projects

### evroc iam project create

```
evroc iam project create <project_id> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--name` | string | Name (defaults to id if empty) |

### evroc iam project list

```
evroc iam project list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-a, --all` | bool | Include all accessible projects |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc iam project get

```
evroc iam project get <project_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc iam project update

```
evroc iam project update <project_id> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--name` | string | Name (defaults to id if empty) |

### evroc iam project delete

```
evroc iam project delete <project_id> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

## Role Bindings

### evroc iam rolebinding assign

```
evroc iam rolebinding assign [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--organization` | bool | Assign in the current organization instead of project. |
| `--principal` | string | Principal FQID (e.g. `/iam/users/<user-id>`). |
| `--resource` | strings | Optional resource FQIDs to scope the role to. Repeatable. |
| `--role` | string | Role FQID (e.g. `/iam/roles/organizationViewer`). |

### evroc iam rolebinding revoke

```
evroc iam rolebinding revoke [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--organization` | bool | Revoke in the current organization instead of project. |
| `--principal` | string | Principal FQID (e.g. `/iam/users/<user-id>`). |
| `--role` | string | Role FQID (e.g. `/iam/roles/<role>`). |

### evroc iam rolebinding list

```
evroc iam rolebinding list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `--organization` | bool | List organization-scoped rolebindings. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc iam rolebinding list-me

```
evroc iam rolebinding list-me [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc iam rolebinding get

```
evroc iam rolebinding get <rolebinding_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--organization` | bool | Get an organization-scoped rolebinding. |
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc iam rolebinding delete

```
evroc iam rolebinding delete <rolebinding_id> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |
| `--organization` | bool | Delete an organization-scoped rolebinding. |

### evroc iam rolebinding roles

```
evroc iam rolebinding roles [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

## Service Accounts

### evroc iam serviceaccount create

```
evroc iam serviceaccount create <serviceaccount_id> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--description` | string | Description. |
| `--enabled` | bool | Enable the serviceaccount (default: true). |

### evroc iam serviceaccount list

```
evroc iam serviceaccount list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-l, --label-selector` | string | Kubernetes-style label selector. |
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc iam serviceaccount get

```
evroc iam serviceaccount get <serviceaccount_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc iam serviceaccount update

```
evroc iam serviceaccount update <serviceaccount_id> [flags]
Aliases: update, u
```

| Flag | Type | Description |
|---|---|---|
| `--description` | string | Description. |
| `--enabled` | bool | Enable or disable the serviceaccount. |

### evroc iam serviceaccount label

```
evroc iam serviceaccount label [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-a, --add` | stringToString | Label to add (default `[]`). |
| `-r, --remove` | strings | Label to remove. Repeatable. |

### evroc iam serviceaccount delete

```
evroc iam serviceaccount delete <serviceaccount_id> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

## Service Account Credentials

### evroc iam serviceaccount credential create

```
evroc iam serviceaccount credential create <credential_id> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--expires-in` | duration | Duration until the credential expires (default: `8760h` = 1 year; min: `24h`, max: `17520h`). Immutable after creation. |
| `--service-account` | string | Service account ID (required). |
| `--type` | string | Credential type: `rs256-jwt` (default, evroc public API) or `hmac-sigv4` (S3 compatible API). |

For `rs256-jwt` credentials, the access token lifetime is set at credential
creation: default 300s, min 60s, max 28800s (8 hours). There is no
`--access-token-lifetime` flag — it was removed from `credential create`.

### evroc iam serviceaccount credential list

```
evroc iam serviceaccount credential list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |
| `--service-account` | string | Service account ID (required). |

### evroc iam serviceaccount credential get

```
evroc iam serviceaccount credential get <credential_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |
| `--service-account` | string | Service account ID (required). |

### evroc iam serviceaccount credential revoke

```
evroc iam serviceaccount credential revoke <credential_id> [flags]
Aliases: revoke, rev
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |
| `--reason` | string | Reason for revocation (required). |
| `--service-account` | string | Service account ID (required). |

### evroc iam serviceaccount credential delete

```
evroc iam serviceaccount credential delete <credential_id> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |
| `--service-account` | string | Service account ID (required). |

## Users Management

Organization member management. Runs as top-level `evroc usersmanagement`
(alias `um`) or, equivalently, as `evroc iam usersmanagement`. Requires the
`/iam/roles/organizationOwner` or `/iam/roles/organizationAccessAdministrator`
role.

### evroc usersmanagement user list

```
evroc usersmanagement user list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `table` (default), `yaml`, `json`. |

### evroc usersmanagement user remove

```
evroc usersmanagement user remove <user_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

Removing a user also deletes all of their role bindings.

### evroc usersmanagement invitation create

```
evroc usersmanagement invitation create [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--email` | string | Email of the user to invite (required). |

### evroc usersmanagement invitation list

```
evroc usersmanagement invitation list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `table` (default), `yaml`, `json`. |

### evroc usersmanagement invitation events

```
evroc usersmanagement invitation events <invitation_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `table` (default), `yaml`, `json`. |

### evroc usersmanagement invitation send

Resends the invitation email. Takes no flags.

```
evroc usersmanagement invitation send <invitation_id> [flags]
```

### evroc usersmanagement invitation revoke

```
evroc usersmanagement invitation revoke <invitation_id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

### evroc usersmanagement account reset-password / reset-mfa

Self-service commands for the CURRENT user's own account (not organization
members). Both take no positional arguments.

```
evroc usersmanagement account reset-password [flags]
evroc usersmanagement account reset-mfa [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skip interactive prompts. |

## Tokens and User Info

### evroc iam get-access-token

```
evroc iam get-access-token [flags]
```

Returns a short-lived Bearer token for authenticating against evroc APIs. The
token expires after a few minutes.

### evroc iam get-user-info

```
evroc iam get-user-info [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

## Quotas

Quota commands live under top-level `evroc quotas`, not `evroc iam`.

### evroc quotas orgquotas get

```
evroc quotas orgquotas get [flags]
```

Get the organization quotas for the current profile. Viewing requires the
`/iam/roles/quotaViewer` role (permission `quotas.orgQuotas.read`).

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `table` (default), `yaml`, `json`. |

## Predefined Roles

21 predefined roles (156 unique permissions) across project and organization
scopes. The authoritative runtime source is `evroc iam rb roles` output — use it
for exact permission lists (it also returns each role's `resources`, the
resource types the role can be scoped to).

| Role ID | Scope | Description | Permissions |
|---|---|---|---|
| `/iam/roles/cicdInfrastructureManager` | project | Provision and manage infrastructure for CI/CD pipelines. | 58 |
| `/iam/roles/computeOperator` | project | Create, manage, and operate compute resources within a project. | 36 |
| `/iam/roles/computeViewer` | project | Read-only access to compute resources (virtual machines, disks, placement groups). | 13 |
| `/iam/roles/kubernetesWorkerOrchestrator` | project | K8s worker orchestration: attaches subnets/security groups and references VPCs for worker nodes. | 3 |
| `/iam/roles/loadBalancerOperator` | project | Create, manage, and operate load balancer resources within a project. | 35 |
| `/iam/roles/loadBalancerViewer` | project | Read-only access to load balancer resources. | 13 |
| `/iam/roles/networkingOperator` | project | Create, manage, and operate networking resources within a project. | 28 |
| `/iam/roles/networkingViewer` | project | Read-only access to networking resources. | 9 |
| `/iam/roles/organizationAccessAdministrator` | organization | Manages role bindings, invitations, and users within an organization. | 19 |
| `/iam/roles/organizationOwner` | organization | Full control over an organization, its projects, and all access management. | 23 |
| `/iam/roles/organizationProjectCreator` | organization | Can create and view projects within an organization. | 7 |
| `/iam/roles/organizationViewer` | organization | Read-only access to an organization and its projects. | 7 |
| `/iam/roles/projectAccessAdministrator` | project | Manages role bindings within a project. | 19 |
| `/iam/roles/projectContributor` | project | Create and manage service resources within a project; no access management. | 178 |
| `/iam/roles/projectOwner` | project | Full control over a project, including all service resources and access management. | 184 |
| `/iam/roles/quotaViewer` | project | Read-only quota access; view org quotas with `evroc quotas orgquotas get` (`quotas.orgQuotas.read`). | 4 |
| `/iam/roles/securityIncidentResponder` | project | Read access for incident response across compute and networking. | 41 |
| `/iam/roles/storageOperator` | project | Manage storage buckets, their configuration and their contents. | 32 |
| `/iam/roles/storageViewer` | project | Read-only access to object storage buckets and their contents. | 6 |
| `/iam/roles/thinkOperator` | project | Create, manage, and operate Think instances, API keys, and chats. | 24 |
| `/iam/roles/thinkViewer` | project | Read-only access to Think instances, API keys, and chats. | 13 |

See the [evroc IAM permissions reference](https://docs.evroc.com/products/iam/concepts/permissions.html) for the documented list.

---
name: evroc-iam
description: "Use when the user wants to create, list, inspect, or delete evroc projects; grant or revoke role bindings; manage service accounts and their credentials (including rs256-jwt and hmac-sigv4 credential types); enable or disable service accounts; retrieve an access token; view organization quota limits; or manage organization users and invitations (list, invite, resend, revoke, remove). Requires the evroc CLI. Do NOT trigger for compute, networking, storage (including buckets and KMS keys), or Think model tasks."
license: Apache-2.0
compatibility: "Requires evroc CLI authenticated with evroc login. macOS or Linux."
metadata:
  author: evroc
  version: "1.5"
  category: security
allowed-tools: terminal, read_file
---

# evroc-iam

Manage evroc Identity and Access Management through the `evroc iam` CLI.
Covers projects, role bindings, service accounts, and credentials, plus
organization users and invitations via `evroc usersmanagement`.

evroc IAM uses a principal-role-permission model: predefined roles (collections of
permissions) are granted to principals (users or service accounts) on a scope
(project or organization).

Read the full CLI reference when needed: [`references/cli-reference.md`](references/cli-reference.md).

## When to Use

- User wants to create, list, inspect, update, or delete a project on evroc
- User wants to grant or revoke roles for a user or service account
- User wants to create or manage service accounts and their credentials
- User wants to enable or disable a service account
- User wants to list available roles or check permissions
- User wants to retrieve an access token for API calls
- User wants to view organization quota limits or current usage against them
- User wants to list, invite, remove, or manage organization users
- User wants to create or revoke an organization invitation
- User mentions "evroc" with "IAM", "project", "role", "permission", "service account", "access", "user", "member", or "invitation"

**Do NOT use for:** compute VMs, networking (public IPs, security groups, subnets, VPCs), storage buckets, load balancers, or Think models.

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

## Projects

### List projects

```bash
evroc iam project list
```

### Create a project

```bash
evroc iam project create my-project --name "My Project"
```

**Completion criterion:** `evroc iam project get my-project` returns the project.

### Get project details

```bash
evroc iam project get my-project
```

### Update a project

```bash
evroc iam project update my-project --name "New Name"
```

### Delete a project

HALT: Before running ANY `evroc iam project delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Project '<project-name>' and cannot be
undone. Deleting a Project also deletes all associated resources within it
(VMs, disks, networks, load balancers, storage, etc.)."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<project-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc iam project delete my-project --force
```

**Completion criterion:** `evroc iam project get my-project` returns `not found`.

### Set current project

```bash
evroc config set-project my-project
```

## Role Bindings

### List available roles

```bash
evroc iam rolebinding roles
```

Use the role `id` (e.g. `/iam/roles/computeOperator`) when granting.

### Grant a project role

```bash
# To a user
evroc iam rb assign \
  --principal /iam/users/<user-id> \
  --role /iam/roles/projectOwner

# To a service account
evroc iam rb assign \
  --principal /iam/projects/<project-id>/serviceAccounts/<sa-id> \
  --role /iam/roles/storageOperator
```

### Scope a role to specific resources

Limit to specific resource FQIDs with `--resource` (repeatable):

```bash
evroc iam rb assign \
  --principal /iam/users/<user-id> \
  --role /iam/roles/computeOperator \
  --resource /compute/projects/my-project/regions/se-sto/virtualMachines/my-vm
```

Wildcards for one path segment:

```bash
--resource /compute/projects/my-project/regions/se-sto/virtualMachines/*
```

- **Not every role can be resource-limited**: `evroc iam rb roles` returns each
  role's `resources` list — an empty list means the role can't be scoped. In a
  `--resource` FQID, the service group, resource type, and scope ID must be
  literal values; `*` is only valid in trailing segments. Validation is
  stricter since v1beta2 (Oct 2026).

### Grant an organization role

```bash
evroc iam rb assign \
  --principal /iam/users/<user-id> \
  --role /iam/roles/organizationOwner \
  --organization
```

### List role bindings

```bash
# In the current project
evroc iam rb list

# In the current organization
evroc iam rb list --organization

# Your own bindings across all scopes
evroc iam rb list-me
```

### Get a specific role binding

```bash
evroc iam rb get <binding-name>
```

### Role binding IDs

A binding's `metadata.id` is derived from its principal: `u-<user-id>` for
users, `sa-<project-id>.<service-account-id>` for service accounts. A principal
has at most one binding per project and one per organization (enforced in
v1beta2). To grant more roles, re-run `evroc iam rb assign` — never create a
second binding for the same principal and scope.

### Revoke a single role

```bash
evroc iam rb revoke \
  --principal /iam/users/<user-id> \
  --role /iam/roles/computeOperator
```

`evroc iam rb revoke` is idempotent. Revoking the last role from a binding
silently deletes the binding resource.

### Delete all roles for a principal

HALT: Before running ANY `evroc iam rb delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Role Binding '<binding-name>' and cannot
be undone. This revokes every role for that principal on the selected scope."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<binding-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc iam rb delete <binding-name>
```

This revokes every role for that principal on the selected scope.

### Test permissions via API

```bash
TOKEN=$(evroc iam get-access-token)
curl -X POST \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "checks": [
      {
        "permission": "compute.virtualMachines.start",
        "resource": "/compute/projects/my-project/regions/se-sto/virtualMachines/my-vm"
      }
    ]
  }' \
  https://api.evroc.com/iam/v1beta1/testPermissions
```

Use `testPermissions` (above) to check the CURRENT caller's access. To evaluate
ANOTHER principal's access, use `checkAccess` with a `principal` field (requires
`iam.roleBindings.read` on the scope):

```bash
curl -X POST \
  -H "Authorization: Bearer ***" \
  -H "Content-Type: application/json" \
  -d '{
    "principal": "/iam/projects/my-project/serviceAccounts/ci-robot",
    "checks": [
      {
        "permission": "compute.virtualMachines.start",
        "resource": "/compute/projects/my-project/regions/se-sto/virtualMachines/my-vm"
      }
    ]
  }' \
  https://api.evroc.com/iam/v1beta1/checkAccess
```

A caller without `iam.roleBindings.read` gets `404`, so a forbidden check does
not reveal whether the scope exists.

## Service Accounts

A service account is a non-human identity scoped to a single project. It has no
access of its own until you grant it a role via a role binding (see above).

Service accounts are addressed by fully qualified identifiers (FQIDs):

```
/iam/projects/<project-id>/serviceAccounts/<service-account-id>
```

### Create a service account

```bash
# Enabled by default
evroc iam serviceaccount create my-sa --description "CI/CD automation"

# Create disabled (can't authenticate until enabled)
evroc iam serviceaccount create my-sa --description "CI/CD automation" --enabled=false
```

### List service accounts

```bash
evroc iam serviceaccount list
```

### Get service account details

```bash
evroc iam serviceaccount get my-sa
```

### Enable or disable a service account

A disabled service account cannot authenticate, even if it has credentials and
role bindings.

```bash
# Disable
evroc iam serviceaccount update my-sa --enabled=false

# Re-enable
evroc iam serviceaccount update my-sa --enabled
```

### Credentials

A service account can't authenticate until it has a credential. Credentials come
in two types, each compatible with a different API:

| Type | Key mechanism | Compatible with |
|---|---|---|
| `rs256-jwt` (default) | Asymmetric (RSA + SHA256). Signs a JWT and exchanges it for a short-lived access token via the OAuth 2.0 private key JWT flow. | evroc public API |
| `hmac-sigv4` | Symmetric (HMAC + SHA256). Signs requests with an S3 compatible signature. | S3 compatible API |

Use `rs256-jwt` for managing compute, storage, IAM, or other evroc public API
resources. Use `hmac-sigv4` for reading or writing objects through the S3
compatible API (e.g. with `s3cmd` or `rclone`). If a workload needs both, create
one credential of each type.

#### Create a credential

```bash
# Default type (rs256-jwt), default 1-year expiry
evroc iam serviceaccount credential create cred-1 --service-account my-sa

# 90-day expiry
evroc iam serviceaccount credential create cred-1 --service-account my-sa --expires-in 2160h

# HMAC credential for S3 compatible API
evroc iam serviceaccount credential create cred-1 --service-account my-sa --type hmac-sigv4
```

Credential expiration is mandatory: minimum 24 hours, maximum 2 years. You
can't change the expiration after the credential is created.

For `rs256-jwt` credentials, the access token lifetime is separate from the
credential expiration: the short-lived access token expires automatically and
the workload must request a new one. Lifetime bounds: default 300s, minimum
60s, maximum 28800s (8 hours), set at credential creation. The
`--access-token-lifetime` flag no longer exists on `credential create` — the
lifetime is set through the API at creation time.

#### List credentials

```bash
evroc iam serviceaccount credential list --service-account my-sa
```

#### Revoke a credential

Revocation invalidates the credential immediately and preserves the audit
record with the reason.

HALT: Before running ANY `evroc iam serviceaccount credential revoke` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently revoke the Credential '<cred-name>' and cannot be
undone. Any services using this credential will immediately lose access."

Then:
1. List the specific resource(s) that will be revoked (credential name, service account, project)
2. Ask the user to confirm: "Type 'yes' to confirm revocation of '<cred-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the revoke command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc iam serviceaccount credential revoke cred-1 --service-account my-sa --reason "Compromised"
```

#### Delete a credential

Delete removes the credential resource entirely. Use revoke if you need an
audit trail.

```bash
evroc iam serviceaccount credential delete cred-1 --service-account my-sa --force
```

### Using a credential

For `rs256-jwt` credentials, the private key (a JSON Web Key) is printed at
creation time. Store it where the workload can read it, e.g. as environment
variables (the evroc Go SDK reads these):

```bash
export EVROC_SERVICE_ACCOUNT_ID="my-sa"
export EVROC_SERVICE_ACCOUNT_SECRET="<private-key>"
```

For `hmac-sigv4` credentials, the access key ID and secret access key are
returned at creation time. Use them to configure your S3 client.

### Delete a service account

HALT: Before running ANY `evroc iam serviceaccount delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the service account '<sa-name>' and cannot be undone.
Deleting a service account also revokes all associated credentials."

Then:
1. List the specific service account(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<sa-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc iam serviceaccount delete my-sa --force
```

## Organization Users and Invitations

Organization members are managed through the `evroc usersmanagement` command
group (alias `um`; the same commands also exist under `evroc iam usersmanagement`).
Managing members requires the `/iam/roles/organizationOwner` or
`/iam/roles/organizationAccessAdministrator` organization role.

An evroc account can belong to multiple organizations. Org-scoped commands act
on the current profile's organization.

### List users

```bash
evroc usersmanagement user list
```

The output includes user IDs — these are the IDs used in role binding
principals and in user removal. Find them here rather than in the Console.

### Invite a user

```bash
evroc usersmanagement invitation create --email someone@example.com
```

You can invite users who don't yet have an evroc account. Users who accept
become members with the `/iam/roles/organizationViewer` role — grant further
roles via role bindings afterwards.

### List or inspect invitations

```bash
evroc usersmanagement invitation list
evroc usersmanagement invitation send <invitation-id>    # resend the email
evroc usersmanagement invitation events <invitation-id>  # event history
```

Invitation statuses: `Created`, `Sent`, `Accepted`, `Revoked`, `Expired`.

### Revoke an invitation

HALT: Before running ANY `evroc usersmanagement invitation revoke` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently revoke the Invitation '<invitation-id>' and cannot
be undone."

Then:
1. List the specific invitation(s) that will be revoked (ID, email, status)
2. Ask the user to confirm: "Type 'yes' to confirm revocation of '<invitation-id>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the revoke command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc usersmanagement invitation revoke <invitation-id> --force
```

**Completion criterion:** `evroc usersmanagement invitation events <invitation-id>`
shows the `Revoked` event.

### Remove a user

HALT: Before running ANY `evroc usersmanagement user remove` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently remove the User '<user-id>' from the organization and
cannot be undone. Removing a user also deletes all of their role bindings."

Then:
1. List the specific user(s) that will be removed (user ID, name/email, org)
2. Ask the user to confirm: "Type 'yes' to confirm removal of '<user-id>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the remove command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc usersmanagement user remove <user-id> --force
```

**Completion criterion:** `evroc usersmanagement user list` no longer shows
the user.

### Account self-service (current user only)

```bash
evroc usersmanagement account reset-password
evroc usersmanagement account reset-mfa
```

These act on the CURRENT user's own account, not on other members.

## Access Tokens

```bash
# Get a short-lived bearer token
evroc iam get-access-token

# Get current user info
evroc iam get-user-info
```

## Quotas

View the current profile's organization quotas — compute, load balancers, and
networking usage across all projects in the organization:

```bash
# Table of current usage vs limit per resource (default)
evroc quotas orgquotas get

# Raw output
evroc quotas orgquotas get -o yaml    # or -o json
```

Viewing requires the `/iam/roles/quotaViewer` role (permission
`quotas.orgQuotas.read`). To raise a limit, contact evroc support.

## Key Predefined Roles

| Role | Scope | Description |
|---|---|---|
| `/iam/roles/projectOwner` | project | Full control |
| `/iam/roles/projectContributor` | project | Create/manage resources, no access management |
| `/iam/roles/computeOperator` | project | Manage compute resources |
| `/iam/roles/computeViewer` | project | Read-only compute access |
| `/iam/roles/storageOperator` | project | Manage storage buckets |
| `/iam/roles/networkingOperator` | project | Manage networking resources |
| `/iam/roles/thinkOperator` | project | Manage Think instances and API keys |
| `/iam/roles/organizationOwner` | organization | Full org control |
| `/iam/roles/organizationViewer` | organization | Read-only org access |
| `/iam/roles/organizationAccessAdministrator` | organization | Manage role bindings and users |

Run `evroc iam rb roles` for the complete list.

## Pitfalls

- **CLI upgrade, never silent**: `evroc upgrade` replaces the CLI binary. `check-cli.sh` reports
  "UPGRADE AVAILABLE" via `evroc upgrade --dry-run` — the agent must ask the user and receive an
  explicit 'yes' before running `evroc upgrade` (see Prerequisites HALT). Version flag trap:
  the CLI reports its version with the `evroc version` subcommand (this always exists);
  `evroc --version` and `evroc -v` do NOT exist on the CLI root. The only valid `--version` flag is
  on the upgrade subcommand — `evroc upgrade --version <release-name>` installs exactly that named
  published release (e.g. `--version 20261019-1792428909-root-3d363240`).
- **Private key shown only once**: The private key (JWK for `rs256-jwt`,
  access key ID + secret for `hmac-sigv4`) is returned only at credential
  creation and can't be viewed again. Capture it immediately and store it
  securely.
- **Credential expiry is immutable**: Min 24 hours, max 2 years. You can't
  change the expiration after creation — create a new credential instead.
- **Access token lifetime is separate from credential expiry**: For `rs256-jwt`
  credentials, the short-lived access token expires on its own schedule (default
  300s, min 60s, max 28800s = 8h, set at credential creation) and the
  workload must request a new one. This is independent of the credential's own
  expiration. NOTE: `--access-token-lifetime` was removed from
  `evroc iam serviceaccount credential create` — it is not a valid flag.
- **Users management lives under `evroc usersmanagement`** (alias `um`, also
  reachable as `evroc iam usersmanagement`) — not under `evroc iam project` or
  `rolebinding`.
- **Service accounts are project-scoped**: A service account belongs to exactly
  one project and its FQID includes that project
  (`/iam/projects/<project-id>/serviceAccounts/<sa-id>`). It can't be shared
  across projects.
- **Revoke vs delete credentials**: Revoke invalidates immediately and keeps
  the audit record (with `--reason`). Delete removes the resource entirely.
  Use revoke for suspected compromise, delete for cleanup.
- **Principals use FQIDs, not emails**: Role bindings reference users by user ID
  (e.g. `/iam/users/5a9bb4ea-...`), not email. Service accounts use
  `/iam/projects/<project-id>/serviceAccounts/<sa-id>`. Find user IDs with
  `evroc usersmanagement user list` (or the Console's Users Management tab) —
  never an email.
- **Organization roles ≠ project access**: Organization roles govern only org-level
  operations. Grant project roles for access to project resources.
- **Permission failures return 404, not 403**: A `404` from an evroc API can
  mean "no permission" rather than "not found". Check `evroc iam rb list-me`
  before concluding a resource doesn't exist.
- **Role assignment is idempotent**: Re-running with the same principal+role replaces
  the resource list. Use `--resource` to scope, or omit it for all resources.
- **PermissionSets are deprecated**: Use role bindings. PermissionSets were a binary
  admin model; role bindings provide fine-grained predefined roles.
- **Custom roles not available**: Only predefined roles are supported. Custom roles,
  deny rules, and condition-based bindings are not yet available.
- **Resource name limits**: Max 63 chars, lowercase alphanumeric with hyphens,
  starting/ending alphanumeric.
- **Labeling service accounts**: Service accounts support the `label` subcommand for
  adding/removing labels:
  `evroc iam serviceaccount label <name> --add key=value --remove key`.
  See [`references/cli-reference.md`](references/cli-reference.md) for details.
- **MFA is OTP-only**: TOTP is the only supported MFA mechanism.
- **Brute force protection**: After 10 failed login attempts the account enters a
  lockout with no visual indication — initially 1 minute, escalating up to 10
  minutes with further failed attempts. The failure counter resets after 4 hours
  with no failed attempts.
- **CLI aliases**: `rb` for `rolebinding`, `sa` for `serviceaccount`, `ls` for `list`,
  `rm`/`del` for `delete`, `new` for `create`.

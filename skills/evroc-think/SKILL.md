---
name: evroc-think
description: "Use when the user wants to deploy, start, stop, update, or delete evroc Think dedicated GPU model instances; list or use shared OpenAI-compatible models; create or manage Think API keys; or launch coding agents with Think as backend. Requires the evroc CLI. Do NOT trigger for bare compute VMs (evroc-compute), IAM tasks (evroc-iam), or non-evroc model providers."
license: Apache-2.0
compatibility: "Requires evroc CLI authenticated with evroc login. macOS or Linux."
metadata:
  author: evroc
  version: "1.6"
  category: ai
allowed-tools: terminal, read_file
---

# evroc-think

Manage evroc Think Models — a Model-as-a-Service inference platform hosting leading
open-source AI models on sovereign EU-based hardware. Resolve GPU types and sizes
from `evroc think size list` at runtime.

Two modes of operation:
1. **Shared Models** — managed by evroc, ready to use, OpenAI-compatible endpoints.
2. **Dedicated Model Instances** — isolated GPU resources for a single model.

Read the full CLI reference when needed: [`references/cli-reference.md`](references/cli-reference.md).

## When to Use

- User wants to create, list, inspect, start, stop, or delete a model instance
- User wants to list available models or instance sizes
- User wants to list or use shared models
- User wants to create or manage API keys for Think endpoints
- User wants to launch a coding agent (Aider, Claude Code, Codex, Crush, Goose,
  Hermes, OpenClaw, OpenCode, Pi, Qwen Code) with Think as backend
- User mentions "evroc" with "Think", "model", "inference", "GPU", "LLM", or "AI model"

**Do NOT use for:** compute VMs, networking (public IPs, security groups, subnets, VPCs), IAM, storage, load balancers, or non-evroc model providers.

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

## Shared Models

Shared Models are managed by evroc — no deployment needed. All shared models expose
OpenAI API-compatible endpoints.

### List shared models

```bash
evroc think sharedmodel list
```

### Use a shared model (curl example)

Create one named key with `evroc think apikey create <key-name>` and reuse it in place of `YOUR_API_KEY`. Do not create a new key per request: each create leaves a key on the account, and reusing a name fails with `409 AlreadyExists`.

```bash
curl -H "Authorization: Bearer YOUR_API_KEY" \
  https://models.think.evroc.com/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"model":"zai-org/GLM-5.3","messages":[{"role":"user","content":"Hello"}]}'
```

Resolve the model ID from live `evroc think sharedmodel list` output — never assume
a fixed catalogue. The API key secret is shown only once, at creation.

## Dedicated Model Instances

For more details, read: [`references/dedicated-instances.md`](references/dedicated-instances.md)

### List available models

```bash
evroc think model list
```

### Get model details

```bash
evroc think model get zai-org/GLM-5.3 -o yaml
```

### List instance sizes

```bash
evroc think size list
```

Sizes encode GPU type + resources, e.g. `1-b200-27c-240g` (1× B200, 27 vCPUs, 240GB RAM).

### Create a dedicated instance

```bash
evroc think instance create my-instance \
  --model mistralai/Mistral-Medium-3.5-128B \
  --size 1-b200-27c-240g
```

- `--model` — Required. Model ID from `evroc think model list`, in `provider/model-name`
  slash format (e.g. `mistralai/Mistral-Medium-3.5-128B`).
- `--size` — Required. Instance size ID from `evroc think size list`.
- `--stopped` — Create in stopped state (default: running).

**Completion criterion:** `evroc think instance get my-instance -o yaml | grep -E '^\s+status:'` shows `Running`.

### List instances

```bash
evroc think instance list
```

### Get instance details

```bash
evroc think instance get my-instance -o yaml
```

### Start / stop

```bash
evroc think instance start my-instance
evroc think instance stop my-instance
```

### Update an instance

All of `--model`, `--size`, and `--stopped` are mutable — a size change does NOT
require delete + recreate.

```bash
evroc think instance update my-instance --model zai-org/GLM-5.3 --size 1-b200-27c-240g
```

During a model or size switch the instance may briefly become unavailable.

### Delete an instance

HALT: Before running ANY `evroc think instance delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete the Model Instance '<instance-name>' and
cannot be undone."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<instance-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc think instance delete my-instance --force
```

**Completion criterion:** `evroc think instance get my-instance` returns `not found`.

## API Keys

API keys authenticate requests to Think endpoints (both shared and dedicated).

### Create an API key

```bash
# No expiry
evroc think apikey create my-key

# With expiry
evroc think apikey create my-key --expiry-timestamp 2026-12-31T23:59:59Z
```

The API key secret is shown exactly ONCE at creation — capture and store it immediately.

### List API keys

```bash
evroc think apikey list
```

### Delete an API key

HALT: Before running ANY `evroc think apikey delete` command, you MUST output
this message to the user VERBATIM before doing anything else:

"This will permanently delete your API Key '<key-name>' and cannot be
undone. Any services using this key will immediately lose access."

Then:
1. List the specific resource(s) that will be deleted (name, type, project)
2. Ask the user to confirm: "Type 'yes' to confirm deletion of '<key-name>'."
3. Wait for the user to explicitly type 'yes'

Do NOT run the delete command until the user explicitly confirms.
A silence or ambiguous response is NOT confirmation.

```bash
evroc think apikey delete my-key --force
```

## Coding Agent Integration

Think can serve as the model backend for coding agents; `evroc think code`
auto-handles API keys, proxy translation, and agent setup.

Every `code <agent>` and `code init <agent>` subcommand accepts the same flags
(full per-agent tables in [`references/cli-reference.md`](references/cli-reference.md)):

- `--api-key` — Think API key (defaults to `EVROC_API_KEY` env var or auto-created
  from the evroc CLI session)
- `--model` — Model to use (defaults to Kimi-K2.5)

### One-off session (no config files written)

```bash
evroc think code aider
evroc think code claude     # Claude Code
evroc think code codex
evroc think code crush
evroc think code goose
evroc think code hermes     # Hermes Agent
evroc think code openclaw
evroc think code opencode
evroc think code pi
evroc think code qwen       # Qwen Code
```

This sets `OPENAI_API_KEY` and `OPENAI_BASE_URL` for the session and spawns the agent.
An API key is created automatically if you're logged in. A project is created
automatically if you don't have one.

### Permanent project config (committable)

Write agent-specific config files into your project directory:

```bash
evroc think code init aider      # .aider.conf.yml
evroc think code init claude     # CLAUDE.md + .claude/settings.local.json
evroc think code init codex      # ~/.codex/config.toml
evroc think code init continue   # ~/.continue/config.yaml
evroc think code init crush      # crush.json
evroc think code init goose      # ~/.config/goose/config.yaml
evroc think code init hermes     # ~/.hermes/config.yaml
evroc think code init openclaw   # ~/.openclaw/openclaw.json
evroc think code init opencode   # opencode.jsonc
evroc think code init pi         # ~/.pi/agent/models.json
evroc think code init qwen       # ~/.qwen/settings.json
```

## Inference API

Think exposes `https://models.think.evroc.com/v1` with OpenAI-compatible endpoints.

### Endpoint surface

| Endpoint | Purpose |
|---|---|
| `/v1/chat/completions` | Chat, streaming, tool calling, vision input |
| `/v1/embeddings` | Text embeddings |
| `/v1/audio/transcriptions` | Speech-to-text |
| `/v1/rerank` | Reranking (non-standard; used by reranker models) |
| `/v1/models` | List available models |

`/v1/chat/completions` supports `model`, `messages`, `stream`, `temperature`,
`max_tokens`, `tools`, `response_format`, `top_p`, `seed`, `user`, and
`prompt_cache_key`.

### Caching (shared models)

- Caches are isolated per Project — never shared across Projects, even with
  identical request content.
- Cache hits are reported in `usage.prompt_tokens_details.cached_tokens` and
  billed at a reduced rate.
- Reuse requires an exact prefix match, from the first message.
- Control who your caches can be shared with via the `user` and `prompt_cache_key`
  request fields — requests differing in either never share caches.
- Caching cannot be turned off per-request; transcription models don't use caching.

### List models via API

```bash
curl -s -H "Authorization: Bearer YOUR_API_KEY" \
  https://models.think.evroc.com/v1/models | python3 -c \
  "import sys,json; [print(m['id']) for m in json.load(sys.stdin)['data']]"
```

## Reasoning Controls

Reasoning models spend tokens thinking before answering; thinking is returned in the
`reasoning` field and counted in `usage.completion_tokens_details.reasoning_tokens`.
Reasoning tokens are billed as output and count toward `max_tokens`.

- `thinking_token_budget` — platform-enforced exact cap on reasoning tokens
  (`-1` or omit for no limit); supported on reasoning models only.
- `reasoning_effort` — model-dependent graded hint: `none|minimal|low|medium|high|xhigh|max`.
- `chat_template_kwargs` — model-specific switches (e.g. disable thinking).

GLM-5.3 cannot disable thinking — cap it with `thinking_token_budget` instead.
Hitting `max_tokens` mid-thought ends the response with `finish_reason: "length"`.
Per-model support, disable switches, and examples:
[`references/reasoning.md`](references/reasoning.md).

## Quota errors (InsufficientQuota)

Dedicated instance creation fails with HTTP 503 (or 403) when the organization's GPU quota is exhausted. The evroc-think service returns `status: 503, reason: InsufficientQuota` — note the status code differs from compute/networking (403), but the `reason` field is the same. Match on `reason: InsufficientQuota`, not the status code. This is distinct from a
plain HTTP 503 "high load" response — those are transient, not quota failures.

Committed quotas are org-wide: current usage in ANY project of the organization counts against the same GPU limit. A 403/503 on an empty project usually means another project (or a GPU VM) consumed the GPU quota.

Stopped instances may not consume quota immediately: a `--stopped` instance create can succeed even when the checker reports 0 GPUs available — quota is accounted when the instance starts. Do not tell the user they are blocked without trying (or asking whether to try) a `--stopped` create if a stopped instance is acceptable.

HALT: When an `instance create` command fails with `reason: InsufficientQuota`
(any HTTP status — 503 or 403), you MUST:

1. Run: `bash scripts/check-quota.sh gpus` (or `evroc quotas orgquotas get`)
2. Report to the user VERBATIM: for each GPU model, current usage and limit — e.g.
   "GPUs B200: 2/2 used — at limit"
3. State: "To request a quota increase, contact support@evroc.com"
4. Do NOT retry the command until the user decides (stop/delete unused dedicated
   instances via evroc-compute, reduce the instance size, create with `--stopped`
   if a stopped instance is acceptable, or contact support).
   A silence or ambiguous response is NOT confirmation to retry.

## Pitfalls

- **CLI upgrade, never silent**: `evroc upgrade` replaces the CLI binary. `check-cli.sh` reports
  "UPGRADE AVAILABLE" via `evroc upgrade --dry-run` — the agent must ask the user and receive an
  explicit 'yes' before running `evroc upgrade` (see Prerequisites HALT). Version flag trap:
  the CLI reports its version with the `evroc version` subcommand (this always exists);
  `evroc --version` and `evroc -v` do NOT exist on the CLI root. The only valid `--version` flag is
  on the upgrade subcommand — `evroc upgrade --version <release-name>` installs exactly that named
  published release (e.g. `--version 20261019-1792428909-root-3d363240`).
- **Dedicated vs shared**: Shared models are zero-deployment. Dedicated instances
  require choosing a model and size, then waiting for deployment.
- **Model IDs use slash format** (`provider/model-name`, e.g. `zai-org/GLM-5.3`,
  `mistralai/Mistral-Medium-3.5-128B`), not flat dashed names. Resolve IDs from live
  `evroc think model list` / `evroc think sharedmodel list` output at runtime instead
  of asserting a fixed catalogue.
- **Size format**: Encodes GPU + resources, e.g. `1-b200-27c-240g`. Run
  `evroc think size list` for the authoritative list of sizes and GPU types.
- **API key secret shown once**: The key secret is displayed exactly once at
  creation and never again (`apikey list` won't show it). Capture and store it —
  e.g. a shell variable or `EVROC_API_KEY` — immediately after creating the key.
- **API key expiry**: Keys created without `--expiry-timestamp` have no expiry.
  Set an expiry for short-lived access.
- **Code integration auto-creates resources**: `evroc think code` and
  `evroc think code init` auto-create an API key and project if missing. Check
  `evroc think apikey list` after to see what was created.
- **OpenAI API compatibility**: Endpoints follow OpenAI format.
  Any OpenAI-compatible client works.
- **evroc/roc is a managed alias**: Requests to `evroc/roc` go to evroc's current
  chosen model, which can change without notice. When reproducibility matters, pin
  a concrete provider/model ID instead.
- **Rate limiting**: HTTP 429 = rate limited, HTTP 503 = high load with no server
  available — honor the `Retry-After` header when retrying. The service is busiest
  9am–5pm CET; non-interactive workloads get better throughput outside those hours.
  Distinguish from the InsufficientQuota 503 quota signal: quota failures carry
  `reason: InsufficientQuota`, rate-limit/high-load responses do not.
- **Dedicated instances consume org GPU quota**: GPU-backed dedicated instances count against
  `compute.gpus.<model>` in the org quota, shared with GPU VM flavors. Check real availability with
  `bash scripts/check-quota.sh gpus` or `evroc quotas orgquotas get` before creating.
  Quota errors from the think service come back as HTTP 503 `InsufficientQuota` (not 403 like
  compute/networking) — match on the `reason` field, not the status code.
  A `--stopped` instance create can succeed even when quota shows 0 available;
  quota is accounted when the instance starts.
- **Watermarked outputs / compliance**: LLM outputs generated with `temp != 0` are
  watermarked per the EU AI Act (statistical mechanism in the token distribution).
  If you expose generated content to end users, the deployer — you — bears the
  duties to disclose AI interaction and mark generated output.
- **Model deprecation**: Retiring models get at least 1 month notice before removal
  (badged on the model card, console, and API). Re-list models at runtime with
  `evroc think model list` / `sharedmodel list` instead of reusing remembered IDs.
- **CLI aliases** (verified against live `--help`): `ls` for `list`, `del`/`rm` for
  `delete`, `new` for `create`, `u` for `update`. There is NO `modelinstance`/`mi`
  command and NO plural `models`/`sizes` commands — use `instance`, `model`, `size`.

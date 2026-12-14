# evroc-think — Controlling Reasoning

Reasoning models spend tokens on internal thinking before answering. The platform
returns thinking in the `reasoning` field of the assistant message and reports its
size in `usage.completion_tokens_details.reasoning_tokens`. Reasoning tokens are
output tokens: billed as output, counted toward `max_tokens`.

Source: docs/products/think/concepts/reasoning.md.

## The three controls (`POST /v1/chat/completions`)

- **`thinking_token_budget`** — an exact, platform-enforced cap on reasoning tokens.
  When the budget is reached, reasoning ends and the model answers. `-1` or omit for
  no limit. Supported on reasoning models only — other models reject requests that
  set it.
- **`reasoning_effort`** — a graded hint the platform passes to the model:
  `none|minimal|low|medium|high|xhigh|max`. Effect depends entirely on the model:
  some honour several levels, some ignore it, some reject unsupported values.
- **`chat_template_kwargs`** — model-specific switches passed to the model's chat
  template. This is how you turn thinking off entirely on models that support a
  thinking toggle.

## Per-model support

| Model | Model ID | Budget | Effort | Disable via `chat_template_kwargs` |
|---|---|---|---|---|
| GLM-5.3 | `zai-org/GLM-5.3` | Exact cap | `high` (default), `low`; unsupported values map to high | No |
| Gemma 4 26B A4B IT | `google/gemma-4-26B-A4B-it` | Exact cap | `none` disables; other values have no effect | Yes — `{"enable_thinking": false}` |
| roc | `evroc/roc` | Exact cap | `none` disables; other values have no effect | Yes — `{"thinking": false}` or `{"enable_thinking": false}` |
| Qwen3.8 27B | `Qwen/Qwen3.8-27B` | Exact cap | `xhigh` (default), `medium`, `low` | Yes — `{"enable_thinking": false}` |
| Mistral Medium 3.5 | `mistralai/Mistral-Medium-3.5-128B` | Supported, but no effect while thinking is off | `none` (default) or `high` turns thinking on | Ignored |
| GPT OSS 120B | `openai/gpt-oss-120b` | Not supported | `low`, `medium`, `high` (reasoning renders in `content`, not `reasoning`) | Ignored |

GLM-5.3 cannot disable thinking at all — cap its reasoning with
`thinking_token_budget` instead.

## Pitfalls

- **The budget is a hard cut**: a model stopped mid-thought must answer from
  incomplete reasoning — quality degrades. Start generous, lower over time.
- **Reasoning shares `max_tokens`**: if the model is still thinking when
  `max_tokens` is reached, the response ends with `finish_reason: "length"` and
  `content: null`. Raise `max_tokens` together with any high effort setting.
- **`evroc/roc` with thinking disabled** can still produce reasoning-style text in
  `content` until `max_tokens` — prefer `thinking_token_budget` for bounded output.
- **Mistral Medium 3.5 at `high`** reasons without limit until `max_tokens` — pair
  it with a `thinking_token_budget`.

## Examples

Disable thinking entirely on Qwen3.8-27B:

```bash
curl https://models.think.evroc.com/v1/chat/completions \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "Qwen/Qwen3.8-27B",
    "messages": [{"role": "user", "content": "What weekday was 100 days before Thu Nov 5 2026?"}],
    "chat_template_kwargs": {"enable_thinking": false}
  }'
```

Cap reasoning on GLM-5.3 (cannot disable thinking):

```bash
curl https://models.think.evroc.com/v1/chat/completions \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "zai-org/GLM-5.3",
    "messages": [{"role": "user", "content": "What weekday was 100 days before Thu Nov 5 2026?"}],
    "thinking_token_budget": 128
  }'
```

Check reasoning usage in the response via
`usage.completion_tokens_details.reasoning_tokens`.

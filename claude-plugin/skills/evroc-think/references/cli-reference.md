# CLI Reference

Full flag reference for `evroc think` commands. All commands inherit `--config string` (path to evroc config file, default `~/.evroc/config.yaml`).

## API Keys

### evroc think apikey create

```
evroc think apikey create <api-key-id> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--expiry-timestamp` | time | Expiry time for the key, in RFC3339 format. |

### evroc think apikey list

```
evroc think apikey list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc think apikey delete

```
evroc think apikey delete <api-key-id> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skips interactive prompts and executes destructive actions. |

## Instances

### evroc think instance create

```
evroc think instance create <instance-id> [flags]
Aliases: create, new
```

| Flag | Type | Description |
|---|---|---|
| `--model` | string | The ID of the Model to serve. |
| `--size` | string | The ID of the instance Size to deploy. |
| `--stopped` | bool | Whether the instance should be created in a stopped state. |

### evroc think instance list

```
evroc think instance list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc think instance get

```
evroc think instance get <instance-id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

### evroc think instance start

```
evroc think instance start <instance-id> [flags]
```

### evroc think instance stop

```
evroc think instance stop <instance-id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skips interactive prompts and executes destructive actions. |

### evroc think instance update

```
evroc think instance update <instance-id> [flags]
Aliases: update, u
```

`--model`, `--size`, and `--stopped` are all mutable — changing size does not
require delete + recreate.

| Flag | Type | Description |
|---|---|---|
| `--model` | string | The ID of the Model to serve. |
| `--size` | string | The ID of the instance Size to deploy. |
| `--stopped` | bool | Whether the instance should be created in a stopped state. |

### evroc think instance delete

```
evroc think instance delete <instance-id> [flags]
Aliases: delete, del, rm
```

| Flag | Type | Description |
|---|---|---|
| `--force` | bool | Skips interactive prompts and executes destructive actions. |

## Models

### evroc think model list

```
evroc think model list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

### evroc think model get

```
evroc think model get <model-id> [flags]
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml` (default), `json`, `list`. |

## Shared Models

### evroc think sharedmodel list

```
evroc think sharedmodel list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

## Sizes

### evroc think size list

```
evroc think size list [flags]
Aliases: list, ls
```

| Flag | Type | Description |
|---|---|---|
| `-o, --out` | string | Output: `yaml`, `json`, `list` (default: `list`). |

See the [evroc Think documentation](https://docs.evroc.com/products/think/index.html) for more details.

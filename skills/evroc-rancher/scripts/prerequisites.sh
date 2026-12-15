#!/usr/bin/env bash
# evroc-rancher prerequisites checker
# Checks tools, auth, project, and SSH key setup.
#
# READ-ONLY BY DEFAULT: without flags this script changes nothing on the
# system. It reports what is missing, prints how to fix it, and exits 1 if
# anything required is absent.
#
# With --install it installs missing tools:
#   - Terraform, via `brew install terraform` (Homebrew only)
#   - the evroc CLI, via `check-cli.sh --install` (official installer,
#     curl -fsSL https://docs.evroc.com/install.sh | bash)
# Pass --install only after the user has explicitly agreed to those installs —
# the SKILL.md HALT directive governs it.
#
# The script never changes evroc configuration: an unset project is reported,
# not auto-selected.
#
# Usage:
#   bash scripts/prerequisites.sh             # read-only check (default)
#   bash scripts/prerequisites.sh --install   # also install missing tools (needs user consent)

set -euo pipefail

ERR=0
INSTALL=0

for arg in "$@"; do
    case "${arg}" in
        --install) INSTALL=1 ;;
        -h|--help)
            echo "Usage: bash scripts/prerequisites.sh [--install]"
            echo "  (no flag)   Read-only: report missing prerequisites."
            echo "  --install   Also install missing Terraform (Homebrew) and the evroc CLI."
            exit 0
            ;;
        *)
            echo "Error: unknown argument '${arg}'. Usage: bash scripts/prerequisites.sh [--install]" >&2
            exit 2
            ;;
    esac
done

if [[ "${INSTALL}" -eq 1 ]]; then
    echo "Mode: --install (missing tools will be installed)"
else
    echo "Mode: read-only (nothing will be installed or changed)"
fi

# --- 1. Terraform ---
if command -v terraform &>/dev/null; then
    echo "✓ terraform found: $(terraform version -json | jq -r '.terraform_version')"
elif [[ "${INSTALL}" -eq 1 ]]; then
    echo "✗ terraform not found. Installing via Homebrew..."
    if command -v brew &>/dev/null; then
        brew install terraform
    else
        echo "  Homebrew not found. Install Terraform manually: https://developer.hashicorp.com/terraform/install"
        ERR=1
    fi
else
    echo "✗ terraform not found. Nothing was installed."
    echo "  Install it manually: https://developer.hashicorp.com/terraform/install (or: brew install terraform)"
    echo "  Or, with the user's explicit permission, re-run: bash scripts/prerequisites.sh --install"
    ERR=1
fi

# --- 2. evroc CLI ---
# check-cli.sh is read-only unless --install was passed to this script.
# Ensure PATH includes ~/.local/bin for this session.
if [[ -d "${HOME}/.local/bin" && ":${PATH}:" != *":${HOME}/.local/bin:"* ]]; then
    export PATH="${HOME}/.local/bin:${PATH}"
fi

CLI_ARGS=()
if [[ "${INSTALL}" -eq 1 ]]; then
    CLI_ARGS+=(--install)
fi

EVROC_OK=0
if bash scripts/check-cli.sh ${CLI_ARGS[@]+"${CLI_ARGS[@]}"} 2>&1; then
    echo "✓ evroc CLI verified"
    EVROC_OK=1
elif [[ "${INSTALL}" -eq 1 ]]; then
    echo "✗ evroc CLI not found and installation failed"
    ERR=1
else
    echo "✗ evroc CLI not found"
    ERR=1
fi

# --- 3. evroc auth & project ---
if [[ "${EVROC_OK}" -ne 1 ]]; then
    echo "✗ evroc auth and project not checked (evroc CLI missing)"
    ERR=1
elif [[ -f ~/.evroc/config.yaml ]]; then
    echo "✓ ~/.evroc/config.yaml exists"
    PROJECT=$(evroc config current-project 2>/dev/null || true)
    if [[ -z "${PROJECT:-}" ]]; then
        echo "✗ No project set. Nothing was changed."
        PROJECTS=$(evroc iam project list -o json 2>/dev/null | jq -r '.items[].metadata.id' 2>/dev/null || true)
        if [[ -n "${PROJECTS:-}" ]]; then
            echo "  Available projects:"
            while IFS= read -r p; do echo "    - ${p}"; done <<< "${PROJECTS}"
            echo "  Ask the user which one to use, then run: evroc config set-project <project-id>"
        else
            echo "  No projects found. Create one: evroc iam project create my-project"
        fi
        ERR=1
    else
        echo "✓ Current project: ${PROJECT}"
    fi
else
    echo "✗ ~/.evroc/config.yaml not found. Run: evroc login"
    ERR=1
fi

# --- 4. SSH key ---
if [[ -n "${SSH_PUBLIC_KEY:-}" ]]; then
    echo "✓ SSH_PUBLIC_KEY env var set (passed from caller)"
elif [[ -f ~/.ssh/id_ed25519.pub ]] || [[ -f ~/.ssh/id_rsa.pub ]]; then
    echo "✓ SSH public key found in ~/.ssh/"
else
    echo "⚠ No SSH public key found. Generate one: ssh-keygen -t ed25519 -C 'rancher@evroc'"
fi

# --- 5. curl, jq, git ---
for tool in curl jq git; do
    if command -v "${tool}" &>/dev/null; then
        echo "✓ ${tool} found"
    else
        echo "✗ ${tool} not found. Install it."
        ERR=1
    fi
done

if [[ $ERR -ne 0 ]]; then
    echo ""
    echo "Some prerequisites are missing. Fix the issues above and re-run."
    if [[ "${INSTALL}" -ne 1 ]]; then
        echo "This was a read-only check: nothing was installed or changed."
    fi
    exit 1
fi

echo ""
echo "✓ All prerequisites met."

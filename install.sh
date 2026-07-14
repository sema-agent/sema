#!/bin/sh
# Sema installer for macOS and Linux.
#
# Does the same thing as `npm install -g @sema-agent/cli`, with checks:
#   1. Verifies Node.js >= 18 is available (and tells you how to get it if not).
#   2. Installs @sema-agent/cli globally via npm.
#   3. Verifies the install by running `sema --version`.
#
# It never modifies your system beyond that one npm install: no package
# managers are invoked on your behalf, no shell profiles are edited.
# Respects NPM_CONFIG_PREFIX if you have set one.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh | sh

set -eu

PACKAGE="@sema-agent/cli"
MIN_NODE_MAJOR=18

info() { printf '==> %s\n' "$*"; }
err()  { printf 'error: %s\n' "$*" >&2; }

# ── 1. Node.js present and new enough? ──────────────────────────────
if ! command -v node >/dev/null 2>&1; then
    err "Node.js was not found on your PATH."
    cat >&2 <<EOF
Sema requires Node.js ${MIN_NODE_MAJOR} or newer. Install it first, then re-run this script:
  - Official installers / binaries:  https://nodejs.org/en/download
  - macOS (Homebrew):                brew install node
  - Debian/Ubuntu (NodeSource):      https://github.com/nodesource/distributions
This script will not install Node.js for you.
EOF
    exit 1
fi

node_version="$(node --version 2>/dev/null || true)"   # e.g. v22.11.0
node_major="${node_version#v}"
node_major="${node_major%%.*}"
case "$node_major" in
    ''|*[!0-9]*)
        err "Could not parse the Node.js version (got: '${node_version}')."
        exit 1
        ;;
esac
if [ "$node_major" -lt "$MIN_NODE_MAJOR" ]; then
    err "Node.js ${node_version} is too old. Sema requires Node.js ${MIN_NODE_MAJOR} or newer."
    printf '%s\n' "Upgrade Node.js (https://nodejs.org/en/download), then re-run this script." >&2
    exit 1
fi
info "Node.js ${node_version} found."

if ! command -v npm >/dev/null 2>&1; then
    err "npm was not found on your PATH (it normally ships with Node.js)."
    printf '%s\n' "Reinstall Node.js from https://nodejs.org/en/download to get npm, then re-run this script." >&2
    exit 1
fi

# ── 2. Install ──────────────────────────────────────────────────────
info "Installing ${PACKAGE} (npm install -g)..."
if ! npm install -g "$PACKAGE"; then
    err "npm install -g ${PACKAGE} failed."
    cat >&2 <<EOF
If you saw an EACCES / permission error, npm's global prefix is not writable
by your user. Do NOT re-run this script with sudo; instead point npm at a
user-writable prefix and put it on your PATH:

  mkdir -p "\$HOME/.npm-global"
  npm config set prefix "\$HOME/.npm-global"
  export PATH="\$HOME/.npm-global/bin:\$PATH"   # add this line to your shell profile

then re-run this script. For other errors, the npm log path printed above
usually has the details.
EOF
    exit 1
fi

# ── 3. Verify ───────────────────────────────────────────────────────
# Verify the binary we just installed (at the npm global prefix), not
# whatever 'sema' happens to resolve to on PATH — an older install could
# shadow the fresh one.
npm_prefix="$(npm prefix -g 2>/dev/null || true)"
sema_bin="${npm_prefix}/bin/sema"
if [ -n "$npm_prefix" ] && [ -x "$sema_bin" ]; then
    sema_cmd="$sema_bin"
elif command -v sema >/dev/null 2>&1; then
    sema_cmd="sema"
else
    err "Install finished, but the 'sema' command could not be found."
    printf '%s\n' "Check that your npm global bin directory (${npm_prefix:-unknown}/bin) is on your PATH." >&2
    exit 1
fi

if ! sema_version="$("$sema_cmd" --version 2>&1)"; then
    err "'sema --version' failed:"
    printf '%s\n' "$sema_version" >&2
    exit 1
fi
info "Installed: ${sema_version}"

path_sema="$(command -v sema 2>/dev/null || true)"
if [ -z "$path_sema" ]; then
    info "Note: '${npm_prefix}/bin' is not on your PATH yet. Add it to use 'sema' directly:"
    # shellcheck disable=SC2016  # $PATH is meant literally, for the user to paste.
    printf '    export PATH="%s/bin:$PATH"\n' "$npm_prefix"
fi

info "Done. Try:  sema \"explain this repo\""

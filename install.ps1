#Requires -Version 5.0
<#
.SYNOPSIS
    Sema installer for Windows (PowerShell 5+).

.DESCRIPTION
    Does the same thing as `npm install -g @sema-agent/cli`, with checks:
      1. Verifies Node.js >= 18 is available (and tells you how to get it if not).
      2. Installs @sema-agent/cli globally via npm.
      3. Verifies the install by running `sema --version`.

    It never modifies your system beyond that one npm install: it does not
    install Node.js for you, does not edit PATH, and does not change your
    execution policy.

    Note: running this script via `irm ... | iex` is not affected by the
    execution policy (it executes in-memory), but running the installed
    `sema` from PowerShell later may be - see the notes printed at the end.

.EXAMPLE
    irm https://raw.githubusercontent.com/sema-agent/sema/main/install.ps1 | iex
#>

$ErrorActionPreference = 'Stop'

$Package = '@sema-agent/cli'
$MinNodeMajor = 18

function Write-Info([string]$Message) {
    Write-Host "==> $Message" -ForegroundColor Cyan
}
function Write-Failure([string]$Message) {
    Write-Host "error: $Message" -ForegroundColor Red
}

# -- 1. Node.js present and new enough? ------------------------------
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    Write-Failure 'Node.js was not found on your PATH.'
    Write-Host "Sema requires Node.js $MinNodeMajor or newer. Install it first, then re-run this script:"
    Write-Host '  - winget:               winget install OpenJS.NodeJS.LTS'
    Write-Host '  - Official installer:   https://nodejs.org/en/download'
    Write-Host 'This script will not install Node.js for you.'
    exit 1
}

$nodeVersion = (& node --version 2>$null)
if (-not $nodeVersion) {
    Write-Failure "Could not run 'node --version'."
    exit 1
}
$nodeVersion = $nodeVersion.Trim()      # e.g. v22.11.0
$nodeMajor = 0
if (-not [int]::TryParse(($nodeVersion.TrimStart('v').Split('.')[0]), [ref]$nodeMajor)) {
    Write-Failure "Could not parse the Node.js version (got: '$nodeVersion')."
    exit 1
}
if ($nodeMajor -lt $MinNodeMajor) {
    Write-Failure "Node.js $nodeVersion is too old. Sema requires Node.js $MinNodeMajor or newer."
    Write-Host 'Upgrade Node.js (winget upgrade OpenJS.NodeJS.LTS, or https://nodejs.org/en/download), then re-run this script.'
    exit 1
}
Write-Info "Node.js $nodeVersion found."

$npm = Get-Command npm -ErrorAction SilentlyContinue
if (-not $npm) {
    Write-Failure 'npm was not found on your PATH (it normally ships with Node.js).'
    Write-Host 'Reinstall Node.js from https://nodejs.org/en/download to get npm, then re-run this script.'
    exit 1
}

# -- 2. Install ------------------------------------------------------
Write-Info "Installing $Package (npm install -g)..."
& npm install -g $Package
if ($LASTEXITCODE -ne 0) {
    Write-Failure "npm install -g $Package failed (exit code $LASTEXITCODE)."
    Write-Host 'Common causes:'
    Write-Host '  - Permission errors: run from a non-elevated shell with a user-writable'
    Write-Host '    npm prefix (check it with: npm config get prefix).'
    Write-Host '  - Corporate proxy / mirror registries: your registry may lag behind'
    Write-Host '    npmjs. Try:  npm install -g @sema-agent/cli --registry=https://registry.npmjs.org'
    exit 1
}

# -- 3. Verify -------------------------------------------------------
# Verify the shim we just installed (at the npm prefix), not whatever 'sema'
# happens to resolve to on PATH - an older install could shadow the fresh one.
# On Windows, npm places the command shims (sema.cmd / sema.ps1) directly in
# the npm prefix directory itself - not in a bin\ subdirectory.
$npmPrefix = (& npm config get prefix 2>$null)
if ($npmPrefix) { $npmPrefix = $npmPrefix.Trim() }

$semaCmd = $null
if ($npmPrefix -and (Test-Path (Join-Path $npmPrefix 'sema.cmd'))) {
    $semaCmd = Join-Path $npmPrefix 'sema.cmd'
} elseif (Get-Command sema -ErrorAction SilentlyContinue) {
    $semaCmd = 'sema.cmd'
}

if (-not $semaCmd) {
    Write-Failure "Install finished, but the 'sema' command could not be found."
    Write-Host "Check that your npm prefix directory ($npmPrefix) is on your PATH."
    exit 1
}

# Use the .cmd shim for verification so this works under any execution policy.
$semaVersion = (& cmd /c "`"$semaCmd`" --version" 2>&1)
if ($LASTEXITCODE -ne 0) {
    Write-Failure "'sema --version' failed:"
    Write-Host "$semaVersion"
    exit 1
}
Write-Info "Installed: $semaVersion"

$onPath = Get-Command sema -ErrorAction SilentlyContinue
if (-not $onPath) {
    Write-Info "Note: '$npmPrefix' is not on your PATH yet. Add it to use 'sema' directly."
}

Write-Host ''
Write-Info 'Done. Two Windows-specific notes:'
Write-Host "  1. In PowerShell, 'sema' resolves to a sema.ps1 shim. If your execution"
Write-Host "     policy is Restricted (the Windows 10/11 client default), you will see"
Write-Host "     'running scripts is disabled'. Any one of these fixes it:"
Write-Host '       - use cmd.exe (which runs sema.cmd), or'
Write-Host '       - call sema.cmd explicitly from PowerShell, or'
Write-Host '       - run: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned'
Write-Host '  2. Set model endpoint variables with PowerShell syntax, e.g.:'
Write-Host '       $env:OPENAI_BASE_URL = "https://your-llm-endpoint/v1"'
Write-Host '       $env:OPENAI_API_KEY  = "your-key"'
Write-Host ''
Write-Info 'Try:  sema "explain this repo"'

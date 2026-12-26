#Requires -Version 5.0
<#
.SYNOPSIS
    Sema Agent installer for Windows (PowerShell 5+).

    STATUS: NOT YET TESTED ON WINDOWS. It mirrors install.sh, which is tested
    on macOS. Run it with -DryRun first and read the plan it prints.
    This file is ASCII-only English on purpose: Windows PowerShell 5.1 can
    mis-decode non-ASCII text in a script that has no byte order mark.

.DESCRIPTION
    What it does
      1. Finds a Node.js that fits Sema (^22.19.0 || >=24.0.0). If there is
         none, it downloads the official Node.js zip, checks its sha256 against
         SHASUMS256.txt and unpacks it into %LOCALAPPDATA%\Sema\runtime.
      2. Installs the npm package @sema-agent/cli into %LOCALAPPDATA%\Sema\pkg.
      3. Writes the launcher %LOCALAPPDATA%\Sema\bin\sema.cmd. A .cmd launcher
         runs under any execution policy, so no policy has to be changed.
      4. Runs that launcher with --version to prove the install works.

    What it never does
      - No administrator rights. Nothing is written outside %LOCALAPPDATA%\Sema
        (npm also uses its own cache).
      - Does not replace, upgrade or remove your Node.js or global npm packages.
      - Does not change the execution policy.
      - Does not change PATH unless you pass -ModifyPath.
      - Does not delete another sema it finds on PATH; it tells you about it.

.EXAMPLE
    irm https://sema-agent.com/install.ps1 | iex
.EXAMPLE
    & ([scriptblock]::Create((irm https://sema-agent.com/install.ps1))) -Region cn -DryRun
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall

.NOTES
    Switches: -DryRun  -Version <x>  -Prefix <dir>  -Region cn|global|auto
              -UseSystemNode  -ManagedNode  -ModifyPath  -NoOnboard  -Uninstall
    Environment (same meaning): SEMA_VERSION SEMA_PREFIX SEMA_REGION
              SEMA_NODE=system|managed SEMA_NPM_REGISTRY SEMA_NODE_MIRROR
              SEMA_NODE_VERSION SEMA_INSTALL_ROOT SEMA_DRY_RUN=1
              SEMA_NO_ONBOARD=1 SEMA_MODIFY_PATH=1 NO_COLOR
    Everything lives in Install-Sema, called on the last line, so a download
    that is cut off half way runs nothing.
#>

function Install-Sema {
    [CmdletBinding()]
    param(
        [switch]$DryRun,
        [string]$Version,
        [string]$Prefix,
        [string]$Region,
        [switch]$UseSystemNode,
        [switch]$ManagedNode,
        [switch]$ModifyPath,
        [switch]$NoOnboard,
        [switch]$Uninstall
    )

    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'      # progress bars make downloads very slow on 5.1
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

    $PkgName    = '@sema-agent/cli'
    $NodeLine   = 24
    $RegGlobal  = 'https://registry.npmjs.org'
    $RegCn      = 'https://registry.npmmirror.com'
    $NodeGlobal = 'https://nodejs.org/dist'
    $NodeCn     = 'https://npmmirror.com/mirrors/node'
    $Mark       = 'sema-installer'

    # ---- settings: switches first, then environment, then defaults ----
    if (-not $Version) { $Version = if ($env:SEMA_VERSION) { $env:SEMA_VERSION } else { 'latest' } }
    if (-not $Region)  { $Region  = if ($env:SEMA_REGION)  { $env:SEMA_REGION }  else { 'auto' } }
    if ($env:SEMA_DRY_RUN -eq '1')     { $DryRun = $true }
    if ($env:SEMA_NO_ONBOARD -eq '1')  { $NoOnboard = $true }
    if ($env:SEMA_MODIFY_PATH -eq '1') { $ModifyPath = $true }
    $nodePref = if ($UseSystemNode) { 'system' } elseif ($ManagedNode) { 'managed' } elseif ($env:SEMA_NODE) { $env:SEMA_NODE } else { 'auto' }
    $nodePin  = $env:SEMA_NODE_VERSION
    $Root     = if ($env:SEMA_INSTALL_ROOT) { $env:SEMA_INSTALL_ROOT } else { Join-Path $env:LOCALAPPDATA 'Sema' }
    $PkgDir   = if ($Prefix) { $Prefix } elseif ($env:SEMA_PREFIX) { $env:SEMA_PREFIX } else { Join-Path $Root 'pkg' }
    $BinDir   = Join-Path $Root 'bin'
    $Runtime  = Join-Path $Root 'runtime'
    $CliDir   = Join-Path $PkgDir 'node_modules\@sema-agent\cli'
    $Launcher = Join-Path $BinDir 'sema.cmd'
    $Log      = Join-Path $Root 'install.log'
    $Tmp      = $null
    $useColor = -not $env:NO_COLOR

    function Say([string]$Text, [string]$Color) {
        if ($Color -and $useColor) { Write-Host $Text -ForegroundColor $Color } else { Write-Host $Text }
    }
    function Step([int]$N, [string]$Text) { Say "[$N/4] $Text" }
    function Fail([string]$Message, [string]$Hint) {
        $e = New-Object System.Exception $Message
        $e.Data['Hint'] = $Hint
        throw $e
    }
    function Write-Log([string]$Text) { Add-Content -Path $Log -Value $Text -Encoding UTF8 }

    # Run a native command with all of its output in the log. Returns its exit code.
    function Invoke-Logged([string]$Exe, [string[]]$Arguments) {
        Write-Log ('$ ' + $Exe + ' ' + ($Arguments -join ' '))
        $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'   # stderr text must not abort us
        try { & $Exe @Arguments 2>&1 | ForEach-Object { "$_" } | Add-Content -Path $Log -Encoding UTF8 }
        finally { $ErrorActionPreference = $old }
        return $LASTEXITCODE
    }

    # Ask a registry for the package manifest. Returns @{Seconds; Version} or $null.
    function Probe([string]$Registry) {
        try {
            $sw = [Diagnostics.Stopwatch]::StartNew()
            $m = Invoke-RestMethod -Uri "$Registry/$PkgName/$Version" -TimeoutSec 8 -UseBasicParsing
            $sw.Stop()
            if ($m.version) { return @{ Seconds = $sw.Elapsed.TotalSeconds; Version = [string]$m.version } }
        } catch { }
        return $null
    }

    # True when a version like v22.19.0 satisfies ^22.19.0 || >=24.0.0.
    function Test-NodeFits([string]$V) {
        if ($V -notmatch '^v?(\d+)\.(\d+)\.') { return $false }
        $maj = [int]$Matches[1]; $min = [int]$Matches[2]
        return (($maj -ge 24) -or ($maj -eq 22 -and $min -ge 19))
    }

    # Download, verify and unpack the official Node.js zip. Returns the path of node.exe.
    # The checksum list comes from nodejs.org when it answers, otherwise from the
    # mirror; the zip always comes from $nodeMirror.
    function Install-ManagedNode {
        $dir = if ($nodePin) { "v$nodePin" } else { "latest-v$NodeLine.x" }
        $suffix = "-win-$arch.zip"
        $zip = $null; $want = $null; $file = $null; $ver = $null
        foreach ($src in @($NodeGlobal, $nodeMirror)) {
            try {
                Write-Log "checksums: $src/$dir/SHASUMS256.txt"
                $sums = [string](Invoke-RestMethod -Uri "$src/$dir/SHASUMS256.txt" -TimeoutSec 20 -UseBasicParsing)
                $line = ($sums -split "`n") | Where-Object { $_.Trim().EndsWith($suffix) } | Select-Object -First 1
                if (-not $line) { continue }
                $parts = $line.Trim() -split '\s+'
                $want = $parts[0].ToLower(); $file = $parts[1]
                $ver = $file.Substring(5, $file.Length - 5 - $suffix.Length)     # "node-" ... suffix
                Write-Log "zip: $nodeMirror/$ver/$file"
                Invoke-WebRequest -Uri "$nodeMirror/$ver/$file" -OutFile (Join-Path $Tmp $file) -UseBasicParsing
                $zip = Join-Path $Tmp $file
                break
            } catch { Write-Log "failed: $($_.Exception.Message)" }
        }
        if (-not $zip) { Fail "could not download Node.js from $nodeMirror" 're-run with -Region cn or -Region global, or install Node yourself and pass -UseSystemNode' }
        $got = (Get-FileHash -Path $zip -Algorithm SHA256).Hash.ToLower()
        Write-Log "sha256 expected $want"; Write-Log "sha256 actual   $got"
        if ($got -ne $want) { Fail "sha256 mismatch for $file; the download was discarded" 're-run; if it fails again switch source with -Region' }
        $dest = Join-Path $Runtime "node-$ver"
        $unpack = Join-Path $Runtime '.unpack'
        if (Test-Path $unpack) { Remove-Item $unpack -Recurse -Force }
        if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
        Expand-Archive -Path $zip -DestinationPath $unpack -Force
        Move-Item -Path (Join-Path $unpack ($file -replace '\.zip$', '')) -Destination $dest
        Remove-Item $unpack -Recurse -Force
        return (Join-Path $dest 'node.exe')
    }

    function Test-OnPath { return ((($env:Path -split ';') | ForEach-Object { $_.TrimEnd('\') }) -contains $BinDir.TrimEnd('\')) }

    $code = 0
    try {
        # ---- uninstall: program files only ----
        if ($Uninstall) {
            Say 'Uninstalling Sema Agent (program files only)'
            $targets = @($CliDir, (Join-Path $PkgDir 'sema'), (Join-Path $PkgDir 'sema.cmd'), (Join-Path $PkgDir 'sema.ps1'), $Log)
            if ((Test-Path $Launcher) -and (Select-String -Path $Launcher -Pattern $Mark -Quiet)) { $targets += $Launcher }
            if (Test-Path $Runtime) { $targets += @(Get-ChildItem -Path $Runtime -Directory -Filter 'node-v*' | ForEach-Object { $_.FullName }) }
            $n = 0
            foreach ($p in $targets) {
                if (-not (Test-Path -LiteralPath $p)) { continue }
                $n++
                if ($DryRun) { Say "  would remove $p" } else { Remove-Item -LiteralPath $p -Recurse -Force; Say "  removed $p" }
            }
            if ($n -eq 0) { Say '  Nothing installed was found.' }
            Say "Kept: settings, credentials and sessions in $(Join-Path $env:USERPROFILE '.sema'). To delete your data too, remove that folder yourself."
            if (([Environment]::GetEnvironmentVariable('Path', 'User') -split ';') -contains $BinDir) { Say "Your user PATH still lists $BinDir; remove it in System Properties > Environment Variables if you like." }
            return
        }

        Say 'Sema Agent  installer'
        Say ''
        $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        switch ($arch) {
            'AMD64' { $arch = 'x64' }
            'ARM64' { $arch = 'arm64' }
            default { Fail "unsupported CPU architecture: $arch" 'Sema needs 64-bit Windows (x64 or arm64)' }
        }
        if (@('cn', 'global', 'auto') -notcontains $Region) { Fail '-Region must be cn, global or auto' '' }
        if ($Version -notmatch '^[A-Za-z0-9._-]+$') { Fail "not a valid version: $Version" '' }

        # ---- sources. auto rule: the official registry wins unless it is unreachable,
        #      or the mirror serves the same version and answers more than twice as fast ----
        $registry = $env:SEMA_NPM_REGISTRY; $nodeMirror = $env:SEMA_NODE_MIRROR; $resolved = ''; $why = ''
        if ($registry) { if ($Region -eq 'auto') { $Region = 'global' } }
        elseif ($Region -eq 'auto') {
            $g = Probe $RegGlobal; $c = $null
            if (-not $g -or $g.Seconds -gt 1.5) { $c = Probe $RegCn }
            if (-not $g -and -not $c) { Fail "cannot reach $RegGlobal or $RegCn (or neither has $PkgName@$Version)" 'check your network and proxy; set SEMA_NPM_REGISTRY to use an internal mirror' }
            if ($g -and $c -and $g.Version -ne $c.Version) { $c = $null }      # mirror lags behind: ignore it
            $Region = 'global'; if ($g) { $resolved = $g.Version; $why = ' (npmjs {0:N1}s' -f $g.Seconds } else { $why = ' (npmjs unreachable' }
            if (-not $g -or ($c -and $g.Seconds -gt 2 * $c.Seconds)) { $Region = 'cn'; $resolved = $c.Version }
            if ($c) { $why += ', npmmirror {0:N1}s' -f $c.Seconds }
            $why += ')'
        }
        if (-not $registry)   { $registry   = if ($Region -eq 'cn') { $RegCn }  else { $RegGlobal } }
        if (-not $nodeMirror) { $nodeMirror = if ($Region -eq 'cn') { $NodeCn } else { $NodeGlobal } }
        if (-not $resolved) { $p = Probe $registry; if ($p) { $resolved = $p.Version } }
        $target = if ($resolved) { $resolved } else { $Version }

        # ---- which Node.js ----
        $nodeMode = ''; $nodeExe = ''; $nodeVer = ''; $nodeWhy = ''; $sysVer = ''
        $sys = Get-Command node.exe -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sys) { try { $sysVer = [string](& $sys.Path --version) } catch { } }
        if (-not $sysVer) { $nodeWhy = 'no Node.js on this machine' }
        elseif (-not (Test-NodeFits $sysVer)) { $nodeWhy = "system Node $sysVer is outside the supported range" }
        elseif (-not (Get-Command npm.cmd -ErrorAction SilentlyContinue)) { $nodeWhy = 'system Node has no npm' }
        elseif ($nodePref -eq 'managed') { $nodeWhy = 'because of -ManagedNode' }
        else { $nodeMode = 'system'; $nodeExe = $sys.Path; $nodeVer = $sysVer }
        if (-not $nodeMode -and $nodePref -eq 'system') { Fail "$nodeWhy, and -UseSystemNode was given" 'install Node 22.19+ (22.x) or 24+, or drop -UseSystemNode to let the installer bring its own' }
        if (-not $nodeMode -and (Test-Path $Runtime)) {
            foreach ($d in (Get-ChildItem -Path $Runtime -Directory -Filter 'node-v*')) {
                $exe = Join-Path $d.FullName 'node.exe'
                if (-not (Test-Path $exe)) { continue }
                $mv = [string](& $exe --version)
                if ($nodePin -and $mv -ne "v$nodePin") { continue }
                if (Test-NodeFits $mv) { $nodeMode = 'managed'; $nodeExe = $exe; $nodeVer = $mv }
            }
        }
        if (-not $nodeMode) { $nodeMode = 'download' }

        # ---- plan ----
        $have = ''
        $manifest = Join-Path $CliDir 'package.json'
        if (Test-Path $manifest) { try { $have = [string]((Get-Content -Raw -Path $manifest | ConvertFrom-Json).version) } catch { } }
        $nodeLabel = if ($nodePin) { $nodePin } else { "$NodeLine.x" }
        $nodePlan = switch ($nodeMode) {
            'system'  { "system $nodeVer ($nodeExe)" }
            'managed' { "managed $nodeVer already in place ($nodeExe); $nodeWhy" }
            default   { "$nodeWhy; download official Node $nodeLabel into $Runtime, sha256-checked, system untouched" }
        }
        $pkgPlan = if ($have -and $have -eq $target) { "$PkgName@$target is already installed; nothing to download" } elseif ($have) { "upgrade $PkgName $have to $target" } else { "$PkgName@$target" }
        $onPath = Test-OnPath
        $pathPlan = if ($onPath) { "$BinDir is already on PATH" } elseif ($ModifyPath) { "add $BinDir to your user PATH" } else { "$BinDir is not on PATH; you will get the command to add it, nothing is changed" }
        $bash = @($env:CLAUDE_CODE_GIT_BASH_PATH, (Join-Path $env:ProgramFiles 'Git\bin\bash.exe'), (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe')) |
            Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
        $bashPlan = if ($bash) { "found ($bash)" } else { 'not found; Sema runs without it, but its Bash and Monitor tools need it' }
        Say 'Plan'
        Say "  Package    $pkgPlan"
        Say "  Source     $registry$why"
        Say "  Node.js    $nodePlan"
        Say "  Location   $PkgDir"
        Say "  Command    $Launcher"
        Say "  PATH       $pathPlan"
        Say "  Git Bash   $bashPlan"
        Say '  Never      administrator rights, changes to system Node, global npm or execution policy, deleting another sema'
        Say ''

        if ($DryRun) {
            Say 'Would run (-DryRun: none of this was executed):'
            if ($nodeMode -eq 'download') { Say "  download  $nodeMirror/v<x>/node-v<x>-win-$arch.zip  (sha256: SHASUMS256.txt)" }
            if ($have -ne $target) { Say "  npm install -g $PkgName@$target --prefix $PkgDir --registry $registry" }
            Say "  write     $Launcher"
            Say "  verify    $Launcher --version"
            return
        }

        # ---- from here on the disk changes ----
        foreach ($d in @($Root, $BinDir, $PkgDir, $Runtime)) { if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }
        Set-Content -Path $Log -Value "sema installer  $(Get-Date -Format s)  win-$arch  target $PkgName@$target  registry $registry" -Encoding UTF8
        $Tmp = Join-Path ([IO.Path]::GetTempPath()) ('sema-install-' + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $Tmp -Force | Out-Null

        # [1/4] Node.js
        if ($nodeMode -eq 'download') {
            Say "[1/4] Node.js: downloading official Node $nodeLabel (about 35 MB) and verifying ..."
            $nodeExe = Install-ManagedNode
            $nodeVer = [string](& $nodeExe --version)
            Say "      $nodeVer in place, sha256 verified, at $(Split-Path $nodeExe)"
        } else { Step 1 "Node.js: $nodePlan" }
        $nodeDir = Split-Path $nodeExe
        $npm = Join-Path $nodeDir 'npm.cmd'
        if (-not (Test-Path $npm)) { $npm = (Get-Command npm.cmd).Path }

        # [2/4] the package
        if ($have -and $have -eq $target) { Step 2 "Package: $PkgName@$target already installed, skipped" }
        else {
            Say "[2/4] Package: installing $PkgName@$target (a few hundred MB, usually a few minutes) ..."
            $sw = [Diagnostics.Stopwatch]::StartNew()
            $oldPath = $env:Path; $env:Path = "$nodeDir;$env:Path"       # npm.cmd looks for node on PATH
            try { $rc = Invoke-Logged $npm @('install', '-g', "$PkgName@$target", '--prefix', $PkgDir, '--registry', $registry, '--no-fund', '--no-audit', '--no-update-notifier', '--loglevel=error') }
            finally { $env:Path = $oldPath }
            if ($rc -ne 0) { Fail "npm could not install $PkgName@$target" 'usually the network: re-run with -Region cn or -Region global. If a running sema holds the files (EBUSY), close it first. Re-running is safe' }
            Say ('      done ({0:N0}s)' -f $sw.Elapsed.TotalSeconds)
        }
        $entry = Join-Path $CliDir 'sema.js'
        if (-not (Test-Path $entry)) { Fail "entry file missing: $entry" 'run with -Uninstall, then install again' }

        # [3/4] launcher and PATH. The launcher pins the Node.js chosen above and
        # falls back to the node on PATH if that one has gone away.
        $cmd = @(
            '@echo off',
            "rem Sema launcher, written by the Sema installer ($Mark). Re-run the installer to regenerate it.",
            "if not exist `"$nodeExe`" goto fallback",
            "`"$nodeExe`" `"$entry`" %*",
            'exit /b %ERRORLEVEL%',
            ':fallback',
            "node `"$entry`" %*",
            'exit /b %ERRORLEVEL%'
        ) -join "`r`n"
        $oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)   # cmd.exe reads .cmd files in the OEM code page
        [IO.File]::WriteAllText($Launcher, $cmd + "`r`n", $oem)
        $pathDone = ''
        if (-not $onPath -and $ModifyPath) {
            $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
            if (($userPath -split ';') -contains $BinDir) { $pathDone = '; your user PATH already lists it, not added twice' }
            else { [Environment]::SetEnvironmentVariable('Path', ("$BinDir;$userPath").TrimEnd(';'), 'User'); $pathDone = '; added to your user PATH' }
            $env:Path = "$BinDir;$env:Path"                                # this window too
        }
        Step 3 "Command: wrote $Launcher$pathDone"

        # [4/4] verify the copy just installed, by absolute path
        $out = [string](& $Launcher --version)
        if ($LASTEXITCODE -ne 0 -or -not $out) { Write-Log "verify failed: $out"; Fail "$Launcher --version did not run" 'run with -Uninstall, then install again; if it still fails, report it with the log' }
        Step 4 "Verify: $Launcher --version prints $out"
        if ($nodeMode -ne 'system') {                                      # drop managed runtimes no longer used
            Get-ChildItem -Path $Runtime -Directory -Filter 'node-v*' | Where-Object { $_.FullName -ne $nodeDir } | ForEach-Object { Remove-Item $_.FullName -Recurse -Force }
        }

        # ---- success path only ----
        Say ''
        Say "Sema Agent is installed. $out" 'Green'
        if (-not $onPath -and -not $ModifyPath) {
            Say "$BinDir is not on PATH yet. Run this once, then open a new terminal:"
            Say ''
            Say "    [Environment]::SetEnvironmentVariable('Path', '$BinDir;' + [Environment]::GetEnvironmentVariable('Path', 'User'), 'User')"
        } elseif (-not $onPath) { Say 'New terminals will find sema; this window already does.' }
        $others = @(Get-Command sema -All -ErrorAction SilentlyContinue | Where-Object { $_.Path -and ((Split-Path $_.Path).TrimEnd('\') -ne $BinDir.TrimEnd('\')) })
        if ($others.Count -gt 0) {
            Say ''
            Say "Note: there is another sema on PATH: $($others[0].Path)"
            Say "  Whichever folder comes first on PATH wins. Put $BinDir before it, or remove the other copy."
            Say '  This installer will not delete it. If it came from npm: npm uninstall -g @sema-ai/cli (old package) or npm uninstall -g @sema-agent/cli'
        }
        if (-not $bash) {
            Say ''
            Say 'Note: Git for Windows was not found. Sema works without it, but its Bash and Monitor tools need a POSIX shell.'
            Say '  Install it with: winget install --id Git.Git -e    (or set CLAUDE_CODE_GIT_BASH_PATH to your bash.exe)'
        }
        Say ''
        $run = if ($onPath -or $ModifyPath) { 'sema' } else { $Launcher }
        # First-time setup is `sema onboard`; a machine that already has settings goes straight to `sema`.
        $semaHome = if ($env:SEMA_CONFIG_DIR) { $env:SEMA_CONFIG_DIR } else { Join-Path $HOME '.sema' }
        # An empty settings.json does not count, same as `[ -s ]` in install.sh.
        $settings = Join-Path $semaHome 'settings.json'
        $firstTime = -not ((Test-Path -LiteralPath $settings) -and ((Get-Item -LiteralPath $settings -Force).Length -gt 0))
        if ($firstTime) {
            Say "Next: run $run onboard"
            Say '  It connects your model. After that, run sema in your project directory.'
        }
        else {
            Say "Next: run $run in your project directory"
        }

        # Offer to start right away when a person is at the console (skip with -NoOnboard).
        if (-not $NoOnboard -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
            $ask = if ($firstTime) { 'Run sema onboard now? [Y/n]' } else { 'Start sema now? [Y/n]' }
            # Read-Host throws under `powershell -NonInteractive`. The install has already succeeded, so take that as "no".
            try { $ans = Read-Host $ask } catch { $ans = 'n' }
            if ($ans -eq '' -or $ans -match '^(y|yes)$') { if ($firstTime) { & $Launcher onboard } else { & $Launcher } }
            elseif ($firstTime) { Say "OK. Run $run onboard any time, then run sema in your project directory." }
            else { Say "OK. Run $run in your project directory any time." }
        }
    }
    catch {
        $code = 1
        Say ''
        Say "error: $($_.Exception.Message)" 'Red'
        if (Test-Path $Log) {
            Say 'Last 20 lines of the log:'
            Get-Content -Path $Log -Tail 20 | ForEach-Object { Say "    $_" }
            Say "Full log: $Log"
        }
        $hint = $_.Exception.Data['Hint']
        if ($hint) { Say "Next: $hint" }
    }
    finally {
        if ($Tmp -and (Test-Path $Tmp)) { Remove-Item $Tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
    $global:LASTEXITCODE = $code
}

Install-Sema @args
# Report failure to the caller when run as a file. Under `irm | iex` an exit
# would close the user's window, so there we only set $LASTEXITCODE.
if ($PSCommandPath -and $LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

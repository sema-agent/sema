#Requires -Version 5.0
<#
.SYNOPSIS
    Sema Agent installer for Windows (PowerShell 5 or later).

    TESTED ON: Windows 11 Pro, x64, Chinese display language, Windows
    PowerShell 5.1, with and without Git for Windows; also with Chinese letters,
    spaces and & in the install path. Not yet tested: PowerShell 7 and Windows
    on ARM. -DryRun prints the plan and changes nothing.
    This file is ASCII-only English on purpose: Windows PowerShell 5.1 can
    mis-decode non-ASCII text in a script that has no byte order mark.

.DESCRIPTION
    What it does
      1. Finds a Node.js that fits Sema (^22.19.0 || >=24.0.0). If there is
         none, it downloads the official Node.js zip, checks it against the
         sha256 written in this script and unpacks it into
         %LOCALAPPDATA%\Sema\runtime.
      2. Installs the npm package @sema-agent/cli into %LOCALAPPDATA%\Sema\pkg.
         Then it removes the image-library files for other platforms
         (about 215 MB).
      3. Writes the launcher %LOCALAPPDATA%\Sema\bin\sema.cmd, plus a small
         "sema" next to it for Git Bash. A .cmd launcher runs under any
         execution policy, so no policy has to be changed.
      4. Runs that launcher with --version and checks that no dependency is
         missing.

    What it never does
      - No administrator rights. Nothing is written outside
        %LOCALAPPDATA%\Sema, except npm's own download cache and a folder in the
        system temporary directory that is deleted at the end.
      - Does not replace, upgrade or remove your Node.js or global npm packages.
      - Does not change the execution policy.
      - Does not change PATH unless you pass -ModifyPath.
      - Does not delete another sema it finds on PATH; it tells you about it.
      - Sends nothing anywhere. The only traffic is the downloads listed above.

.EXAMPLE
    irm https://sema-agent.com/install.ps1 | iex
.EXAMPLE
    & ([scriptblock]::Create((irm https://sema-agent.com/install.ps1))) -Region cn -DryRun
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall

.NOTES
    Run it with -Help for every switch and environment variable.
    Everything lives in Install-Sema, called on the last lines, so a download
    that is cut off half way runs nothing.
#>

function Install-Sema {
    [CmdletBinding(PositionalBinding = $false)]
    param(
        [switch]$DryRun,
        [string]$Version,
        [string]$Prefix,
        [string]$Region,
        [switch]$UseSystemNode,
        [switch]$ManagedNode,
        [switch]$AllowUnverifiedNode,
        [switch]$KeepAllPlatforms,
        [switch]$ModifyPath,
        [switch]$NoOnboard,
        [switch]$Uninstall,
        [switch]$Help
    )

    # A company policy can put PowerShell in a mode where nearly everything below is forbidden. Say so in plain words.
    if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
        Write-Host "error: PowerShell runs in $($ExecutionContext.SessionState.LanguageMode) mode here (a company policy), so this installer cannot work."
        Write-Host 'Next: install Node.js 24 yourself, then run: npm install -g @sema-agent/cli'
        return
    }
    Set-StrictMode -Off
    $showAll = [bool]$PSBoundParameters['Verbose']
    $VerbosePreference = 'SilentlyContinue'
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'      # progress bars make downloads very slow on 5.1
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

    $PkgName     = '@sema-agent/cli'
    $NodeDefault = '24.24.0'                      # managed Node.js; bump together with $NodeSums
    $NodeSums    = @{                             # sha256 of the official zips, copied from the SHASUMS256.txt of nodejs.org
        'x64'   = '97cde0e6f2bfc44422cdb37ea507ca06f257b8bd70852ee532d44684e46561fc'
        'arm64' = 'e182bd1026a6811c5ef22d8380dcc0bbb78006f752ee911f830f9b418e0da22f'
    }
    $RegGlobal   = 'https://registry.npmjs.org'
    $RegCn       = 'https://registry.npmmirror.com'
    $NodeGlobal  = 'https://nodejs.org/dist'
    $NodeCn      = 'https://npmmirror.com/mirrors/node'
    $ScriptUrl   = 'https://sema-agent.com/install.ps1'
    $Mark        = 'sema-installer'               # tags the files this script writes
    # Prints "<platform>-<arch>", then one line for every required dependency that is missing from the package folder.
    $CheckJs     = @'
const fs=require('fs'),path=require('path'),d=process.argv[1],out=[process.platform+'-'+process.arch],has=(f)=>fs.existsSync(path.join(d,f));if(!has('sema.js'))out.push('sema.js');if(has('npm-shrinkwrap.json'))for(const [k,v] of Object.entries(JSON.parse(fs.readFileSync(path.join(d,'npm-shrinkwrap.json'),'utf8')).packages||{}))if(k&&!v.optional&&!v.peer&&!v.dev&&!has(k+'/package.json'))out.push(k);console.log(out.join('\n'))
'@

    # Arguments: package folder, holding folder. The package ships the image library (sharp) for every platform. Move
    # the other platforms' folders to the holding folder, load the library, then delete them; if it does not load, put
    # them all back. Only names on the list below are touched. Prints "freed <MB>" and the folders, or "kept <reason>".
    $TrimJs      = @'
const fs=require('fs'),path=require('path'),cli=process.argv[1],hold=process.argv[2],img=path.join(cli,'node_modules','@img');
const stop=(why)=>{console.log('kept '+why);process.exit(0)},at=(p)=>require('module').createRequire(p);
let os=process.platform,main='';
if(os==='linux'){process.report.excludeNetwork=true;const r=process.report.getReport();if(!r.header.glibcVersionRuntime){if((r.sharedObjects||[]).some((f)=>f.includes('libc.musl-')||f.includes('ld-musl-')))os='linuxmusl';else stop('cannot tell glibc from musl')}}
const mine=os+'-'+process.arch;
for(const from of [cli,path.join(cli,'node_modules','@sema-agent','server')])try{main=main||at(path.join(from,'package.json')).resolve('sharp')}catch{}
if(!cli||!hold||!main)stop('no image library');
if(!fs.existsSync(path.join(img,'sharp-'+mine)))stop('no image library build for '+mine);
const known=/sharp-(?:libvips-)?((?:darwin|linux|linuxmusl|win32|freebsd)-(?:arm64|x64|arm|ia32|ppc64|s390x|riscv64))/,moved=[];
const size=(p)=>fs.readdirSync(p,{withFileTypes:true}).reduce((n,e)=>n+(e.isDirectory()?size(path.join(p,e.name)):fs.lstatSync(path.join(p,e.name)).size),0);
const back=(why)=>{for(const n of moved)try{fs.renameSync(path.join(hold,n),path.join(img,n))}catch(e){why+='; could not put back '+n+': '+e.message}stop(why)};
let bytes=0;
try{
fs.rmSync(hold,{recursive:true,force:true});fs.mkdirSync(hold);
for(const e of fs.readdirSync(img,{withFileTypes:true})){const m=known.exec(e.name);if(!e.isDirectory()||!m||m[0]!==e.name||m[1]===mine)continue;const n=size(path.join(img,e.name));fs.renameSync(path.join(img,e.name),path.join(hold,e.name));moved.push(e.name);bytes+=n}
}catch(e){back(e.message)}
const t=require('child_process').spawnSync(process.execPath,['-e','require(process.argv[1])',main],{encoding:'utf8',timeout:60000});
if(t.status!==0)back('the image library did not load without them: '+(String(t.stderr||t.error).split('\n').find((l)=>l.includes('Error'))||'no reason given'));
try{fs.rmSync(hold,{recursive:true,force:true,maxRetries:5,retryDelay:300})}catch{}
console.log(['freed '+Math.round(bytes/1e6)].concat(moved).join('\n'));
'@

    # ------------------------------------------------------------ output ----
    $useColor = -not $env:NO_COLOR
    $live = ($Host.Name -eq 'ConsoleHost') -and -not [Console]::IsOutputRedirected
    $beat = @{ Watch = $null; Next = 0; Dots = ''; Every = $(if ($live) { 10 } else { 30 }) }
    $LogPath = $null; $Log = $null                # $Log is set once this run writes to it

    function Say([string]$Text, [string]$Color) {
        if ($Color -and $useColor) { Write-Host $Text -ForegroundColor $Color } else { Write-Host $Text }
    }
    function Step([int]$N, [string]$Text) { Say "[$N/4] $Text" }
    function Fail([string]$Message, [string]$Hint) {
        $e = New-Object System.Exception $Message
        $e.Data['Hint'] = $Hint
        throw $e
    }
    function Write-Log([string]$Text) { if ($Log) { Add-Content -LiteralPath $Log -Value $Text -Encoding UTF8 } }

    # Show that a slow step is alive. In a console one line grows a dot and shows the
    # elapsed time every 10 seconds; in a pipe or a log it is a new line every 30 seconds.
    function Start-Beat { $beat.Watch = [Diagnostics.Stopwatch]::StartNew(); $beat.Next = $beat.Every; $beat.Dots = '' }
    function Step-Beat {
        $n = [int]$beat.Watch.Elapsed.TotalSeconds
        if ($showAll -or $n -lt $beat.Next) { return }
        $beat.Next += $beat.Every
        if (-not $live) { Say "      still working, ${n}s"; return }
        $beat.Dots = if ($beat.Dots.Length -ge 40) { '.' } else { $beat.Dots + '.' }
        Write-Host -NoNewline ("`r      {0,-40} {1}s" -f $beat.Dots, $n)
    }
    function Stop-Beat {
        if ($beat.Dots) { Write-Host -NoNewline ("`r" + (' ' * 60) + "`r") }
        $beat.Dots = ''
    }

    function Show-Help {
        Say 'Sema Agent installer (Windows). Installs into %LOCALAPPDATA%\Sema, no administrator rights, leaves your Node alone.'
        Say ''
        Say "Usage: irm $ScriptUrl | iex"
        Say "   or: & ([scriptblock]::Create((irm $ScriptUrl))) [switches]"
        Say '   or: powershell -ExecutionPolicy Bypass -File install.ps1 [switches]'
        Say ''
        Say '  -DryRun               print the plan only; no disk writes, no downloads'
        Say '  -Version <x>          install this version (default: latest)'
        Say '  -Prefix <dir>         where the npm package goes (default: %LOCALAPPDATA%\Sema\pkg)'
        Say '  -Region cn|global|auto   download source; auto asks npm first and uses'
        Say '                        npmmirror when npm is slow or unreachable; if the install'
        Say '                        fails it tries the other source once (default)'
        Say '  -UseSystemNode        only use the Node.js already on this machine, or stop. A Node.js'
        Say '                        from a version manager (fnm, Volta, mise, asdf, nvm-windows)'
        Say '                        does not count: with this switch the installer stops, without'
        Say '                        it the installer brings its own Node.js'
        Say '  -ManagedNode          always use Sema''s own Node.js (in %LOCALAPPDATA%\Sema\runtime)'
        Say '  -AllowUnverifiedNode  with SEMA_NODE_VERSION set to another version and'
        Say '                        nodejs.org unreachable, accept the mirror''s own checksum'
        Say '  -ModifyPath           add the launcher folder to your user PATH (default: only tell you)'
        Say '  -KeepAllPlatforms     keep the image library''s files for other platforms'
        Say '                        (default: remove them, about 215 MB)'
        Say '  -NoOnboard            do not offer to start sema when the install is done'
        Say '  -Uninstall            remove the program; settings and sessions in %USERPROFILE%\.sema stay'
        Say '  -Verbose              also show npm''s output on screen'
        Say '  -Help                 show this help'
        Say ''
        Say 'Environment: SEMA_VERSION SEMA_PREFIX SEMA_REGION'
        Say '  SEMA_NODE=auto|system|managed (default auto: the system Node.js if it fits, else Sema''s own)'
        Say '  SEMA_NPM_REGISTRY SEMA_NODE_MIRROR SEMA_NODE_VERSION SEMA_INSTALL_ROOT'
        Say '  SEMA_BIN_DIR SEMA_DRY_RUN=1 SEMA_VERBOSE=1 SEMA_NO_ONBOARD=1'
        Say '  SEMA_MODIFY_PATH=1 SEMA_ALLOW_UNVERIFIED_NODE=1 SEMA_KEEP_ALL_PLATFORMS=1 NO_COLOR'
        Say '  On/off values: 1, true, yes or on (off: 0, false, no or off)'
        Say '  SEMA_LANG is not read here: this script prints English only'
    }

    # ----------------------------------------------------------- helpers ----
    function Test-Flag([string]$Name) {
        $v = [Environment]::GetEnvironmentVariable($Name)
        if ($v -match '^(1|true|yes|on)$') { return $true }
        if (-not $v -or $v -match '^(0|false|no|off)$') { return $false }
        Fail "$Name must be 1, true, yes or on, or 0, false, no or off; got: $v" ''
    }
    # Absolute form of a path the user typed: handles ~, relative paths and a trailing backslash.
    function Get-FullDir([string]$P) { return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($P).TrimEnd('\') }
    function Test-Under([string]$P, [string]$Dir) { return $P.StartsWith($Dir.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase) }
    function Test-Ours([string]$P) {
        return (Test-Path -LiteralPath $P -PathType Leaf) -and (@(Get-Content -LiteralPath $P -TotalCount 3 -ErrorAction SilentlyContinue) -match $Mark).Count -gt 0
    }
    # Output of a program as one string; '' when it does not run. Its error text is dropped, not thrown.
    function Get-Output([string]$Exe, [string[]]$Arguments) {
        $ErrorActionPreference = 'Continue'
        try { return ((& $Exe @Arguments 2>$null) -join "`n").Trim() } catch { return '' }
    }
    # Delete a folder. Antivirus often holds fresh files for a moment, so try a few times.
    function Remove-Tree([string]$P) {
        for ($i = 1; Test-Path -LiteralPath $P; $i++) {
            try { Remove-Item -LiteralPath $P -Recurse -Force -ErrorAction Stop }
            catch { if ($i -ge 4) { throw }; Start-Sleep -Milliseconds 700 }
        }
    }

    # The user PATH as stored, with %VAR% entries left as they are. SEMA_PATH_KEY exists only so that
    # tests can point these two functions at another registry key.
    $pathKey = if ($env:SEMA_PATH_KEY) { $env:SEMA_PATH_KEY } else { 'Environment' }
    function Test-UserPath([string]$Dir) {
        $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($pathKey)
        if (-not $k) { return $false }
        try { $raw = [string]$k.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) } finally { $k.Close() }
        foreach ($x in ($raw -split ';')) { if ([Environment]::ExpandEnvironmentVariables($x).Trim('"', ' ').TrimEnd('\') -eq $Dir) { return $true } }
        return $false
    }
    # Put $Dir in front. The other entries and the value type stay exactly as they were:
    # [Environment]::SetEnvironmentVariable would replace every %VAR% by its value of today.
    function Add-UserPath([string]$Dir) {
        $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($pathKey)
        try {
            $raw = [string]$k.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            $kind = if ($raw) { $k.GetValueKind('Path') } else { [Microsoft.Win32.RegistryValueKind]::ExpandString }
            $k.SetValue('Path', "$Dir;$raw".TrimEnd(';'), $kind)
        } finally { $k.Close() }
        # Deleting a variable that does not exist changes nothing, but makes Windows tell open programs to re-read PATH.
        if ($pathKey -eq 'Environment') { [Environment]::SetEnvironmentVariable('SEMA_PATH_REFRESH', $null, 'User') }
    }

    # ----------------------------------------------------------- network ----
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
    # Download to a file. Gives up when the connection or the transfer stalls for 30 seconds.
    function Get-File([string]$Url, [string]$OutFile) {
        $req = [Net.WebRequest]::Create($Url)
        $req.Timeout = 30000; $req.ReadWriteTimeout = 30000
        if ($req.Proxy -and -not $req.Proxy.Credentials) { $req.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials }
        $res = $req.GetResponse()
        try {
            $in = $res.GetResponseStream(); $to = [IO.File]::Create($OutFile); $sum = 0L
            try {
                $buf = New-Object byte[] 262144
                while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { $to.Write($buf, 0, $n); $sum += $n; Step-Beat }
            } finally { $to.Dispose(); $in.Dispose() }
            if ($res.ContentLength -gt 0 -and $sum -ne $res.ContentLength) { throw "got $sum of $($res.ContentLength) bytes" }
        } finally { $res.Close() }
    }

    # ----------------------------------------------------------- Node.js ----
    # True when a version like v22.19.0 satisfies ^22.19.0 || >=24.0.0.
    function Test-NodeFits([string]$V) {
        if ($V -notmatch '^v?(\d+)\.(\d+)\.') { return $false }
        $maj = [int]$Matches[1]; $min = [int]$Matches[2]
        return (($maj -ge 24) -or ($maj -eq 22 -and $min -ge 19))
    }

    # Download, verify and unpack the official Node.js zip. Returns the path of node.exe.
    # The default version and its sha256 are fixed in this script, so it does not matter which
    # source delivers the file. For any other SEMA_NODE_VERSION only the checksum list of nodejs.org
    # counts; without it the user has to accept the mirror's own list with -AllowUnverifiedNode.
    function Install-ManagedNode {
        $name = "node-v$nodeWant-win-$arch"; $file = "$name.zip"; $want = $null
        if ($nodeWant -eq $NodeDefault) { $want = $NodeSums[$arch] }
        else {
            $sums = $null
            try { $sums = [string](Invoke-RestMethod -Uri "$NodeGlobal/v$nodeWant/SHASUMS256.txt" -TimeoutSec 20 -UseBasicParsing) } catch { Write-Log "checksums: $NodeGlobal : $($_.Exception.Message)" }
            if (-not $sums) {
                if (-not $AllowUnverifiedNode) {
                    Fail "could not get the checksums of Node v$nodeWant from nodejs.org, so this download cannot be verified independently" "unset SEMA_NODE_VERSION to use $NodeDefault, whose checksum is in this script; or accept the mirror's own checksum with -AllowUnverifiedNode"
                }
                $nodeNote.Text = 'NOT verified independently: the checksum came from the same mirror'
                try { $sums = [string](Invoke-RestMethod -Uri "$nodeMirror/v$nodeWant/SHASUMS256.txt" -TimeoutSec 20 -UseBasicParsing) } catch { Write-Log "checksums: $nodeMirror : $($_.Exception.Message)" }
            }
            foreach ($l in ("$sums" -split "`n")) {
                $p = $l.Trim() -split '\s+'
                if ($p.Count -eq 2 -and $p[1] -eq $file) { $want = $p[0].ToLower() }
            }
        }
        if ($want -notmatch '^[0-9a-f]{64}$') { Fail "no checksum found for $file" 'check SEMA_NODE_VERSION or switch source with -Region' }

        # The other public source is tried as well, unless the user named one with SEMA_NODE_MIRROR.
        $sources = @($nodeMirror)
        if (-not $env:SEMA_NODE_MIRROR) { $sources += $(if ($nodeMirror -eq $NodeCn) { $NodeGlobal } else { $NodeCn }) }
        $zip = Join-Path $Tmp $file; $ok = $false
        Start-Beat
        foreach ($src in $sources) {
            Write-Log "zip: $src/v$nodeWant/$file"
            try { Get-File "$src/v$nodeWant/$file" $zip; $ok = $true; break } catch { Write-Log "failed: $($_.Exception.Message)" }
        }
        if (-not $ok) { Fail "could not download Node.js (tried $($sources -join ' and '))" 'check your network and proxy and re-run, or install Node yourself and pass -UseSystemNode' }

        # .NET instead of Get-FileHash and Expand-Archive: no script module to load, and errors stop us.
        $fs = [IO.File]::OpenRead($zip); $sha = [Security.Cryptography.SHA256]::Create()
        try { $got = ([BitConverter]::ToString($sha.ComputeHash($fs)) -replace '-', '').ToLower() } finally { $fs.Dispose(); $sha.Dispose() }
        Write-Log "sha256 expected $want"; Write-Log "sha256 actual   $got"
        if ($got -ne $want) { Fail "sha256 mismatch for $file; the download was discarded" 're-run; if it fails again switch source (-Region cn or -Region global) or check for a proxy that rewrites downloads' }
        $dest = Join-Path $Runtime "node-v$nodeWant"; $unpack = Join-Path $Runtime '.unpack'
        Remove-Tree $unpack; Remove-Tree $dest
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $unpack)
        for ($i = 1; ; $i++) {                                             # same antivirus story as in Remove-Tree
            try { Move-Item -LiteralPath (Join-Path $unpack $name) -Destination $dest -ErrorAction Stop; break }
            catch { if ($i -ge 5) { throw }; Start-Sleep -Seconds 1 }
        }
        Remove-Item -LiteralPath $unpack -Recurse -Force -ErrorAction SilentlyContinue
        Stop-Beat
        $exe = Join-Path $dest 'node.exe'
        if (-not (Test-NodeFits (Get-Output $exe @('--version')))) { Remove-Tree $dest; Fail "the unpacked Node.js does not run (win-$arch)" 'Node 24 needs Windows 10, Windows Server 2016 or later; on older systems install Node 22.19+ yourself and pass -UseSystemNode' }
        return $exe
    }

    # ----------------------------------------------------------- package ----
    # Returns @{Platform; Missing}: required dependencies that are not in the package folder.
    function Test-Package {
        $o = @((Get-Output $nodeExe @('-e', $CheckJs, $CliDir)) -split "`r?`n" | Where-Object { $_ })
        if ($o.Count -eq 0) { return @{ Platform = '?'; Missing = 'package.json' } }
        return @{ Platform = $o[0]; Missing = (($o | Select-Object -Skip 1 -First 3) -join ' ') }
    }
    function Get-MarkText { return "$target`n$($pkg.Platform)`n$PkgDir`n" }
    function Test-Mark { return (Test-Path -LiteralPath $MarkFile) -and ([IO.File]::ReadAllText($MarkFile) -eq (Get-MarkText)) }

    # One npm attempt. npm runs in the background; this loop copies its output to the log and shows a sign of life.
    # node.exe runs npm-cli.js directly: npm.cmd would have cmd.exe parse the arguments a second time.
    # Returns @{Code; Lines}.
    function Invoke-Npm([string]$Registry) {
        $argv = @($npmJs, 'install', '-g', "$PkgName@$target", '--prefix', $PkgDir, '--registry', $Registry, '--include=optional',
                  '--no-fund', '--no-audit', '--no-update-notifier', "--loglevel=$(if ($showAll) { 'http' } else { 'warn' })")
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $nodeExe
        $psi.Arguments = ($argv | ForEach-Object { if ($_ -match '[^\w@./:=\\-]') { '"' + $_ + '"' } else { $_ } }) -join ' '      # a Windows path cannot hold a quote
        $psi.UseShellExecute = $false
        $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
        Write-Log ('$ ' + $psi.FileName + ' ' + $psi.Arguments)
        $lines = New-Object Collections.Generic.List[string]
        Start-Beat
        $p = [Diagnostics.Process]::Start($psi)
        try {
            $p.StandardInput.Close()
            $readers = @($p.StandardOutput, $p.StandardError)
            $tasks = @($readers[0].ReadLineAsync(), $readers[1].ReadLineAsync())
            while ($tasks[0] -or $tasks[1]) {
                $idle = $true
                foreach ($i in 0, 1) {
                    if (-not $tasks[$i] -or -not $tasks[$i].IsCompleted) { continue }
                    $line = $tasks[$i].Result
                    if ($null -eq $line) { $tasks[$i] = $null; continue }
                    $idle = $false; $lines.Add($line); Write-Log $line
                    if ($showAll) { Say "    $line" }
                    $tasks[$i] = $readers[$i].ReadLineAsync()
                }
                if ($idle) { Start-Sleep -Milliseconds 200; Step-Beat }
            }
            $p.WaitForExit()
            return @{ Code = $p.ExitCode; Lines = ($lines -join "`n") }
        }
        finally {
            Stop-Beat
            if (-not $p.HasExited) { try { $p.Kill() } catch { } }         # Ctrl+C
            $p.Dispose()
        }
    }

    # What went wrong, from npm's output. Returns @{Cause; Hint; OtherSource}; OtherSource means another registry may help.
    function Get-NpmCause([string]$Text) {
        $net = 'code (E[A-Z]*(CONN|TIMEDOUT|NOTFOUND|AGAIN|SOCKET|PROXY)|E407|ERR_SOCKET|E5\d\d)|tunneling|network'
        if ($Text -match 'ENOSPC|no space left') { return @{ Cause = 'the disk is full'; Hint = 'free some space and re-run'; OtherSource = $false } }
        if ($Text -match 'code (EBUSY|EPERM|EACCES|ENOTEMPTY|ETXTBSY)') {
            return @{ Cause = 'a file is in use or may not be written'; Hint = 'close every running sema (also in other windows) and re-run; if that fails, look at the "path" line in the log: antivirus may hold the file, or it may belong to another user'; OtherSource = $false }
        }
        if ($Text -match 'SELF_SIGNED|UNABLE_TO_VERIFY|UNABLE_TO_GET_ISSUER|CERT_|ERR_TLS|certificate') {
            return @{ Cause = 'the TLS certificate is not trusted'; Hint = 'a company proxy probably re-signs TLS: set NODE_EXTRA_CA_CERTS to its CA file and re-run'; OtherSource = $true }
        }
        if ($Text -match 'code (E401|E403|ENEEDAUTH)') {
            return @{ Cause = 'the source refused access (401 or 403)'; Hint = 'check the login token for this source in %USERPROFILE%\.npmrc and remove it if it has expired'; OtherSource = $true }
        }
        if ($Text -match 'code (ETARGET|E404)|notarget') {
            return @{ Cause = 'this source does not have the version'; Hint = 'check the version number, and %USERPROFILE%\.npmrc for "before" or "min-release-age"'; OtherSource = $true }
        }
        if ($npmProxy -and $Text -match $net) {
            return @{ Cause = 'the connection through your proxy failed'; Hint = 'check that the proxy (HTTPS_PROXY or the Windows proxy setting) is up, or turn it off if you do not need one'; OtherSource = $true }
        }
        if ($Text -match $net) { return @{ Cause = 'the network connection failed'; Hint = 'check your network and re-run; if you can only get out through a proxy, set HTTPS_PROXY'; OtherSource = $true } }
        return @{ Cause = 'see the log for the reason'; Hint = 're-run with -Verbose to watch it; re-running is safe'; OtherSource = $true }
    }

    # Stop when a drive is too small. Measured: package 500 MB (before the clean-up), Node.js 100 MB plus a 35 MB zip,
    # npm cache 180 MB. An update keeps the old copy until the new one is in. Some room is added.
    function Test-Space {
        $need = switch ($state) { 'ok' { 50 } 'new' { 700 } default { 1250 } }
        if ($nodeMode -eq 'download') { $need += 200 }
        $cache = $env:npm_config_cache; $npmrc = if ($env:USERPROFILE) { Join-Path $env:USERPROFILE '.npmrc' }
        if (-not $cache -and $npmrc -and (Test-Path -LiteralPath $npmrc)) { foreach ($l in (Get-Content -LiteralPath $npmrc)) { if ($l -match '^\s*cache\s*=\s*(.+?)\s*$') { $cache = $Matches[1] } } }
        if (-not $cache) { $cache = $env:LOCALAPPDATA }
        $onRoot = [IO.Path]::GetPathRoot($Root); $onCache = $onRoot
        try { if ($cache) { $onCache = [IO.Path]::GetPathRoot((Get-FullDir $cache) + '\') } } catch { }
        $list = @(@{ Drive = $onRoot; MB = $need; What = 'Sema'; Var = 'SEMA_INSTALL_ROOT' })
        if ($state -ne 'ok') {
            if ($onCache -eq $onRoot) { $list[0].MB += 250 } else { $list += @{ Drive = $onCache; MB = 250; What = 'the npm cache'; Var = 'npm_config_cache' } }
        }
        foreach ($x in $list) {
            try { $free = [long]((New-Object IO.DriveInfo $x.Drive).AvailableFreeSpace / 1MB) } catch { continue }      # a network share has no drive letter
            if ($free -lt $x.MB) { Fail "not enough disk space on $($x.Drive) for $($x.What): about $($x.MB) MB needed, $free MB free, $($x.MB - $free) MB short" "free some space and re-run, or point $($x.Var) to another drive" }
        }
    }

    # ---------------------------------------------------------- launcher ----
    # A path as the launchers write it. Inside the install root: relative to the launcher, so no user name ends up
    # in the file and the console code page does not matter. Elsewhere: the full path, which then has to be plain ASCII.
    function Get-LauncherPath([string]$P) {
        if ($BinDir -eq (Join-Path $Root 'bin') -and (Test-Under $P $Root)) { return @{ Relative = $true; Path = '..' + $P.Substring($Root.Length) } }
        return @{ Relative = $false; Path = $P }
    }
    function Test-Writable([string]$P) { return (Get-LauncherPath $P).Path -notmatch '[^\x20-\x7E]|%' }
    function Write-Launchers {
        $n = Get-LauncherPath $nodeExe; $e = Get-LauncherPath $entry
        $toCmd = { param($x) if ($x.Relative) { '%sema_dir%' + $x.Path } else { $x.Path } }
        $toSh  = { param($x) if ($x.Relative) { '"$sema_dir"''/' + $x.Path.Replace('\', '/').Replace("'", "'\''") + "'" } else { "'" + $x.Path.Replace("'", "'\''") + "'" } }
        # "call :find_dir" is needed: when sema is typed in quotes, %~dp0 is wrong in the main part of the file.
        $cmd = @(
            '@echo off',
            "rem Sema launcher, written by the Sema installer ($Mark). Re-run the installer to regenerate it.",
            'setlocal disabledelayedexpansion',
            'call :find_dir',
            "set `"sema_node=$(& $toCmd $n)`"",
            'if not exist "%sema_node%" set "sema_node=node.exe"',
            "`"%sema_node%`" `"$(& $toCmd $e)`" %*",
            'exit /b %ERRORLEVEL%',
            ':find_dir',
            'set "sema_dir=%~dp0"',
            'exit /b 0'
        ) -join "`r`n"
        [IO.File]::WriteAllText($Launcher, $cmd + "`r`n", [Text.Encoding]::ASCII)
        # Git Bash does not find sema.cmd when you type sema. WSL sees this folder too, and must not use this copy.
        $sh = @(
            '#!/bin/sh',
            "# Sema launcher for Git Bash, written by the Sema installer ($Mark). Re-run the installer to regenerate it.",
            'if ! command -v cygpath >/dev/null 2>&1; then',
            '    echo "sema: this is the Windows copy. Inside WSL, install Sema with: curl -fsSL https://sema-agent.com/install.sh | sh" >&2; exit 127',
            'fi',
            'sema_dir=$(CDPATH="" cd -- "$(dirname "$0")" && pwd) || exit 127',
            "sema_node=$(& $toSh $n)",
            'if [ ! -f "$sema_node" ]; then sema_node=node; fi',
            "exec `"`$sema_node`" `"`$(cygpath -w $(& $toSh $e))`" `"`$@`""
        ) -join "`n"
        [IO.File]::WriteAllText($ShLauncher, $sh + "`n", [Text.Encoding]::ASCII)
    }

    # ---------------------------------------------------------- Git Bash ----
    # Returns @{Path; Seen}. Seen: sema looks there by itself. Otherwise it has to be told where bash.exe is.
    function Find-GitBash {
        $seen = @($env:CLAUDE_CODE_GIT_BASH_PATH)
        foreach ($b in @($env:ProgramW6432, $env:ProgramFiles, ${env:ProgramFiles(x86)})) { if ($b) { $seen += Join-Path $b 'Git\bin\bash.exe' } }
        $seen += @(Get-Command bash.exe -All -ErrorAction SilentlyContinue | ForEach-Object { $_.Path } | Where-Object { $_ -notmatch '\\(system32|windowsapps)\\bash\.exe$' })
        $gits = @(Get-Command git.exe -All -ErrorAction SilentlyContinue | ForEach-Object { $_.Path } | Where-Object { $_ })
        foreach ($g in $gits) { $up = Split-Path (Split-Path $g); if ($up) { $seen += Join-Path $up 'bin\bash.exe' } }
        foreach ($p in $seen) { if ($p -and (Test-Path -LiteralPath $p -PathType Leaf)) { return @{ Path = $p; Seen = $true } } }

        $more = @()
        foreach ($g in $gits) { $up = Split-Path (Split-Path (Split-Path $g)); if ($up) { $more += Join-Path $up 'bin\bash.exe' } }      # ...\mingw64\bin\git.exe
        if ($env:LOCALAPPDATA) { $more += Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe' }
        foreach ($s in @($env:SCOOP, $env:SCOOP_GLOBAL, $(if ($env:USERPROFILE) { Join-Path $env:USERPROFILE 'scoop' }), $(if ($env:ProgramData) { Join-Path $env:ProgramData 'scoop' }))) {
            if ($s) { $more += Join-Path $s 'apps\git\current\bin\bash.exe' }
        }
        foreach ($hive in 'LocalMachine', 'CurrentUser') {                 # where the Git installer notes a custom folder
            foreach ($view in 'Registry64', 'Registry32') {
                try {
                    $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, $view).OpenSubKey('SOFTWARE\GitForWindows')
                    if ($k) { $more += Join-Path ([string]$k.GetValue('InstallPath')) 'bin\bash.exe'; $k.Close() }
                } catch { }
            }
        }
        foreach ($p in $more) { if (Test-Path -LiteralPath $p -PathType Leaf) { return @{ Path = $p; Seen = $false } } }
        return $null
    }

    # -------------------------------------------------------------- main ----
    $code = 1; $Tmp = $null; $oldProxy = $null; $proxySet = $false; $freed = ''; $nodeNote = @{ Text = 'sha256 verified' }
    try {
        if ($Help) { Show-Help; $code = 0; return }

        # ---- settings: switches first, then environment, then defaults ----
        if ($PSBoundParameters.ContainsKey('Prefix') -and -not $Prefix) { Fail '-Prefix needs a value' '' }
        if (-not $Version) { $Version = if ($env:SEMA_VERSION) { $env:SEMA_VERSION } else { 'latest' } }
        if (-not $Region)  { $Region  = if ($env:SEMA_REGION)  { $env:SEMA_REGION }  else { 'auto' } }
        if (-not $Prefix)  { $Prefix  = $env:SEMA_PREFIX }
        if (Test-Flag 'SEMA_DRY_RUN')               { $DryRun = $true }
        if (Test-Flag 'SEMA_VERBOSE')               { $showAll = $true }
        if (Test-Flag 'SEMA_NO_ONBOARD')            { $NoOnboard = $true }
        if (Test-Flag 'SEMA_MODIFY_PATH')           { $ModifyPath = $true }
        if (Test-Flag 'SEMA_ALLOW_UNVERIFIED_NODE') { $AllowUnverifiedNode = $true }
        if (Test-Flag 'SEMA_KEEP_ALL_PLATFORMS')    { $KeepAllPlatforms = $true }
        $nodePref = if ($UseSystemNode) { 'system' } elseif ($ManagedNode) { 'managed' } elseif ($env:SEMA_NODE) { $env:SEMA_NODE } else { 'auto' }
        $nodeWant = if ($env:SEMA_NODE_VERSION) { $env:SEMA_NODE_VERSION -replace '^v', '' } else { $NodeDefault }
        if (@('cn', 'global', 'auto') -notcontains $Region) { Fail '-Region must be cn, global or auto' '' }
        if ($Version -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') { Fail "not a valid version: $Version" '' }
        if (@('auto', 'system', 'managed') -notcontains $nodePref) { Fail 'SEMA_NODE must be auto, system or managed' '' }
        if ($nodeWant -notmatch '^\d+\.\d+\.\d+$') { Fail "not a valid SEMA_NODE_VERSION: $nodeWant" 'use a full version such as 24.24.0' }
        if (-not (Test-NodeFits $nodeWant)) { Fail "Sema does not support Node $nodeWant; it needs 22.19+ (22.x) or 24+" '' }

        if (-not $env:SEMA_INSTALL_ROOT -and -not $env:LOCALAPPDATA) { Fail 'LOCALAPPDATA is not set, so there is no default place to install to' 'set SEMA_INSTALL_ROOT to a folder' }
        $Root       = Get-FullDir $(if ($env:SEMA_INSTALL_ROOT) { $env:SEMA_INSTALL_ROOT } else { Join-Path $env:LOCALAPPDATA 'Sema' })
        $ownPkg     = Join-Path $Root 'pkg'
        $PkgDir     = if ($Prefix) { Get-FullDir $Prefix } else { $ownPkg }
        $BinDir     = if ($env:SEMA_BIN_DIR) { Get-FullDir $env:SEMA_BIN_DIR } else { Join-Path $Root 'bin' }
        $Runtime    = Join-Path $Root 'runtime'
        $CliDir     = Join-Path $PkgDir 'node_modules\@sema-agent\cli'
        $entry      = Join-Path $CliDir 'sema.js'
        $Launcher   = Join-Path $BinDir 'sema.cmd'
        $ShLauncher = Join-Path $BinDir 'sema'
        $MarkFile   = Join-Path $Root '.installed'     # written when npm succeeded: version, platform, package folder
        $Hold       = Join-Path $Root '.other-platforms'
        $LogPath    = Join-Path $Root 'install.log'

        # ---- uninstall: program files only ----
        if ($Uninstall) {
            $noted = ''
            if (Test-Path -LiteralPath $MarkFile) { $noted = [string](([IO.File]::ReadAllText($MarkFile) -split "`n")[2]) }
            if (-not $Prefix -and $noted) { $PkgDir = $noted; $CliDir = Join-Path $PkgDir 'node_modules\@sema-agent\cli' }
            Say 'Uninstalling Sema Agent (program files only)'
            # A prefix shared with other npm packages is not ours to clean up.
            if ($PkgDir -ne $ownPkg -and $PkgDir -ne $noted -and (Test-Path -LiteralPath $CliDir)) {
                Fail "$PkgName in $PkgDir was not installed by this script; nothing was removed" "to remove it: npm uninstall -g $PkgName --prefix `"$PkgDir`""
            }
            $targets = @($CliDir)
            foreach ($f in 'sema', 'sema.cmd', 'sema.ps1') {
                $q = Join-Path $PkgDir $f
                if ((Test-Path -LiteralPath $q) -and (Select-String -LiteralPath $q -Pattern '@sema-agent[\\/]cli' -Quiet)) { $targets += $q }
            }
            if ($PkgDir -eq $ownPkg) { $targets += Join-Path $PkgDir 'node_modules\.package-lock.json' }
            foreach ($f in $Launcher, $ShLauncher) { if (Test-Ours $f) { $targets += $f } }
            if (Test-Path -LiteralPath $Runtime) { $targets += @(Get-ChildItem -LiteralPath $Runtime -Directory -Force | Where-Object { $_.Name -like 'node-v*' -or $_.Name -eq '.unpack' } | ForEach-Object { $_.FullName }) }
            $targets += @($Hold, $MarkFile, $LogPath)
            $n = 0
            foreach ($p in $targets) {
                if (-not (Test-Path -LiteralPath $p)) { continue }
                $n++
                if ($DryRun) { Say "  would remove $p"; continue }
                try { Remove-Tree $p } catch { Fail "cannot remove $p : $($_.Exception.Message)" 'close every running sema and run this again' }
                Say "  removed $p"
            }
            if (-not $DryRun) {                                            # drop the folders this left empty
                foreach ($d in (Join-Path $PkgDir 'node_modules\@sema-agent'), (Join-Path $PkgDir 'node_modules'), $ownPkg, $Runtime, $BinDir, $Root) {
                    if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force | Select-Object -First 1)) { Remove-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue }
                }
            }
            if ($n -eq 0) { Say '  Nothing installed was found.' }
            $data = if ($env:SEMA_CONFIG_DIR) { $env:SEMA_CONFIG_DIR } else { Join-Path $HOME '.sema' }
            Say "Kept: settings, credentials and sessions in $data. Delete that folder yourself if you no longer want them."
            if (Test-UserPath $BinDir) { Say "Your user PATH still lists $BinDir; remove it in System Properties > Environment Variables if you like." }
            $code = 0; return
        }

        Say 'Sema Agent  installer'
        Say ''
        $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        switch ($arch) {
            'AMD64' { $arch = 'x64' }
            'ARM64' { $arch = 'arm64' }
            default { Fail "unsupported CPU architecture: $arch" 'Sema needs 64-bit Windows (x64 or arm64)' }
        }
        if ($BinDir -eq $PkgDir) { Fail "$BinDir is where npm puts its commands, so the launcher cannot go there too" 'choose another -Prefix or SEMA_BIN_DIR' }
        foreach ($f in $Launcher, $ShLauncher) {
            if ((Test-Path -LiteralPath $f) -and -not (Test-Ours $f)) { Fail "$f exists and was not written by this installer; it will not be overwritten" 'choose another folder with SEMA_BIN_DIR' }
        }
        if (-not (Test-Writable $entry) -or -not (Test-Writable $Runtime)) {
            Fail 'a .cmd launcher cannot hold this path: outside the install root only plain ASCII without % works' 'drop -Prefix and SEMA_BIN_DIR, or choose a plain ASCII folder; any SEMA_INSTALL_ROOT is fine'
        }
        # Windows PowerShell does not read HTTPS_PROXY by itself; PowerShell 7 does.
        $envProxy = if ($env:HTTPS_PROXY) { $env:HTTPS_PROXY } else { $env:ALL_PROXY }
        if ($envProxy -match '^http' -and $PSVersionTable.PSVersion.Major -lt 6) {
            $u = [Uri]$envProxy; $wp = New-Object Net.WebProxy $u
            if ($u.UserInfo) { $c = $u.UserInfo -split ':', 2; $wp.Credentials = New-Object Net.NetworkCredential ([Uri]::UnescapeDataString($c[0])), ([Uri]::UnescapeDataString("$($c[1])")) }
            $oldProxy = [Net.WebRequest]::DefaultWebProxy; $proxySet = $true
            [Net.WebRequest]::DefaultWebProxy = $wp
        }

        # ---- sources. auto rule: the official registry wins unless it is unreachable,
        #      or the mirror serves the same version and answers more than twice as fast ----
        $registry = $env:SEMA_NPM_REGISTRY; $nodeMirror = $env:SEMA_NODE_MIRROR; $resolved = ''; $why = ''; $altRegistry = ''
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
            $altRegistry = if ($Region -eq 'cn') { $RegGlobal } else { $RegCn }      # for one retry when npm fails
        }
        if (-not $registry)   { $registry   = if ($Region -eq 'cn') { $RegCn }  else { $RegGlobal } }
        if (-not $nodeMirror) { $nodeMirror = if ($Region -eq 'cn') { $NodeCn } else { $NodeGlobal } }
        if (-not $resolved) { $p = Probe $registry; if ($p) { $resolved = $p.Version } }
        $target = if ($resolved) { $resolved } else { $Version }

        # ---- which Node.js ----
        $nodeMode = ''; $nodeExe = ''; $nodeVer = ''; $nodeWhy = ''; $sysVer = ''
        $sys = Get-Command node.exe -ErrorAction SilentlyContinue | Select-Object -First 1
        # Shims and per-shell links of version managers change under our feet, and a .cmd launcher holds plain ASCII only.
        $shim = $sys -and ($sys.Path -match '\\(fnm_multishells|\.volta|Volta|shims)\\' -or ($env:NVM_SYMLINK -and (Test-Under $sys.Path $env:NVM_SYMLINK)) -or ($env:VOLTA_HOME -and (Test-Under $sys.Path $env:VOLTA_HOME)))
        if ($sys) { $sysVer = Get-Output $sys.Path @('--version') }
        if (-not $sysVer) { $nodeWhy = 'no Node.js on this machine' }
        elseif ($shim) { $nodeWhy = "$($sys.Path) belongs to a version manager and can change with the folder or the window" }
        elseif (-not (Test-NodeFits $sysVer)) { $nodeWhy = "system Node $sysVer is outside the supported range" }
        elseif (-not (Test-Writable $sys.Path)) { $nodeWhy = 'the path of the system Node is not plain ASCII, which a .cmd launcher cannot hold' }
        elseif (-not (Test-Path -LiteralPath (Join-Path (Split-Path $sys.Path) 'node_modules\npm\bin\npm-cli.js'))) { $nodeWhy = 'system Node has no npm next to it' }
        elseif ($nodePref -eq 'managed') { $nodeWhy = 'because of -ManagedNode' }
        else { $nodeMode = 'system'; $nodeExe = $sys.Path; $nodeVer = $sysVer }
        if (-not $nodeMode -and $nodePref -eq 'system') { Fail "$nodeWhy, and -UseSystemNode was given" 'install Node 22.19+ (22.x) or 24+, or drop -UseSystemNode to let the installer bring its own' }
        if (-not $nodeMode) {
            $exe = Join-Path $Runtime "node-v$nodeWant\node.exe"
            if ((Test-Path -LiteralPath $exe) -and (Get-Output $exe @('--version')) -eq "v$nodeWant") { $nodeMode = 'managed'; $nodeExe = $exe; $nodeVer = "v$nodeWant" }
            else { $nodeMode = 'download' }
        }

        # ---- plan. Package state: new, update, repair or ok. The mark is written only after npm succeeded, so an
        #      interrupted install is redone; the dependency check catches files that went missing later. ----
        $have = ''; $pkg = @{ Platform = "win32-$arch"; Missing = '' }
        $manifest = Join-Path $CliDir 'package.json'
        if (Test-Path -LiteralPath $manifest) { try { $have = [string]((Get-Content -Raw -LiteralPath $manifest | ConvertFrom-Json).version) } catch { $have = 'broken' } }
        $state = if (-not $have) { 'new' } elseif ($have -ne $target) { 'update' } else {
            if ($nodeMode -ne 'download') { $pkg = Test-Package }
            if ($pkg.Missing -or -not (Test-Mark)) { 'repair' } else { 'ok' }
        }
        $nodePlan = switch ($nodeMode) {
            'system'  { "system $nodeVer ($nodeExe)" }
            'managed' { "managed $nodeVer already in place ($nodeExe); $nodeWhy" }
            default   { "$nodeWhy; download official Node $nodeWant into $Runtime, sha256-checked, system untouched" }
        }
        $pkgPlan = switch ($state) {
            'ok'     { "$PkgName@$target is already installed; nothing to download" }
            'repair' { "$PkgName@$target; the copy here is incomplete or has no completion mark, so it is installed again" }
            'update' { "$PkgName from $have to $target" }
            default  { "$PkgName@$target" }
        }
        $onPath = (($env:Path -split ';') | ForEach-Object { $_.Trim('"', ' ').TrimEnd('\') }) -contains $BinDir
        $inUserPath = Test-UserPath $BinDir
        $pathPlan = if ($onPath) { "$BinDir is already on PATH" } elseif ($inUserPath) { "$BinDir is in your user PATH; new terminals find it" } elseif ($ModifyPath) { "add $BinDir to your user PATH" } else { "$BinDir is not on PATH; you will get the command to add it, nothing is changed" }
        $bash = Find-GitBash
        $bashPlan = if (-not $bash) { 'not found; Sema can chat and edit files without it, but cannot run commands' } elseif ($bash.Seen) { "found ($($bash.Path))" } else { "found ($($bash.Path)), in a place Sema does not look by itself; see the note at the end" }

        # Another sema: which one runs when the user types it? The system PATH always comes before the user PATH.
        $systemDirs = @(([string][Environment]::GetEnvironmentVariable('Path', 'Machine') -split ';') | ForEach-Object { $_.TrimEnd('\') })
        $all = @(Get-Command sema -All -ErrorAction SilentlyContinue | Where-Object { $_.Path })
        $others = @($all | Where-Object { (Split-Path $_.Path).TrimEnd('\') -ne $BinDir })
        $otherWins = $others.Count -gt 0 -and (($systemDirs -contains (Split-Path $others[0].Path).TrimEnd('\')) -or ($onPath -and (Split-Path $all[0].Path).TrimEnd('\') -ne $BinDir))
        function Show-Others {
            if ($others.Count -eq 0) { return }
            Say ''
            Say "Note: there is another sema on PATH: $($others[0].Path)"
            if ($otherWins) {
                Say "  Typing sema runs that one, also after $BinDir is on your user PATH:"
                Say '  Windows searches the system PATH first. To use the new one by name, remove the other copy.'
            }
            elseif ($onPath) { Say "  $BinDir comes before it, so typing sema runs the one just installed." }
            else { Say "  Until $BinDir is on PATH, typing sema runs that one; once it is at the front of PATH, the new one wins." }
            Say '  This installer will not delete it. If it came from npm: npm uninstall -g @sema-ai/cli (old package) or npm uninstall -g @sema-agent/cli'
        }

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
            if ($nodeMode -eq 'download') { Say "  download  $nodeMirror/v$nodeWant/node-v$nodeWant-win-$arch.zip  (sha256-checked)" }
            if ($state -ne 'ok') { Say "  npm install -g $PkgName@$target --prefix $PkgDir --registry $registry" }
            if ($state -ne 'ok' -and -not $KeepAllPlatforms) { Say '  remove    image-library files for other platforms (about 215 MB)' }
            Say "  write     $Launcher"
            Say "  verify    $Launcher --version"
            Show-Others
            $code = 0; return
        }

        # ---- from here on the disk changes ----
        Test-Space
        try {
            foreach ($d in @($Root, $BinDir, $PkgDir, $Runtime)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }
            [IO.File]::WriteAllText($LogPath, "sema installer  $(Get-Date -Format s)  win-$arch  target $PkgName@$target  registry $registry`r`n", (New-Object Text.UTF8Encoding $true))
        } catch { Fail "cannot write to $Root : $($_.Exception.Message)" 'choose a folder you can write to with SEMA_INSTALL_ROOT; do not run as administrator' }
        $Log = $LogPath
        $Tmp = Join-Path ([IO.Path]::GetTempPath()) ('sema-install-' + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $Tmp -Force | Out-Null

        # [1/4] Node.js
        if ($nodeMode -eq 'download') {
            Step 1 "Node.js: downloading official Node $nodeWant (about 35 MB) and verifying ..."
            $sw = [Diagnostics.Stopwatch]::StartNew()
            $nodeExe = Install-ManagedNode; $nodeVer = "v$nodeWant"
            Say ('      {0} in place, {1}, at {2} ({3:N0}s)' -f $nodeVer, $nodeNote.Text, (Split-Path $nodeExe), $sw.Elapsed.TotalSeconds)
        } else { Step 1 "Node.js: $nodePlan" }
        $nodeDir = Split-Path $nodeExe
        $npmJs = Join-Path $nodeDir 'node_modules\npm\bin\npm-cli.js'

        # [2/4] the package
        $pkg = Test-Package
        if ($state -eq 'ok' -and -not $pkg.Missing -and (Test-Mark)) { Step 2 "Package: $PkgName@$target already installed, skipped" }
        else {
            Step 2 "Package: installing $PkgName@$target (about 500 MB, usually a few minutes) ..."
            $sw = [Diagnostics.Stopwatch]::StartNew()
            if (Test-Path -LiteralPath $MarkFile) { Remove-Item -LiteralPath $MarkFile -Force }
            if ($have -eq $target -and $pkg.Missing) {                     # damaged: start clean
                try { Remove-Tree $CliDir } catch { Fail "cannot replace $CliDir : $($_.Exception.Message)" 'close every running sema (also in other windows) and re-run' }
            }
            $saved = @{}
            foreach ($k in 'Path', 'HTTPS_PROXY', 'NODE_USE_SYSTEM_CA', 'NODE_COMPILE_CACHE') { $saved[$k] = [Environment]::GetEnvironmentVariable($k) }
            try {
                $env:Path = "$nodeDir;$env:Path"; $env:NODE_USE_SYSTEM_CA = '1'; $env:NODE_COMPILE_CACHE = Join-Path $Tmp 'compile-cache'
                $npmProxy = $envProxy
                if (-not $npmProxy) {                                      # npm does not read the Windows proxy setting
                    $u = [Uri]$registry; $px = [Net.WebRequest]::GetSystemWebProxy().GetProxy($u)
                    if ($px -and $px.AbsoluteUri -ne $u.AbsoluteUri) { $npmProxy = $px.AbsoluteUri }
                }
                if ($npmProxy) { $env:HTTPS_PROXY = $npmProxy }
                $r = Invoke-Npm $registry
                if ($r.Code -ne 0) {
                    $c = Get-NpmCause $r.Lines; $first = "${registry}: $($c.Cause)"
                    if (-not $altRegistry -or -not $c.OtherSource) { Fail "npm could not install $PkgName@$target ($first)" $c.Hint }
                    Say "      that failed ($first). Trying $altRegistry once ..."
                    $registry = $altRegistry
                    $r = Invoke-Npm $registry
                    if ($r.Code -ne 0) {
                        $c = Get-NpmCause $r.Lines
                        Fail "npm could not install $PkgName@$target from either source: $first; ${registry}: $($c.Cause)" $c.Hint
                    }
                    Say "      installed from the other source: $registry"
                }
            }
            finally { foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) } }
            $pkg = Test-Package
            if ($pkg.Missing) { Fail "npm reported success, but dependencies are missing: $($pkg.Missing)" 'run with -Uninstall, then install again; if it still fails, report it with the log' }
            if (-not $KeepAllPlatforms) {                                  # never fails the install
                $o = Get-Output $nodeExe @('-e', $TrimJs, $CliDir, $Hold)
                if (-not $o) { $o = 'kept (the clean-up step did not run)' }
                Write-Log "files for other platforms: $o"
                if ($o -match '^freed ([1-9]\d*)') { $freed = " (freed $($Matches[1]) MB of files for other platforms)" }
            }
            [IO.File]::WriteAllText($MarkFile, (Get-MarkText))
            Say ('      done ({0:N0}s)' -f $sw.Elapsed.TotalSeconds)
        }

        # [3/4] launchers and PATH. They run the Node.js chosen above and fall back to the node on PATH if that one has gone away.
        Write-Launchers
        $pathDone = ''
        if (-not $onPath -and $ModifyPath) {
            if ($inUserPath) { $pathDone = '; your user PATH already lists it, not added twice' }
            else { Add-UserPath $BinDir; $pathDone = '; added to your user PATH' }
            $env:Path = "$BinDir;$env:Path"                                # this window too
        }
        Step 3 "Command: wrote $Launcher$pathDone"

        # [4/4] verify the copy just installed, by absolute path
        $out = Get-Output $Launcher @('--version')
        if ($LASTEXITCODE -ne 0 -or -not $out) { Write-Log "verify failed: $out"; Fail "$Launcher --version did not run" 'run with -Uninstall, then install again; if it still fails, report it with the log' }
        Step 4 "Verify: $Launcher --version prints $out, no dependency missing"
        if ($nodeMode -ne 'system') {                                      # drop managed runtimes no longer used; one that is still running stays
            $keep = Split-Path $nodeDir -Leaf
            Get-ChildItem -LiteralPath $Runtime -Directory -Filter 'node-v*' | Where-Object { $_.Name -ne $keep } |
                ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        }
        $code = 0

        # ---- success path only ----
        Say ''
        Say "Sema Agent is installed. $out$freed" 'Green'
        if (-not $onPath -and -not $ModifyPath -and -not $inUserPath) {
            $again = if ($PkgDir -ne $ownPkg) { " -Prefix '" + $PkgDir.Replace("'", "''") + "'" } else { '' }
            Say "$BinDir is not on PATH yet. To add it, run the installer once more with -ModifyPath (takes a few seconds), then open a new terminal:"
            Say ''
            Say "    & ([scriptblock]::Create((irm $ScriptUrl))) -ModifyPath$again"
        } elseif (-not $onPath) { Say $(if ($ModifyPath) { 'New terminals will find sema; this window already does.' } else { 'Open a new terminal to use sema by name.' }) }
        Show-Others
        if (-not $bash) {
            Say ''
            Say 'Note: Git for Windows was not found. Sema can chat, read and edit files, but it cannot run commands until you install it.'
            Say '  Install it with: winget install --id Git.Git -e    or from https://git-scm.com/downloads/win    Then open a new terminal.'
        }
        elseif (-not $bash.Seen) {
            Say ''
            Say 'Note: Git Bash is in a place Sema does not look by itself, so it cannot run commands yet. Tell it once, then open a new terminal:'
            Say "    [Environment]::SetEnvironmentVariable('CLAUDE_CODE_GIT_BASH_PATH', '$($bash.Path.Replace("'", "''"))', 'User')"
        }
        Say ''
        $byName = ($onPath -or $ModifyPath) -and -not $otherWins
        $run = if ($byName) { 'sema' } else { "& '" + $Launcher.Replace("'", "''") + "'" }      # can be pasted as is
        # First-time setup is `sema onboard`; a machine that already has settings goes straight to `sema`.
        $semaHome = if ($env:SEMA_CONFIG_DIR) { $env:SEMA_CONFIG_DIR } else { Join-Path $HOME '.sema' }
        # An empty settings.json does not count, same as `[ -s ]` in install.sh.
        $settings = Join-Path $semaHome 'settings.json'
        $firstTime = -not ((Test-Path -LiteralPath $settings) -and ((Get-Item -LiteralPath $settings -Force).Length -gt 0))
        if ($firstTime) {
            Say "Next: run  $run onboard"
            Say '  It connects your model. After that, run sema in your project directory.'
        }
        else { Say "Next: run  $run  in your project directory" }
        Say '  To update: run the same install command again.'

        # Offer to start right away when a person is at the console (skip with -NoOnboard).
        if (-not $NoOnboard -and -not $env:CI -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
            $ask = if ($firstTime) { 'Run sema onboard now? [Y/n]' } else { 'Start sema now? [Y/n]' }
            # Read-Host throws under `powershell -NonInteractive`. The install has already succeeded, so take that as "no".
            try { $ans = Read-Host $ask } catch { $ans = 'n' }
            if ($ans.Trim() -match '^(|y|yes)$') { if ($firstTime) { & $Launcher onboard } else { & $Launcher } }
            elseif ($firstTime) { Say "OK. Run  $run onboard  any time, then run sema in your project directory." }
            else { Say "OK. Run  $run  in your project directory any time." }
        }
    }
    catch {
        $code = 1
        if ($beat.Watch) { Stop-Beat }
        Say ''
        Say "error: $($_.Exception.Message)" 'Red'
        if ($Log -and (Test-Path -LiteralPath $Log)) {
            Say 'Last 20 lines of the log:'
            Get-Content -LiteralPath $Log -Tail 20 -Encoding UTF8 | ForEach-Object { Say "    $_" }
            Say "Full log: $Log"
        }
        $hint = $_.Exception.Data['Hint']
        if ($hint) { Say "Next: $hint" }
    }
    finally {
        if ($proxySet) { [Net.WebRequest]::DefaultWebProxy = $oldProxy }
        if ($Tmp -and (Test-Path -LiteralPath $Tmp)) { Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue }
        $global:LASTEXITCODE = $code
    }
}

# Start from "failed": a mistyped switch stops PowerShell before Install-Sema can set a result.
$global:LASTEXITCODE = 1
Install-Sema @args
# Report failure to the caller when run as a file. Under `irm | iex` an exit
# would close the user's window, so there we only set $LASTEXITCODE.
if ($PSCommandPath -and $LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

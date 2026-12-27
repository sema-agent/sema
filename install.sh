#!/bin/sh
# Sema Agent installer for macOS and Linux.
#
# What it does
#   1. Finds a Node.js that fits Sema (^22.19.0 || >=24.0.0). If there is none,
#      it downloads the official Node.js build, checks it against the sha256
#      written in this script and unpacks it into Sema's own directory.
#   2. Installs the npm package @sema-agent/cli into ~/.sema/pkg.
#      Then it removes the image-library files for other platforms (about 215 MB).
#   3. Writes the launcher ~/.sema/bin/sema.
#   4. Runs that launcher with --version and checks that no dependency is missing.
#
# What it never does
#   - No sudo. Nothing is written outside ~/.sema, except npm's own download cache and
#     a folder in the system temporary directory that is deleted at the end.
#   - Does not replace, upgrade or remove your Node.js or global npm packages.
#   - Does not edit shell config files unless you pass --modify-path.
#   - Does not delete another `sema` it finds on PATH; it tells you about it.
#   - Sends nothing anywhere. The only traffic is the downloads listed above.
#
# Usage
#   curl -fsSL https://sema-agent.com/install.sh | sh
#   wget -qO- https://sema-agent.com/install.sh | sh          (no curl on this machine)
#   curl -fsSL https://sema-agent.com/install.sh | sh -s -- --region=cn --no-onboard
#   sh install.sh --help
#
# Everything lives in main(), called on the last line, so a download that is
# cut off half way runs nothing.

set -eu
if [ -n "${ZSH_VERSION:-}" ]; then emulate sh; fi   # someone piped this into zsh

PKG_NAME='@sema-agent/cli'
NODE_DEFAULT=24.24.0                           # managed Node.js; bump together with node_sum()
REG_GLOBAL='https://registry.npmjs.org'
REG_CN='https://registry.npmmirror.com'
NODE_GLOBAL='https://nodejs.org/dist'
NODE_CN='https://npmmirror.com/mirrors/node'
MARK='sema-installer'                          # tags the files this script writes
# Prints "<platform>-<arch>", then one line for every required dependency that is missing from the package folder.
CHECK_JS="const fs=require('fs'),path=require('path'),d=process.argv[1],out=[process.platform+'-'+process.arch],has=(f)=>fs.existsSync(path.join(d,f));if(!has('sema.js'))out.push('sema.js');if(has('npm-shrinkwrap.json'))for(const [k,v] of Object.entries(JSON.parse(fs.readFileSync(path.join(d,'npm-shrinkwrap.json'),'utf8')).packages||{}))if(k&&!v.optional&&!v.peer&&!v.dev&&!has(k+'/package.json'))out.push(k);console.log(out.join('\n'))"
# TRIM_JS CLI_DIR HOLD_DIR: the package ships the image library (sharp) for every platform. Move the other
# platforms' folders to HOLD_DIR, load the library, then delete them; if it does not load, put them all back.
# Only names on the list below are touched. Prints "freed <MB>" and the folders, or "kept <reason>".
TRIM_JS="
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
console.log(['freed '+Math.round(bytes/1e6)].concat(moved).join('\n'));"

# node_sum OS-ARCH: sha256 of the official node-v$NODE_DEFAULT tarball, copied from its SHASUMS256.txt.
node_sum() {
    case "$1" in
        darwin-arm64) echo a729e07b7a04780eaf657544ab0a6d6c25a64a06f835cbc4caf50d9fe4126e14 ;;
        darwin-x64) echo 584e8ea7a28ae61bd74d550c23883026b6febf7c0def35588a0ff62128875272 ;;
        linux-arm64) echo b6f6681e3560e4d61ffbcd6686e25640624276f4b6b28015647bbeee0fb9a5a8 ;;
        linux-x64) echo dde10a3a9dc4b3a942ecd0aef322dd9ed3ad869eebe7988cfba8101efd6ea937 ;;
    esac
}

# ---------------------------------------------------------------- output ----

# say ZH EN: print one line in the chosen language.
say() { if [ "$UI_LANG" = zh ]; then printf '%s\n' "$1"; else printf '%s\n' "$2"; fi; }
# step N ZH EN: one line per stage.
step() { printf '%s[%s/4]%s ' "$C_BOLD" "$1" "$C_OFF"; say "$2" "$3"; }
# tilde PATH: show a path under $HOME as ~/...
tilde() { case "$1" in "$HOME"/*) printf '~%s' "${1#"$HOME"}" ;; *) printf '%s' "$1" ;; esac; }

# fail ZH EN [HINT_ZH HINT_EN]: error, last 20 log lines, log path, next step. Exits 1.
fail() {
    hb_stop
    {
        printf '\n%s' "$C_ERR"; say "错误：$1" "error: $2"; printf '%s' "$C_OFF"
        if [ -n "$LOG" ] && [ -s "$LOG" ]; then
            say '日志末 20 行：' 'Last 20 lines of the log:'
            tail -n 20 "$LOG" | sed 's/^/    /'
            say "完整日志：$LOG" "Full log: $LOG"
        fi
        if [ $# -ge 4 ]; then say "下一步：$3" "Next: $4"; fi
    } >&2
    exit 1
}

# run CMD...: run a command with its output in the log (and on screen with --verbose).
run() {
    printf '$ %s\n' "$*" >>"$LOG"
    if [ "$VERBOSE" = 1 ]; then
        { "$@" 2>&1 || echo $? >"$TMP/rc"; } | tee -a "$LOG"
        if [ -f "$TMP/rc" ]; then rm -f "$TMP/rc"; return 1; fi
    else
        "$@" >>"$LOG" 2>&1
    fi
}

cleanup() { hb_stop; if [ -n "$TMP" ]; then rm -rf "$TMP"; fi; }

# hb_start / hb_stop: show that a slow step is alive. On a terminal one line grows a dot and
# shows the elapsed time every 10 seconds; in a pipe or a log it is a new line every 30 seconds.
hb_start() {
    if [ "$VERBOSE" = 1 ]; then return 0; fi
    (
        _s=''; trap 'kill "$_s" 2>/dev/null; exit 0' TERM
        _began=$(date +%s); _dots=''; _every=30; if [ -t 1 ]; then _every=10; fi
        while kill -0 $$ 2>/dev/null; do
            sleep "$_every" >/dev/null 2>&1 & _s=$!; wait "$_s" || :
            _n=$(( $(date +%s) - _began ))
            if [ "$_every" = 10 ]; then
                _dots="$_dots."; if [ "${#_dots}" -gt 40 ]; then _dots=.; fi
                printf '\r      %-40s %s' "$_dots" "$(say "已用 ${_n} 秒" "${_n}s")"
            else say "      还在进行，已用 ${_n} 秒" "      still working, ${_n}s"; fi
        done
    ) &
    HB=$!
}
hb_stop() {
    if [ -z "$HB" ]; then return 0; fi
    kill "$HB" 2>/dev/null || :; wait "$HB" 2>/dev/null || :; HB=''
    if [ -t 1 ]; then printf '\r%64s\r' ''; fi
}

# flag NAME VALUE: print 1 or 0 for an on/off environment variable; anything unclear is an error.
flag() {
    case "$2" in
        1 | true | TRUE | True | yes | YES | Yes | on | ON | On) echo 1 ;;
        '' | 0 | false | FALSE | False | no | NO | No | off | OFF | Off) echo 0 ;;
        *) fail "$1 只能写 1、true、yes、on（开）或 0、false、no、off（关），现在是：$2" \
                "$1 must be 1, true, yes or on, or 0, false, no or off; got: $2" ;;
    esac
}

# abspath PATH: make it absolute; "~" survives in --prefix=~/x, so expand it here.
abspath() {
    # shellcheck disable=SC2088   # a literal tilde is what we look for
    case "$1" in
        "~") printf '%s' "$HOME" ;;
        "~/"*) printf '%s/%s' "$HOME" "${1#"~/"}" ;;
        /*) printf '%s' "$1" ;;
        *) printf '%s/%s' "$PWD" "${1#./}" ;;
    esac
}

# sq TEXT: quote for a shell script.
sq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }

# ours FILE: true when FILE is a launcher this script wrote.
ours() { [ -f "$1" ] && head -n 3 "$1" 2>/dev/null | grep -q "$MARK"; }

usage() {
    if [ "$UI_LANG" = zh ]; then cat <<'EOF'
Sema Agent 安装脚本（macOS / Linux）。装进 ~/.sema，不用 sudo，不动系统的 Node。

用法：sh install.sh [开关]        或    curl -fsSL https://sema-agent.com/install.sh | sh -s -- [开关]
没有 curl：wget -qO- https://sema-agent.com/install.sh | sh -s -- [开关]

  --dry-run             只打印安装计划，不写磁盘、不下载
  --version <x>         装指定版本（缺省 latest）
  --prefix <目录>       npm 包装到哪里（缺省 ~/.sema/pkg）
  --region=cn|global|auto   下载源；auto 先问 npm 官方，它慢或不通时改用
                        npmmirror；安装失败会自动换另一个源再试一次（缺省）
  --use-system-node     只用系统里的 Node，不合用就报错。由版本管理器（fnm、Volta、
                        mise、asdf）的垫片提供时，用垫片背后的那份真实文件；找不到
                        就报错（不加这个开关则改用自带的 Node）
  --managed-node        一律用 Sema 自带的那份 Node（装在 ~/.sema/runtime）
  --allow-unverified-node   用 SEMA_NODE_VERSION 指定了别的版本、又连不上 nodejs.org
                        时，允许只用镜像自己给的校验值
  --modify-path         把 ~/.sema/bin 写进当前 shell 的配置文件（缺省只提示）
  --keep-all-platforms  保留图像库里别的平台用的文件（缺省清掉，省约 215 MB）
  --no-onboard          装完不询问是否立即启动 sema
  --uninstall           删除程序；~/.sema 里的配置与会话保留
  --lang=zh|en          输出语言（缺省按 LANG / LC_ALL）
  --verbose             把每条命令的输出（包括 npm 的）同时打到屏幕
  --help                显示本说明

环境变量：SEMA_VERSION SEMA_PREFIX SEMA_REGION
  SEMA_NODE=auto|system|managed（缺省 auto：系统的 Node 合用就用，否则用自带的）
  SEMA_NPM_REGISTRY SEMA_NODE_MIRROR SEMA_NODE_VERSION SEMA_INSTALL_ROOT
  SEMA_BIN_DIR SEMA_LANG SEMA_DRY_RUN=1 SEMA_VERBOSE=1 SEMA_NO_ONBOARD=1
  SEMA_MODIFY_PATH=1 SEMA_ALLOW_UNVERIFIED_NODE=1
  SEMA_KEEP_ALL_PLATFORMS=1 NO_COLOR
  开关类的值写 1、true、yes 或 on（关：0、false、no、off）
EOF
    else cat <<'EOF'
Sema Agent installer (macOS / Linux). Installs into ~/.sema, no sudo, leaves your Node alone.

Usage: sh install.sh [options]     or    curl -fsSL https://sema-agent.com/install.sh | sh -s -- [options]
No curl:  wget -qO- https://sema-agent.com/install.sh | sh -s -- [options]

  --dry-run             print the plan only; no disk writes, no downloads
  --version <x>         install this version (default: latest)
  --prefix <dir>        where the npm package goes (default: ~/.sema/pkg)
  --region=cn|global|auto   download source; auto asks npm first and uses
                        npmmirror when npm is slow or unreachable; if the install
                        fails it tries the other source once (default)
  --use-system-node     only use the Node.js already on this machine, or stop. Behind a
                        version-manager shim (fnm, Volta, mise, asdf) the real file is
                        used; if it cannot be found the installer stops (without this
                        option it brings its own Node.js)
  --managed-node        always use Sema's own Node.js (in ~/.sema/runtime)
  --allow-unverified-node   with SEMA_NODE_VERSION set to another version and
                        nodejs.org unreachable, accept the mirror's own checksum
  --modify-path         add ~/.sema/bin to your shell config (default: only tell you)
  --keep-all-platforms  keep the image library's files for other platforms
                        (default: remove them, about 215 MB)
  --no-onboard          do not offer to start sema when the install is done
  --uninstall           remove the program; settings and sessions in ~/.sema stay
  --lang=zh|en          output language (default: from LANG / LC_ALL)
  --verbose             also show every command's output on screen, npm's too
  --help                show this help

Environment: SEMA_VERSION SEMA_PREFIX SEMA_REGION
  SEMA_NODE=auto|system|managed (default auto: the system Node.js if it fits, else Sema's own)
  SEMA_NPM_REGISTRY SEMA_NODE_MIRROR SEMA_NODE_VERSION SEMA_INSTALL_ROOT
  SEMA_BIN_DIR SEMA_LANG SEMA_DRY_RUN=1 SEMA_VERBOSE=1 SEMA_NO_ONBOARD=1
  SEMA_MODIFY_PATH=1 SEMA_ALLOW_UNVERIFIED_NODE=1
  SEMA_KEEP_ALL_PLATFORMS=1 NO_COLOR
  On/off values: 1, true, yes or on (off: 0, false, no or off)
EOF
    fi
}

# --------------------------------------------------------------- network ----

# fetch URL FILE [MAX_SECONDS]: download URL to FILE. Gives up when the transfer stalls.
fetch() {
    if [ "$DL" = curl ]; then curl -fsSL --connect-timeout 10 --max-time "${3:-1800}" --speed-limit 1024 --speed-time 30 --retry 2 -o "$2" "$1"
    else wget -q -T 20 -t 3 -O "$2" "$1"; fi
}

# probe REGISTRY: ask it for the package manifest. Prints "<seconds> <version>".
probe() {
    _url="$1/$PKG_NAME/$WANT_VERSION"
    if [ "$DL" = curl ]; then
        _body=$(curl -fsSL --connect-timeout 4 --max-time 8 -w '\n%{time_total}' "$_url" 2>/dev/null) || return 1
        _secs=$(printf '%s\n' "$_body" | tail -n 1)
    else
        _t0=$(date +%s)
        _body=$(wget -q -T 8 -t 1 -O - "$_url" 2>/dev/null) || return 1
        _secs=$(( $(date +%s) - _t0 ))
    fi
    _ver=$(printf '%s' "$_body" | tr '{}' ',,' | tr ',' '\n' | sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([0-9][^"]*\)"[[:space:]]*$/\1/p' | head -n 1)
    if [ -z "$_ver" ]; then return 1; fi
    printf '%s %s\n' "$_secs" "$_ver"
}

secs() { LC_ALL=C awk -v t="$1" 'BEGIN { printf "%.1fs", t }'; }

# choose_sources: settle REGION, REGISTRY, NODE_MIRROR and RESOLVED (exact version).
# auto rule: the official registry wins unless it is unreachable, or the mirror
# serves the same version and answers more than twice as fast.
choose_sources() {
    REGISTRY=${SEMA_NPM_REGISTRY:-}; NODE_MIRROR=${SEMA_NODE_MIRROR:-}; RESOLVED=''; REGION_WHY=''; ALT_REGISTRY=''
    if [ -n "$REGISTRY" ]; then
        if [ "$REGION" = auto ]; then REGION=global; fi
    elif [ "$REGION" = auto ]; then
        _g=$(probe "$REG_GLOBAL") || _g=''
        _c=''
        if [ -z "$_g" ] || LC_ALL=C awk -v t="${_g%% *}" 'BEGIN { exit !(t > 1.5) }'; then _c=$(probe "$REG_CN") || _c=''; fi
        if [ -z "$_g" ] && [ -z "$_c" ]; then
            fail "连不上 ${REG_GLOBAL}，也连不上 ${REG_CN}（或两处都没有 $PKG_NAME@${WANT_VERSION}）" \
                 "cannot reach $REG_GLOBAL or $REG_CN (or neither has $PKG_NAME@$WANT_VERSION)" \
                 '检查网络与代理（https_proxy）；内网镜像可用 SEMA_NPM_REGISTRY 指定' \
                 'check your network and proxy (https_proxy); set SEMA_NPM_REGISTRY to use an internal mirror'
        fi
        REGION=global; RESOLVED=${_g#* }
        if [ -n "$_g" ] && [ -n "$_c" ] && [ "${_g#* }" != "${_c#* }" ]; then _c=''; fi   # mirror lags behind: ignore it
        if [ -z "$_g" ] || { [ -n "$_c" ] && LC_ALL=C awk -v g="${_g%% *}" -v c="${_c%% *}" 'BEGIN { exit !(g > 2 * c) }'; }; then
            REGION=cn; RESOLVED=${_c#* }
        fi
        REGION_WHY="npmjs $(say '不通' 'unreachable')"; if [ -n "$_g" ]; then REGION_WHY="npmjs $(secs "${_g%% *}")"; fi
        if [ -n "$_c" ]; then REGION_WHY="$REGION_WHY, npmmirror $(secs "${_c%% *}")"; fi
        ALT_REGISTRY=$REG_CN; if [ "$REGION" = cn ]; then ALT_REGISTRY=$REG_GLOBAL; fi   # for one retry when npm fails
    fi
    if [ "$REGION" = cn ]; then : "${REGISTRY:=$REG_CN}" "${NODE_MIRROR:=$NODE_CN}"
    else : "${REGISTRY:=$REG_GLOBAL}" "${NODE_MIRROR:=$NODE_GLOBAL}"; fi
    if [ -z "$RESOLVED" ]; then
        _p=$(probe "$REGISTRY") || _p=''
        RESOLVED=${_p#* }
    fi
}

# --------------------------------------------------------------- Node.js ----

# node_fits VERSION: true when VERSION (like v22.19.0) satisfies ^22.19.0 || >=24.0.0.
node_fits() {
    _v=${1#v}; _maj=${_v%%.*}; _rest=${_v#*.}; _min=${_rest%%.*}
    case "$_maj$_min" in '' | *[!0-9]*) return 1 ;; esac
    if [ "$_maj" -ge 24 ]; then return 0; fi
    [ "$_maj" -eq 22 ] && [ "$_min" -ge 19 ]
}

# pick_node: sets NODE_MODE (system | managed | download), NODE_BIN, NODE_VER, NODE_WHY.
pick_node() {
    NODE_MODE=''; NODE_BIN=''; NODE_VER=''
    _sys=$(command -v node 2>/dev/null || true); _sysver=''; _shim=0
    case "$_sys" in   # version-manager shims and per-shell paths change under our feet: use the real file instead
        */fnm_multishells/* | */.volta/* | "${VOLTA_HOME:-/nonexistent}"/* | */shims/*)
            _real=$(cd / && "$_sys" -p process.execPath 2>/dev/null || true)
            if [ -x "$_real" ] && [ -x "${_real%/*}/npm" ]; then _sys=$_real; else _sys=''; _shim=1; fi ;;
    esac
    if [ -n "$_sys" ]; then _sysver=$("$_sys" --version 2>/dev/null || true); fi
    _npm="${_sys%/*}/npm"; if [ ! -x "$_npm" ]; then _npm=$(command -v npm 2>/dev/null || true); fi
    case "$_npm" in /mnt/[a-z]/*) _npm='' ;; esac   # WSL: that is the Windows npm
    if [ "$_shim" = 1 ]; then NODE_WHY=$(say '系统的 Node 是版本管理器的垫片，解不出真实位置' 'the system Node is a version-manager shim that does not lead to a real file')
    elif [ -z "$_sysver" ]; then NODE_WHY=$(say '系统里没有 Node.js' 'no Node.js on this machine')
    elif ! node_fits "$_sysver"; then NODE_WHY=$(say "系统的 Node $_sysver 不在支持范围内" "system Node $_sysver is outside the supported range")
    elif [ -z "$_npm" ]; then NODE_WHY=$(say '系统的 Node 没带 npm' 'system Node has no npm')
    elif [ "$NODE_PREF" = managed ]; then NODE_WHY=$(say '按 --managed-node' 'because of --managed-node')
    else NODE_MODE=system; NODE_BIN=$_sys; NODE_VER=$_sysver; NPM=$_npm; return 0
    fi
    if [ "$NODE_PREF" = system ]; then
        fail "${NODE_WHY}，而你指定了 --use-system-node" "$NODE_WHY, and --use-system-node was given" \
             '装一份 Node 22.19+（22.x）或 24+，或去掉 --use-system-node 让脚本自带一份' \
             'install Node 22.19+ (22.x) or 24+, or drop --use-system-node to let the installer bring its own'
    fi
    for _d in "$RUNTIME"/node-v*; do
        if [ ! -x "$_d/bin/node" ]; then continue; fi
        _mv=$("$_d/bin/node" --version 2>/dev/null || true)
        if [ "$_mv" != "v${NODE_PIN:-$NODE_DEFAULT}" ]; then continue; fi   # a newer script brings a newer Node
        NODE_MODE=managed; NODE_BIN=$_d/bin/node; NODE_VER=$_mv
    done
    if [ -n "$NODE_MODE" ]; then return 0; fi
    _libc=''
    if [ -n "${TERMUX_VERSION:-}" ]; then _libc=Termux
    elif [ "$OS" = linux ] && { [ -f /etc/alpine-release ] || { ldd --version 2>&1 || true; } | grep -qi musl; }; then _libc=musl; fi
    if [ -n "$_libc" ]; then
        fail "${NODE_WHY}；官方 Node 发行包不支持 ${_libc}，脚本没法自带" \
             "$NODE_WHY; official Node.js builds do not support $_libc, so the installer cannot bring its own" \
             '用系统包管理器装 Node 22.19+ 或 24+（Alpine：apk add nodejs npm），再加 --use-system-node 重跑' \
             'install Node 22.19+ or 24+ with your package manager (Alpine: apk add nodejs npm), then re-run with --use-system-node'
    fi
    # Say it before 50 MB are downloaded: official Node 24 needs macOS 13.5+ or a 64-bit glibc 2.28+.
    _old=''
    if [ "$OS" = darwin ]; then
        _os=$(sw_vers -productVersion 2>/dev/null || true)
        if [ "${NODE_PIN%%.*}" != 22 ] && version_below "$_os" 13 5; then _old="macOS $_os"; fi
    else
        _os=$(getconf GNU_LIBC_VERSION 2>/dev/null | sed 's/^glibc //' || true)
        if version_below "$_os" 2 28; then _old="glibc $_os"; fi
        if [ "$(getconf LONG_BIT 2>/dev/null || echo 64)" = 32 ]; then _old=$(say '32 位系统' 'a 32-bit system'); fi
    fi
    if [ -n "$_old" ]; then
        fail "${NODE_WHY}；官方 Node 24 需要 macOS 13.5 以上，或 glibc 2.28 以上的 64 位 Linux，这台是 ${_old}" \
             "$NODE_WHY; official Node 24 needs macOS 13.5+, or 64-bit Linux with glibc 2.28+, and this is $_old" \
             '自己装好 Node 22.19+ 后加 --use-system-node 重跑' 'install Node 22.19+ yourself, then re-run with --use-system-node'
    fi
    NODE_MODE=download
}

# version_below VERSION MAJOR MINOR: true when VERSION is known and older.
version_below() {
    case "$1" in [0-9]*) ;; *) return 1 ;; esac
    _maj=${1%%.*}; _min=0; case "$1" in *.*) _min=${1#*.}; _min=${_min%%.*} ;; esac
    case "$_maj$_min" in *[!0-9]*) return 1 ;; esac
    [ "$_maj" -lt "$2" ] || { [ "$_maj" -eq "$2" ] && [ "$_min" -lt "$3" ]; }
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -d' ' -f1
    else openssl dgst -sha256 "$1" | sed 's/^.*= *//'; fi
}

# download_node: fetch, verify and unpack Node.js into $RUNTIME. Sets NODE_BIN, NODE_VER.
# The default version and its sha256 are fixed in this script, so it does not matter which
# source delivers the file. For any other SEMA_NODE_VERSION only nodejs.org's checksum list
# counts; without it the user has to accept the mirror's own list with --allow-unverified-node.
download_node() {
    if ! command -v tar >/dev/null 2>&1; then fail '需要 tar 才能解包 Node.js' 'tar is required to unpack Node.js'; fi
    if ! command -v sha256sum >/dev/null 2>&1 && ! command -v shasum >/dev/null 2>&1 && ! command -v openssl >/dev/null 2>&1; then
        fail '需要 sha256sum、shasum 或 openssl 来校验下载' 'sha256sum, shasum or openssl is required to verify the download'
    fi
    _ver="v${NODE_PIN:-$NODE_DEFAULT}"; _file="node-$_ver-$OS-$ARCH.tar.gz"; _want=''; _ok=0; NODE_SUM_NOTE=''
    if [ "$_ver" = "v$NODE_DEFAULT" ]; then _want=$(node_sum "$OS-$ARCH")
    else
        _src=$NODE_GLOBAL
        if ! fetch "$_src/$_ver/SHASUMS256.txt" "$TMP/sums" 20 2>>"$LOG"; then
            if [ "$ALLOW_UNVERIFIED" != 1 ]; then
                fail "从 nodejs.org 取不到 Node $_ver 的校验表，这次没有独立校验" "could not get the checksums of Node $_ver from nodejs.org, so this download cannot be verified independently" \
                     "去掉 SEMA_NODE_VERSION，用脚本自带校验值的 ${NODE_DEFAULT}；接受镜像自己给的校验值就加 --allow-unverified-node" \
                     "unset SEMA_NODE_VERSION to use $NODE_DEFAULT, whose checksum is in this script; or accept the mirror's own checksum with --allow-unverified-node"
            fi
            NODE_SUM_NOTE=1; _src=$NODE_MIRROR
            fetch "$_src/$_ver/SHASUMS256.txt" "$TMP/sums" 20 2>>"$LOG" || : >"$TMP/sums"
        fi
        printf 'checksums: %s/%s/SHASUMS256.txt\n' "$_src" "$_ver" >>"$LOG"
        _want=$(awk -v f="$_file" '{ sub(/\r$/, "") } $2 == f { print $1; exit }' "$TMP/sums")
    fi
    case "$_want" in *[!0-9a-f]*) _want='' ;; esac
    if [ "${#_want}" -ne 64 ]; then
        fail "没拿到 $_file 的校验值" "no checksum found for $_file" '核对 SEMA_NODE_VERSION，或换个源（--region）' 'check SEMA_NODE_VERSION or switch source with --region'
    fi
    # The other public source is tried as well, unless the user named one with SEMA_NODE_MIRROR.
    _alt=''; if [ -z "${SEMA_NODE_MIRROR:-}" ]; then _alt=$NODE_CN; if [ "$NODE_MIRROR" = "$NODE_CN" ]; then _alt=$NODE_GLOBAL; fi; fi
    hb_start
    for _src in "$NODE_MIRROR" "$_alt"; do
        if [ -z "$_src" ]; then continue; fi
        printf 'tarball: %s/%s/%s\n' "$_src" "$_ver" "$_file" >>"$LOG"
        if fetch "$_src/$_ver/$_file" "$TMP/$_file" 2>>"$LOG"; then _ok=1; break; fi
    done
    hb_stop
    if [ "$_ok" != 1 ]; then
        fail "下载 Node.js 失败（试过 ${NODE_MIRROR}${_alt:+ 和 $_alt}）" "could not download Node.js (tried $NODE_MIRROR${_alt:+ and $_alt})" \
             '检查网络与代理（https_proxy）后重跑；或自己装好 Node 后加 --use-system-node' \
             'check your network and proxy (https_proxy) and re-run, or install Node yourself and pass --use-system-node'
    fi
    _got=$(sha256_of "$TMP/$_file" 2>>"$LOG" || true)
    printf 'sha256 expected %s\nsha256 actual   %s\n' "$_want" "$_got" >>"$LOG"
    if [ -z "$_got" ] || [ "$_got" != "$_want" ]; then
        fail "$_file 的 sha256 校验没通过，已丢弃" "sha256 mismatch for $_file; the download was discarded" \
             '重跑一次；仍不通过就换个源（--region=cn 或 --region=global），或查一下网络里有没有改写下载内容的代理' \
             're-run; if it fails again switch source (--region=cn or --region=global) or check for a proxy that rewrites downloads'
    fi
    NODE_VER=$_ver; _dest="$RUNTIME/node-$_ver"
    if ! { rm -rf "$RUNTIME/.unpack" "$_dest" && mkdir -p "$RUNTIME/.unpack"; } 2>>"$LOG"; then fail "写不了 $RUNTIME" "cannot write to $RUNTIME"; fi
    run tar -xzf "$TMP/$_file" -C "$RUNTIME/.unpack" --strip-components=1 || fail '解包 Node.js 失败' 'could not unpack Node.js'
    mv "$RUNTIME/.unpack" "$_dest" || fail "写不了 $RUNTIME" "cannot write to $RUNTIME"; rm -f "$TMP/$_file"
    NODE_BIN="$_dest/bin/node"; NPM="$_dest/bin/npm"
    "$NODE_BIN" --version >>"$LOG" 2>&1 || {
        rm -rf "$_dest"
        fail "刚解包的 Node 跑不起来（$OS-${ARCH}）" "the unpacked Node.js does not run ($OS-$ARCH)" \
             '官方 Node 24 需要 macOS 13.5 以上，或 glibc 2.28 以上的 Linux；老系统请自备 Node 22.19+ 后加 --use-system-node' \
             'official Node 24 needs macOS 13.5+, or Linux with glibc 2.28+; on older systems install Node 22.19+ yourself and pass --use-system-node'
    }
}

# ------------------------------------------------------------------ PATH ----

# path_info: sets ON_PATH, RC (config file of the current shell) and PATH_LINE.
path_info() {
    ON_PATH=0; case ":$PATH:" in *":$BIN_DIR:"*) ON_PATH=1 ;; esac
    SHELL_NAME=$(basename "${SHELL:-sh}")
    _q=$(printf '%s' "$BIN_DIR" | sed 's/[\\"$`]/\\&/g')   # safe inside double quotes
    BIN_REF=$_q; case "$BIN_DIR" in "$HOME"/*) BIN_REF="\$HOME${_q#"$(printf '%s' "$HOME" | sed 's/[\\"$`]/\\&/g')"}" ;; esac
    PATH_LINE="export PATH=\"$BIN_REF:\$PATH\""
    case "$SHELL_NAME" in
        zsh) RC="${ZDOTDIR:-$HOME}/.zshrc" ;;
        bash)
            if [ "$OS" != darwin ]; then RC="$HOME/.bashrc"
            else   # a new .bash_profile would hide an existing .bash_login or .profile
                RC="$HOME/.bash_profile"
                for _f in .bash_profile .bash_login .profile; do if [ -f "$HOME/$_f" ]; then RC="$HOME/$_f"; break; fi; done
            fi ;;
        fish) RC="${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"; PATH_LINE="fish_add_path \"$BIN_REF\"" ;;
        *) RC="$HOME/.profile" ;;
    esac
}

# other_sema: sets OTHER (first sema on PATH that is not ours), OTHER_PKG, OTHER_FIRST.
other_sema() {
    OTHER=''; OTHER_PKG=''; OTHER_FIRST=0; _ours_seen=0; _ifs=$IFS; IFS=:; set -f
    for _d in $PATH; do
        if [ "$_d" = "$BIN_DIR" ]; then _ours_seen=1; continue; fi
        if [ -n "$_d" ] && [ -f "$_d/sema" ] && [ -x "$_d/sema" ]; then OTHER="$_d/sema"; break; fi
    done
    IFS=$_ifs; set +f
    if [ -z "$OTHER" ]; then return 0; fi
    if [ "$_ours_seen" = 0 ]; then OTHER_FIRST=1; fi
    case "$(readlink "$OTHER" 2>/dev/null || true)" in
        *@sema-ai/cli*) OTHER_PKG='@sema-ai/cli' ;;
        *@sema-agent/cli*) OTHER_PKG='@sema-agent/cli' ;;
        *parallel*) OTHER_PKG=parallel ;;
    esac
}

report_other_sema() {
    if [ -z "$OTHER" ]; then return 0; fi
    _what=$OTHER; if [ -n "$OTHER_PKG" ]; then _what="$OTHER ($OTHER_PKG)"; fi
    printf '\n'
    say "注意：PATH 上还有另一份 sema：$_what" "Note: there is another sema on PATH: $_what"
    if [ "$OTHER_FIRST" = 0 ]; then
        say "  $(tilde "$BIN_DIR") 排在它前面，敲 sema 运行的是刚装的这一份。" "  $(tilde "$BIN_DIR") comes before it, so typing sema runs the one just installed."
    elif [ "$ON_PATH" = 1 ]; then
        say "  它排在 $(tilde "$BIN_DIR") 前面，敲 sema 运行的会是它。把 $(tilde "$BIN_DIR") 挪到 PATH 更前面，或移除它。" "  It comes before $(tilde "$BIN_DIR"), so typing sema runs that one. Move $(tilde "$BIN_DIR") earlier on PATH, or remove the other copy."
    else
        say "  $(tilde "$BIN_DIR") 进 PATH 之前，敲 sema 运行的是它；把它加到 PATH 开头之后，新装的这一份优先。" "  Until $(tilde "$BIN_DIR") is on PATH, typing sema runs that one; once it is at the front of PATH, the new one wins."
    fi
    if [ "$OTHER_PKG" = parallel ]; then say '  那是 GNU parallel 自带的命令，与 Sema Agent 无关，不要删。要用它时可写 parallel --semaphore。' '  That one belongs to GNU parallel and is unrelated; do not remove it. You can also call it as: parallel --semaphore'
    elif [ -n "$OTHER_PKG" ]; then say "  本脚本不会删它。要移除：npm uninstall -g $OTHER_PKG" "  This installer will not delete it. To remove it: npm uninstall -g $OTHER_PKG"
    else say '  本脚本不会删它。' '  This installer will not delete it.'; fi
}

# --------------------------------------------------------------- package ----

# check_pkg: sets PLATFORM and MISSING (required dependencies that are not there) for $CLI_DIR.
check_pkg() {
    _chk=$("$NODE_BIN" -e "$CHECK_JS" "$CLI_DIR" 2>/dev/null) || _chk=$(printf '?\npackage.json')
    PLATFORM=$(printf '%s\n' "$_chk" | head -n 1); MISSING=$(printf '%s\n' "$_chk" | sed 1d | head -n 3 | tr '\n' ' ')
}

# trim_pkg: sets FREED_ZH/EN for the last line. Never fails the install.
trim_pkg() {
    if [ "$KEEP_ALL" = 1 ]; then return 0; fi
    _trim=$("$NODE_BIN" -e "$TRIM_JS" "$CLI_DIR" "$HOLD" 2>>"$LOG") || _trim='kept (the clean-up step did not run)'
    printf 'files for other platforms: %s\n' "$_trim" >>"$LOG"
    case "$_trim" in 'freed 0'*) ;; 'freed '*)
        _mb=$(printf '%s\n' "$_trim" | sed -n '1s/^freed //p')
        FREED_ZH="（清掉别的平台用的文件，省下 ${_mb} MB）"; FREED_EN=" (freed ${_mb} MB of files for other platforms)" ;;
    esac
}
mark_text() { printf '%s\n%s\n%s\n' "$TARGET" "$PLATFORM" "$PKG_DIR"; }

# npm_install: one attempt from $REGISTRY. Leaves npm's output in $TMP/npm.out for npm_cause.
npm_install() {
    _from=$(( $(wc -l <"$LOG") + 1 )); _lvl=warn; if [ "$VERBOSE" = 1 ]; then _lvl=http; fi
    rm -rf "$PKG_DIR/lib/node_modules/@sema-agent"/.cli-*   # leftovers of an interrupted npm
    _rc=0; hb_start
    run env "PATH=${NODE_BIN%/*}:$PATH" NODE_USE_SYSTEM_CA=1 "NODE_COMPILE_CACHE=$TMP/compile-cache" "$NPM" install -g "$PKG_NAME@$TARGET" --prefix "$PKG_DIR" --registry "$REGISTRY" \
        --include=optional --no-fund --no-audit --no-update-notifier --loglevel="$_lvl" </dev/null || _rc=1
    hb_stop
    tail -n "+$_from" "$LOG" >"$TMP/npm.out"
    return "$_rc"
}

# npm_cause: read $TMP/npm.out and set CAUSE_ZH/EN, HINT_ZH/EN, and OTHER_SOURCE=1 when another source may help.
# shellcheck disable=SC2016   # the hints show commands for the user to paste
npm_cause() {
    seen() { grep -qE "$1" "$TMP/npm.out"; }
    OTHER_SOURCE=0
    if seen 'ENOSPC|no space left'; then
        CAUSE_ZH='磁盘写满了'; CAUSE_EN='the disk is full'; HINT_ZH='腾出空间后重跑'; HINT_EN='free some space and re-run'
    elif seen 'root-owned files'; then
        CAUSE_ZH='npm 的缓存目录里有属于 root 的文件'; CAUSE_EN='your npm cache holds files that belong to root'
        HINT_ZH='把缓存目录改回自己名下后重跑：sudo chown -R "$(id -un)" "$(npm config get cache)"（缺省是 ~/.npm）'
        HINT_EN='take the cache back, then re-run: sudo chown -R "$(id -un)" "$(npm config get cache)" (default: ~/.npm)'
    elif seen 'code (EACCES|EPERM|EROFS)'; then
        CAUSE_ZH='没有权限写某个文件'; CAUSE_EN='no permission to write a file'
        HINT_ZH='看日志里 path 那一行是哪个文件，把它改回自己名下；不要用 sudo 重跑'; HINT_EN='find the file on the "path" line of the log and make it yours again; do not re-run with sudo'
    elif seen 'code (EBUSY|ETXTBSY|ENOTEMPTY)'; then
        CAUSE_ZH='有文件正被占用，或上次安装留下了残余'; CAUSE_EN='some files are in use or left over from an earlier install'
        HINT_ZH='关掉正在运行的 sema 再重跑；仍不行就先 --uninstall'; HINT_EN='close every running sema and re-run; if that fails, run --uninstall first'
    elif seen 'SELF_SIGNED|UNABLE_TO_VERIFY|UNABLE_TO_GET_ISSUER|CERT_|ERR_TLS|certificate'; then
        OTHER_SOURCE=1; CAUSE_ZH='TLS 证书不被信任'; CAUSE_EN='the TLS certificate is not trusted'
        HINT_ZH='多半是公司代理换了证书：把 NODE_EXTRA_CA_CERTS 指向公司的 CA 文件后重跑'; HINT_EN='a company proxy probably re-signs TLS: set NODE_EXTRA_CA_CERTS to its CA file and re-run'
    elif seen 'code (E401|E403|ENEEDAUTH)'; then
        OTHER_SOURCE=1; CAUSE_ZH='下载源拒绝了访问（401 或 403）'; CAUSE_EN='the source refused access (401 or 403)'
        HINT_ZH='检查 ~/.npmrc 里给这个源写的登录令牌，过期的删掉'; HINT_EN='check the login token for this source in ~/.npmrc and remove it if it has expired'
    elif seen 'code (ETARGET|E404)|notarget'; then
        OTHER_SOURCE=1; CAUSE_ZH='这个源上没有要装的版本'; CAUSE_EN='this source does not have the version'
        HINT_ZH='核对版本号；也看看 ~/.npmrc 里有没有 before 或 min-release-age'; HINT_EN='check the version number, and ~/.npmrc for "before" or "min-release-age"'
    elif [ -n "${https_proxy:-}${HTTPS_PROXY:-}" ] && seen 'code (E[A-Z]*(CONN|TIMEDOUT|NOTFOUND|AGAIN|SOCKET|PROXY)|E407|ERR_SOCKET)|tunneling|network'; then
        OTHER_SOURCE=1; CAUSE_ZH='经由代理的连接失败'; CAUSE_EN='the connection through your proxy failed'
        HINT_ZH='检查环境变量 https_proxy 指的代理是否开着，不需要代理就取消它'; HINT_EN='check that the proxy in https_proxy is up, or unset it if you do not need one'
    elif seen 'code (E[A-Z]*(CONN|TIMEDOUT|NOTFOUND|AGAIN|SOCKET)|ERR_SOCKET|E5[0-9][0-9])|network'; then
        OTHER_SOURCE=1; CAUSE_ZH='网络连接失败'; CAUSE_EN='the network connection failed'
        HINT_ZH='检查网络后重跑；只能经代理上网的话设好 https_proxy'; HINT_EN='check your network and re-run; if you can only get out through a proxy, set https_proxy'
    else
        OTHER_SOURCE=1; CAUSE_ZH='原因见日志'; CAUSE_EN='see the log for the reason'
        HINT_ZH='加 --verbose 重跑看全过程；重跑是安全的'; HINT_EN='re-run with --verbose to watch it; re-running is safe'
    fi
}

# check_space: stop when a disk is too small. Measured: package 540 MB (before the clean-up), Node.js 210 MB plus
# a 50 MB archive, npm cache 180 MB. An update keeps the old copy until the new one is in. Some room is added.
check_space() {
    case "$PKG_STATE" in ok) _need=50; _cneed=0 ;; new) _need=700; _cneed=250 ;; *) _need=1250; _cneed=250 ;; esac
    if [ "$NODE_MODE" = download ]; then _need=$((_need + 300)); fi
    _cache=${npm_config_cache:-${NPM_CONFIG_CACHE:-}}
    if [ -z "$_cache" ] && [ -f "$HOME/.npmrc" ]; then _cache=$(sed -n 's/^ *cache *= *//p' "$HOME/.npmrc" | tail -n 1); fi
    _cache=$(abspath "${_cache:-$HOME/.npm}")
    volume "$ROOT"; _rootdev=$_dev
    if [ "$_cneed" != 0 ]; then
        volume "$_cache"
        if [ "$_dev" = "$_rootdev" ]; then _need=$((_need + _cneed)); else need_space "$_cneed" 'npm 缓存' 'the npm cache' 'npm_config_cache'; fi
    fi
    volume "$ROOT"; need_space "$_need" 'Sema' 'Sema' 'SEMA_INSTALL_ROOT'
}
# volume PATH: sets _dev, _free (MB) and _mount for the disk PATH is or will be on.
volume() {
    _at=$1; while [ ! -d "$_at" ]; do _at=${_at%/*}; if [ -z "$_at" ]; then _at=/; fi; done
    _df=$(df -Pk "$_at" 2>/dev/null | sed -n 2p); _dev=$(printf '%s' "$_df" | sed 's/ .*//')
    _free=$(printf '%s' "$_df" | sed -n 's/^.* \([0-9][0-9]*\)  *[0-9]*%.*/\1/p'); _mount=$(printf '%s' "$_df" | sed 's/^.*%  *//')
    if [ -n "$_free" ]; then _free=$((_free / 1024)); fi
}
# need_space MB WHAT_ZH WHAT_EN VARIABLE: compare with the last volume.
need_space() {
    if [ -z "$_free" ] || [ "$_free" -ge "$1" ]; then return 0; fi
    fail "磁盘空间不够：${2}要放在 ${_mount}，需要约 $1 MB，只剩 $_free MB，还差 $(($1 - _free)) MB" \
         "not enough disk space on $_mount for $3: about $1 MB needed, $_free MB free, $(($1 - _free)) MB short" \
         "腾出空间后重跑，或用 $4 换到别的盘" "free some space and re-run, or point $4 to another disk"
}

# ------------------------------------------------------------- uninstall ----

uninstall() {
    if [ "$PREFIX_SET" = 0 ] && [ -f "$MARK_FILE" ]; then   # installed with --prefix: the mark remembers where
        _p=$(sed -n 3p "$MARK_FILE"); if [ -n "$_p" ]; then PKG_DIR=$_p; CLI_DIR="$PKG_DIR/lib/node_modules/$PKG_NAME"; fi
    fi
    say '卸载 Sema Agent（只删程序）' 'Uninstalling Sema Agent (program files only)'
    _launcher="$BIN_DIR/.not-ours"   # only remove a launcher this script wrote
    if ours "$BIN_DIR/sema"; then _launcher="$BIN_DIR/sema"; fi
    # A prefix shared with other npm packages is not ours to clean up.
    if [ "$PKG_DIR" != "$ROOT/pkg" ] && [ -d "$CLI_DIR" ] && [ "$(sed -n 3p "$MARK_FILE" 2>/dev/null)" != "$PKG_DIR" ]; then
        fail "$PKG_DIR 里的 $PKG_NAME 不是本脚本装的，没有动它" "$PKG_NAME in $PKG_DIR was not installed by this script; nothing was removed" \
             "要移除：npm uninstall -g $PKG_NAME --prefix \"$PKG_DIR\"" "to remove it: npm uninstall -g $PKG_NAME --prefix \"$PKG_DIR\""
    fi
    _npmbin="$PKG_DIR/bin/.not-ours"; _npmlock=$_npmbin
    case "$(readlink "$PKG_DIR/bin/sema" 2>/dev/null || true)" in *@sema-agent/cli/*) _npmbin="$PKG_DIR/bin/sema" ;; esac
    if [ "$PKG_DIR" = "$ROOT/pkg" ]; then _npmlock="$PKG_DIR/lib/node_modules/.package-lock.json"; fi
    _n=0
    for _p in "$CLI_DIR" "$PKG_DIR/lib/node_modules/@sema-agent"/.cli-* "$_npmbin" "$_npmlock" "$_launcher" "$BIN_DIR/sema.new" "$RUNTIME/.unpack" "$RUNTIME"/node-v* "$HOLD" "$MARK_FILE" "$ROOT/install.log"; do
        if [ ! -e "$_p" ] && [ ! -L "$_p" ]; then continue; fi
        _n=$((_n + 1))
        if [ "$DRY" = 1 ]; then say "  将删除 $(tilde "$_p")" "  would remove $(tilde "$_p")"
        else
            rm -rf "$_p" || fail "删不掉 $_p" "cannot remove $_p" '看看它属于谁；以前用 sudo 装过的话，先把它改回自己名下' 'check who owns it; if it was installed with sudo, make it yours first'
            say "  已删除 $(tilde "$_p")" "  removed $(tilde "$_p")"
        fi
    done
    if [ "$DRY" != 1 ]; then  # drop the directories this left empty
        rmdir "$PKG_DIR/lib/node_modules/@sema-agent" "$PKG_DIR/lib/node_modules" "$PKG_DIR/lib" "$PKG_DIR/bin" "$ROOT/pkg" "$RUNTIME" "$BIN_DIR" 2>/dev/null || true
    fi
    if [ "$_n" = 0 ]; then say '  没有找到已安装的程序。' '  Nothing installed was found.'; fi
    _data=${SEMA_CONFIG_DIR:-$HOME/.sema}
    say "保留未动：$(tilde "$_data") 里的配置、凭据与会话。不再需要的话，请自己删掉这个目录。" \
        "Kept: settings, credentials and sessions in $(tilde "$_data"). Delete that folder yourself if you no longer want them."
    if [ -f "$RC" ] && grep -qF "$BIN_REF" "$RC" 2>/dev/null; then
        say "$(tilde "$RC") 里还有一行 PATH 设置，可以手动删掉。" "$(tilde "$RC") still has a PATH line for Sema; remove it by hand if you like."
    fi
}

# ------------------------------------------------------------------ main ----

main() {
    PKG_DIR=${SEMA_PREFIX:-}; BIN_DIR=${SEMA_BIN_DIR:-}
    WANT_VERSION=${SEMA_VERSION:-latest}; REGION=${SEMA_REGION:-auto}
    NODE_PREF=${SEMA_NODE:-auto}; NODE_PIN=${SEMA_NODE_VERSION:-}; NODE_PIN=${NODE_PIN#v}
    ACTION=install; LOG=''; TMP=''; HB=''; NPM=''; FREED_ZH=''; FREED_EN=''; VERBOSE=0; C_BOLD=''; C_OK=''; C_ERR=''; C_DIM=''; C_OFF=''
    UI_LANG=${SEMA_LANG:-}
    if [ -z "$UI_LANG" ]; then
        case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in zh*) UI_LANG=zh ;; *) UI_LANG=en ;; esac
    fi
    _prev=''   # --lang counts from the start, so that --help and early errors use it wherever it stands
    for _a in "$@"; do
        case "$_prev$_a" in --lang=zh | --langzh) UI_LANG=zh ;; --lang=en | --langen) UI_LANG=en ;; esac
        _prev=''; if [ "$_a" = --lang ]; then _prev=$_a; fi
    done
    if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
        C_BOLD=$(printf '\033[1m'); C_OK=$(printf '\033[32m'); C_ERR=$(printf '\033[31m')
        C_DIM=$(printf '\033[2m'); C_OFF=$(printf '\033[0m')
    fi

    if [ -z "${HOME:-}" ]; then fail '没有设置 HOME' 'HOME is not set'; fi
    ROOT=$(abspath "${SEMA_INSTALL_ROOT:-$HOME/.sema}")
    DRY=$(flag SEMA_DRY_RUN "${SEMA_DRY_RUN:-}"); VERBOSE=$(flag SEMA_VERBOSE "${SEMA_VERBOSE:-}")
    MODIFY_PATH=$(flag SEMA_MODIFY_PATH "${SEMA_MODIFY_PATH:-}")
    ALLOW_UNVERIFIED=$(flag SEMA_ALLOW_UNVERIFIED_NODE "${SEMA_ALLOW_UNVERIFIED_NODE:-}")
    KEEP_ALL=$(flag SEMA_KEEP_ALL_PLATFORMS "${SEMA_KEEP_ALL_PLATFORMS:-}")
    ONBOARD=$(flag SEMA_NO_ONBOARD "${SEMA_NO_ONBOARD:-}"); ONBOARD=$((1 - ONBOARD))

    while [ $# -gt 0 ]; do
        case "$1" in
            --version | --prefix | --region | --lang)   # accept "--opt value" as "--opt=value"
                if [ $# -lt 2 ]; then fail "$1 后面要跟一个值" "$1 needs a value"; fi
                case "$2" in '' | -*) fail "$1 后面要跟一个值，现在跟着的是：$2" "$1 needs a value, got: $2" ;; esac
                _k=$1; _val=$2; shift 2; set -- "$_k=$_val" "$@"; continue ;;
        esac
        case "$1" in
            --dry-run) DRY=1 ;;
            --version= | --prefix= | --region= | --lang=) fail "${1%=} 后面要跟一个值" "${1%=} needs a value" ;;
            --version=*) WANT_VERSION=${1#*=} ;;
            --prefix=*) PKG_DIR=${1#*=} ;;
            --region=*) REGION=${1#*=} ;;
            --lang=*) UI_LANG=${1#*=} ;;
            --use-system-node) NODE_PREF=system ;;
            --managed-node) NODE_PREF=managed ;;
            --allow-unverified-node) ALLOW_UNVERIFIED=1 ;;
            --modify-path) MODIFY_PATH=1 ;;
            --keep-all-platforms) KEEP_ALL=1 ;;
            --no-onboard) ONBOARD=0 ;;
            --uninstall) ACTION=uninstall ;;
            --verbose) VERBOSE=1 ;;
            --help | -h) usage; exit 0 ;;
            *) fail "不认识的开关：$1" "unknown option: $1" '看全部开关：sh install.sh --help' 'list the options with: sh install.sh --help' ;;
        esac
        shift
    done
    case "$UI_LANG" in zh | en) ;; *) UI_LANG=en ;; esac
    case "$REGION" in cn | global | auto) ;; *) fail "--region 只能是 cn、global 或 auto" '--region must be cn, global or auto' ;; esac
    case "$WANT_VERSION" in '' | *[!A-Za-z0-9._-]*) fail "版本号写法不对：$WANT_VERSION" "not a valid version: $WANT_VERSION" ;; esac
    case "$NODE_PREF" in auto | system | managed) ;; *) fail 'SEMA_NODE 只能是 auto、system 或 managed' 'SEMA_NODE must be auto, system or managed' ;; esac
    if [ -n "$NODE_PIN" ] && ! printf '%s\n' "$NODE_PIN" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
        fail "SEMA_NODE_VERSION 写法不对：$NODE_PIN" "not a valid SEMA_NODE_VERSION: $NODE_PIN" '写完整的版本号，比如 24.24.0' 'use a full version such as 24.24.0'
    fi
    if [ -n "$NODE_PIN" ] && ! node_fits "v$NODE_PIN"; then fail "Sema 不支持 Node ${NODE_PIN}，需要 22.19+（22.x）或 24+" "Sema does not support Node $NODE_PIN; it needs 22.19+ (22.x) or 24+"; fi
    PREFIX_SET=0; if [ -n "$PKG_DIR" ]; then PREFIX_SET=1; fi
    PKG_DIR=$(abspath "${PKG_DIR:-$ROOT/pkg}"); BIN_DIR=$(abspath "${BIN_DIR:-$ROOT/bin}")
    case "$ROOT$PKG_DIR$BIN_DIR" in *"
"*) fail '安装路径里不能有换行' 'install paths must not contain a line break' ;; esac
    if [ "$BIN_DIR" = "$PKG_DIR/bin" ]; then   # npm puts its own "sema" there; the two would overwrite each other
        fail "$BIN_DIR 是 npm 放命令的地方，启动脚本不能也放在这里" "$BIN_DIR is where npm puts its commands, so the launcher cannot go there too" '换一个 --prefix 或 SEMA_BIN_DIR' 'choose another --prefix or SEMA_BIN_DIR'
    fi
    RUNTIME="$ROOT/runtime"; CLI_DIR="$PKG_DIR/lib/node_modules/$PKG_NAME"; MARK_FILE="$ROOT/.installed"; HOLD="$ROOT/.other-platforms"

    case "$(uname -s)" in
        Darwin) OS=darwin ;;
        Linux) OS=linux ;;
        *) fail "不支持的系统：$(uname -s)。Windows 请用 install.ps1" "unsupported system: $(uname -s). On Windows use install.ps1" ;;
    esac
    case "$(uname -m)" in
        arm64 | aarch64) ARCH=arm64 ;;
        x86_64 | amd64) ARCH=x64 ;;
        *) fail "不支持的处理器架构：$(uname -m)" "unsupported CPU architecture: $(uname -m)" ;;
    esac
    # A translated (Rosetta) shell on Apple silicon reports x86_64; use the native build.
    if [ "$OS" = darwin ] && [ "$ARCH" = x64 ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = 1 ]; then ARCH=arm64; fi
    path_info

    if [ "$ACTION" = uninstall ]; then uninstall; exit 0; fi

    if command -v curl >/dev/null 2>&1; then DL=curl
    elif command -v wget >/dev/null 2>&1; then DL=wget
    else fail '需要 curl 或 wget，两样都没找到' 'curl or wget is required and neither was found'; fi

    printf '%sSema Agent%s  %s\n\n' "$C_BOLD" "$C_OFF" "$(say '安装脚本' 'installer')"
    # shellcheck disable=SC2012
    if [ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ] && [ "$DRY" != 1 ] && [ "$(ls -ldn "$HOME" | awk '{ print $3 }')" != 0 ]; then
        fail "请不要用 sudo 运行：装出来的文件会归 root，你自己反而用不了" 'do not run this with sudo: the files would belong to root and you could not use them' \
             '去掉 sudo 再跑一次；确实要装给 root 用，写 sudo -H sh' 'run the same command again without sudo; to install for root itself, use sudo -H sh'
    fi
    if { [ -e "$BIN_DIR/sema" ] || [ -L "$BIN_DIR/sema" ]; } && ! ours "$BIN_DIR/sema"; then
        fail "$BIN_DIR/sema 已经存在，而且不是本脚本写的，不会覆盖它" "$BIN_DIR/sema exists and was not written by this installer; it will not be overwritten" \
             '用 SEMA_BIN_DIR 换一个目录' 'choose another folder with SEMA_BIN_DIR'
    fi
    if [ "$(id -u)" = 0 ]; then
        say "提醒：你正以 root 运行。Sema 不需要 root，会装进 ${ROOT}，只有 root 能用。" \
            "Heads-up: you are running as root. Sema does not need root; it will go into $ROOT and only root will be able to use it."
    fi

    # ---- work out the plan (read-only: two small registry requests at most) ----
    choose_sources
    pick_node
    other_sema
    TARGET=${RESOLVED:-$WANT_VERSION}
    HAVE=''
    if [ -f "$CLI_DIR/package.json" ]; then
        HAVE=$(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$CLI_DIR/package.json" | head -n 1)
    fi
    # PKG_STATE: new | update | repair | ok. The mark is written only after npm succeeded, so an
    # interrupted install is redone; the dependency check catches files that went missing later.
    PLATFORM="$OS-$ARCH"; MISSING=''
    if [ -z "$HAVE" ]; then PKG_STATE=new
    elif [ "$HAVE" != "$TARGET" ]; then PKG_STATE=update
    else
        PKG_STATE=ok; if [ "$NODE_MODE" != download ]; then check_pkg; fi
        if [ -n "$MISSING" ] || [ "$(cat "$MARK_FILE" 2>/dev/null)" != "$(mark_text)" ]; then PKG_STATE=repair; fi
    fi
    case "$NODE_MODE" in
        system) _node_plan=$(say "用系统的 ${NODE_VER}（${NODE_BIN}）" "system $NODE_VER ($NODE_BIN)") ;;
        managed) _node_plan=$(say "用已装的托管 ${NODE_VER}（$(tilde "$NODE_BIN")）；$NODE_WHY" "managed $NODE_VER already in place ($(tilde "$NODE_BIN")); $NODE_WHY") ;;
        *) _node_plan=$(say "${NODE_WHY}；下载官方 Node ${NODE_PIN:-$NODE_DEFAULT} 到 $(tilde "$RUNTIME")，校验 sha256，不动系统" \
                            "$NODE_WHY; download official Node ${NODE_PIN:-$NODE_DEFAULT} into $(tilde "$RUNTIME"), sha256-checked, system untouched") ;;
    esac
    case "$PKG_STATE" in
        ok) _pkg_plan=$(say "$PKG_NAME@$TARGET 已装好，不重复下载" "$PKG_NAME@$TARGET is already installed; nothing to download") ;;
        repair) _pkg_plan=$(say "$PKG_NAME@${TARGET}，已有的那份不完整或没有完成标记，重装一次" "$PKG_NAME@$TARGET; the copy here is incomplete or has no completion mark, so it is installed again") ;;
        update) _pkg_plan=$(say "$PKG_NAME 从 $HAVE 换到 $TARGET" "$PKG_NAME from $HAVE to $TARGET") ;;
        *) _pkg_plan="$PKG_NAME@$TARGET" ;;
    esac
    if [ "$ON_PATH" = 1 ]; then _path_plan=$(say "$(tilde "$BIN_DIR") 已在 PATH 里" "$(tilde "$BIN_DIR") is already on PATH")
    elif [ "$MODIFY_PATH" = 1 ]; then _path_plan=$(say "把 $(tilde "$BIN_DIR") 写进 $(tilde "$RC")" "add $(tilde "$BIN_DIR") to $(tilde "$RC")")
    else _path_plan=$(say "$(tilde "$BIN_DIR") 不在 PATH 里；装完告诉你加哪一行，不改任何配置文件" "$(tilde "$BIN_DIR") is not on PATH; you will get the line to add, no config file is edited"); fi
    say '安装计划' 'Plan'
    say "  程序包    $_pkg_plan"                          "  Package    $_pkg_plan"
    say "  下载源    $REGISTRY${REGION_WHY:+（${REGION_WHY}）}" "  Source     $REGISTRY${REGION_WHY:+ ($REGION_WHY)}"
    say "  Node.js   $_node_plan"                         "  Node.js    $_node_plan"
    say "  装到      $(tilde "$PKG_DIR")"                 "  Location   $(tilde "$PKG_DIR")"
    say "  命令      $(tilde "$BIN_DIR/sema")"            "  Command    $(tilde "$BIN_DIR/sema")"
    say "  PATH      $_path_plan"                         "  PATH       $_path_plan"
    say '  不会做    sudo、改系统 Node、改全局 npm、删别处的 sema' "  Never      sudo, changes to system Node or global npm, deleting another sema"
    printf '\n'

    if [ "$DRY" = 1 ]; then
        say '将执行（--dry-run，以下都没有执行）：' 'Would run (--dry-run: none of this was executed):'
        if [ "$NODE_MODE" = download ]; then
            printf '  download  %s/v%s/node-v%s-%s-%s.tar.gz  (sha256-checked)\n' "$NODE_MIRROR" "${NODE_PIN:-$NODE_DEFAULT}" "${NODE_PIN:-$NODE_DEFAULT}" "$OS" "$ARCH"
        fi
        if [ "$PKG_STATE" != ok ]; then
            printf '  npm install -g %s@%s --prefix %s --registry %s\n' "$PKG_NAME" "$TARGET" "$(tilde "$PKG_DIR")" "$REGISTRY"
            if [ "$KEEP_ALL" != 1 ]; then printf '  remove    image-library files for other platforms (about 215 MB)\n'; fi
        fi
        printf '  write     %s\n  verify    %s --version\n' "$(tilde "$BIN_DIR/sema")" "$(tilde "$BIN_DIR/sema")"
        report_other_sema
        exit 0
    fi

    # ---- from here on the disk changes ----
    mkdir -p "$ROOT" "$BIN_DIR" "$PKG_DIR" 2>/dev/null || fail "建不了目录 $ROOT" "cannot create $ROOT" \
        '确认家目录可写，或用 SEMA_INSTALL_ROOT 换个位置；不要用 sudo' 'make sure your home directory is writable or set SEMA_INSTALL_ROOT; do not use sudo'
    check_space
    if ! (: >"$ROOT/install.log") 2>/dev/null; then   # the subshell matters: a failed redirect on ":" ends dash
        fail "写不了 ${ROOT}（可能以前用 sudo 装过）" "cannot write to $ROOT (was it installed with sudo before?)" \
             "把它改回自己名下：sudo chown -R \"\$(id -un)\" \"$ROOT\"" "take it back: sudo chown -R \"\$(id -un)\" \"$ROOT\""
    fi
    LOG="$ROOT/install.log"
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/sema-install.XXXXXX" 2>>"$LOG") || { TMP=''; fail '建不了临时目录' 'cannot create a temporary directory' '检查 TMPDIR 指向的目录' 'check the folder TMPDIR points to'; }
    trap cleanup EXIT; trap 'exit 130' INT TERM HUP
    printf 'sema installer  %s  %s-%s  target %s@%s  registry %s\n' "$(date)" "$OS" "$ARCH" "$PKG_NAME" "$TARGET" "$REGISTRY" >>"$LOG"

    # [1/4] Node.js
    _t0=$(date +%s)
    if [ "$NODE_MODE" = download ]; then
        step 1 "Node.js：下载官方 Node ${NODE_PIN:-$NODE_DEFAULT}（约 50 MB）并校验 ..." "Node.js: downloading official Node ${NODE_PIN:-$NODE_DEFAULT} (about 50 MB) and verifying ..."
        download_node
        if [ -z "$NODE_SUM_NOTE" ]; then _sum=$(say 'sha256 校验通过' 'sha256 verified')
        else _sum=$(say '没有独立校验：校验值来自同一个镜像' 'NOT verified independently: the checksum came from the same mirror'); fi
        say "      已装 ${NODE_VER}，${_sum}，在 $(tilde "$RUNTIME/node-$NODE_VER")（$(( $(date +%s) - _t0 )) 秒）" \
            "      $NODE_VER in place, $_sum, at $(tilde "$RUNTIME/node-$NODE_VER") ($(( $(date +%s) - _t0 ))s)"
    else
        step 1 "Node.js：$_node_plan" "Node.js: $_node_plan"
    fi
    if [ -z "$NPM" ]; then NPM="${NODE_BIN%/*}/npm"; fi

    # [2/4] the package
    _t0=$(date +%s); check_pkg
    if [ "$PKG_STATE" = ok ] && [ -z "$MISSING" ] && [ "$(cat "$MARK_FILE")" = "$(mark_text)" ]; then
        step 2 "程序包：$PKG_NAME@$TARGET 已装好，跳过" "Package: $PKG_NAME@$TARGET already installed, skipped"
    else
        step 2 "程序包：安装 $PKG_NAME@${TARGET}（约 530 MB，一般几分钟）..." "Package: installing $PKG_NAME@$TARGET (about 530 MB, usually a few minutes) ..."
        rm -f "$MARK_FILE"
        if [ "$HAVE" = "$TARGET" ] && [ -n "$MISSING" ]; then rm -rf "$CLI_DIR"; fi   # damaged: start clean
        if [ -z "${https_proxy:-}${HTTPS_PROXY:-}" ] && [ -n "${all_proxy:-${ALL_PROXY:-}}" ]; then   # npm does not read all_proxy
            https_proxy=${all_proxy:-$ALL_PROXY}; export https_proxy
        fi
        if ! npm_install; then
            npm_cause
            _zh="${REGISTRY}：$CAUSE_ZH"; _en="$REGISTRY: $CAUSE_EN"
            if [ -z "$ALT_REGISTRY" ] || [ "$OTHER_SOURCE" = 0 ]; then
                fail "npm 安装 $PKG_NAME@$TARGET 失败（${_zh}）" "npm could not install $PKG_NAME@$TARGET ($_en)" "$HINT_ZH" "$HINT_EN"
            fi
            say "      没装成（${_zh}）。换 $ALT_REGISTRY 再试一次 ..." "      that failed ($_en). Trying $ALT_REGISTRY once ..."
            REGISTRY=$ALT_REGISTRY
            if ! npm_install; then
                npm_cause
                fail "npm 安装 $PKG_NAME@$TARGET 失败，两个源都试过了：${_zh}；${REGISTRY}：$CAUSE_ZH" \
                     "npm could not install $PKG_NAME@$TARGET from either source: $_en; $REGISTRY: $CAUSE_EN" "$HINT_ZH" "$HINT_EN"
            fi
            say "      换源后装好了：$REGISTRY" "      installed from the other source: $REGISTRY"
        fi
        check_pkg
        if [ -n "$MISSING" ]; then
            fail "npm 说装好了，但缺依赖：$MISSING" "npm reported success, but dependencies are missing: $MISSING" '先 --uninstall 再重装；仍不行请带上日志反馈' 'run with --uninstall, then install again; if it still fails, report it with the log'
        fi
        trim_pkg
        mark_text >"$MARK_FILE" || fail "写不了 $ROOT" "cannot write to $ROOT"
        say "      完成（$(( $(date +%s) - _t0 )) 秒）" "      done ($(( $(date +%s) - _t0 ))s)"
    fi

    # [3/4] launcher and PATH. The launcher runs the Node.js chosen above and falls back to the
    # node on PATH if that one has gone away. Whatever lies inside the install root is found
    # relative to the launcher itself, so the folder can be moved or linked to.
    _head=''; _node=$(sq "$NODE_BIN"); _entry=$(sq "$CLI_DIR/sema.js")
    if [ "$BIN_DIR" = "$ROOT/bin" ]; then
        # shellcheck disable=SC2016   # written into the launcher as is
        _head='sema_self=$0
case "$sema_self" in */*) ;; *) sema_self=./$sema_self ;; esac
while [ -L "$sema_self" ]; do
    sema_link=$(readlink "$sema_self")
    case "$sema_link" in /*) sema_self=$sema_link ;; *) sema_self=${sema_self%/*}/$sema_link ;; esac
done
sema_root=$(CDPATH="" cd -- "${sema_self%/*}/.." && pwd -P) || exit 127'
        case "$NODE_BIN" in "$ROOT"/*) _node="\"\$sema_root\"$(sq "${NODE_BIN#"$ROOT"}")" ;; esac
        case "$CLI_DIR" in "$ROOT"/*) _entry="\"\$sema_root\"$(sq "${CLI_DIR#"$ROOT"}/sema.js")" ;; esac
    fi
    cat >"$BIN_DIR/sema.new" <<EOF || fail "写不了 $BIN_DIR" "cannot write to $BIN_DIR"
#!/bin/sh
# Sema launcher, written by the Sema installer ($MARK). Re-run the installer to regenerate it.
$_head
sema_node=$_node
if [ ! -x "\$sema_node" ]; then
    sema_node=\$(command -v node) || { echo "sema: its Node.js is gone. Run the Sema installer again." >&2; exit 127; }
fi
exec "\$sema_node" $_entry "\$@"
EOF
    if ! { chmod 755 "$BIN_DIR/sema.new" && mv -f "$BIN_DIR/sema.new" "$BIN_DIR/sema"; } 2>>"$LOG"; then fail "写不了 $BIN_DIR/sema" "cannot write $BIN_DIR/sema"; fi
    _path_done=''
    if [ "$ON_PATH" = 0 ] && [ "$MODIFY_PATH" = 1 ]; then
        if [ -f "$RC" ] && grep -qF "$BIN_REF" "$RC"; then _path_done=$(say "；$(tilde "$RC") 里已有 PATH 那一行，没有重复写" "; $(tilde "$RC") already has the PATH line, not added twice")
        else
            if (mkdir -p "$(dirname "$RC")" && printf '\n# Added by the Sema installer\n%s\n' "$PATH_LINE" >>"$RC") 2>>"$LOG"; then
                _path_done=$(say "；已把 PATH 那一行写进 $(tilde "$RC")" "; PATH line added to $(tilde "$RC")")
            else MODIFY_PATH=0; _path_done=$(say "；$(tilde "$RC") 写不进去" "; could not write $(tilde "$RC")"); fi
        fi
    fi
    step 3 "命令：已写入 $(tilde "$BIN_DIR/sema")$_path_done" "Command: wrote $(tilde "$BIN_DIR/sema")$_path_done"

    # [4/4] verify the copy just installed, by absolute path
    if ! _out=$("$BIN_DIR/sema" --version 2>>"$LOG"); then
        printf '%s\n' "$_out" >>"$LOG"
        fail "$BIN_DIR/sema --version 没跑通" "$BIN_DIR/sema --version did not run" '先 --uninstall 再重装；仍不行请带上日志反馈' 'run with --uninstall, then install again; if it still fails, report it with the log'
    fi
    step 4 "验证：$(tilde "$BIN_DIR/sema") --version 输出 ${_out}，依赖齐全" "Verify: $(tilde "$BIN_DIR/sema") --version prints $_out, no dependency missing"
    if [ "$NODE_MODE" != system ]; then   # drop managed runtimes this install no longer uses
        for _d in "$RUNTIME"/node-v*; do
            if [ -d "$_d" ] && [ "$_d" != "$RUNTIME/node-$NODE_VER" ]; then rm -rf "$_d" 2>/dev/null || :; fi
        done
    fi

    # ---- success path only ----
    printf '\n%s' "$C_OK"; say "Sema Agent 装好了。${_out}${FREED_ZH}" "Sema Agent is installed. ${_out}${FREED_EN}"; printf '%s' "$C_OFF"
    if [ "$ON_PATH" = 0 ]; then
        if [ "$MODIFY_PATH" = 1 ]; then say "开一个新终端，PATH 才生效。" "Open a new terminal for the PATH change to take effect."
        else
            say "$(tilde "$BIN_DIR") 还不在 PATH 里。把下面这一行加进 $(tilde "$RC")（${SHELL_NAME}），再开一个新终端：" \
                "$(tilde "$BIN_DIR") is not on PATH yet. Add this line to $(tilde "$RC") ($SHELL_NAME), then open a new terminal:"
            printf '\n    %s\n' "$PATH_LINE"
        fi
    fi
    report_other_sema
    printf '\n'
    _cmd=sema; if [ "$ON_PATH" = 0 ] || [ "$OTHER_FIRST" = 1 ]; then _cmd=$(tilde "$BIN_DIR/sema"); fi
    # First-time setup is `sema onboard`; a machine that already has settings goes straight to `sema`.
    _setup=1; if [ -s "${SEMA_CONFIG_DIR:-$HOME/.sema}/settings.json" ]; then _setup=0; fi
    if [ "$_setup" = 1 ]; then
        say "下一步：运行 ${C_BOLD}${_cmd} onboard${C_OFF}" "Next: run ${C_BOLD}${_cmd} onboard${C_OFF}"
        say "${C_DIM}  它会带你接上自己的模型。设置好之后，在项目目录里运行 sema。${C_OFF}" \
            "${C_DIM}  It connects your model. After that, run sema in your project directory.${C_OFF}"
    else
        say "下一步：在项目目录里运行 ${C_BOLD}${_cmd}${C_OFF}" "Next: run ${C_BOLD}${_cmd}${C_OFF} in your project directory"
    fi

    say "${C_DIM}  更新：重跑同一条安装命令。${C_OFF}" "${C_DIM}  To update: run the same install command again.${C_OFF}"

    # Offer to start right away when a person is at the terminal (skip with --no-onboard).
    if [ "$ONBOARD" = 1 ] && [ -z "${CI:-}" ] && [ -t 1 ] && (: </dev/tty) 2>/dev/null; then
        if [ "$_setup" = 1 ]; then
            printf '\n%s ' "$(say '现在就运行 sema onboard 吗？[Y/n]' 'Run sema onboard now? [Y/n]')"
        else
            printf '\n%s ' "$(say '现在就启动 sema 吗？[Y/n]' 'Start sema now? [Y/n]')"
        fi
        _ans=n; read -r _ans </dev/tty || { _ans=n; printf '\n'; }
        case "$_ans" in
            '' | y | Y | yes | Yes | YES)
                cleanup; trap - EXIT
                if [ "$_setup" = 1 ]; then exec "$BIN_DIR/sema" onboard </dev/tty; fi
                exec "$BIN_DIR/sema" </dev/tty ;;
            *)
                if [ "$_setup" = 1 ]; then
                    say "好的。之后随时运行 ${_cmd} onboard，设置好以后在项目目录里运行 sema。" \
                        "OK. Run ${_cmd} onboard any time, then run sema in your project directory."
                else
                    say "好的。之后在项目目录里运行 ${_cmd}。" "OK. Run ${_cmd} in your project directory any time."
                fi ;;
        esac
    fi
}

{ main "$@"; }

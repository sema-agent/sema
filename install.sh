#!/bin/sh
# Sema Agent installer for macOS and Linux.
#
# What it does
#   1. Finds a Node.js that fits Sema (^22.19.0 || >=24.0.0). If there is none,
#      it downloads the official Node.js build, checks its sha256 against
#      SHASUMS256.txt and unpacks it into Sema's own directory.
#   2. Installs the npm package @sema-agent/cli into ~/.sema/pkg.
#   3. Writes the launcher ~/.sema/bin/sema.
#   4. Runs that launcher with --version to prove the install works.
#
# What it never does
#   - No sudo. Nothing is written outside ~/.sema (npm also uses its own cache).
#   - Does not replace, upgrade or remove your Node.js or global npm packages.
#   - Does not edit shell config files unless you pass --modify-path.
#   - Does not delete another `sema` it finds on PATH; it tells you about it.
#   - Sends nothing anywhere. The only traffic is the downloads listed above.
#
# Usage
#   curl -fsSL https://sema-agent.com/install.sh | sh
#   curl -fsSL https://sema-agent.com/install.sh | sh -s -- --region=cn --no-onboard
#   sh install.sh --help
#
# Everything lives in main(), called on the last line, so a download that is
# cut off half way runs nothing.

set -eu

PKG_NAME='@sema-agent/cli'
NODE_LINE=24                                   # Node.js line used for the managed runtime
REG_GLOBAL='https://registry.npmjs.org'
REG_CN='https://registry.npmmirror.com'
NODE_GLOBAL='https://nodejs.org/dist'
NODE_CN='https://npmmirror.com/mirrors/node'
MARK='sema-installer'                          # tags the files this script writes

# ---------------------------------------------------------------- output ----

# say ZH EN: print one line in the chosen language.
say() { if [ "$UI_LANG" = zh ]; then printf '%s\n' "$1"; else printf '%s\n' "$2"; fi; }
# step N ZH EN: one line per stage.
step() { printf '%s[%s/4]%s ' "$C_BOLD" "$1" "$C_OFF"; say "$2" "$3"; }
# step_begin N ZH EN: start a stage line that a slow stage finishes later with say.
step_begin() {
    printf '%s[%s/4]%s ' "$C_BOLD" "$1" "$C_OFF"
    if [ "$VERBOSE" = 1 ]; then say "$2" "$3"; else printf '%s' "$(say "$2" "$3")"; fi
}
# tilde PATH: show a path under $HOME as ~/...
tilde() { case "$1" in "$HOME"/*) printf '~%s' "${1#"$HOME"}" ;; *) printf '%s' "$1" ;; esac; }

# fail ZH EN [HINT_ZH HINT_EN]: error, last 20 log lines, log path, next step. Exits 1.
fail() {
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

cleanup() { if [ -n "$TMP" ]; then rm -rf "$TMP"; fi; }

usage() {
    if [ "$UI_LANG" = zh ]; then cat <<'EOF'
Sema Agent 安装脚本（macOS / Linux）。装进 ~/.sema，不用 sudo，不动系统的 Node。

用法：sh install.sh [开关]        或    curl -fsSL https://sema-agent.com/install.sh | sh -s -- [开关]

  --dry-run             只打印安装计划，不写磁盘、不下载
  --version <x>         装指定版本（缺省 latest）
  --prefix <目录>       npm 包装到哪里（缺省 ~/.sema/pkg）
  --region=cn|global|auto   下载源；auto 会各探测一次，选通且快的（缺省）
  --use-system-node     只用系统里的 Node，不合用就报错
  --managed-node        一律用 Sema 自带的那份 Node（装在 ~/.sema/runtime）
  --modify-path         把 ~/.sema/bin 写进当前 shell 的配置文件（缺省只提示）
  --no-onboard          装完不询问是否立即启动 sema
  --uninstall           删除程序；~/.sema 里的配置与会话保留
  --lang=zh|en          输出语言（缺省按 LANG / LC_ALL）
  --verbose             把每条命令的输出同时打到屏幕
  --help                显示本说明

环境变量：SEMA_VERSION SEMA_PREFIX SEMA_REGION SEMA_NODE=system|managed
  SEMA_NPM_REGISTRY SEMA_NODE_MIRROR SEMA_NODE_VERSION SEMA_INSTALL_ROOT
  SEMA_BIN_DIR SEMA_LANG SEMA_DRY_RUN=1 SEMA_VERBOSE=1 SEMA_NO_ONBOARD=1
  SEMA_MODIFY_PATH=1 NO_COLOR
EOF
    else cat <<'EOF'
Sema Agent installer (macOS / Linux). Installs into ~/.sema, no sudo, leaves your Node alone.

Usage: sh install.sh [options]     or    curl -fsSL https://sema-agent.com/install.sh | sh -s -- [options]

  --dry-run             print the plan only; no disk writes, no downloads
  --version <x>         install this version (default: latest)
  --prefix <dir>        where the npm package goes (default: ~/.sema/pkg)
  --region=cn|global|auto   download source; auto probes both and picks the
                        one that answers fastest (default)
  --use-system-node     only use the Node.js already on this machine
  --managed-node        always use Sema's own Node.js (in ~/.sema/runtime)
  --modify-path         add ~/.sema/bin to your shell config (default: only tell you)
  --no-onboard          do not offer to start sema when the install is done
  --uninstall           remove the program; settings and sessions in ~/.sema stay
  --lang=zh|en          output language (default: from LANG / LC_ALL)
  --verbose             also show every command's output on screen
  --help                show this help

Environment: SEMA_VERSION SEMA_PREFIX SEMA_REGION SEMA_NODE=system|managed
  SEMA_NPM_REGISTRY SEMA_NODE_MIRROR SEMA_NODE_VERSION SEMA_INSTALL_ROOT
  SEMA_BIN_DIR SEMA_LANG SEMA_DRY_RUN=1 SEMA_VERBOSE=1 SEMA_NO_ONBOARD=1
  SEMA_MODIFY_PATH=1 NO_COLOR
EOF
    fi
}

# --------------------------------------------------------------- network ----

# fetch URL FILE: download URL to FILE.
fetch() {
    if [ "$DL" = curl ]; then curl -fsSL --connect-timeout 10 --retry 2 -o "$2" "$1"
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
    _ver=$(printf '%s' "$_body" | tr '{}' ',,' | tr ',' '\n' | sed -n 's/^"version":"\([0-9][^"]*\)"$/\1/p' | head -n 1)
    if [ -z "$_ver" ]; then return 1; fi
    printf '%s %s\n' "$_secs" "$_ver"
}

secs() { awk -v t="$1" 'BEGIN { printf "%.1fs", t }'; }

# choose_sources: settle REGION, REGISTRY, NODE_MIRROR and RESOLVED (exact version).
# auto rule: the official registry wins unless it is unreachable, or the mirror
# serves the same version and answers more than twice as fast.
choose_sources() {
    REGISTRY=${SEMA_NPM_REGISTRY:-}; NODE_MIRROR=${SEMA_NODE_MIRROR:-}; RESOLVED=''; REGION_WHY=''
    if [ -n "$REGISTRY" ]; then
        if [ "$REGION" = auto ]; then REGION=global; fi
    elif [ "$REGION" = auto ]; then
        _g=$(probe "$REG_GLOBAL") || _g=''
        _c=''
        if [ -z "$_g" ] || awk -v t="${_g%% *}" 'BEGIN { exit !(t > 1.5) }'; then _c=$(probe "$REG_CN") || _c=''; fi
        if [ -z "$_g" ] && [ -z "$_c" ]; then
            fail "连不上 ${REG_GLOBAL}，也连不上 ${REG_CN}（或两处都没有 $PKG_NAME@${WANT_VERSION}）" \
                 "cannot reach $REG_GLOBAL or $REG_CN (or neither has $PKG_NAME@$WANT_VERSION)" \
                 '检查网络与代理（https_proxy）；内网镜像可用 SEMA_NPM_REGISTRY 指定' \
                 'check your network and proxy (https_proxy); set SEMA_NPM_REGISTRY to use an internal mirror'
        fi
        REGION=global; RESOLVED=${_g#* }
        if [ -n "$_g" ] && [ -n "$_c" ] && [ "${_g#* }" != "${_c#* }" ]; then _c=''; fi   # mirror lags behind: ignore it
        if [ -z "$_g" ] || { [ -n "$_c" ] && awk -v g="${_g%% *}" -v c="${_c%% *}" 'BEGIN { exit !(g > 2 * c) }'; }; then
            REGION=cn; RESOLVED=${_c#* }
        fi
        REGION_WHY="npmjs $(say '不通' 'unreachable')"; if [ -n "$_g" ]; then REGION_WHY="npmjs $(secs "${_g%% *}")"; fi
        if [ -n "$_c" ]; then REGION_WHY="$REGION_WHY, npmmirror $(secs "${_c%% *}")"; fi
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
    _sys=$(command -v node 2>/dev/null || true); _sysver=''
    if [ -n "$_sys" ]; then _sysver=$("$_sys" --version 2>/dev/null || true); fi
    if [ -z "$_sysver" ]; then NODE_WHY=$(say '系统里没有 Node.js' 'no Node.js on this machine')
    elif ! node_fits "$_sysver"; then NODE_WHY=$(say "系统的 Node $_sysver 不在支持范围内" "system Node $_sysver is outside the supported range")
    elif ! command -v npm >/dev/null 2>&1; then NODE_WHY=$(say '系统的 Node 没带 npm' 'system Node has no npm')
    elif [ "$NODE_PREF" = managed ]; then NODE_WHY=$(say '按 --managed-node' 'because of --managed-node')
    else NODE_MODE=system; NODE_BIN=$_sys; NODE_VER=$_sysver; return 0
    fi
    if [ "$NODE_PREF" = system ]; then
        fail "${NODE_WHY}，而你指定了 --use-system-node" "$NODE_WHY, and --use-system-node was given" \
             '装一份 Node 22.19+（22.x）或 24+，或去掉 --use-system-node 让脚本自带一份' \
             'install Node 22.19+ (22.x) or 24+, or drop --use-system-node to let the installer bring its own'
    fi
    for _d in "$RUNTIME"/node-v*; do
        if [ ! -x "$_d/bin/node" ]; then continue; fi
        _mv=$("$_d/bin/node" --version 2>/dev/null || true)
        if [ -n "$NODE_PIN" ] && [ "$_mv" != "v$NODE_PIN" ]; then continue; fi
        if node_fits "$_mv"; then NODE_MODE=managed; NODE_BIN=$_d/bin/node; NODE_VER=$_mv; fi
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
    NODE_MODE=download
}

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -d' ' -f1
    else openssl dgst -sha256 "$1" | sed 's/^.*= *//'; fi
}

# download_node: fetch, verify and unpack Node.js into $RUNTIME. Sets NODE_BIN, NODE_VER.
# The checksum list comes from nodejs.org when it answers, otherwise from the mirror;
# the tarball always comes from $NODE_MIRROR.
download_node() {
    _dir="latest-v$NODE_LINE.x"; if [ -n "$NODE_PIN" ]; then _dir="v$NODE_PIN"; fi
    _suffix="-$OS-$ARCH.tar.gz"; _file=''; _ok=0
    for _src in "$NODE_GLOBAL" "$NODE_MIRROR"; do
        printf 'checksums: %s/%s/SHASUMS256.txt\n' "$_src" "$_dir" >>"$LOG"
        fetch "$_src/$_dir/SHASUMS256.txt" "$TMP/sums" 2>>"$LOG" || continue
        _line=$(grep -- "$_suffix\$" "$TMP/sums" | head -n 1 || true)
        if [ -z "$_line" ]; then continue; fi
        _want=${_line%% *}; _file=${_line##* }; _ver=${_file#node-}; _ver=${_ver%"$_suffix"}
        printf 'tarball: %s/%s/%s\n' "$NODE_MIRROR" "$_ver" "$_file" >>"$LOG"
        if fetch "$NODE_MIRROR/$_ver/$_file" "$TMP/$_file" 2>>"$LOG"; then _ok=1; break; fi
    done
    if [ "$_ok" != 1 ]; then
        fail "下载 Node.js 失败（源：${NODE_MIRROR}）" "could not download Node.js from $NODE_MIRROR" \
             '换个源重跑：--region=cn 或 --region=global；或自己装好 Node 后加 --use-system-node' \
             're-run with --region=cn or --region=global, or install Node yourself and pass --use-system-node'
    fi
    _got=$(sha256_of "$TMP/$_file" 2>>"$LOG" || true)
    printf 'sha256 expected %s\nsha256 actual   %s\n' "$_want" "$_got" >>"$LOG"
    if [ -z "$_got" ] || [ "$_got" != "$_want" ]; then
        fail "$_file 的 sha256 校验没通过，已丢弃" "sha256 mismatch for $_file; the download was discarded" \
             '重跑一次；仍不通过就换源（--region）' 're-run; if it fails again switch source with --region'
    fi
    NODE_VER=$_ver; _dest="$RUNTIME/node-$_ver"
    rm -rf "$RUNTIME/.unpack" "$_dest"; mkdir -p "$RUNTIME/.unpack"
    run tar -xzf "$TMP/$_file" -C "$RUNTIME/.unpack" --strip-components=1 || fail '解包 Node.js 失败' 'could not unpack Node.js'
    mv "$RUNTIME/.unpack" "$_dest"; rm -f "$TMP/$_file"
    NODE_BIN="$_dest/bin/node"
    "$NODE_BIN" --version >>"$LOG" 2>&1 || fail "刚解包的 Node 跑不起来（$OS-${ARCH}）" "the unpacked Node.js does not run ($OS-$ARCH)" \
        'Linux 需要 glibc 2.28 以上；老系统请自备 Node 后加 --use-system-node' \
        'Linux needs glibc 2.28 or newer; on older systems install Node yourself and pass --use-system-node'
}

# ------------------------------------------------------------------ PATH ----

# path_info: sets ON_PATH, RC (config file of the current shell) and PATH_LINE.
path_info() {
    ON_PATH=0; case ":$PATH:" in *":$BIN_DIR:"*) ON_PATH=1 ;; esac
    BIN_REF=$BIN_DIR; case "$BIN_DIR" in "$HOME"/*) BIN_REF="\$HOME${BIN_DIR#"$HOME"}" ;; esac
    SHELL_NAME=$(basename "${SHELL:-sh}"); PATH_LINE="export PATH=\"$BIN_REF:\$PATH\""
    case "$SHELL_NAME" in
        zsh) RC="${ZDOTDIR:-$HOME}/.zshrc" ;;
        bash) if [ "$OS" = darwin ]; then RC="$HOME/.bash_profile"; else RC="$HOME/.bashrc"; fi ;;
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
    if [ -n "$OTHER_PKG" ]; then say "  本脚本不会删它。要移除：npm uninstall -g $OTHER_PKG" "  This installer will not delete it. To remove it: npm uninstall -g $OTHER_PKG"
    else say '  本脚本不会删它。' '  This installer will not delete it.'; fi
}

# ------------------------------------------------------------- uninstall ----

uninstall() {
    say '卸载 Sema Agent（只删程序）' 'Uninstalling Sema Agent (program files only)'
    _launcher="$BIN_DIR/.not-ours"   # only remove a launcher this script wrote
    if [ -f "$BIN_DIR/sema" ] && grep -q "$MARK" "$BIN_DIR/sema" 2>/dev/null; then _launcher="$BIN_DIR/sema"; fi
    _n=0
    for _p in "$CLI_DIR" "$PKG_DIR/bin/sema" "$PKG_DIR/lib/node_modules/.package-lock.json" "$_launcher" "$RUNTIME"/node-v* "$ROOT/install.log"; do
        if [ ! -e "$_p" ] && [ ! -L "$_p" ]; then continue; fi
        _n=$((_n + 1))
        if [ "$DRY" = 1 ]; then say "  将删除 $(tilde "$_p")" "  would remove $(tilde "$_p")"
        else rm -rf "$_p"; say "  已删除 $(tilde "$_p")" "  removed $(tilde "$_p")"; fi
    done
    if [ "$DRY" != 1 ]; then  # drop the directories this left empty
        rmdir "$PKG_DIR/lib/node_modules/@sema-agent" "$PKG_DIR/lib/node_modules" "$PKG_DIR/lib" "$PKG_DIR/bin" "$PKG_DIR" "$RUNTIME" "$BIN_DIR" 2>/dev/null || true
    fi
    if [ "$_n" = 0 ]; then say '  没有找到已安装的程序。' '  Nothing installed was found.'; fi
    say "保留未动：$(tilde "$ROOT") 里的配置、凭据与会话。连数据一起删请自己执行：rm -rf $(tilde "$ROOT")" \
        "Kept: settings, credentials and sessions in $(tilde "$ROOT"). To delete your data too, run: rm -rf $(tilde "$ROOT")"
    if [ -f "$RC" ] && grep -qF "$BIN_REF" "$RC" 2>/dev/null; then
        say "$(tilde "$RC") 里还有一行 PATH 设置，可以手动删掉。" "$(tilde "$RC") still has a PATH line for Sema; remove it by hand if you like."
    fi
}

# ------------------------------------------------------------------ main ----

main() {
    : "${HOME:?HOME is not set}"
    ROOT=${SEMA_INSTALL_ROOT:-$HOME/.sema}
    PKG_DIR=${SEMA_PREFIX:-}; BIN_DIR=${SEMA_BIN_DIR:-}
    WANT_VERSION=${SEMA_VERSION:-latest}; REGION=${SEMA_REGION:-auto}
    NODE_PREF=${SEMA_NODE:-auto}; NODE_PIN=${SEMA_NODE_VERSION:-}
    DRY=${SEMA_DRY_RUN:-0}; VERBOSE=${SEMA_VERBOSE:-0}; MODIFY_PATH=${SEMA_MODIFY_PATH:-0}
    ONBOARD=1; if [ "${SEMA_NO_ONBOARD:-0}" = 1 ]; then ONBOARD=0; fi
    ACTION=install; LOG=''; TMP=''; C_BOLD=''; C_OK=''; C_ERR=''; C_DIM=''; C_OFF=''
    UI_LANG=${SEMA_LANG:-}
    if [ -z "$UI_LANG" ]; then
        case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in zh*) UI_LANG=zh ;; *) UI_LANG=en ;; esac
    fi
    if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
        C_BOLD=$(printf '\033[1m'); C_OK=$(printf '\033[32m'); C_ERR=$(printf '\033[31m')
        C_DIM=$(printf '\033[2m'); C_OFF=$(printf '\033[0m')
    fi

    while [ $# -gt 0 ]; do
        case "$1" in
            --version | --prefix | --region | --lang)   # accept "--opt value" as "--opt=value"
                if [ $# -lt 2 ]; then fail "$1 后面要跟一个值" "$1 needs a value"; fi
                _k=$1; _val=$2; shift 2; set -- "$_k=$_val" "$@"; continue ;;
        esac
        case "$1" in
            --dry-run) DRY=1 ;;
            --version=*) WANT_VERSION=${1#*=} ;;
            --prefix=*) PKG_DIR=${1#*=} ;;
            --region=*) REGION=${1#*=} ;;
            --lang=*) UI_LANG=${1#*=} ;;
            --use-system-node) NODE_PREF=system ;;
            --managed-node) NODE_PREF=managed ;;
            --modify-path) MODIFY_PATH=1 ;;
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
    : "${PKG_DIR:=$ROOT/pkg}" "${BIN_DIR:=$ROOT/bin}"
    case "$PKG_DIR" in /*) ;; *) PKG_DIR="$PWD/$PKG_DIR" ;; esac
    case "$ROOT$PKG_DIR$BIN_DIR" in *"'"*) fail '安装路径里不能有单引号' 'install paths must not contain a single quote' ;; esac
    RUNTIME="$ROOT/runtime"; CLI_DIR="$PKG_DIR/lib/node_modules/$PKG_NAME"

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
    case "$NODE_MODE" in
        system) _node_plan=$(say "用系统的 ${NODE_VER}（${NODE_BIN}）" "system $NODE_VER ($NODE_BIN)") ;;
        managed) _node_plan=$(say "用已装的托管 ${NODE_VER}（$(tilde "$NODE_BIN")）；$NODE_WHY" "managed $NODE_VER already in place ($(tilde "$NODE_BIN")); $NODE_WHY") ;;
        *) _node_plan=$(say "${NODE_WHY}；下载官方 Node ${NODE_PIN:-$NODE_LINE.x} 到 $(tilde "$RUNTIME")，校验 sha256，不动系统" \
                            "$NODE_WHY; download official Node ${NODE_PIN:-$NODE_LINE.x} into $(tilde "$RUNTIME"), sha256-checked, system untouched") ;;
    esac
    if [ -n "$HAVE" ] && [ "$HAVE" = "$TARGET" ]; then _pkg_plan=$(say "$PKG_NAME@$TARGET 已装好，不重复下载" "$PKG_NAME@$TARGET is already installed; nothing to download")
    elif [ -n "$HAVE" ]; then _pkg_plan=$(say "$PKG_NAME $HAVE 升级到 $TARGET" "upgrade $PKG_NAME $HAVE to $TARGET")
    else _pkg_plan="$PKG_NAME@$TARGET"; fi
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
            printf '  download  %s/v<x>/node-v<x>-%s-%s.tar.gz  (sha256: SHASUMS256.txt)\n' "$NODE_MIRROR" "$OS" "$ARCH"
        fi
        if [ "$HAVE" != "$TARGET" ]; then
            printf '  npm install -g %s@%s --prefix %s --registry %s\n' "$PKG_NAME" "$TARGET" "$(tilde "$PKG_DIR")" "$REGISTRY"
        fi
        printf '  write     %s\n  verify    %s --version\n' "$(tilde "$BIN_DIR/sema")" "$(tilde "$BIN_DIR/sema")"
        report_other_sema
        exit 0
    fi

    # ---- from here on the disk changes ----
    mkdir -p "$ROOT" "$BIN_DIR" "$PKG_DIR" 2>/dev/null || fail "建不了目录 $ROOT" "cannot create $ROOT" \
        '确认家目录可写，或用 SEMA_INSTALL_ROOT 换个位置；不要用 sudo' 'make sure your home directory is writable or set SEMA_INSTALL_ROOT; do not use sudo'
    _free=$(df -Pk "$ROOT" 2>/dev/null | awk 'NR == 2 { print $4 }'); _need=450000
    if [ "$NODE_MODE" = download ]; then _need=750000; fi
    case "$_free" in '' | *[!0-9]*) _free=$_need ;; esac
    if [ "$_free" -lt "$_need" ] && [ "$HAVE" != "$TARGET" ]; then
        fail "磁盘空间不够：需要约 $((_need / 1000)) MB，$ROOT 所在分区只剩 $((_free / 1000)) MB" \
             "not enough disk space: about $((_need / 1000)) MB needed, $((_free / 1000)) MB free where $ROOT lives"
    fi
    LOG="$ROOT/install.log"; : >"$LOG"
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/sema-install.XXXXXX"); trap cleanup EXIT; trap 'exit 130' INT TERM
    printf 'sema installer  %s  %s-%s  target %s@%s  registry %s\n' "$(date)" "$OS" "$ARCH" "$PKG_NAME" "$TARGET" "$REGISTRY" >>"$LOG"

    # [1/4] Node.js
    _t0=$(date +%s)
    if [ "$NODE_MODE" = download ]; then
        step_begin 1 "Node.js：下载官方 Node ${NODE_PIN:-$NODE_LINE.x}（约 50 MB）并校验 ..." "Node.js: downloading official Node ${NODE_PIN:-$NODE_LINE.x} (about 50 MB) and verifying ..."
        download_node
        say " 已装 ${NODE_VER}，sha256 校验通过，在 $(tilde "$RUNTIME/node-$NODE_VER")（$(( $(date +%s) - _t0 )) 秒）" \
            " $NODE_VER in place, sha256 verified, at $(tilde "$RUNTIME/node-$NODE_VER") ($(( $(date +%s) - _t0 ))s)"
    else
        step 1 "Node.js：$_node_plan" "Node.js: $_node_plan"
    fi
    NODE_DIR=$(dirname "$NODE_BIN"); NPM="$NODE_DIR/npm"
    if [ ! -x "$NPM" ]; then NPM=$(command -v npm); fi

    # [2/4] the package
    _t0=$(date +%s)
    if [ -n "$HAVE" ] && [ "$HAVE" = "$TARGET" ]; then
        step 2 "程序包：$PKG_NAME@$TARGET 已装好，跳过" "Package: $PKG_NAME@$TARGET already installed, skipped"
    else
        step_begin 2 "程序包：安装 $PKG_NAME@${TARGET}（几百 MB，一般两三分钟）..." "Package: installing $PKG_NAME@$TARGET (a few hundred MB, usually two or three minutes) ..."
        run env "PATH=$NODE_DIR:$PATH" "$NPM" install -g "$PKG_NAME@$TARGET" --prefix "$PKG_DIR" --registry "$REGISTRY" \
            --no-fund --no-audit --no-update-notifier --loglevel=error ||
            fail "npm 安装 $PKG_NAME@$TARGET 失败" "npm could not install $PKG_NAME@$TARGET" \
                 '多半是网络：换源重跑（--region=cn 或 --region=global），或加 --verbose 看全过程。重跑是安全的' \
                 'usually the network: re-run with --region=cn or --region=global, or add --verbose. Re-running is safe'
        say " 完成（$(( $(date +%s) - _t0 )) 秒）" " done ($(( $(date +%s) - _t0 ))s)"
    fi
    if [ ! -f "$CLI_DIR/sema.js" ]; then fail "没找到入口文件 $CLI_DIR/sema.js" "entry file missing: $CLI_DIR/sema.js" '先 --uninstall 再重装' 'run with --uninstall, then install again'; fi

    # [3/4] launcher and PATH. The launcher pins the Node.js chosen above and
    # falls back to the node on PATH if that one has gone away.
    cat >"$BIN_DIR/sema.new" <<EOF
#!/bin/sh
# Sema launcher, written by the Sema installer ($MARK). Re-run the installer to regenerate it.
NODE='$NODE_BIN'
[ -x "\$NODE" ] || NODE=node
exec "\$NODE" '$CLI_DIR/sema.js' "\$@"
EOF
    chmod 755 "$BIN_DIR/sema.new"; mv -f "$BIN_DIR/sema.new" "$BIN_DIR/sema"
    _path_done=''
    if [ "$ON_PATH" = 0 ] && [ "$MODIFY_PATH" = 1 ]; then
        if [ -f "$RC" ] && grep -qF "$BIN_REF" "$RC"; then _path_done=$(say "；$(tilde "$RC") 里已有 PATH 那一行，没有重复写" "; $(tilde "$RC") already has the PATH line, not added twice")
        else
            mkdir -p "$(dirname "$RC")"; printf '\n# Added by the Sema installer\n%s\n' "$PATH_LINE" >>"$RC"
            _path_done=$(say "；已把 PATH 那一行写进 $(tilde "$RC")" "; PATH line added to $(tilde "$RC")")
        fi
    fi
    step 3 "命令：已写入 $(tilde "$BIN_DIR/sema")$_path_done" "Command: wrote $(tilde "$BIN_DIR/sema")$_path_done"

    # [4/4] verify the copy just installed, by absolute path
    if ! _out=$("$BIN_DIR/sema" --version 2>>"$LOG"); then
        printf '%s\n' "$_out" >>"$LOG"
        fail "$BIN_DIR/sema --version 没跑通" "$BIN_DIR/sema --version did not run" '先 --uninstall 再重装；仍不行请带上日志反馈' 'run with --uninstall, then install again; if it still fails, report it with the log'
    fi
    step 4 "验证：$(tilde "$BIN_DIR/sema") --version 输出 $_out" "Verify: $(tilde "$BIN_DIR/sema") --version prints $_out"
    if [ "$NODE_MODE" != system ]; then   # drop managed runtimes this install no longer uses
        for _d in "$RUNTIME"/node-v*; do
            if [ -d "$_d" ] && [ "$_d" != "$RUNTIME/node-$NODE_VER" ]; then rm -rf "$_d"; fi
        done
    fi

    # ---- success path only ----
    printf '\n%s' "$C_OK"; say "Sema Agent 装好了。$_out" "Sema Agent is installed. $_out"; printf '%s' "$C_OFF"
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

    # Offer to start right away when a person is at the terminal (skip with --no-onboard).
    if [ "$ONBOARD" = 1 ] && [ -t 1 ] && (: </dev/tty) 2>/dev/null; then
        if [ "$_setup" = 1 ]; then
            printf '\n%s ' "$(say '现在就运行 sema onboard 吗？[Y/n]' 'Run sema onboard now? [Y/n]')"
        else
            printf '\n%s ' "$(say '现在就启动 sema 吗？[Y/n]' 'Start sema now? [Y/n]')"
        fi
        _ans=n; read -r _ans </dev/tty || { _ans=n; printf '\n'; }
        case "$_ans" in
            '' | y | Y | yes)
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

main "$@"

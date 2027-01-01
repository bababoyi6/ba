#!/usr/bin/env bash
# shellcheck disable=SC2119,SC2120
# Telemt Dual-Hop - three VPS / two native MTProxy links
# TDH_QUEUE_PROTOCOL=1
# TDH_DIRECT_PROTOCOL=1
# TDH_DIRECT_WATCH=1
# Supported OS: Debian 13 (direct: x86_64, relay: x86_64 or aarch64)

set -Eeuo pipefail
umask 077

readonly TDH_VERSION="2.7.1"
# TDH_QUALITY=1
# TDH_MONITOR_FORMAT=1
# TDH_SSH_LOGIN_HOOK=2
# TDH_IDENTITY_FORMAT=1
readonly TDH_CONFIG_SCHEMA="5"
readonly TDH_PROTOCOL_VERSION="1.2.1"
readonly TELEMT_VERSION="3.5.17"
readonly TELEMT_COMMIT="66708d2866f3f3a4541c4fa67984d408e71a8af4"
readonly TELEMT_SHA256_AMD64="0570762ddcd79530d666b09e955b955bb52c9e134cc8b8ed1a0f50ad28d58a0e"
readonly TELEMT_BINARY_SHA256_AMD64="e8ff277bbb8ec4676d6264e593fe2a0d255facec8f1cb305e357a3859198ffd4"
readonly TELEMT_BINARY_SHA256_ARM64="e5ca8befdc1428fcd66537ef04f3a95e5f278ebf3c3dd0d0909ce25a390f502b"
readonly TELEMT_PREVIOUS_VERSION="3.5.16"
readonly TELEMT_PREVIOUS_BINARY_SHA256_AMD64="1954f18faeb9f5838e9444880f2ffb00704c6bd5b2836bc86dd64611537d49b8"
readonly TELEMT_PREVIOUS_BINARY_SHA256_ARM64="ebaec212fd5556ceca7fb0fcc4d3d23c01a8883d20a4cbc567219022d57c2a0b"
readonly TELEMT_LEGACY_VERSION="3.5.5"
readonly TELEMT_LEGACY_BINARY_SHA256_AMD64="cd34e20e9f5c4457579479e321eba2e65496712f0e794df6acb5b63d2ee01dcd"
readonly TELEMT_LEGACY_BINARY_SHA256_ARM64="5f2031447df06a393af7e271a72c5553ea83bff9611d24c441b492236101f857"
readonly TELEMT_SHA256_ARM64="f0d3d06d029f2b21dc66a44069bcc7bd20d32fcb34b5867c5250cee647785de6"
readonly TELEMT_CORE_VERSION_AMD64="3.5.5+tdh.balanced2"
readonly TELEMT_CORE_ARCHIVE_SHA256_AMD64="b4fec3efd10288a9f211ad958337fa314a15486e72fd5c50ab870f22a19737e5"
readonly TELEMT_CORE_BINARY_SHA256_AMD64="5dc5d9b5ac43a0f12a402159e127b3b69e18ccb355c99b0322e73d870d907100"
readonly TELEMT_CORE_URL_AMD64="https://github.com/bababoyi6/ba/releases/download/telemt-core-3.5.5-tdh.balanced2/telemt-3.5.5-tdh.balanced2-x86_64-linux-gnu.tar.gz"
readonly TELEMT_SECURITY2_VERSION_AMD64="3.5.5+tdh.balanced2.security2.2"
readonly TELEMT_SECURITY2_ARCHIVE_SHA256_AMD64="38b6bf95c6fd02c6ee3f160aac11163808d7f80ecc0c0702a08edc37c63aecbb"
readonly TELEMT_SECURITY2_BINARY_SHA256_AMD64="0b901711296707c23da7e8edda5509f108bd351f6e4b9c72f0f69a1b1fe71388"
readonly TELEMT_SECURITY2_URL_AMD64="https://github.com/bababoyi6/ba/releases/download/telemt-core-3.5.5-tdh.balanced2.security2.2/telemt-3.5.5-tdh.balanced2.security2.2-x86_64-linux-gnu-install.tar.gz"
readonly TELEMT_REPLAY1_VERSION_AMD64="3.5.5+tdh.balanced2.replay1"
readonly TELEMT_REPLAY1_ARCHIVE_SHA256_AMD64="91881b71e398cd92768a0bd9cc12a167cb8648f3e93e65919e03b2a59f709325"
readonly TELEMT_REPLAY1_BINARY_SHA256_AMD64="38743ab65bebafaa78182962e74bcba87a578092fefead37795e985a93959ef0"
readonly TELEMT_REPLAY1_URL_AMD64="https://github.com/bababoyi6/ba/releases/download/telemt-core-3.5.5-tdh.balanced2.replay1/telemt-3.5.5-tdh.balanced2.replay1-x86_64-linux-gnu-install.tar.gz"
readonly TELEMT_AUDIT2_VERSION="3.5.5+tdh.audit2"
readonly TELEMT_AUDIT2_ARCHIVE_SHA256="c205183e479716f015378e4e2241103ae8d488e06f6ef65946be0bd94624f356"
readonly TELEMT_AUDIT2_BINARY_SHA256="2e5f864461be842dbca2ee8638f3b68327f56d5f1666ea0f2622a491b2ba75d1"
readonly TELEMT_AUDIT2_URL="https://github.com/bababoyi6/ba/releases/download/telemt-core-3.5.5-tdh.audit2/telemt-3.5.5-tdh.audit2-x86_64-linux-gnu.tar.gz"
readonly TDH_BASE="${TDH_BASE:-/etc/telemt-dual-hop}"
readonly TDH_STATE="${TDH_STATE:-${TDH_BASE}/state.env}"
readonly TDH_KEY_DIR="${TDH_KEY_DIR:-${TDH_BASE}/keys}"
readonly TDH_CONFIG_DIR="${TDH_CONFIG_DIR:-${TDH_BASE}/telemt}"
readonly TDH_WORK_ROOT="${TDH_WORK_ROOT:-/var/lib/telemt-dual-hop}"
readonly TDH_BIN="${TDH_BIN:-/usr/local/lib/telemt-dual-hop/telemt}"
readonly TDH_MANAGER="${TDH_MANAGER:-/usr/local/sbin/telemt-dual-hop}"
readonly TDH_SHORTCUT="${TDH_SHORTCUT:-/usr/local/bin/a}"
# Signed updates start with the v2 identity format.
readonly TDH_HAPROXY_CFG="${TDH_HAPROXY_CFG:-${TDH_BASE}/haproxy.cfg}"
readonly TDH_LOCK="${TDH_LOCK:-/run/lock/telemt-dual-hop.lock}"
readonly TDH_DOMAIN_A="apple.com"
readonly TDH_DOMAIN_B="gs.apple.com"
readonly TDH_APPLE_INC_ROOT_URL="https://www.apple.com/appleca/AppleIncRootCertificate.cer"
readonly TDH_APPLE_INC_ROOT_SHA256="b0b1730ecbc7ff4505142c49f1295e6eda6bcaed7e2c68c5be91b5a11001f024"
readonly TDH_PUBLIC_PORT="443"
readonly TDH_TELEMT_PORT="24431"
readonly TDH_API_PORT="19091"
readonly TDH_AGENT_PORT="19101"
readonly TDH_TG_DC_IPV4="149.154.175.50,149.154.167.51,149.154.175.100,149.154.167.91,149.154.171.5"
readonly TDH_TG_DC_PORT="443"
readonly TDH_DIRECT_UNIT="telemt-dual-hop-direct.service"
readonly TDH_WATCH="telemt-dual-hop-direct-watch"
readonly TDH_BBR_KERNEL="6.18.67-x64v1-xanmod1"
readonly TDH_BBR_DEB="linux-image-${TDH_BBR_KERNEL}_${TDH_BBR_KERNEL}-0~20261206.g3eb5ab7_amd64.deb"
readonly TDH_BBR_SHA256="972093d0c6f3149adbbed500dc052e59d624acb114c1fcd7296b4e9f235fcbc7"
readonly TDH_BBR_GUARD="${TDH_BBR_GUARD:-/etc/default/grub.d/99-telemt-kernel.cfg}"
readonly TDH_BBR_UNIT="${TDH_BBR_UNIT:-telemt-dual-hop-kernel.service}"

if [[ -t 1 && ${TERM:-dumb} != dumb && -z ${NO_COLOR+x} ]]; then
  readonly C_RED=$'\033[31m' C_GREEN=$'\033[32m' C_YELLOW=$'\033[33m'
  readonly C_BLUE=$'\033[34m' C_CYAN=$'\033[36m' C_DIM=$'\033[2m' C_BOLD=$'\033[1m' C_RESET=$'\033[0m'
else
  readonly C_RED='' C_GREEN='' C_YELLOW='' C_BLUE='' C_CYAN='' C_DIM='' C_BOLD='' C_RESET=''
fi

info() { printf '%s[信息]%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok() { printf '%s[成功]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%s[注意]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
transaction_is_owned() {
  [[ ${TX_ACTIVE:-0} == 1 && ${TX_OWNER_PID:-} == "$BASHPID" ]]
}
die() {
  printf '%s[失败]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2
  if transaction_is_owned && declare -F rollback_transaction >/dev/null; then
    rollback_transaction
  fi
  exit 1
}
title() { printf '\n%s%s%s\n' "$C_BOLD" "$*" "$C_RESET"; }

on_error() {
  local rc=$1 line=$2
  if transaction_is_owned && declare -F rollback_transaction >/dev/null; then
    rollback_transaction
  fi
  printf '%s[失败]%s 脚本在第 %s 行停止（退出码 %s）。没有通过校验的配置不会启用。\n' \
    "$C_RED" "$C_RESET" "$line" "$rc" >&2
}
trap 'on_error $? $LINENO' ERR

# Guard only unattended stages. Preserve ISIG and the user's complete tty mode.
TDH_BUSY_TTY='' TDH_TTY_OWNER='' PANEL_TTY_ACTIVE=0
busy_begin() {
  [[ -t 1 && -z $TDH_BUSY_TTY ]] || return 0
  TDH_BUSY_TTY=$(stty -g 2>/dev/null </dev/tty) || { TDH_BUSY_TTY=''; return 0; }
  TDH_TTY_OWNER=$BASHPID
  stty -echo -echonl </dev/tty || busy_end
}

busy_end() {
  [[ -n $TDH_BUSY_TTY && $TDH_TTY_OWNER == "$BASHPID" ]] || return 0
  # Drop both complete lines and incomplete cursor-key sequences before prompting.
  python3 -I -c 'import termios; termios.tcflush(0, termios.TCIFLUSH)' 2>/dev/null </dev/tty || :
  stty "$TDH_BUSY_TTY" 2>/dev/null </dev/tty || warn "请重新连接终端或运行 stty sane。"
  TDH_BUSY_TTY='' TDH_TTY_OWNER=''
}

restore_panel_tty() {
  [[ -t 1 ]] || return 0
  stty echo echonl icanon </dev/tty 2>/dev/null || true
}

on_exit() {
  local rc=$1
  trap - EXIT
  busy_end
  if [[ ${PANEL_TTY_ACTIVE:-0} == 1 ]]; then
    restore_panel_tty
  fi
  if transaction_is_owned && declare -F rollback_transaction >/dev/null; then
    # Do not leave a half-installed node on explicit exit or handled signals.
    trap '' HUP INT TERM
    rollback_transaction
    (( rc != 0 )) || rc=1
  fi
  exit "$rc"
}
trap 'on_exit $?' EXIT
on_signal() {
  local rc=$1
  trap '' HUP INT TERM
  if [[ -n ${PANEL_ACTION_PID:-} ]]; then
    kill -TERM "$PANEL_ACTION_PID" 2>/dev/null || true
    wait "$PANEL_ACTION_PID" 2>/dev/null || true
  fi
  exit "$rc"
}
trap 'on_signal 130' INT
trap 'on_signal 143' TERM
trap 'on_signal 129' HUP

# State variables are deliberately scalar and allow-listed.
TDH_ROLE="" CONFIG_SCHEMA="" INSTALLED_VERSION="" CLUSTER_ID="" ENTRY_PUBLIC_IP="" PORT_A="" PORT_B=""
SECRET_A="" SECRET_B="" JOIN_CREATED="" JOIN_EXPIRES=""
ENROLL_TOKEN_B1="" ENROLL_TOKEN_B2=""
B1_REGISTERED="0" B2_REGISTERED="0" B1_PUBLIC_IP="" B2_PUBLIC_IP=""
B1_WG_PUB="" B2_WG_PUB="" B1_WG_PORT="" B2_WG_PORT=""
ENTRY_MAX_CONNECTIONS="" BACKEND_MAX_CONNECTIONS=""
B1_MAX_CONNECTIONS="" B2_MAX_CONNECTIONS=""
BACKEND_BUFFER_BUDGET_BYTES=""
LINK_A="" LINK_B="" BACKEND_PUBLIC_IP="" BACKEND_WG_PORT=""
ENTRY_WG_PUBLIC_KEY="" ENROLL_TOKEN="" LOCAL_WG_IP="" ENTRY_WG_IP=""
WG_INTERFACE="" RESPONSE_LINK_A="" RESPONSE_LINK_B="" API_TOKEN=""
# UFW_ADDED_B is retained for the state file schema (indirect STATE_VARS access).
# shellcheck disable=SC2034
UFW_ADDED_A=0 UFW_ADDED_B=0 UFW_ADDED_WG=0
UFW_ADDED_P24431=0 UFW_ADDED_P24432=0 UFW_ADDED_P19101=0 UFW_ADDED_P19102=0
CREATED_TELEMT_USER=0 CREATED_TELEMT_GROUP=0
PREV_QDISC="" PREV_CC="" PREV_SOMAX="" PREV_SYN_BACKLOG=""
PREV_KEEPALIVE_TIME="" PREV_KEEPALIVE_INTVL="" PREV_KEEPALIVE_PROBES=""
TX_ACTIVE=0 TX_KIND="" TX_OWNER_PID=""
PANEL_ACTION_PID=""
PANEL_STATE=""
INSTALL_PHASE="" KEEP_WATCH=0 KEEP_MONITOR=0 PENDING_PSK=""

readonly STATE_VARS=(
  INSTALL_PHASE KEEP_WATCH KEEP_MONITOR PENDING_PSK
  TDH_ROLE CONFIG_SCHEMA INSTALLED_VERSION CLUSTER_ID ENTRY_PUBLIC_IP PORT_A PORT_B SECRET_A SECRET_B
  JOIN_CREATED JOIN_EXPIRES ENROLL_TOKEN_B1 ENROLL_TOKEN_B2
  B1_REGISTERED B2_REGISTERED
  B1_PUBLIC_IP B2_PUBLIC_IP B1_WG_PUB B2_WG_PUB B1_WG_PORT B2_WG_PORT
  ENTRY_MAX_CONNECTIONS BACKEND_MAX_CONNECTIONS B1_MAX_CONNECTIONS B2_MAX_CONNECTIONS
  BACKEND_BUFFER_BUDGET_BYTES
  LINK_A LINK_B BACKEND_PUBLIC_IP BACKEND_WG_PORT ENTRY_WG_PUBLIC_KEY
  ENROLL_TOKEN LOCAL_WG_IP ENTRY_WG_IP WG_INTERFACE RESPONSE_LINK_A RESPONSE_LINK_B API_TOKEN
  UFW_ADDED_A UFW_ADDED_B UFW_ADDED_WG
  UFW_ADDED_P24431 UFW_ADDED_P24432 UFW_ADDED_P19101 UFW_ADDED_P19102
  CREATED_TELEMT_USER CREATED_TELEMT_GROUP
  PREV_QDISC PREV_CC PREV_SOMAX PREV_SYN_BACKLOG PREV_KEEPALIVE_TIME
  PREV_KEEPALIVE_INTVL PREV_KEEPALIVE_PROBES
)

usage() {
  printf 'Telemt Dual-Hop %s\n' "$TDH_VERSION"
  cat <<'EOF'

用法：
  sudo bash telemt-dual-hop.sh              打开中文菜单
  a                                         安装后打开控制面板（自动使用 sudo）
  a status                                  快速查看状态
  a update                                  检查签名稳定版，确认后更新
  a update --apply                          安装已签名的较新管理器，保留服务
  a update-rollback                         恢复上次 a update 前的管理脚本
  a core-upgrade --maintenance               切换到固定官方核心（中转后端需先排空）
  a core-security2 --maintenance             x86_64 切换到 security2.2（需先排空）
  a core-replay1 --maintenance                x86_64 切换到 replay1（需先排空）
  a core-baseline --maintenance              x86_64 切回 balanced2 基线（需先排空）
  a core-rollback --maintenance              回滚上一次核心事务（配置变更时拒绝）
  a backend-drain 1|2                       入口排空后端的新连接
  a backend-resume 1|2                      入口恢复后端接收新连接
  a entry-health-refresh                    入口迁移至共享健康检查并重载
  a entry-health-rollback                   入口恢复迁移前配置并重载
  a health-refresh --maintenance            安装本管理器内置的健康代理
  a health-rollback --maintenance           回退上一次健康代理更新
  a connect-refresh --maintenance           备份并应用有界 DC 连接重试
  a connect-rollback --maintenance          恢复上一次 DC 连接配置
  a tls-refresh --maintenance               清理旧版 TLS 票据，必要时重启本机核心
  a tls-rollback --maintenance              恢复 TLS 维护前的配置
  a recover                                 启动单机或后端缺失服务并等待就绪
  a recover --restart                       重启单机或后端服务（会断开该节点连接）
  a watchdog on|off                         启用或关闭单机无响应自动恢复
  a swap-setup                              低内存节点按需创建 1 GiB 虚拟内存
  a pmtu [status|on|off]                    按需 PMTU 黑洞探测开关（大包静默丢弃恢复）
  a route [status|failover|spillover [30-95]|weighted [w1 w2]]
                                            入口单链接智能分流（无感平滑重载）
  a splice [status|on|off]                  入口 HAProxy 零拷贝 splice 开关（无感平滑重载）
  a wg-offload                              尝试启用网卡 rx-udp-gro-forwarding 卸载
  a upstream [status|direct|me] --maintenance
                                            切换直连 DC 或 Middle-End 上游池（会重启 Telemt）
  a stealth [status|vet|enable|non-tls-fallback|reset]
                                            隐蔽伪装域名、时延归一化与非 TLS 回落管理
  a decoy [status|setup|remove]             轻量本地 Nginx TLS 1.3 静态伪装站与证书管理
  a stealth-check [--host IP] [--port PORT] [--domain SNI] [--json]
                                            7 向量主动探测与时延一致性自检
  a perf [2-30]                             只读脱敏性能采样（默认 5 秒）
  a speed                                   查看当前速度、延迟、重传和近 30 分钟变化
  a probe                                   经本机代理检查线路到 DC1/DC2/DC5 的真实应答
  a quality [sample|on|off]                 查看近 30 分钟质量、单次采样或开关定时采样
  a tls-check [--maintenance|--rollback --maintenance]
                                            TLS 1.3 握手检查或维护窗口清理旧票据
  a monitor                                 打开 Telegram VPS 监控菜单
  a monitor install|status|test|doctor|rename|report|weekly|monthly|uninstall
  a queue status                            查看后端实验队列（默认关闭）
  a queue enable 180 200 --experimental --maintenance
                                            开发实验，尚未生产放行；数字仅示例，勿直接照抄
  a queue disable --maintenance              撤销本管理器创建的队列与启动钩子
  sudo bash telemt-dual-hop.sh entry [--domain FQDN] [--domain-b FQDN] [--acme http01|cf-dns] [--decoy-port PORT] [--route failover|spillover] [--spillover-pct 30-95] [--splice 0|1] [--stock-kernel]
                                            初始化入口 VPS
  sudo bash telemt-dual-hop.sh direct [--public-ip IPv4] [--stock-kernel] [--domain FQDN] [--acme http01|cf-dns] [--decoy-port PORT]
                                            单机新装默认准备 BBRv3，支持直接配置自有域名与本地 Nginx 伪装
  a bbr-enable                              在入口或单机准备 BBRv3 试启动（保留原生内核回退）
  a bbr-status                              查看当前内核和新连接的 BBR 版本
  a bbr-stock-once                          下次启动一次原生内核
  sudo bash telemt-dual-hop.sh backend1     安装后端 VPS1
  sudo bash telemt-dual-hop.sh backend2     安装后端 VPS2
  sudo bash telemt-dual-hop.sh register     在入口录入后端回执
  sudo bash telemt-dual-hop.sh complete     重试启用已配对入口
  sudo bash telemt-dual-hop.sh status       查看状态
  sudo bash telemt-dual-hop.sh links        显示 MTP 链接
  sudo bash telemt-dual-hop.sh diagnose     运行诊断
  sudo bash telemt-dual-hop.sh uninstall    卸载本脚本创建的服务
  bash telemt-dual-hop.sh --self-test       本地无特权自检
EOF
}

require_root() {
  [[ $(id -u) -eq 0 ]] || die "请使用 sudo 或 root 运行。"
}

apt_get_with_lock_wait() {
  local error_file rc deadline update_retries=0
  local -a options=(-o DPkg::Lock::Timeout=30 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2
    -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30)
  if [[ ${1:-} == update ]]; then options+=(-o APT::Update::Error-Mode=any); fi
  error_file=$(mktemp)
  deadline=$((SECONDS + 600))

  while true; do
    if (umask 022; LC_ALL=C DEBIAN_FRONTEND=noninteractive apt-get "${options[@]}" "$@") </dev/null 2>"$error_file"; then
      rm -f "$error_file"
      return 0
    else
      rc=$?
    fi

    if grep -Eqi 'Could not get lock|Unable to lock directory|Unable to acquire the dpkg frontend lock|is held by process' "$error_file" \
      && (( SECONDS < deadline )); then
      warn "软件包管理器正被其他任务占用；等待完成后自动重试（最长约 10 分钟）……"
      sleep 5
      : >"$error_file"
      continue
    fi
    if [[ ${1:-} == update ]] && (( update_retries < 2 && SECONDS < deadline )) && \
       grep -Eqi 'Hash Sum mismatch|File has unexpected size|Mirror sync in progress|Temporary failure resolving|Could not resolve|Could not connect|Connection timed out|Connection reset by peer' "$error_file"; then
      update_retries=$((update_retries + 1))
      warn "软件源同步或连接暂时异常；5 秒后重新获取并校验索引（重试 ${update_retries}/2）。"
      sleep 5
      : >"$error_file"
      continue
    fi

    cat "$error_file" >&2
    rm -f "$error_file"
    return "$rc"
  done
}

validate_runtime_paths() {
  [[ $TDH_BASE == /etc/telemt-dual-hop ]] || die "生产模式不允许覆盖 TDH_BASE。"
  [[ $TDH_STATE == /etc/telemt-dual-hop/state.env ]] || die "生产模式状态路径异常。"
  [[ $TDH_KEY_DIR == /etc/telemt-dual-hop/keys ]] || die "生产模式密钥路径异常。"
  [[ $TDH_CONFIG_DIR == /etc/telemt-dual-hop/telemt ]] || die "生产模式配置路径异常。"
  [[ $TDH_WORK_ROOT == /var/lib/telemt-dual-hop ]] || die "生产模式工作路径异常。"
  [[ $TDH_BIN == /usr/local/lib/telemt-dual-hop/telemt ]] || die "生产模式二进制路径异常。"
  [[ $TDH_MANAGER == /usr/local/sbin/telemt-dual-hop ]] || die "生产模式管理器路径异常。"
  [[ $TDH_SHORTCUT == /usr/local/bin/a ]] || die "生产模式快捷命令路径异常。"
  [[ $TDH_LOCK == /run/lock/telemt-dual-hop.lock ]] || die "管理锁路径异常。"
}

ensure_bootstrap_tools() {
  local missing=()
  command -v flock >/dev/null 2>&1 || missing+=(util-linux)
  command -v python3 >/dev/null 2>&1 || missing+=(python3)
  if (( ${#missing[@]} > 0 )); then
    apt_get_with_lock_wait update -qq
    apt_get_with_lock_wait install -y --no-install-recommends "${missing[@]}"
  fi
}

lock_file_is_safe() {
  local owner permissions links metadata
  [[ -f $TDH_LOCK && ! -L $TDH_LOCK ]] || return 1
  metadata=$(stat -c '%u %a %h' -- "$TDH_LOCK" 2>/dev/null) || return 1
  read -r owner permissions links <<<"$metadata"
  [[ $owner == "$EUID" && $links == 1 && $permissions =~ ^[0-7]{1,4}$ ]] || return 1
  (( (8#$permissions & 0022) == 0 ))
}

acquire_lock() {
  # In a panel action $$ still refers to the parent, which has released fd 9.
  local directory owner permissions temporary identity descriptor holder=$BASHPID
  directory=$(dirname "$TDH_LOCK")
  mkdir -p "$directory"
  read -r owner permissions < <(stat -Lc '%u %a' -- "$directory")
  [[ $owner == "$EUID" && $permissions =~ ^[0-7]{1,4}$ ]] || die "管理锁目录权限异常，已停止以保护现有文件。"
  (( (8#$permissions & 0022) == 0 || (8#$permissions & 01000) != 0 )) || \
    die "管理锁目录权限异常，已停止以保护现有文件。"
  if [[ ! -e $TDH_LOCK && ! -L $TDH_LOCK ]]; then
    temporary=$(mktemp "${TDH_LOCK}.XXXXXX")
    if ! ln -T -- "$temporary" "$TDH_LOCK" 2>/dev/null; then
      rm -f -- "$temporary"
      # A peer may have just created the same lock. Verify it before joining it.
      lock_file_is_safe || die "管理锁无法安全建立，请稍后重试。"
    else
      rm -f -- "$temporary"
    fi
  fi
  lock_file_is_safe || die "管理锁文件权限或类型异常，已停止以保护现有文件。"
  # Keep the legacy inode for mutual exclusion, without truncating its contents.
  exec 9<>"$TDH_LOCK"
  identity=$(stat -c '%d:%i:%u:%a:%h' -- "$TDH_LOCK")
  descriptor=$(stat -Lc '%d:%i:%u:%a:%h' -- "/proc/$holder/fd/9")
  if [[ $identity != "$descriptor" ]] || ! lock_file_is_safe; then
    die "管理锁发生变化，请稍后重试。"
  fi
  if ! flock -n 9; then
    if [[ ${1:-} == --skip-busy ]]; then exit 0; fi
    die "另一个 Telemt Dual-Hop 操作正在运行。"
  fi
}

check_os() {
  local ID="" VERSION_ID="" PRETTY_NAME=""
  [[ -r /etc/os-release ]] || die "无法读取 /etc/os-release。"
  # shellcheck disable=SC1091
  source /etc/os-release
  case "${ID:-}:${VERSION_ID:-}" in
    debian:13) ;;
    *) die "仅支持 Debian 13。检测到 ${PRETTY_NAME:-未知系统}，未更改原有安装。" ;;
  esac
  case $(uname -m) in
    x86_64|amd64|aarch64|arm64) ;;
    *) die "不支持的 CPU 架构：$(uname -m)" ;;
  esac
  if ! command -v systemctl >/dev/null || [[ ! -d /run/systemd/system ]]; then
    die "请在已启动 systemd 的 Debian 13 VPS 上运行。"
  fi
}

install_packages() {
  local space path installed package
  for path in /etc /var /usr /tmp; do
    space=$(df -Pk "$path" | awk 'END {print $4}')
    [[ $space =~ ^[0-9]+$ && $space -ge 65536 ]] || die "$path 可用空间不足 64 MiB。请先释放磁盘空间。"
  done
  calculate_connection_limit >/dev/null || die "至少需要 1 vCPU 和 768 MiB 内存。"
  local packages=(ca-certificates curl jq python3 openssl iproute2 util-linux procps kmod tar gzip passwd ethtool)
  if [[ ${1:-} != direct ]]; then
    packages+=(wireguard-tools iputils-ping netcat-openbsd socat)
  fi
  if [[ ${1:-} == entry ]]; then
    packages+=(haproxy)
  fi
  local -a missing=()
  # Query the local package database once. A fresh APT index is needed only
  # when a required package is missing or in an incomplete state.
  installed=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' "${packages[@]}" 2>/dev/null) || :
  installed=$'\n'$installed$'\n'
  for package in "${packages[@]}"; do
    if [[ $installed != *$'\n'"ii  $package"$'\n'* &&
          $installed != *$'\n'"hi  $package"$'\n'* ]]; then
      missing+=("$package")
    fi
  done
  (( ${#missing[@]} )) || return 0
  busy_begin
  info "正在安装依赖，请稍候…"
  apt_get_with_lock_wait update -qq
  apt_get_with_lock_wait install -y --no-install-recommends "${missing[@]}"
  busy_end
}

shortcut_is_managed() {
  trusted_local_file "$TDH_SHORTCUT" && \
    grep -Fqx '# Managed by Telemt Dual-Hop' "$TDH_SHORTCUT" 2>/dev/null
}

install_shortcut() {
  local tmp
  trusted_local_directory "$(dirname "$TDH_SHORTCUT")" || die "快捷入口目录权限异常。"
  if [[ ( -e $TDH_SHORTCUT || -L $TDH_SHORTCUT ) ]] && ! shortcut_is_managed; then
    die "系统中已存在非本脚本创建的 a 命令（${TDH_SHORTCUT}）；为避免覆盖，请先自行改名或移除。"
  fi
  install -d -o root -g root -m 0755 "$(dirname "$TDH_SHORTCUT")" || return 1
  tmp=$(mktemp "${TDH_SHORTCUT}.update.XXXXXX") || return 1
  if ! {
    printf '%s\n' '#!/usr/bin/env bash' '# Managed by Telemt Dual-Hop'
    printf 'readonly manager=%q\n' "$TDH_MANAGER"
    cat <<'EOF'
if [[ ! -x $manager ]]; then
  printf '[失败] Telemt Dual-Hop 管理器不存在：%s\n' "$manager" >&2
  exit 1
fi
if [[ $(id -u) -eq 0 ]]; then
  exec "$manager" "$@"
fi
command -v sudo >/dev/null 2>&1 || {
  printf '[失败] 当前用户不是 root，且系统没有 sudo；请切换到 root 后重试。\n' >&2
  exit 1
}
exec sudo -- "$manager" "$@"
EOF
  } >"$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  if ! chmod 0755 "$tmp" || ! mv -fT "$tmp" "$TDH_SHORTCUT"; then
    rm -f "$tmp"
    return 1
  fi
}

remove_shortcut() {
  if shortcut_is_managed; then
    rm -f "$TDH_SHORTCUT"
  elif [[ -e $TDH_SHORTCUT || -L $TDH_SHORTCUT ]]; then
    warn "${TDH_SHORTCUT} 已不再由本脚本管理，卸载时予以保留。"
  fi
}

install_self() {
  local self=${BASH_SOURCE[0]} self_real manager_real installed_version entrypoints_changed=0
  if [[ -f $self && -r $self ]]; then
    assert_manager_paths
    if [[ ( -e $TDH_SHORTCUT || -L $TDH_SHORTCUT ) ]] && ! shortcut_is_managed; then
      die "系统中已存在非本脚本创建的 a 命令（${TDH_SHORTCUT}）；为避免覆盖，请先自行改名或移除。"
    fi
    self_real=$(readlink -f -- "$self")
    manager_real=$(readlink -f -- "$TDH_MANAGER" 2>/dev/null || printf '%s\n' "$TDH_MANAGER")
    if [[ $self_real != "$manager_real" ]]; then
      if [[ -f $TDH_STATE && -f $TDH_MANAGER ]]; then
        installed_version=$(extract_release_value "$TDH_MANAGER" TDH_VERSION)
        [[ $installed_version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "现有管理器版本无效；已保留原文件。"
        [[ $(extract_release_value "$TDH_MANAGER" TDH_CONFIG_SCHEMA) == "$TDH_CONFIG_SCHEMA" && \
           $(extract_release_value "$TDH_MANAGER" TDH_PROTOCOL_VERSION) == "$TDH_PROTOCOL_VERSION" ]] || \
          die "安装命令与现有配置协议不兼容；已保留原管理器与服务，请查看升级说明。"
        dpkg --compare-versions "$TDH_VERSION" ge "$installed_version" || die "安装命令取得了旧版本；已拒绝覆盖较新的管理器。"
      fi
      if ! bash -n "$self" || ! timeout 60 bash "$self" --self-test >/dev/null; then
        die "安装脚本未通过检查；现有管理器与服务保持原样。"
      fi
      activate_manager "$self"
      entrypoints_changed=1
    else
      install_shortcut
    fi
    if (( entrypoints_changed == 1 )); then
      ok "管理入口已就绪；以后直接输入 a 即可打开控制面板。"
    fi
  else
    warn "当前通过不可复制的输入流运行，无法安装 a 快捷命令；请使用 README 中先下载再运行的安装方式。"
  fi
}

activate_manager() {
  local candidate=$1 expected=${2:-} staged checksum backup="" prior_backup="" previous="${TDH_MANAGER}.previous"
  assert_manager_paths
  queue_manager_guard "$candidate"
  direct_manager_guard "$candidate"
  staged=$(mktemp "${TDH_MANAGER}.update.XXXXXX")
  if ! install -m 0755 "$candidate" "$staged"; then
    rm -f "$staged"
    die "无法准备新管理器；当前版本未作任何修改。"
  fi
  if [[ -n $expected ]]; then
    if ! checksum=$(sha256sum < "$staged") || [[ ${checksum%% *} != "$expected" ]]; then
      rm -f -- "$staged"
      die "待安装管理脚本的 SHA256 与版本锁不符。"
    fi
  fi
  # Unique adjacent files and rename keep replacement atomic on this filesystem.
  if [[ -f $TDH_MANAGER ]] && ! cmp -s "$staged" "$TDH_MANAGER"; then
    backup=$(mktemp "${TDH_MANAGER}.previous.XXXXXX")
    if ! cp -p "$TDH_MANAGER" "$backup"; then
      rm -f "$staged" "$backup"
      die "无法保存旧管理器；更新已取消。"
    fi
  fi
  if ! install_shortcut; then
    rm -f "$staged"
    [[ -z $backup ]] || rm -f "$backup"
    die "无法准备快捷入口；当前管理器保持原样。"
  fi
  if [[ -n $backup ]]; then
    if [[ -f $previous ]]; then
      prior_backup=$(mktemp "${TDH_MANAGER}.restore.XXXXXX")
      if ! cp -p "$previous" "$prior_backup"; then
        rm -f "$staged" "$backup" "$prior_backup"
        die "无法保护已有回退备份；更新已取消。"
      fi
    fi
    if ! mv -fT "$backup" "$previous"; then
      rm -f "$staged" "$backup"
      [[ -z $prior_backup ]] || rm -f "$prior_backup"
      die "无法保存旧管理器；更新已取消。"
    fi
  fi
  if ! mv -fT "$staged" "$TDH_MANAGER"; then
    rm -f "$staged"
    if [[ -n $prior_backup ]]; then
      mv -fT "$prior_backup" "$previous" || warn "原回退备份仍保存在 ${prior_backup}，请保留此文件。"
    elif [[ -n $backup ]]; then
      rm -f "$previous"
    fi
    die "无法替换管理器；当前版本未作任何修改。"
  fi
  [[ -z $prior_backup ]] || rm -f "$prior_backup"
}

extract_release_value() {
  local file=$1 name=$2
  awk -F'"' -v prefix="readonly ${name}=\"" 'index($0, prefix) == 1 { print $2; exit }' "$file"
}

trusted_local_directory() {
  local directory=$1 owner mode
  while [[ $directory != / ]]; do
    [[ -d $directory && ! -L $directory ]] || return 1
    read -r owner mode < <(stat -c '%u %a' -- "$directory") || return 1
    [[ ( $owner == 0 || $owner == "$EUID" ) && $mode =~ ^[0-7]{1,4}$ ]] || return 1
    (( (8#$mode & 0022) == 0 || (8#$mode & 01000) != 0 )) || return 1
    directory=$(dirname "$directory")
  done
}

trusted_local_file() {
  local file=$1 owner mode links
  [[ -f $file && ! -L $file ]] || return 1
  read -r owner mode links < <(stat -c '%u %a %h' -- "$file") || return 1
  [[ $owner == "$EUID" && $links == 1 && $mode =~ ^[0-7]{1,4}$ ]] || return 1
  (( (8#$mode & 0022) == 0 ))
}

assert_manager_paths() {
  local file
  trusted_local_directory "$(dirname "$TDH_MANAGER")" || die "管理器目录权限异常。"
  for file in "$TDH_MANAGER" "${TDH_MANAGER}.previous"; do
    if [[ -e $file || -L $file ]]; then
      trusted_local_file "$file" || die "管理器或备份的权限、类型或链接数异常。"
    fi
  done
}

manager_transaction() {
  assert_manager_paths
  trusted_local_directory "$TDH_BASE" || die "配置目录异常。"
  python3 -I - "$1" "$TDH_MANAGER" "$TDH_BASE" "$TDH_VERSION" "${2:-}" <<'TDH_UPDATE_PY'
"""Signed updates and their installed validation. Run under the manager lock."""
import base64
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time

ROOT_KEY = b"""-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAvczVo9KjEugp6ldcR7jw
k2yRh4jcQUenw8RFIrEuNsAhl9bA7h7hpNhZm73q+CQhw7SKr21nMOyOSNl+8OTx
GHqbb5WTuPe+ZvComT4XfU67NoYuUnPEAPEtZ+MIGgXY2dY36FlwmppelPnQnLgI
TlekXLpspSTm5By1oy7LDucqCCgbVyO+CgTuj5XaIwgHTopWZ/4Sh43BHYEHRwu+
HZjceaGqlYF2ENhISx7G7O9FWDR1paI/hwxO8C+7Scw+6ttd3ESRfCokmp+KCCm+
mTx3NX0YfguwT4wLY2wFuIXDOhM0y0Msi5lGDQUr8TRPzpyrPS5Xmd9mRycALDFx
wXxjab/kurq2vuv44dmLsgzFrgU1TCrlNPgEvP6/EH9qoAcmhN1KDmMOGMEKsMd/
CULL6gbrkE4lUb2tW5CrXjS9Z1z+ikmMBAJw52GDWRT+ruO+f6UW3NIQjg2x0ZvV
fILiPZNcSDig4x1LUrUpKGxXbe5Zwm4PlCVqYDAZgmc1AgMBAAE=
-----END PUBLIC KEY-----
"""
# Secondary rotation slot for zero-downtime TUF-style root key handover.
NEXT_ROOT_KEY = b""
ROOT_KEYS = tuple(k for k in (ROOT_KEY, NEXT_ROOT_KEY) if k.strip())
ORIGIN = 'https://raw.githubusercontent.com/bababoyi6/ba/'
VERSION = r'2\.(?:0|[1-9]\d{0,5})\.(?:0|[1-9]\d{0,5})'


def require(condition):
    if not condition:
        raise ValueError()


def checked(path):
    s = path.lstat()
    require(stat.S_ISREG(s.st_mode) and s.st_nlink == 1 and s.st_uid == 0
            and not s.st_mode & 0o022 and 0 < s.st_size <= 1048576)
    return path.read_bytes()


def atomic(path, data, mode=0o600):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as f:
        temp = Path(f.name)
        try:
            f.write(data)
            f.flush()
            os.fchmod(f.fileno(), mode)
            os.fsync(f.fileno())
            os.replace(temp, path)
            sync_dir(path.parent)
        finally:
            temp.unlink(missing_ok=True)


def sync_dir(path):
    fd = os.open(path, os.O_RDONLY | os.O_DIRECTORY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def fetch(resource, limit):
    data = subprocess.check_output(['curl', '-q', '-fsS', '--proto', '=https', '--tlsv1.2',
                                    '--connect-timeout', '8', '--max-time', '45',
                                    '--max-filesize', str(limit), ORIGIN + resource],
                                   stderr=subprocess.DEVNULL, timeout=50)
    require(0 < len(data) <= limit)
    return data


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def version(data):
    v, = re.findall(r'^readonly TDH_VERSION="('+VERSION+r')"$', data.decode(), re.M)
    return v


def order(v):
    require(re.fullmatch(VERSION, v))
    return tuple(map(int,v.split('.')))


def verify_manifest_signature(line, signatures, base, keys=None):
    active_keys = tuple(k for k in (ROOT_KEYS if keys is None else keys) if k.strip())
    require(active_keys and 1 <= len(signatures) <= 2)
    with tempfile.TemporaryDirectory(dir=base) as directory:
        key, signature = Path(directory)/'pub', Path(directory)/'signature'
        for sig in signatures:
            try:
                sig_bytes = base64.b64decode(sig, validate=True)
            except ValueError:
                continue
            signature.write_bytes(sig_bytes)
            for key_pem in active_keys:
                key.write_bytes(key_pem)
                result = subprocess.run(['openssl','dgst','-sha256','-verify',key,'-signature',signature],
                                        input=line+b'\n',capture_output=True,timeout=5)
                if result.returncode == 0:
                    return
    raise ValueError('manifest signature verification failed')


def discover(base, current):
    raw = fetch('main/stable.txt', 2048)
    parts = raw.split(b'\n')
    require(len(parts) in (3, 4) and not parts[-1])
    line, sigs = parts[0], parts[1:-1]
    verify_manifest_signature(line, sigs, base)
    purpose, target, arch, size, sha, issued, expires = line.decode('ascii').split(' ')
    require(purpose == 'ba-manager-v2' and arch == 'x86_64,aarch64' and platform.machine() in arch.split(','))
    require(re.fullmatch('[0-9a-f]{64}',sha) and 0 < int(size) <= 1048576)
    require(int(issued) - 300 <= time.time() < int(expires) <= int(issued)+366*86400)
    floor = base/'highest'
    if floor.exists():
        seen, previous_sha = checked(floor).decode().split()
        require(order(target)>order(seen) or (target==seen and sha==previous_sha))
    require(order(target) >= order(version(current)))
    if version(current) == target:
        require(sha == digest(current) and int(size)==len(current))
    atomic(floor, f'{target} {sha}\n'.encode())
    return target, int(size), sha


def validate(path, data, current):
    notices = []
    for field in ('TDH_CONFIG_SCHEMA','TDH_PROTOCOL_VERSION'):
        pattern = rb'^readonly '+field.encode()+rb'="([^"]+)"$'
        original, = re.findall(pattern,current,re.M)
        require(re.findall(pattern,data,re.M)==[original])
    for name in ('IDENTITY_FORMAT','MONITOR_FORMAT','QUEUE_PROTOCOL','DIRECT_PROTOCOL','DIRECT_WATCH'):
        require('# TDH_'+name+'=1' in data.decode().splitlines())
    for args in (['bash','-n',path],['bash',path,'--self-test'],['bash',path,'--check-local-state']):
        result = subprocess.run(args, env={'PATH':'/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin',
                                  'LC_ALL':'C.UTF-8'}, stdin=subprocess.DEVNULL, capture_output=True,
                       check=True, timeout=45)
        if args[-1] == '--check-local-state' and isinstance(getattr(result,'stdout',None),bytes):
            for line in result.stdout.decode('utf8','replace').splitlines():
                if line.startswith('维护提醒：') and line.isprintable() and len(line) <= 160:
                    notices.append(line)
    return notices


def recover(manager, base):
    journal = base/'journal'
    tx = json.loads(checked(journal))
    before = checked(base/'before')
    require(digest(before)==tx['old'] and digest(checked(manager)) in (tx['old'],tx['new']))
    atomic(manager,before,0o755)
    previous = Path(str(manager)+'.previous')
    if tx['backup']:
        backup = checked(base/'backup')
        require(digest(backup)==tx['backup'])
        atomic(previous,backup,0o755)
    else:
        previous.unlink(missing_ok=True)
        sync_dir(previous.parent)
    if tx['receipt']:
        atomic(base/'previous.sha',tx['receipt'].encode())
    else:
        (base/'previous.sha').unlink(missing_ok=True)
    journal.unlink()
    sync_dir(base)


def main(action, manager, root, running, expected=''):
    os.umask(0o077)
    base = root/'manager-update'
    base.mkdir(exist_ok=True, mode=0o700)
    s = base.lstat()
    require(stat.S_ISDIR(s.st_mode) and s.st_uid==0 and not s.st_mode & 0o077)
    sync_dir(root)
    journal = base/'journal'
    if action == 'direction':
        tx = json.loads(checked(journal))
        old, new = checked(base/'before'), checked(manager)
        require((digest(old),digest(new)) == (tx['old'],tx['new']) and version(new)==running)
        print('forward' if order(version(new)) > order(version(old)) else 'rollback')
        return 0
    if journal.exists():
        recover(manager,base)
        print('已恢复中断前的管理器。请重新输入 a。')
        return 2
    require(action in ('check','apply','rollback'))
    current = checked(manager)
    require(version(current)==running)
    previous = Path(str(manager)+'.previous')
    backup = checked(previous) if previous.exists() else None
    if action == 'rollback':
        require(backup and order(version(backup)) < order(running))
        stamp, sha = checked(base/'previous.sha').decode().split()
        require(stamp==digest(current) and sha==digest(backup))
        candidate = backup
        target = version(candidate)
    else:
        target, size, sha = discover(base,current)
        if target == running:
            print('已是最新稳定版 v'+running+'。')
            return 0
        print(f'管理器与内置监控  v{running} → v{target}\n入口如需升级连接保护，将校验配置并平滑重载。')
        if action=='check':
            print('v'+target+' '+sha)
            return 0
        require(not expected or expected==f'v{target} {sha}')
        candidate = fetch(f'v{target}/telemt-dual-hop.sh',size)
        require(len(candidate)==size and digest(candidate)==sha and version(candidate)==target)
    for directory in (base, manager.parent):
        require(shutil.disk_usage(directory).free > 8*1048576)
    before = checked(root/'state.env')
    staged = base/'candidate'
    atomic(staged,candidate)
    require(checked(staged) == candidate)
    validate(staged,candidate,current)
    require(checked(staged)==candidate and checked(root/'state.env')==before and checked(manager)==current)
    if action=='rollback' and b'# TDH_SSH_LOGIN_HOOK=2' not in candidate.splitlines():
        subprocess.run(['bash',manager,'--monitor-legacy-hook'],
                       stdin=subprocess.DEVNULL,capture_output=True,check=True,timeout=15)
    atomic(base/'before',current)
    if backup:
        atomic(base/'backup',backup)
    tx = dict(old=digest(current),new=digest(candidate),backup=digest(backup) if backup else '')
    receipt = base/'previous.sha'
    tx['receipt'] = checked(receipt).decode() if receipt.exists() else ''
    atomic(journal,json.dumps(tx).encode())
    try:
        if action=='apply':
            atomic(previous,current,0o755)
            atomic(receipt,(digest(candidate)+' '+digest(current)).encode())
        atomic(manager,candidate,0o755)
        require(checked(manager)==candidate and checked(root/'state.env')==before)
        notices = validate(manager,candidate,current)
        journal.unlink()
        sync_dir(base)
    except BaseException:
        if journal.exists():
            recover(manager,base)
        raise
    print('管理器已切换到 v'+target+'。请重新输入 a。')
    for notice in notices:
        print(notice)
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main(sys.argv[1],Path(sys.argv[2]),Path(sys.argv[3]),*sys.argv[4:]))
    except subprocess.CalledProcessError as error:
        detail = (error.stderr or b'').decode('utf-8', 'replace').splitlines()
        for line in detail:
            if line.startswith('入口维护失败：'):
                print(line, file=sys.stderr)
        print('未能完成更新；请用 a status 查看当前状态。', file=sys.stderr)
        sys.exit(1)
    except Exception:
        print('未能检查或切换版本。请核对网络、时钟、磁盘和签名。代理未重启。',file=sys.stderr)
        sys.exit(1)
TDH_UPDATE_PY
}

update_manager() {
  local result expected
  [[ ${INSTALL_PHASE:-} == ready ]] || die "请先完成安装。"
  if [[ $# == 1 && $1 == --apply ]]; then manager_transaction apply; return; fi
  (( $# == 0 )) || die "用法：a update [--apply]"
  result=$(manager_transaction check)
  expected=${result##*$'\n'}
  if [[ $expected != v*' '* ]]; then printf '%s\n' "$result"; return 0; fi
  printf '%s\n' "${result%$'\n'*}"
  exec 9>&-
  confirm_yn '现在更新？' y || return 0
  if [[ -n ${PANEL_STATE:-} ]]; then panel_relock_if_interactive; else acquire_lock; load_state; require_current_state; fi
  [[ $INSTALL_PHASE == ready ]] || die "状态已变更，请重新检查。"
  manager_transaction apply "$expected"
}

rollback_manager() {
  [[ ${INSTALL_PHASE:-} == ready ]] || die "请先完成安装。"
  manager_transaction rollback
  if ! grep -Fxq '# TDH_QUALITY=1' "$TDH_MANAGER" && quality_installed; then
    quality_timer off
  fi
}

direct_manager_guard() {
  if [[ $TDH_ROLE == direct ]] || { [[ -f $TDH_STATE ]] && grep -Fxq 'TDH_ROLE=direct' "$TDH_STATE"; }; then
    grep -Fxq '# TDH_DIRECT_PROTOCOL=1' "$1" || die "目标管理器不支持当前单机直连配置。"
    if [[ -e /etc/systemd/system/$TDH_WATCH.timer || -e /etc/systemd/system/$TDH_WATCH.service ]]; then
      grep -Fxq '# TDH_DIRECT_WATCH=1' "$1" || die "目标版本不支持单机自动恢复，请先运行 a watchdog off 再回退。"
    fi
  fi
}

init_dirs() {
  local backend_base_mode=0750
  # Routine state saves must not silently migrate an existing legacy node.
  # Its 0710 -> 0750 change belongs to the explicit core maintenance transaction.
  if [[ ( $TDH_ROLE == backend1 || $TDH_ROLE == backend2 ) && -d $TDH_BASE && ! -L $TDH_BASE ]] && \
     [[ $(stat -c '%a' -- "$TDH_BASE") == 710 ]]; then
    backend_base_mode=0710
  fi
  install -d -o root -g root -m 0700 "$TDH_BASE" "$TDH_KEY_DIR"
  # New Telemt opens every configuration ancestor with O_RDONLY|O_DIRECTORY.
  # The dedicated group needs read/search; state and WG keys remain root-only.
  if [[ $TDH_ROLE == backend1 || $TDH_ROLE == backend2 || $TDH_ROLE == direct ]]; then
    install -d -o root -g root -m 0750 "$TDH_CONFIG_DIR" "$TDH_WORK_ROOT"
    if getent group telemt >/dev/null 2>&1; then
      chown root:telemt "$TDH_BASE" "$TDH_CONFIG_DIR" "$TDH_WORK_ROOT"
      chmod "$backend_base_mode" "$TDH_BASE"
      chmod 0750 "$TDH_CONFIG_DIR" "$TDH_WORK_ROOT"
    fi
  fi
}

assert_fresh_install_paths() {
  local path root=${TDH_BASE%/*} unit
  local -a reserved=("$TDH_BASE" "$TDH_WORK_ROOT" "$(dirname "$TDH_BIN")" "$TDH_MANAGER" "$TDH_SHORTCUT" "$TDH_MANAGER.previous"
    "${root}/sysctl.d/90-telemt-dual-hop.conf" "${root}/modules-load.d/90-telemt-dual-hop.conf")
  for unit in telemt-dual-hop-haproxy telemt-dual-hop-telemt telemt-dual-hop-health-agent \
      "${TDH_DIRECT_UNIT%.service}" telemt-a telemt-b; do
    reserved+=("${root}/systemd/system/${unit}.service")
  done
  for unit in tdh1 tdh2 tdh-b1 tdh-b2; do reserved+=("${root}/wireguard/${unit}.conf"); done
  for unit in tdh-b1 tdh-b2; do
    reserved+=("${root}/systemd/system/wg-quick@${unit}.service.d/90-telemt-queue.conf")
  done
  for path in "${reserved[@]}"; do
    [[ ! -e $path && ! -L $path ]] || \
      die "新安装路径已存在：${path}。已保留原内容；请先确认其来源，不会自动覆盖或清理。"
  done
}

safe_remove_tree() {
  local target=$1
  if [[ $target != /* || $target == / || ( ${target##*/} != telemt-dual-hop && $target != /var/www/telemt-decoy ) ]]; then
    warn "拒绝递归删除不安全路径：$target"
    return 1
  fi
  rm -rf -- "$target"
}

rollback_transaction() {
  local kind=${TX_KIND:-unknown} interface=""
  # Once cleanup starts, finish it even if the terminal disconnects again.
  trap '' HUP INT TERM
  trap - ERR
  TX_ACTIVE=0
  TX_OWNER_PID=""
  set +e
  warn "安装未通过，正在回滚本次创建的配置……"
  if [[ $kind == backend1 || $kind == backend2 ]]; then
    interface=$([[ $kind == backend1 ]] && echo tdh-b1 || echo tdh-b2)
    systemctl disable --now telemt-dual-hop-telemt.service telemt-dual-hop-health-agent.service \
      "wg-quick@${interface}.service" >/dev/null 2>&1
    rm -f /etc/systemd/system/telemt-dual-hop-telemt.service
    rm -f /etc/systemd/system/telemt-dual-hop-health-agent.service "/etc/wireguard/${interface}.conf"
    remove_wg_offload_dropin "$interface"
    safe_remove_tree /usr/local/lib/telemt-dual-hop
    safe_remove_tree "$TDH_WORK_ROOT"
    remove_telemt_account
  elif [[ $kind == direct ]]; then
    if ! remove_direct_service; then
      set -e
      return 1
    fi
  elif [[ $kind == entry ]]; then
    systemctl disable --now telemt-dual-hop-haproxy.service >/dev/null 2>&1
    rm -f /etc/systemd/system/telemt-dual-hop-haproxy.service
    remove_wg_offload_dropin tdh1
    remove_wg_offload_dropin tdh2
  fi
  if declare -F remove_ufw_rules >/dev/null && ! remove_ufw_rules && [[ $kind == direct ]]; then
    warn "单机防火墙规则尚未确认清理，已保留状态以便重试。"
    set -e
    return 1
  fi
  if [[ -f ${TDH_BASE}/decoy.managed || -f ${TDH_BASE}/decoy.disabled-default || -d /var/www/telemt-decoy ]]; then
    rm -f -- /etc/nginx/sites-enabled/telemt-decoy.conf /etc/nginx/sites-available/telemt-decoy.conf \
      /etc/systemd/system/nginx.service.d/90-telemt-wg.conf
    rmdir --ignore-fail-on-non-empty /etc/systemd/system/nginx.service.d 2>/dev/null || true
    if [[ -f ${TDH_BASE}/decoy.disabled-default && ! -e /etc/nginx/sites-enabled/default && -f /etc/nginx/sites-available/default ]]; then
      ln -sfT -- /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default || true
    fi
    safe_remove_tree /var/www/telemt-decoy
    if command -v ufw >/dev/null 2>&1; then
      ufw --force delete allow from 0.0.0.0/0 to any port 80 proto tcp comment 'telemt-dual-hop acme' >/dev/null 2>&1 || true
    fi
    if command -v nginx >/dev/null 2>&1 && nginx -t >/dev/null 2>&1; then
      systemctl reload nginx >/dev/null 2>&1 || true
    fi
  fi
  if [[ -f ${TDH_BASE}/swapfile.managed && -f /swapfile && ! -L /swapfile ]]; then
    swapoff /swapfile >/dev/null 2>&1 || true
    if [[ -f /etc/fstab ]]; then
      local fstab_tmp
      fstab_tmp=$(mktemp /etc/fstab.XXXXXX)
      grep -Fvx '/swapfile none swap sw 0 0 # telemt-dual-hop' /etc/fstab >"$fstab_tmp" || true
      chmod 0644 "$fstab_tmp"
      mv -fT -- "$fstab_tmp" /etc/fstab
    fi
    rm -f -- /swapfile
  fi
  rm -f /etc/sysctl.d/90-telemt-dual-hop.conf /etc/sysctl.d/91-telemt-dual-hop-pmtu.conf /etc/modules-load.d/90-telemt-dual-hop.conf
  if declare -F restore_tuning >/dev/null; then restore_tuning; fi
  safe_remove_tree "$TDH_BASE"
  remove_shortcut
  rm -f "$TDH_MANAGER"
  systemctl daemon-reload >/dev/null 2>&1
  set -e
}

save_state() {
  local tmp var
  init_dirs
  tmp=$(mktemp "${TDH_BASE}/state.env.XXXXXX")
  chmod 0600 "$tmp"
  {
    printf '# Generated by Telemt Dual-Hop %q\n' "$TDH_VERSION"
    for var in "${STATE_VARS[@]}"; do
      printf '%s=%q\n' "$var" "${!var-}"
    done
  } >"$tmp"
  sync "$tmp"
  mv -fT "$tmp" "$TDH_STATE"
  sync "$TDH_BASE"
  chmod 0600 "$TDH_STATE"
}

load_state() {
  [[ -f $TDH_STATE && ! -L $TDH_STATE ]] || return 1
  local directory owner permissions
  directory=$(dirname "$TDH_STATE")
  while [[ $directory != / ]]; do
    [[ -d $directory && ! -L $directory ]] || die "状态目录不得包含符号链接。"
    read -r owner permissions < <(stat -c '%u %a' -- "$directory")
    [[ $owner == 0 && $permissions =~ ^[0-7]{1,4}$ ]] || die "状态目录所有者异常。"
    (( (8#$permissions & 0022) == 0 || (8#$permissions & 01000) != 0 )) || die "状态目录不得允许其他用户写入。"
    directory=$(dirname "$directory")
  done
  [[ $(stat -c '%u' "$TDH_STATE") -eq 0 ]] || die "状态文件所有者异常。"
  [[ $(stat -c '%h' "$TDH_STATE") == 1 ]] || die "状态文件不得有额外硬链接。"
  local mode
  mode=$(stat -c '%a' "$TDH_STATE")
  [[ $mode == 600 ]] || die "状态文件权限必须为 600，当前为 $mode。"
  # Decode only the scalar subset of printf %q that this installer writes.
  local key value line canonical
  local -A allowed=() values=()
  for key in "${STATE_VARS[@]}"; do allowed[$key]=1; done
  while IFS= read -r line || [[ -n $line ]]; do
    [[ $line == '# Generated by Telemt Dual-Hop '* ]] && continue
    [[ $line =~ ^([A-Z][A-Z0-9_]*)=(.*)$ ]] || die "状态格式异常，已保留原文件。"
    key=${BASH_REMATCH[1]} value=${BASH_REMATCH[2]}
    [[ -n ${allowed[$key]:-} && ! -v values[$key] ]] || die "状态字段未知或重复。"
    if [[ $value == "''" ]]; then
      value=''
    else
      value=${value//\\/}
      [[ $value =~ ^[a-zA-Z0-9_./:+%=?@,\&~-]+$ ]] || die "状态值异常。"
      printf -v canonical '%q' "$value"
      [[ $line == "$key=$canonical" ]] || die "状态编码异常。"
    fi
    values[$key]=$value
  done <"$TDH_STATE"
  for key in "${STATE_VARS[@]}"; do
    [[ -v values[$key] ]] || die "状态文件不完整或属于旧版本，已保留服务和数据。请使用原版本管理。"
    printf -v "$key" '%s' "${values[$key]}"
  done
  case $INSTALL_PHASE in installing|pairing|activating|ready|keeping|kept|restoring) ;; *) die "无法确认安装阶段。" ;; esac
  case $TDH_ROLE:$WG_INTERFACE in direct:|entry:|backend1:tdh-b1|backend2:tdh-b2) ;; *) die "节点与隧道不匹配。" ;; esac
  case $TDH_ROLE in entry|backend1|backend2|direct) ;; *) die "状态文件中的角色无效。" ;; esac
}

state_is_current() {
  [[ ${CONFIG_SCHEMA:-} == "$TDH_CONFIG_SCHEMA" && \
     ${PORT_A:-} == "$TDH_PUBLIC_PORT" && \
     ( $TDH_ROLE == direct || ${PORT_B:-} == "$TDH_PUBLIC_PORT" ) ]]
}

require_current_state() {
  state_is_current || die "当前管理器不支持此配置协议。已保留现有服务与连接信息，请使用兼容版本或按发布说明迁移；不要直接重新初始化。"
}

rand_hex() { openssl rand -hex "${1:-16}"; }

validate_ipv4() {
  python3 - "$1" <<'PY' >/dev/null
import ipaddress, sys
ip = ipaddress.ip_address(sys.argv[1])
if ip.version != 4 or ip.is_unspecified or ip.is_multicast:
    raise SystemExit(1)
PY
}

validate_public_ipv4() {
  python3 - "$1" <<'PY' >/dev/null
import ipaddress, sys
ip = ipaddress.ip_address(sys.argv[1])
if ip.version != 4 or not ip.is_global:
    raise SystemExit(1)
PY
}

validate_port() {
  [[ $1 =~ ^[0-9]+$ ]] && (( 1 <= 10#$1 && 10#$1 <= 65535 ))
}

calculate_connection_limit() {
  local mem_mb=${1:-} cpu_count=${2:-} mem_limit cpu_limit limit
  if [[ -z $mem_mb ]]; then
    mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo)
  fi
  if [[ -z $cpu_count ]]; then
    cpu_count=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null) || return 1
  fi
  [[ $mem_mb =~ ^[0-9]+$ && $cpu_count =~ ^[0-9]+$ ]] || return 1
  (( ${#mem_mb} <= 7 && ${#cpu_count} <= 4 )) || return 1
  mem_mb=$(( 10#$mem_mb ))
  cpu_count=$(( 10#$cpu_count ))
  (( mem_mb >= 768 && cpu_count >= 1 )) || return 1

  # One Telemt process serves both links on each backend. Keep enough headroom
  # for the kernel, WireGuard and failover bursts; a single vCPU remains a
  # practical ceiling even when the VPS has additional RAM.
  mem_limit=$(( mem_mb * 2 ))
  cpu_limit=$(( cpu_count * 4000 ))
  if (( mem_limit < cpu_limit )); then limit=$mem_limit; else limit=$cpu_limit; fi
  (( limit < 1000 )) && limit=1000
  (( limit > 30000 )) && limit=30000
  printf '%s\n' "$limit"
}

calculate_direct_buffer_budget() {
  local mem_mb=${1:-} budget_mb
  if [[ -z $mem_mb ]]; then
    mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo)
  fi
  [[ $mem_mb =~ ^[0-9]+$ && ${#mem_mb} -le 7 ]] || return 1
  mem_mb=$(( 10#$mem_mb ))
  (( mem_mb >= 768 )) || return 1
  if (( mem_mb <= 1536 )); then
    # Reserve more non-swappable RAM for kernel TCP buffers and conntrack slab on 1 GiB nodes.
    budget_mb=$(( mem_mb / 6 ))
  else
    budget_mb=$(( mem_mb / 4 ))
  fi
  (( budget_mb < 64 )) && budget_mb=64
  (( budget_mb > 1024 )) && budget_mb=1024
  printf '%s\n' "$(( budget_mb * 1024 * 1024 ))"
}

calculate_service_memory_limits() {
  local mem_mb=${1:-} high_mb max_mb
  if [[ -z $mem_mb ]]; then
    mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo)
  fi
  [[ $mem_mb =~ ^[0-9]+$ && ${#mem_mb} -le 7 ]] || return 1
  mem_mb=$(( 10#$mem_mb ))
  (( mem_mb >= 512 )) || return 1
  if (( mem_mb <= 1536 )); then
    high_mb=$(( mem_mb * 65 / 100 ))
    max_mb=$(( mem_mb * 82 / 100 ))
  else
    high_mb=$(( mem_mb * 70 / 100 ))
    max_mb=$(( mem_mb * 85 / 100 ))
  fi
  printf '%sM %sM\n' "$high_mb" "$max_mb"
}

validate_connection_limit() {
  local value=${1:-}
  [[ $value =~ ^[0-9]+$ ]] && (( value >= 1000 && value <= 30000 ))
}

validate_direct_buffer_budget() {
  local value=${1:-}
  [[ $value =~ ^[0-9]+$ ]] && \
    (( value >= 67108864 && value <= 1073741824 && value % 4096 == 0 ))
}

configured_cluster_connection_limit() {
  local candidate limit=""
  for candidate in "${ENTRY_MAX_CONNECTIONS:-}" "${B1_MAX_CONNECTIONS:-}" "${B2_MAX_CONNECTIONS:-}"; do
    validate_connection_limit "$candidate" || return 1
    if [[ -z $limit ]] || (( candidate < limit )); then limit=$candidate; fi
  done
  printf '%s\n' "$limit"
}

validate_hex32() { [[ $1 =~ ^[0-9a-f]{32}$ ]]; }

validate_wg_key() { [[ $1 =~ ^[A-Za-z0-9+/]{43}=$ ]]; }

detect_public_ipv4() {
  local url ip
  local -A votes=()
  for url in \
    https://api.ipify.org \
    https://ipv4.icanhazip.com \
    https://checkip.amazonaws.com \
    https://ifconfig.me/ip \
    https://v4.ident.me; do
    ip=$(curl -4fsS --connect-timeout 3 --max-time 6 "$url" 2>/dev/null | tr -d '[:space:]' || true)
    if validate_public_ipv4 "$ip" 2>/dev/null; then
      votes["$ip"]=$(( ${votes["$ip"]:-0} + 1 ))
      if (( votes["$ip"] >= 2 )); then
        printf '%s\n' "$ip"
        return 0
      fi
    fi
  done
  return 1
}

verify_apple_private_root_tls() {
  local ip=$1 domain=$2 port=${3:-443} tmp der pem actual rc=1
  tmp=$(mktemp -d) || return 1
  der="${tmp}/apple-root.der"
  pem="${tmp}/apple-root.pem"
  if curl -q -4 -fLsS --retry 2 --retry-max-time 45 --max-redirs 5 --connect-timeout 10 --max-time 30 \
       --proto '=https' --proto-redir '=https' --tlsv1.2 \
       "$TDH_APPLE_INC_ROOT_URL" -o "$der" && \
     openssl x509 -inform DER -in "$der" -out "$pem" 2>/dev/null && \
     actual=$(openssl x509 -in "$pem" -noout -fingerprint -sha256 2>/dev/null | \
       awk -F= '{print tolower($2)}' | tr -d ':') && \
     [[ $actual == "$TDH_APPLE_INC_ROOT_SHA256" ]] && \
     timeout 15 openssl s_client -tls1_3 -connect "${ip}:${port}" -servername "$domain" \
       -verify_hostname "$domain" -verify_return_error -CAfile "$pem" \
       </dev/null >/dev/null 2>&1; then
    rc=0
  fi
  rm -f -- "$der" "$pem"
  rmdir -- "$tmp" 2>/dev/null || true
  return "$rc"
}

verify_front_tls() {
  local ip=$1 port=$2 domain=$3
  timeout 15 openssl s_client -tls1_3 -connect "${ip}:${port}" -servername "$domain" \
    -verify_hostname "$domain" -verify_return_error </dev/null >/dev/null 2>&1 || \
    { [[ $domain == "$TDH_DOMAIN_B" ]] && verify_apple_private_root_tls "$ip" "$domain" "$port"; }
}

check_front_domain() {
  local domain=$1 attempt front_ip
  local -a front_ips=()
  info "验证 ${domain} 的 IPv4、TLS 1.3、证书与 SNI……"
  for attempt in 1 2 3; do
    mapfile -t front_ips < <({ getent ahostsv4 "$domain" 2>/dev/null || true; } | \
      awk '$2 == "STREAM" && !seen[$1]++ {print $1}')
    for front_ip in "${front_ips[@]}"; do
      if validate_public_ipv4 "${front_ip:-}" 2>/dev/null && verify_front_tls "$front_ip" 443 "$domain"; then
        ok "${domain} TLS 前置检查通过。"
        return 0
      fi
    done
    if (( attempt < 3 )); then sleep 2; fi
  done
  die "无法验证 ${domain}:443 的有效 TLS 1.3 证书；请检查本机 DNS/出站 TCP 443 后重试。"
}

all_apple_owned_ipv4() {
  (( $# > 0 )) || return 1
  python3 - "$@" <<'PY' >/dev/null
import ipaddress, sys
apple = ipaddress.ip_network("17.0.0.0/8")
for value in sys.argv[1:]:
    address = ipaddress.ip_address(value)
    if address.version != 4 or address not in apple:
        raise SystemExit(1)
PY
}

check_china_dns_apple_owned() {
  local domain=$1 results
  info "从中国电信、联通、移动 DNS 视角验证 ${domain}……"
  results=$(python3 - "$domain" <<'PY'
import concurrent.futures
import ipaddress
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

domain = sys.argv[1]
apple = ipaddress.ip_network("17.0.0.0/8")
subnets = (
    ("中国电信", "202.96.0.0/24"),
    ("中国联通", "123.125.0.0/24"),
    ("中国移动", "221.179.0.0/24"),
)
def query(item):
    carrier, subnet = item
    url = "https://dns.google/resolve?" + urllib.parse.urlencode({
        "name": domain, "type": "A", "edns_client_subnet": subnet,
    })
    last_error = "无有效响应"
    for attempt in range(3):
        try:
            request = urllib.request.Request(url, headers={"Accept": "application/dns-json"})
            with urllib.request.urlopen(request, timeout=12) as response:
                payload = json.load(response)
            if payload.get("Status") != 0:
                raise ValueError(f"DNS 状态 {payload.get('Status')}")
            returned_ecs = str(payload.get("edns_client_subnet", ""))
            if returned_ecs.split("/", 1)[0] != subnet.split("/", 1)[0]:
                raise ValueError("DNS 服务未确认 ECS 网段")
            addresses = [
                answer.get("data", "") for answer in payload.get("Answer", [])
                if answer.get("type") == 1
            ]
            if not addresses:
                raise ValueError("没有 IPv4 A 记录")
            parsed = [ipaddress.ip_address(value) for value in addresses]
            if any(address.version != 4 or address not in apple for address in parsed):
                raise ValueError("包含非 Apple 17.0.0.0/8 地址：" + ",".join(addresses))
            return carrier, addresses, ""
        except (OSError, ValueError, json.JSONDecodeError, urllib.error.URLError) as exc:
            last_error = str(exc)
            if attempt < 2:
                time.sleep(1)
    return carrier, [], last_error

with concurrent.futures.ThreadPoolExecutor(max_workers=3) as executor:
    resolved = list(executor.map(query, subnets))

failed = [(carrier, error) for carrier, _, error in resolved if error]
if failed:
    for carrier, error in failed:
        print(f"{carrier}：{error}", file=sys.stderr)
    raise SystemExit(1)
for carrier, addresses, _ in resolved:
    print(f"{carrier}|{' '.join(addresses)}")
PY
  ) || die "无法确认 ${domain} 在中国三网模拟解析中稳定落入 Apple 自有 17.0.0.0/8；为避免地域伪装失真，部署已停止。"
  while IFS='|' read -r carrier addresses; do
    ok "${carrier}视角：${domain} -> ${addresses}（Apple 自有地址）"
  done <<<"$results"
}

select_public_ipv4() {
  local target=$1 label=$2 detected answer
  if detected=$(detect_public_ipv4); then
    printf -v "$target" '%s' "$detected"
    ok "${label}已自动识别：${detected}"
    return 0
  fi

  warn "多个公网 IP 检测源未能取得一致结果，需要手动输入。"
  while true; do
    if ! read -r -p "请输入${label}: " answer </dev/tty; then
      die "未能读取公网 IPv4。"
    fi
    answer=${answer//[[:space:]]/}
    if validate_public_ipv4 "$answer" 2>/dev/null; then
      printf -v "$target" '%s' "$answer"
      return 0
    fi
    warn "${answer:-空值} 不是可路由的公网 IPv4，请重新输入。"
  done
}

prompt_secret() {
  local prompt=$1 answer
  read -r -s -p "$prompt: " answer </dev/tty || true
  restore_panel_tty
  printf '\n' >/dev/tty
  answer=${answer//$'\r'/}
  answer=${answer#"${answer%%[![:space:]]*}"}
  answer=${answer%"${answer##*[![:space:]]}"}
  printf '%s\n' "$answer"
}

port_is_free_tcp() {
  ! tcp_port_is_listening "$1"
}

port_is_free_udp() {
  ! ss -H -lun 2>/dev/null | awk -v port="$1" '
    $4 ~ ("(^|:)" port "$") {found=1}
    END {exit !found}
  '
}

select_wireguard_port() {
  local target=$1 preferred=$2 candidate answer
  validate_port "$preferred" || die "自动分配的 WireGuard 端口无效。"
  for ((candidate=preferred; candidate<=preferred+200 && candidate<=65535; candidate++)); do
    if port_is_free_udp "$candidate"; then
      printf -v "$target" '%s' "$candidate"
      if (( candidate == preferred )); then
        ok "WireGuard UDP 端口已自动设置为 ${candidate}。"
      else
        warn "默认 UDP ${preferred} 已被占用，已自动改用 ${candidate}。"
      fi
      return 0
    fi
  done

  warn "自动端口范围 ${preferred}-$(( preferred + 200 )) 均不可用，需要手动指定。"
  while true; do
    if ! read -r -p '请输入可用的 WireGuard UDP 端口: ' answer </dev/tty; then
      die "未能读取 WireGuard 端口。"
    fi
    if validate_port "$answer" && port_is_free_udp "$answer"; then
      printf -v "$target" '%s' "$answer"
      return 0
    fi
    warn "端口无效或已被占用，请重新输入。"
  done
}

tcp_port_is_listening() {
  ss -H -ltn 2>/dev/null | awk -v port="$1" '
    $4 ~ ("(^|:)" port "$") {found=1}
    END {exit !found}
  '
}

tcp_listener_is_present() {
  ss -H -ltn 2>/dev/null | awk -v endpoint="${1}:${2}" '
    $4 == endpoint {found=1}
    END {exit !found}
  '
}

tcp_port_is_bound_only_to() {
  ss -H -ltn 2>/dev/null | awk -v endpoint="${1}:${2}" -v port="$2" '
    $4 ~ ("(^|:)" port "$") {if ($4 == endpoint) found=1; else bad=1}
    END {exit !(found && !bad)}
  '
}

tunnel_network_is_available() {
  local network=$1 own_interface=${2:-} test_mode=0 route_fixture="" address_fixture=""
  if [[ ${TDH_SOURCE_ONLY:-0} == 1 && -v TDH_TEST_ROUTE_JSON && -v TDH_TEST_ADDRESS_JSON ]]; then
    test_mode=1
    route_fixture=$TDH_TEST_ROUTE_JSON
    address_fixture=$TDH_TEST_ADDRESS_JSON
  fi
  TDH_TUNNEL_TEST_MODE=$test_mode TDH_ROUTE_FIXTURE=$route_fixture TDH_ADDRESS_FIXTURE=$address_fixture \
    python3 - "$network" "$own_interface" <<'PY'
import ipaddress, json, subprocess, sys
import os

target = ipaddress.ip_network(sys.argv[1], strict=True)
own_interface = sys.argv[2]

def ip_json(kind, *args):
    if os.environ["TDH_TUNNEL_TEST_MODE"] == "1":
        key = "TDH_ROUTE_FIXTURE" if kind == "route" else "TDH_ADDRESS_FIXTURE"
        return json.loads(os.environ[key])
    return json.loads(subprocess.check_output(("ip", "-j", *args), text=True))

try:
    for route in ip_json("route", "route", "show", "table", "all"):
        if route.get("dev") == own_interface or route.get("dst") in (None, "default"):
            continue
        try:
            existing = ipaddress.ip_network(route["dst"], strict=False)
        except (KeyError, ValueError):
            continue
        if existing.version == 4 and existing.overlaps(target):
            raise RuntimeError(f"路由 {existing}（设备 {route.get('dev', '未知')}）")
    for interface in ip_json("address", "address", "show"):
        if interface.get("ifname") == own_interface:
            continue
        for address in interface.get("addr_info", []):
            if address.get("family") != "inet":
                continue
            existing = ipaddress.ip_network(
                f"{address['local']}/{address['prefixlen']}", strict=False
            )
            if existing.overlaps(target):
                raise RuntimeError(f"地址 {existing}（设备 {interface.get('ifname', '未知')}）")
except (OSError, subprocess.SubprocessError, json.JSONDecodeError) as exc:
    raise SystemExit(f"无法检查现有网络：{exc}")
except RuntimeError as exc:
    raise SystemExit(f"WireGuard 网段 {target} 与现有{exc}冲突")
PY
}

write_private_file() {
  local target=$1 mode=$2 dir tmp
  dir=$(dirname "$target")
  if [[ ! -d $dir ]]; then
    if [[ $dir == "$TDH_BASE" || $dir == "$TDH_CONFIG_DIR" || $dir == "$TDH_KEY_DIR" ]]; then
      init_dirs
    else
      install -d -o root -g root -m 0700 "$dir"
    fi
  fi
  tmp=$(mktemp "${dir}/.write.XXXXXX")
  cat >"$tmp"
  chmod "$mode" "$tmp"
  mv -f "$tmp" "$target"
}

generate_wg_keypair() {
  local name=$1
  local priv="${TDH_KEY_DIR}/${name}.key" pub="${TDH_KEY_DIR}/${name}.pub"
  if [[ ! -s $priv ]]; then
    wg genkey >"$priv"
    chmod 0600 "$priv"
  fi
  wg pubkey <"$priv" >"$pub"
  chmod 0644 "$pub"
}

generate_psk() {
  local name=$1
  local file="${TDH_KEY_DIR}/${name}.psk"
  if [[ ! -s $file ]]; then
    wg genpsk >"$file"
    chmod 0600 "$file"
  fi
}

generate_join_code() {
  local backend_role=$1 entry_pub psk token local_ip entry_ip wg_port
  case $backend_role in
    backend1)
      entry_pub=$(<"${TDH_KEY_DIR}/entry-b1.pub")
      psk=$(<"${TDH_KEY_DIR}/entry-b1.psk")
      token=$ENROLL_TOKEN_B1 local_ip="10.77.1.2" entry_ip="10.77.1.1" wg_port="51821"
      ;;
    backend2)
      entry_pub=$(<"${TDH_KEY_DIR}/entry-b2.pub")
      psk=$(<"${TDH_KEY_DIR}/entry-b2.psk")
      token=$ENROLL_TOKEN_B2 local_ip="10.77.2.2" entry_ip="10.77.2.1" wg_port="51822"
      ;;
    *) die "无效后端角色。" ;;
  esac
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  TDH_J_ROLE="$backend_role" TDH_J_ENTRY_PUB="$entry_pub" TDH_J_PSK="$psk" TDH_J_TOKEN="$token" \
  TDH_J_LOCAL_IP="$local_ip" TDH_J_ENTRY_IP="$entry_ip" TDH_J_WG_PORT="$wg_port" \
  CLUSTER_ID="$CLUSTER_ID" ENTRY_PUBLIC_IP="$ENTRY_PUBLIC_IP" TDH_J_PUBLIC_PORT="$PORT_A" \
  TDH_J_DOMAIN_A="$TDH_DOMAIN_A" TDH_J_DOMAIN_B="$TDH_DOMAIN_B" \
  TDH_J_STEALTH_ACTIVE="$STEALTH_ACTIVE" TDH_J_STEALTH_DA="$STEALTH_DOMAIN_A" \
  TDH_J_STEALTH_DB="$STEALTH_DOMAIN_B" TDH_J_STEALTH_LH="$STEALTH_LINK_HOST" \
  TDH_J_STEALTH_DM="$STEALTH_DECOY_MODE" TDH_J_STEALTH_DP="$STEALTH_DECOY_PORT" \
  SECRET_A="$SECRET_A" SECRET_B="$SECRET_B" JOIN_CREATED="$JOIN_CREATED" JOIN_EXPIRES="$JOIN_EXPIRES" \
  TDH_CODE_CORE="$TELEMT_VERSION" TDH_CODE_PROTOCOL="$TDH_PROTOCOL_VERSION" \
  TDH_CODE_SCHEMA="$TDH_CONFIG_SCHEMA" python3 - <<'PY'
import base64, hashlib, hmac, json, os
body = {
    "v": 4, "kind": "join", "cluster_id": os.environ["CLUSTER_ID"],
    "script_version": os.environ["TDH_CODE_PROTOCOL"],
    "config_schema": int(os.environ["TDH_CODE_SCHEMA"]),
    "role": os.environ["TDH_J_ROLE"], "created": int(os.environ["JOIN_CREATED"]),
    "expires": int(os.environ["JOIN_EXPIRES"]), "entry_public_ip": os.environ["ENTRY_PUBLIC_IP"],
    "public_port": int(os.environ["TDH_J_PUBLIC_PORT"]),
    "domain_a": os.environ["TDH_J_DOMAIN_A"], "domain_b": os.environ["TDH_J_DOMAIN_B"],
    "secret_a": os.environ["SECRET_A"], "secret_b": os.environ["SECRET_B"],
    "entry_wg_public_key": os.environ["TDH_J_ENTRY_PUB"], "wg_psk": os.environ["TDH_J_PSK"],
    "local_wg_ip": os.environ["TDH_J_LOCAL_IP"], "entry_wg_ip": os.environ["TDH_J_ENTRY_IP"],
    "wg_port": int(os.environ["TDH_J_WG_PORT"]), "enrollment_token": os.environ["TDH_J_TOKEN"],
    "telemt_version": os.environ["TDH_CODE_CORE"],
}
if os.environ.get("TDH_J_STEALTH_ACTIVE") == "1" and os.environ.get("TDH_J_STEALTH_DA"):
    body["stealth_domain_a"] = os.environ["TDH_J_STEALTH_DA"]
    body["stealth_domain_b"] = os.environ["TDH_J_STEALTH_DB"] or os.environ["TDH_J_STEALTH_DA"]
    body["stealth_link_host"] = os.environ["TDH_J_STEALTH_LH"]
    body["stealth_decoy_mode"] = os.environ["TDH_J_STEALTH_DM"] or "none"
    body["stealth_decoy_port"] = int(os.environ["TDH_J_STEALTH_DP"] or 8443)
raw = json.dumps(body, sort_keys=True, separators=(",", ":")).encode()
sig = hmac.new(body["enrollment_token"].encode(), raw, hashlib.sha256).hexdigest()
outer = json.dumps({"body": body, "sig": sig}, sort_keys=True, separators=(",", ":")).encode()
print("TDH4." + base64.urlsafe_b64encode(outer).decode().rstrip("="))
PY
}

decode_join_code() {
  # Keep the enrollment code out of process arguments visible to local users.
  TDH_CODE_PROTOCOL="$TDH_PROTOCOL_VERSION" TDH_CODE_SCHEMA="$TDH_CONFIG_SCHEMA" python3 - 3<<<"$1" <<'PY'
import base64, hashlib, hmac, ipaddress, json, os, time
with os.fdopen(3, encoding="utf-8") as source:
    code = source.read().strip()
if not code.startswith("TDH4."):
    raise SystemExit("加入码前缀错误")
if len(code) > 16384:
    raise SystemExit("加入码过长")
try:
    data = code[5:]
    outer = json.loads(base64.urlsafe_b64decode(data + "=" * (-len(data) % 4)))
    if set(outer) != {"body", "sig"}: raise ValueError("外层字段错误")
    body, sig = outer["body"], outer["sig"]
    raw = json.dumps(body, sort_keys=True, separators=(",", ":")).encode()
    expected = hmac.new(body["enrollment_token"].encode(), raw, hashlib.sha256).hexdigest()
    if not hmac.compare_digest(sig, expected): raise ValueError("签名不匹配")
    if body["kind"] != "join" or body["v"] != 4: raise ValueError("版本错误")
    if body["script_version"] != os.environ["TDH_CODE_PROTOCOL"]: raise ValueError("节点协议版本不一致")
    if int(body["config_schema"]) != int(os.environ["TDH_CODE_SCHEMA"]): raise ValueError("配置架构不一致")
    if body["role"] not in ("backend1", "backend2"): raise ValueError("角色错误")
    if int(body["expires"]) < int(time.time()): raise ValueError("加入码已过期")
    ipaddress.IPv4Address(body["entry_public_ip"])
    for key in ("public_port", "wg_port"):
        if not 1 <= int(body[key]) <= 65535: raise ValueError("端口错误")
    for key in ("domain_a", "domain_b"):
        value = body[key]
        if not isinstance(value, str) or not value or len(value) > 253 or any(c not in "abcdefghijklmnopqrstuvwxyz0123456789.-" for c in value):
            raise ValueError("域名错误")
    for key in ("secret_a", "secret_b"):
        if len(body[key]) != 32 or any(c not in "0123456789abcdef" for c in body[key]):
            raise ValueError("Secret 错误")
    for key in ("stealth_domain_a", "stealth_domain_b", "stealth_link_host"):
        val = body.get(key, "")
        if val:
            if not isinstance(val, str) or len(val) > 253 or any(c not in "abcdefghijklmnopqrstuvwxyz0123456789.-" for c in val):
                raise ValueError("伪装域名格式错误")
    if "stealth_decoy_mode" in body and body["stealth_decoy_mode"] not in ("none", "local_nginx"):
        raise ValueError("伪装源站模式无效")
    if "stealth_decoy_port" in body and not 1 <= int(body["stealth_decoy_port"]) <= 65535:
        raise ValueError("伪装端口无效")
except Exception as exc:
    raise SystemExit(f"加入码无效：{exc}")
keys = ("cluster_id","role","entry_public_ip","public_port","domain_a","domain_b","secret_a","secret_b",
        "entry_wg_public_key","wg_psk","local_wg_ip","entry_wg_ip","wg_port","enrollment_token","telemt_version",
        "script_version","config_schema")
for key in keys: print(body[key])
if body.get("stealth_domain_a"):
    for key in ("stealth_domain_a", "stealth_domain_b", "stealth_link_host", "stealth_decoy_mode", "stealth_decoy_port"):
        print(body.get(key, ""))
PY
}

generate_response_code() {
  local backend_wg_pub=$1
  TDH_R_ROLE="$TDH_ROLE" TDH_R_BACKEND_IP="$BACKEND_PUBLIC_IP" TDH_R_WG_PUB="$backend_wg_pub" \
  TDH_R_WG_PORT="$BACKEND_WG_PORT" TDH_R_LINK_A="$RESPONSE_LINK_A" TDH_R_LINK_B="$RESPONSE_LINK_B" \
  TDH_R_MAX_CONNECTIONS="$BACKEND_MAX_CONNECTIONS" TDH_CODE_PROTOCOL="$TDH_PROTOCOL_VERSION" \
  TDH_CODE_SCHEMA="$TDH_CONFIG_SCHEMA" CLUSTER_ID="$CLUSTER_ID" ENROLL_TOKEN="$ENROLL_TOKEN" python3 - <<'PY'
import base64, hashlib, hmac, json, os, time
body = {
    "v": 4, "kind": "response", "cluster_id": os.environ["CLUSTER_ID"],
    "script_version": os.environ["TDH_CODE_PROTOCOL"],
    "config_schema": int(os.environ["TDH_CODE_SCHEMA"]),
    "role": os.environ["TDH_R_ROLE"], "created": int(time.time()),
    "backend_public_ip": os.environ["TDH_R_BACKEND_IP"],
    "wg_public_key": os.environ["TDH_R_WG_PUB"], "wg_port": int(os.environ["TDH_R_WG_PORT"]),
    "link_a": os.environ["TDH_R_LINK_A"], "link_b": os.environ["TDH_R_LINK_B"],
    "max_connections": int(os.environ["TDH_R_MAX_CONNECTIONS"]),
}
raw = json.dumps(body, sort_keys=True, separators=(",", ":")).encode()
sig = hmac.new(os.environ["ENROLL_TOKEN"].encode(), raw, hashlib.sha256).hexdigest()
outer = json.dumps({"body": body, "sig": sig}, sort_keys=True, separators=(",", ":")).encode()
print("TDHR4." + base64.urlsafe_b64encode(outer).decode().rstrip("="))
PY
}

decode_response_code() {
  TDH_CODE_PROTOCOL="$TDH_PROTOCOL_VERSION" TDH_CODE_SCHEMA="$TDH_CONFIG_SCHEMA" \
    TDH_TOKEN_B1="${2:-}" TDH_TOKEN_B2="${3:-}" python3 - 3<<<"$1" <<'PY'
import base64, hashlib, hmac, ipaddress, json, os
with os.fdopen(3, encoding="utf-8") as source:
    code = source.read().strip()
if not code.startswith("TDHR4."): raise SystemExit("回执码前缀错误")
if len(code) > 16384: raise SystemExit("回执码过长")
try:
    data = code[6:]
    outer = json.loads(base64.urlsafe_b64decode(data + "=" * (-len(data) % 4)))
    if set(outer) != {"body", "sig"}: raise ValueError("外层字段错误")
    body, sig = outer["body"], outer["sig"]
    raw = json.dumps(body, sort_keys=True, separators=(",", ":")).encode()
    if body["kind"] != "response" or body["v"] != 4: raise ValueError("版本错误")
    if body["script_version"] != os.environ["TDH_CODE_PROTOCOL"]: raise ValueError("节点协议版本不一致")
    if int(body["config_schema"]) != int(os.environ["TDH_CODE_SCHEMA"]): raise ValueError("配置架构不一致")
    if body["role"] not in ("backend1", "backend2"): raise ValueError("角色错误")
    token = os.environ["TDH_TOKEN_B1"] if body["role"] == "backend1" else os.environ["TDH_TOKEN_B2"]
    if len(token) != 64 or any(c not in "0123456789abcdef" for c in token): raise ValueError("本机登记令牌无效")
    expected = hmac.new(token.encode(), raw, hashlib.sha256).hexdigest()
    if not hmac.compare_digest(sig, expected): raise ValueError("签名不匹配")
    ipaddress.IPv4Address(body["backend_public_ip"])
    if not 1 <= int(body["wg_port"]) <= 65535: raise ValueError("端口错误")
    if not 1000 <= int(body["max_connections"]) <= 30000: raise ValueError("容量上限错误")
except Exception as exc:
    raise SystemExit(f"回执码无效：{exc}")
for key in ("cluster_id","role","backend_public_ip","wg_public_key","wg_port","link_a","link_b",
            "max_connections","script_version","config_schema"):
    print(body[key])
PY
}

normalize_and_validate_link() {
  local link=$1 expected_port=$2 expected_secret=$3 expected_domain=$4 expected_host=${5:-$ENTRY_PUBLIC_IP}
  # Keep the proxy credential out of the validator's command line and environment.
  printf '%s\0%s\0%s\0%s\0%s' "$link" "$expected_host" "$expected_port" \
    "$expected_secret" "$expected_domain" | python3 -I -c "$(cat <<'PY'
import sys, urllib.parse
raw = sys.stdin.buffer.read(16385)
if len(raw) > 16384:
    raise SystemExit("链接过长")
try:
    link, expected_ip, expected_port, expected_secret, expected_domain = raw.decode("utf-8").split("\0")
    u = urllib.parse.urlparse(link)
    q = urllib.parse.parse_qs(u.query, strict_parsing=True, max_num_fields=3)
except ValueError:
    raise SystemExit("链接输入无效") from None
if u.fragment or u.params or u.username or u.password:
    raise SystemExit("链接包含不允许的附加部分")
if u.scheme == "tg" and u.netloc == "proxy" and u.path in ("", "/"): pass
elif u.scheme == "https" and u.netloc == "t.me" and u.path == "/proxy": pass
else: raise SystemExit("链接协议或路径错误")
for key in ("server", "port", "secret"):
    if len(q.get(key, [])) != 1: raise SystemExit(f"链接缺少 {key}")
if set(q) != {"server", "port", "secret"}: raise SystemExit("链接包含未知参数")
expected_full = "ee" + expected_secret + expected_domain.encode().hex()
if q["server"][0] != expected_ip: raise SystemExit("链接入口 IP 不匹配")
if q["port"][0] != expected_port: raise SystemExit("链接端口不匹配")
secret = q["secret"][0].lower()
if secret != expected_full.lower(): raise SystemExit("链接 Secret/SNI 不匹配")
print("https://t.me/proxy?" + urllib.parse.urlencode({
    "server": q["server"][0], "port": q["port"][0], "secret": secret
}))
PY
)"
}

# A core restart interrupts this node's existing TCP sessions. Drain a dual-hop
# backend and verify the peer before maintaining it.
manage_core() {
  local action=$1 acknowledgement=${2:-} target=${3:-official} tmp="" asset expected binary_sha url directory version result=0
  [[ $acknowledgement == --maintenance ]] || die "核心维护会断开本机连接，请确认维护窗口并添加 --maintenance。中转后端需先排空并确认备用正常。"
  case "$target" in
    official) ;;
    balanced2|security2.2|replay1) [[ $action == upgrade ]] || die "核心维护目标无效。" ;;
    *) die "核心维护目标无效。" ;;
  esac
  if [[ $target != official ]]; then
    case $(uname -m) in x86_64|amd64) ;; *) die "此项目核心仅支持 x86_64；ARM 不会安装其他架构核心。" ;; esac
  fi
  load_state || die "未安装节点。"
  require_current_state
  case $TDH_ROLE in
    direct)
      [[ $action == upgrade || $action == rollback || $action == *-tls ]] || die "单机不使用后端健康代理或连接策略迁移。"
      [[ $target == official || $target == replay1 ]] || die "单机核心维护仅在官方版与 replay1 之间切换。"
      ;;
    backend1|backend2) ;;
    *) die "核心维护适用于中转后端或单机直连。" ;;
  esac
  if [[ $action == upgrade || $action == *-connect || $action == *-tls ]]; then
    telemt_binary_is_expected || die "现有核心身份未知；拒绝自动维护。"
  fi
  install -d -m 0700 "${TDH_BASE}/core-upgrade"
  local args=("$action" --binary "$TDH_BIN" --directory "${TDH_BASE}/core-upgrade"
    --config "${TDH_CONFIG_DIR}/telemt.toml" --work "${TDH_WORK_ROOT}/telemt"
    --token-file "${TDH_CONFIG_DIR}/api.token" --protect "$TDH_STATE" --protect "$TDH_CONFIG_DIR")
  local optional_paths=("$(dirname "$TDH_BIN")/core-source-notice")
  if [[ $TDH_ROLE == direct ]]; then
    args+=(--direct --protect "/etc/systemd/system/$TDH_DIRECT_UNIT")
    optional_paths+=("/etc/systemd/system/$TDH_DIRECT_UNIT.d" "/run/systemd/system/$TDH_DIRECT_UNIT.d")
  else
    args+=(--bind "$LOCAL_WG_IP" --protect "$TDH_KEY_DIR" --protect "/etc/wireguard/${WG_INTERFACE}.conf"
      --protect /etc/systemd/system/telemt-dual-hop-telemt.service
      --protect /etc/systemd/system/telemt-dual-hop-health-agent.service)
    optional_paths+=(/etc/systemd/system/telemt-dual-hop-{telemt,health-agent}.service.d
      /run/systemd/system/telemt-dual-hop-{telemt,health-agent}.service.d "${TDH_BASE}/queue/policy.json"
      "/etc/systemd/system/wg-quick@${WG_INTERFACE}.service.d/90-telemt-queue.conf")
  fi
  for directory in "${optional_paths[@]}"; do
    [[ ! -e $directory && ! -L $directory ]] || args+=(--protect "$directory")
  done
  if [[ $action == upgrade ]]; then
    if [[ $target != official ]]; then
      local selected
      selected=$(TDH_NEW_INSTALL_CORE=$target select_amd64_core) || return 1
      IFS=$'\t' read -r asset version expected binary_sha url <<<"$selected"
      args+=(--audited)
      info "目标为已发布核心 ${version}；保留配置与链接，当前核心按事务备份。"
    else
      case $(uname -m) in
        x86_64|amd64) asset=telemt-x86_64-linux-gnu.tar.gz expected=$TELEMT_SHA256_AMD64 binary_sha=$TELEMT_BINARY_SHA256_AMD64 ;;
        aarch64|arm64) asset=telemt-aarch64-linux-gnu.tar.gz expected=$TELEMT_SHA256_ARM64 binary_sha=$TELEMT_BINARY_SHA256_ARM64 ;;
        *) die "不支持当前架构。" ;;
      esac
      version=$TELEMT_VERSION url="https://github.com/telemt/telemt/releases/download/${TELEMT_VERSION}/${asset}"
      info "目标 Telemt ${version}，提交 ${TELEMT_COMMIT}；保留配置与链接。"
      if [[ $asset == telemt-x86_64-linux-gnu.tar.gz ]]; then
        warn "官方核心在已验证的高 RTT 单流场景存在吞吐退化；兼容升级不等于提速，原核心按事务备份。"
      fi
    fi
    tmp=$(mktemp -d "${TDH_BASE}/core-fetch.XXXXXX")
    if ! curl -q -fL --retry 2 --connect-timeout 10 --max-time 120 --max-filesize 67108864 \
        --proto '=https' --proto-redir '=https' --tlsv1.2 "$url" -o "${tmp}/core.tar.gz"; then
      rm -rf -- "$tmp"
      die "核心下载失败；现有服务未改动。"
    fi
    args+=(--archive "${tmp}/core.tar.gz" --archive-sha "$expected" --binary-sha "$binary_sha" --version "$version")
  fi
  python3 - "${args[@]}" <<'TDH_CORE_UPGRADE_PY' || result=$?
# BEGIN GENERATED CORE UPGRADE
HEALTH_AGENT_SOURCE = '#!/usr/bin/env python3\nimport concurrent.futures, json, os, selectors, socket, threading, time, urllib.error, urllib.request\nfrom http.client import HTTPException\n\nBIND = os.environ["TDH_BIND_IP"]\nwith open(os.environ["TDH_API_TOKEN_FILE"], encoding="ascii") as token_file:\n    API_TOKEN = token_file.read().strip()\nAGENT_PORT = int(os.environ["TDH_AGENT_PORT"])\nAPI_PORT = int(os.environ["TDH_API_PORT"])\nTELEMT_PORT = int(os.environ.get("TDH_TELEMT_PORT", "24431"))\nDCS = tuple(value for value in os.environ["TDH_DC_IPV4"].split(",") if value)\nDC_PORT = int(os.environ["TDH_DC_PORT"])\nAPI_READY = False\nDC_READY = False\nAPI_CHECKED = None\nDC_CHECKED = None\nAPI_MAX_AGE = 5\nDC_MAX_AGE = 25\n# Progress deadlines cover the complete check, not each socket read. A peer\n# sending a byte before every urllib timeout can otherwise strand a live thread.\nAPI_PROGRESS_TIMEOUT = 15\nDC_PROGRESS_TIMEOUT = 45\nREADY_LOCK = threading.Lock()\nsel = selectors.DefaultSelector()\nsock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)\nsock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)\nsock.bind((BIND, AGENT_PORT)); sock.listen(64); sock.setblocking(False)\nsel.register(sock, selectors.EVENT_READ)\n\ndef healthy(http, api_port):\n    request = urllib.request.Request(\n        f"http://127.0.0.1:{api_port}/v1/health/ready",\n        headers={"Authorization": f"Bearer {API_TOKEN}"},\n    )\n    try:\n        with http.open(request, timeout=2) as response:\n            raw = response.read(16385)\n            if len(raw) > 16384:\n                return False\n            payload = json.loads(raw)\n        return (response.status == 200 and isinstance(payload, dict) and payload.get("ok") is True\n                and isinstance(payload.get("data"), dict) and payload["data"].get("ready") is True)\n    except urllib.error.HTTPError as error:\n        error.close()\n        return False\n    except (OSError, ValueError, urllib.error.URLError, HTTPException):\n        return False\n\nclass NoRedirect(urllib.request.HTTPRedirectHandler):\n    def redirect_request(self, req, fp, code, msg, headers, newurl):\n        # A local readiness endpoint must not forward its bearer token elsewhere.\n        return None\n\n\nclass HealthGate:\n    """Consecutive samples plus a down-state cooldown; stale results expire separately."""\n    def __init__(self, fall, rise, cooldown):\n        self.fall, self.rise, self.cooldown = fall, rise, cooldown\n        self.up = False\n        self.good = self.bad = 0\n        self.retry_after = 0\n\n    def sample(self, good, now):\n        if good:\n            self.bad = 0\n            self.good += 1\n            if self.good >= self.rise and now >= self.retry_after:\n                self.up = True\n        else:\n            self.good = 0\n            self.bad += 1\n            if self.up and self.bad >= self.fall:\n                self.up = False\n                self.retry_after = now + self.cooldown\n        return self.up\n\n\ndef dc_quorum(results):\n    # One impaired DC must not evict a backend serving the other DCs.\n    # This TCP reachability vote is NOT an MTProto or per-DC protocol guarantee.\n    results = tuple(results)\n    return bool(results) and sum(value is True for value in results) >= len(results) // 2 + 1\n\n\ndef listener_alive():\n    # Non-invasive check: opening a raw TCP connection to the PROXYv2 listener\n    # every second logs proxy_protocol_untrusted and pollutes bad-connect stats.\n    return listener_matches_account(TELEMT_PORT, BIND)\n\n\ndef listener_matches_account(port, ip="127.0.0.1"):\n    # Both production units run as telemt. Check the listening UID without\n    # granting the health agent root or executing a helper on every tick.\n    try:\n        octets = ip.split(".")\n        if len(octets) != 4 or not all(o.isascii() and o.isdecimal() and 0 <= int(o) <= 255 for o in octets):\n            return False\n        expected = f"{\'\'.join(f\'{int(o):02X}\' for o in reversed(octets))}:{port:04X}"\n        with open("/proc/net/tcp", encoding="ascii") as table:\n            next(table, None)\n            for line in table:\n                fields = line.split()\n                if len(fields) < 10:\n                    return False\n                if fields[3] != "0A":\n                    # The kernel lists listening sockets before established ones.\n                    break\n                if fields[1] == expected:\n                    return int(fields[7]) == os.geteuid()\n    except (OSError, ValueError):\n        pass\n    return False\n\n\ndef monitor_api():\n    global API_READY, API_CHECKED\n    # Never inherit HTTP(S)_PROXY for the loopback API or expose its bearer token.\n    http = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())\n    gate = HealthGate(fall=3, rise=2, cooldown=10)\n    while True:\n        current = listener_matches_account(API_PORT) and healthy(http, API_PORT) and listener_alive()\n        with READY_LOCK:\n            API_CHECKED = time.monotonic()\n            API_READY = gate.sample(current, API_CHECKED)\n        time.sleep(1)\n\ndef probe_dc(address):\n    try:\n        with socket.create_connection((address, DC_PORT), timeout=3):\n            return True\n    except OSError:\n        return False\n\ndef monitor_dcs():\n    global DC_READY, DC_CHECKED\n    gate = HealthGate(fall=2, rise=3, cooldown=30)\n    while True:\n        if DCS:\n            with concurrent.futures.ThreadPoolExecutor(max_workers=len(DCS)) as executor:\n                current = dc_quorum(executor.map(probe_dc, DCS))\n        else:\n            current = False\n        with READY_LOCK:\n            DC_CHECKED = time.monotonic()\n            DC_READY = gate.sample(current, DC_CHECKED)\n        time.sleep(10)\n\ndef ready(now=None):\n    # A stalled/crashed monitor must never leave a permanently healthy flag.\n    with READY_LOCK:\n        # Read the clock after locking so a monitor cannot publish a newer timestamp.\n        if now is None:\n            now = time.monotonic()\n        return (API_READY and DC_READY and API_CHECKED is not None and DC_CHECKED is not None\n                and 0 <= now - API_CHECKED <= API_MAX_AGE and 0 <= now - DC_CHECKED <= DC_MAX_AGE)\n\n\ndef monitors_progressing(now, started):\n    with READY_LOCK:\n        # As with ready(), sample after locking: a freshly published timestamp\n        # must not look as though it came from the future.\n        if now is None:\n            now = time.monotonic()\n        return all(0 <= now - (checked if checked is not None else started) <= limit\n                   for checked, limit in ((API_CHECKED, API_PROGRESS_TIMEOUT),\n                                          (DC_CHECKED, DC_PROGRESS_TIMEOUT)))\n\n\nstarted = time.monotonic()\nmonitors = [threading.Thread(target=target, daemon=True) for target in (monitor_api, monitor_dcs)]\nfor monitor in monitors:\n    monitor.start()\n\nwhile True:\n    if any(not monitor.is_alive() for monitor in monitors):\n        # Let the existing systemd restart policy replace a failed monitor thread.\n        raise SystemExit("health monitor stopped")\n    if not monitors_progressing(None, started):\n        # Staleness already closes admission. Recover the stuck worker through\n        # the existing service restart policy; ordinary unhealthy votes do not\n        # trigger restarts, and no check is silently declared healthy.\n        raise SystemExit("health monitor progress deadline")\n    for key, _ in sel.select(timeout=1):\n        listener = key.fileobj\n        try:\n            conn, _ = listener.accept()\n        except (BlockingIOError, OSError):\n            continue\n        with conn:\n            try:\n                conn.settimeout(1)\n                current = ready()\n                conn.sendall(b"up\\n" if current else b"down\\n")\n            except OSError:\n                pass\n'

"""Validate a pinned core archive and stage a fresh install; never update a node.

This source is embedded verbatim in the single-file Bash installer. All archive
bytes and members are verified before any executable is run or installed.
"""
import ctypes
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import pwd
import stat
import subprocess
import sys
import tarfile
import tempfile


class InstallError(RuntimeError):
    pass


def publish_new(source,target):
    """Atomic Linux no-replace publication without a transient second link."""
    rename=ctypes.CDLL(None,use_errno=True).renameat2
    rename.argtypes=(ctypes.c_int,ctypes.c_char_p,ctypes.c_int,ctypes.c_char_p,ctypes.c_uint)
    rename.restype=ctypes.c_int
    if rename(-100,os.fsencode(source),-100,os.fsencode(target),1)!=0:
        code=ctypes.get_errno()
        raise OSError(code,os.strerror(code))


AUDIT_FILES = {'telemt','TELEMT-LICENSE.txt','NOTICE.txt','source.patch','build-provenance.json','manifest.json'}


def checksum(path):
    value = hashlib.sha256()
    with Path(path).open('rb') as source:
        for block in iter(lambda: source.read(1024*1024), b''):
            value.update(block)
    return value.hexdigest()


def durable_file(path, content, mode):
    with Path(path).open('xb') as output:
        output.write(content)
        output.flush()
        os.fchmod(output.fileno(), mode)
        os.fsync(output.fileno())


def archive_payload(path, expected_archive, version, expected_binary='', audited=False):
    path = Path(path)
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or not 0 < info.st_size <= 64*1024**2:
        raise InstallError('invalid archive type or size')
    if checksum(path) != expected_archive:
        raise InstallError('archive checksum mismatch')
    files, names, total = {}, set(), 0
    with tarfile.open(path, mode='r|gz') as archive:
        for number, member in enumerate(archive, 1):
            name = PurePosixPath(member.name)
            if (number > 32 or name.is_absolute() or '..' in name.parts or not name.parts
                    or str(name) in names or (not member.isfile() and not member.isdir())):
                raise InstallError('unsafe or duplicate archive member')
            names.add(str(name))
            if member.isdir():
                if audited:
                    raise InstallError('unexpected directory in audited archive')
                continue
            if not 0 < member.size <= 64*1024**2:
                raise InstallError('invalid member size')
            total += member.size
            if total > 64*1024**2:
                raise InstallError('archive payload exceeds limit')
            if audited and str(name) not in AUDIT_FILES:
                raise InstallError('unexpected audited archive member')
            content = archive.extractfile(member).read(member.size+1)
            if len(content) != member.size:
                raise InstallError('incomplete archive member')
            files[str(name)] = content
    binaries = [content for name, content in files.items() if PurePosixPath(name).name == 'telemt']
    if len(binaries) != 1:
        raise InstallError('archive must contain one telemt binary')
    binary = binaries[0]
    if expected_binary and hashlib.sha256(binary).hexdigest() != expected_binary:
        raise InstallError('binary checksum mismatch')
    if audited:
        if set(files) != AUDIT_FILES:
            raise InstallError('incomplete audited archive')
        if len(binary) < 64 or binary[:6] != b'\x7fELF\x02\x01' or binary[18:20] != b'\x3e\x00':
            raise InstallError('x86_64 ELF required')
        manifest = json.loads(files['manifest.json'])
        if (manifest.get('schema') != 1 or manifest.get('version') != version
                or manifest.get('architecture') != 'x86_64' or manifest.get('os') != 'linux'
                or manifest.get('libc') != 'gnu' or manifest.get('minimum_glibc') != '2.35'
                or manifest.get('unofficial') is not True
                or set(manifest.get('files', {})) != AUDIT_FILES-{'manifest.json'}):
            raise InstallError('audited manifest identity mismatch')
        for name, metadata in manifest['files'].items():
            if (metadata.get('sha256') != hashlib.sha256(files[name]).hexdigest()
                    or metadata.get('bytes') != len(files[name])
                    or metadata.get('mode') != ('0755' if name == 'telemt' else '0644')):
                raise InstallError('audited manifest member mismatch')
    return binary, {name:files[name] for name in AUDIT_FILES-{'telemt'} if name in files}


def fresh_install(archive, target, expected_archive, version, expected_binary='', audited=False):
    target = Path(target)
    parent = target.parent
    if not target.is_absolute() or target.resolve() != target or target.exists() or target.is_symlink():
        raise InstallError('fresh install refuses an existing core or symlink')
    parent_info = parent.lstat()
    if not stat.S_ISDIR(parent_info.st_mode) or parent_info.st_uid != os.geteuid() or parent_info.st_mode & 0o022:
        raise InstallError('unsafe installation directory')
    binary, documents = archive_payload(archive, expected_archive, version, expected_binary, audited)
    identity = pwd.getpwnam('telemt')
    if identity.pw_uid == 0 or identity.pw_gid == 0:
        raise InstallError('unprivileged telemt identity required')
    with tempfile.TemporaryDirectory(prefix='.telemt-install-', dir=parent) as temporary:
        stage = Path(temporary)
        candidate = stage/'telemt'
        durable_file(candidate, binary, 0o755)
        stage.chmod(0o755)
        result = subprocess.run([str(candidate),'--version'], user=identity.pw_uid, group=identity.pw_gid,
                                extra_groups=[], cwd='/', capture_output=True, timeout=5, check=True)
        if result.stdout.strip() != ('telemt '+version).encode() or len(result.stdout) > 256:
            raise InstallError('candidate runtime version mismatch')
        if audited:
            legal = stage/'core-source-notice'
            legal.mkdir(mode=0o755)
            for name, content in documents.items():
                document = legal/name
                durable_file(document, content, 0o644)
            destination = parent/'core-source-notice'
            if destination.exists() or destination.is_symlink():
                raise InstallError('refusing to replace existing core notice')
            publish_new(legal, destination)
        # A hardlink would retain nlink=2 if killed before stage cleanup. Publish
        # exclusively without that gap; existing/concurrent targets stay intact.
        publish_new(candidate, target)
        directory = os.open(parent, os.O_RDONLY|os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    return version

"""Durable local core replacement engine; deliberately not a public upgrade CLI.

The caller must hold an entry-side maintenance permit and drain this backend.
This module never downloads a release, edits configuration or coordinates peers.
Service hooks are explicit so the exact transaction can be tested without systemd.
"""
from contextlib import contextmanager
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import tempfile


class CoreError(RuntimeError):
    pass


def digest(path):
    result = hashlib.sha256()
    with Path(path).open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            result.update(chunk)
    return result.hexdigest()


def safe_directory(path):
    path = Path(path)
    info = path.lstat()
    if (not path.is_absolute() or path.resolve() != path or not stat.S_ISDIR(info.st_mode)
            or info.st_uid != os.geteuid() or info.st_mode & 0o022):
        raise CoreError("unsafe transaction directory")


def safe_file(path):
    info = Path(path).lstat()
    if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.geteuid()
            or info.st_nlink != 1 or info.st_mode & 0o022):
        raise CoreError("unsafe transaction file")


def sync_directory(path):
    fd = os.open(path, os.O_RDONLY | os.O_DIRECTORY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def atomic_copy(source, target, mode, expected_sha256=None, owner=None):
    target = Path(target)
    safe_directory(target.parent)
    temporary = None
    try:
        fd, temporary = tempfile.mkstemp(prefix=target.name + ".stage-", dir=target.parent)
        with os.fdopen(fd, "wb") as output, Path(source).open("rb") as incoming:
            shutil.copyfileobj(incoming, output, 1024 * 1024)
            output.flush()
            if owner is not None:
                os.fchown(output.fileno(), *owner)
            os.fchmod(output.fileno(), mode)
            os.fsync(output.fileno())
        if expected_sha256 is not None and digest(temporary) != expected_sha256:
            raise CoreError("source changed while staging core")
        os.replace(temporary, target)
        temporary = None
        sync_directory(target.parent)
    finally:
        if temporary is not None:
            Path(temporary).unlink(missing_ok=True)


class CoreTransaction:
    """One backend only. Hooks implement stop/start, bounded ready and version."""

    def __init__(self, binary, directory, service, *, file_mode=0o755, file_owner=None):
        self.binary = Path(binary)
        self.directory = Path(directory)
        self.service = service
        if file_mode not in (0o640, 0o755) or (file_mode == 0o640 and file_owner is None):
            raise CoreError('explicit config ownership required')
        self.file_mode, self.file_owner = file_mode, file_owner
        self.target_metadata = ({'mode': file_mode, 'uid': file_owner[0], 'gid': file_owner[1]}
                                if file_owner is not None else None)
        safe_directory(self.binary.parent)
        safe_directory(self.directory)
        if self.directory.stat().st_mode & 0o077:
            raise CoreError("transaction storage must be private")
        self.journal = self.directory / "transaction.json"

    @contextmanager
    def locked(self):
        lock = self.directory / "lock"
        fd = os.open(lock, os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW | os.O_CLOEXEC, 0o600)
        try:
            safe_file(lock)
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            yield
        finally:
            os.close(fd)

    def save(self, value):
        temporary = None
        try:
            fd, temporary = tempfile.mkstemp(prefix="journal-", dir=self.directory)
            with os.fdopen(fd, "w", encoding="ascii") as output:
                json.dump(value, output, sort_keys=True)
                output.write("\n")
                output.flush()
                os.fsync(output.fileno())
            os.replace(temporary, self.journal)
            temporary = None
            sync_directory(self.directory)
        finally:
            if temporary is not None:
                Path(temporary).unlink(missing_ok=True)

    def load(self):
        safe_file(self.journal)
        if self.journal.stat().st_size > 4096:
            raise CoreError("oversized transaction journal")
        value = json.loads(self.journal.read_text(encoding="ascii"))
        self.validate(value)
        return value

    def validate(self, value, allow_prior=True):
        if not isinstance(value, dict) or value.get("schema") != 1 or value.get("binary") != str(self.binary):
            raise CoreError("transaction journal belongs to another target")
        if value.get('target_metadata') != self.target_metadata:
            raise CoreError('transaction target permissions changed')
        for key in ("old_sha256", "new_sha256"):
            text = value.get(key, "")
            if len(text) != 64 or any(c not in "0123456789abcdef" for c in text):
                raise CoreError("invalid journal digest")
        if value.get("phase") not in ("prepared", "switching", "committed", "recovered"):
            raise CoreError("invalid journal phase")
        if value.get("backup") != "core.previous-" + value["old_sha256"]:
            raise CoreError("invalid backup identity")
        snapshot = value.get("snapshot")
        if snapshot is not None and (not isinstance(snapshot, str) or len(snapshot) != 17
                                     or not snapshot.startswith('snapshot-')
                                     or any(c not in 'abcdefghijklmnopqrstuvwxyz0123456789_' for c in snapshot[9:])):
            raise CoreError("invalid protected snapshot identity")
        if value.get("prior") is not None:
            if not allow_prior:
                raise CoreError("nested transaction history")
            self.validate(value["prior"], False)
            if value["prior"]["phase"] != "committed" or value["prior"]["new_sha256"] != value["old_sha256"]:
                raise CoreError("previous journal does not match this baseline")

    def restore(self, value):
        backup = self.directory / value["backup"]
        safe_file(backup)
        safe_file(self.binary)
        self.validate_target_metadata()
        if digest(backup) != value["old_sha256"]:
            raise CoreError("previous core checksum mismatch")
        if digest(self.binary) not in (value["old_sha256"], value["new_sha256"]):
            raise CoreError("core changed outside this transaction; refusing overwrite")
        self.service.stop()
        atomic_copy(backup, self.binary, self.file_mode, value["old_sha256"], self.file_owner)
        self.service.start()
        if not self.service.ready():
            raise CoreError("previous core did not regain readiness")
        value["phase"] = "recovered"
        self.save(value)

    def activate(self, candidate, expected_sha256, expected_version, current_sha256, snapshot=None):
        candidate = Path(candidate)
        with self.locked():
            safe_directory(candidate.parent)
            safe_file(self.binary)
            self.validate_target_metadata()
            safe_file(candidate)
            if candidate.stat().st_size > 64 * 1024**2:
                raise CoreError("candidate exceeds size limit")
            if digest(candidate) != expected_sha256:
                raise CoreError("candidate checksum mismatch")
            if self.service.version(candidate) != expected_version:
                raise CoreError("candidate version mismatch")
            if digest(self.binary) != current_sha256:
                raise CoreError("running core differs from the approved baseline")
            if self.journal.is_symlink():
                raise CoreError("unsafe transaction journal")
            prior = None
            if self.journal.exists():
                previous = self.load()
                if previous["phase"] not in ("committed", "recovered"):
                    raise CoreError("unfinished transaction; recover it before upgrading")
                if previous["phase"] == "committed" and previous["new_sha256"] == current_sha256:
                    prior = {k: previous[k] for k in ("schema", "binary", "old_sha256", "new_sha256", "backup", "phase")}
                    if 'snapshot' in previous:
                        prior['snapshot'] = previous['snapshot']
                    if 'target_metadata' in previous:
                        prior['target_metadata'] = previous['target_metadata']
            if expected_sha256 == current_sha256:
                return "unchanged"
            backup = self.directory / ("core.previous-" + current_sha256)
            if backup.exists() or backup.is_symlink():
                safe_file(backup)
            atomic_copy(self.binary, backup, 0o600, current_sha256)
            if digest(backup) != current_sha256:
                raise CoreError("baseline changed while saving backup")
            value = {"schema": 1, "binary": str(self.binary), "old_sha256": current_sha256,
                     "new_sha256": expected_sha256, "backup": backup.name, "phase": "prepared", "prior": prior}
            if snapshot is not None:
                value['snapshot'] = snapshot
            if self.target_metadata is not None:
                value['target_metadata'] = self.target_metadata
            self.validate(value)
            self.save(value)
            try:
                self.service.stop()
                value["phase"] = "switching"
                self.save(value)
                atomic_copy(candidate, self.binary, self.file_mode, expected_sha256, self.file_owner)
                if digest(self.binary) != expected_sha256:
                    raise CoreError("activated core checksum mismatch")
                self.service.start()
                if not self.service.ready():
                    raise CoreError("candidate did not become ready")
                value["phase"] = "committed"
                self.save(value)
            except BaseException:
                self.restore(value)
                if prior is not None:
                    self.save(prior)
                raise
            return "committed"

    def validate_target_metadata(self):
        if self.target_metadata is not None:
            info = self.binary.stat()
            if (stat.S_IMODE(info.st_mode), info.st_uid, info.st_gid) != (self.file_mode, *self.file_owner):
                raise CoreError('config permissions changed outside transaction')

    def rollback(self):
        with self.locked():
            value = self.load()
            if value["phase"] == "recovered" and digest(self.binary) == value["old_sha256"]:
                return "unchanged"
            pending = value["phase"] in ("prepared", "switching")
            self.restore(value)
            if pending and value.get("prior") is not None:
                self.save(value["prior"])
            return "recovered"

"""Pinned Telemt service upgrade adapter for CoreTransaction.

Core replacement preserves the managed schema-5 configuration byte-for-byte.
A separate explicit connect-policy transaction edits three managed defaults only.
The caller holds the manager lock and explicitly acknowledges a maintenance restart.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import pwd
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import tomllib



class ConfigAccessMigration:
    """One reversible 0710 -> 0750 parent-mode migration, with an immutable record.

    No ownership, file bytes or child permissions change. The manager holds its
    node lock. A crash before/after chmod is resumed from the same private record.
    """
    def __init__(self, base, directory, binary, group):
        self.base, self.binary = Path(base), Path(binary)
        self.record = Path(directory)/'config-access.json'
        self.group = group

    def validate(self):
        safe_directory(self.base)
        safe_directory(self.record.parent)
        if self.record.parent.stat().st_mode & 0o077:
            raise CoreError('config access record directory must be private')
        info = self.base.stat()
        if (info.st_gid != self.group or self.group == 0 or
                stat.S_IMODE(info.st_mode) not in (0o710, 0o750)):
            raise CoreError('custom config parent permissions; review required')
        if self.record.exists() or self.record.is_symlink():
            safe_file(self.record)
            if self.record.stat().st_mode & 0o077 or self.record.stat().st_size > 4096:
                raise CoreError('unsafe config access record')
            value = json.loads(self.record.read_text())
            if (value.get('schema') != 1 or value.get('path') != str(self.base) or
                    value.get('uid') != info.st_uid or value.get('gid') != self.group or
                    value.get('before') != 0o710 or value.get('after') != 0o750 or
                    not re.fullmatch('[a-f0-9]{64}', value.get('legacy_binary_sha256', ''))):
                raise CoreError('invalid config access record')
            return value
        return None

    def set_mode(self, mode):
        descriptor = os.open(self.base, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            info = os.fstat(descriptor)
            if (info.st_ino, info.st_dev) != (self.base.stat().st_ino, self.base.stat().st_dev):
                raise CoreError('config directory changed during migration')
            os.fchmod(descriptor, mode)
            os.fsync(descriptor)
        finally:
            os.close(descriptor)

    def prepare(self):
        value = self.validate()
        if stat.S_IMODE(self.base.stat().st_mode) == 0o750:
            return False
        if value is None:
            value = {'schema': 1, 'path': str(self.base), 'uid': self.base.stat().st_uid,
                     'gid': self.group, 'before': 0o710, 'after': 0o750,
                     'legacy_binary_sha256': digest(self.binary)}
            with tempfile.TemporaryDirectory(prefix='.config-access-', dir=self.record.parent) as name:
                staged = Path(name)/'record'
                durable_file(staged, (json.dumps(value, sort_keys=True)+'\n').encode(), 0o600)
                publish_new(staged, self.record)
            sync_directory(self.record.parent)
        elif digest(self.binary) != value['legacy_binary_sha256']:
            raise CoreError('config access baseline changed; review required')
        self.set_mode(0o750)
        return True

    def restore(self):
        value = self.validate()
        # Never restrict a newer core restored from a prior committed transaction.
        if value is not None and digest(self.binary) == value['legacy_binary_sha256']:
            self.set_mode(0o710)
            return True
        return False


class BackendService:
    def __init__(self, binary, config, work, token_file, api_port=19091,
                 unit='telemt-dual-hop-telemt.service', user='telemt', migrate_access=False):
        self.binary, self.config, self.work = Path(binary), Path(config), Path(work)
        self.token_file, self.api_port = Path(token_file), api_port
        self.unit = unit
        self.migrate_access = migrate_access
        identity = pwd.getpwnam(user)
        if identity.pw_uid == 0 or identity.pw_gid == 0:
            raise CoreError('unprivileged telemt identity required')
        self.identity = dict(user=identity.pw_uid, group=identity.pw_gid, extra_groups=[])

    def version(self, binary):
        result = subprocess.run([str(binary), '--version'], capture_output=True,
                                timeout=5, check=True, cwd='/', **self.identity)
        return result.stdout.decode('ascii').strip()

    def validate_candidate(self, binary):
        if not self.running_binary_matches():
            raise CoreError('service process does not run the expected current core')
        # Upstream's bounded healthcheck parses the old strict config without
        # launching a new listener or generation, then probes the current API.
        result = subprocess.run([str(binary), 'healthcheck', '--mode', 'ready', str(self.config)],
                                cwd=self.work, capture_output=True, timeout=12, **self.identity)
        if result.returncode:
            raise CoreError('candidate rejects old config or current service is not ready')

    def running_binary_matches(self, *, verify_api=False):
        result = subprocess.run(['systemctl', 'show', self.unit,
                                 '--property=MainPID', '--value'], capture_output=True, text=True, timeout=5, check=True)
        pid = result.stdout.strip()
        if not pid.isdecimal() or int(pid) <= 0:
            return False
        if verify_api:
            listeners = subprocess.run(
                ['ss', '-H', '-ltnp', f'sport = :{self.api_port}'],
                capture_output=True, text=True, timeout=2, check=True,
            ).stdout.splitlines()
            if (len(listeners) != 1 or f'pid={pid},' not in listeners[0]
                    or listeners[0].split()[3:4] != [f'127.0.0.1:{self.api_port}']):
                return False
        try:
            return digest(Path('/proc')/pid/'exe') == digest(self.binary)
        except OSError:
            return False

    def stop(self):
        subprocess.run(['systemctl', 'stop', self.unit],
                       check=True, capture_output=True, timeout=40)

    def start(self):
        subprocess.run(['systemctl', 'start', self.unit],
                       check=True, capture_output=True, timeout=40)

    def ready(self):
        # Control-plane readiness + actual process image; protocol is tested separately.
        import http.client
        token = self.token_file.read_text(encoding='ascii').strip()
        deadline = time.monotonic() + 45
        while time.monotonic() < deadline:
            connection = http.client.HTTPConnection('127.0.0.1', self.api_port, timeout=2)
            try:
                if not self.running_binary_matches(verify_api=True):
                    time.sleep(1)
                    continue
                connection.request('GET', '/v1/health/ready', headers={'Authorization': 'Bearer '+token})
                response = connection.getresponse()
                raw = response.read(16385)
                data = json.loads(raw) if len(raw) <= 16384 else None
                if (response.status == 200 and isinstance(data, dict) and data.get('ok') is True
                        and isinstance(data.get('data'), dict) and data['data'].get('ready') is True
                        and self.running_binary_matches()):
                    return True
            except (OSError, ValueError, http.client.HTTPException, subprocess.SubprocessError):
                pass
            finally:
                connection.close()
            time.sleep(1)
        return False


class HealthService:
    def __init__(self, bind):
        import ipaddress
        self.bind = str(ipaddress.IPv4Address(bind))
    def version(self, path):
        import ast
        ast.parse(Path(path).read_text(encoding='utf-8'))
        return digest(path)
    def stop(self):
        subprocess.run(['systemctl', 'stop', 'telemt-dual-hop-health-agent.service'],
                       check=True, capture_output=True, timeout=20)
    def start(self):
        subprocess.run(['systemctl', 'start', 'telemt-dual-hop-health-agent.service'],
                       check=True, capture_output=True, timeout=20)
    def ready(self):
        import socket
        deadline = time.monotonic()+45
        while time.monotonic() < deadline:
            try:
                with socket.create_connection((self.bind, 19101), timeout=2) as connection:
                    connection.settimeout(2)
                    if connection.recv(16).strip() == b'up':
                        return True
            except OSError:
                pass
            time.sleep(1)
        return False


def refresh_health(base, bind, rollback_only=False, *, target=None, service=None):
    directory = Path(base)/'health-upgrade'
    if not directory.exists():
        directory.mkdir(mode=0o700)
    target = Path(target or '/usr/local/lib/telemt-dual-hop/health_agent.py')
    transaction = CoreTransaction(target, directory, service or HealthService(bind))
    if rollback_only:
        return transaction.rollback()
    source = globals().get('HEALTH_AGENT_SOURCE')
    if source is None:
        source = Path(__file__).with_name('health_agent.py').read_text(encoding='utf-8')
    with tempfile.TemporaryDirectory(prefix='.health-candidate-', dir=target.parent) as temp:
        candidate = Path(temp)/'health_agent.py'
        durable_file(candidate, source.encode('utf-8'), 0o755)
        expected = digest(candidate)
        return transaction.activate(candidate, expected, expected, digest(target))


MAX_CONNECT_CONFIG_BYTES = 1024 * 1024
MAX_CONNECT_POLICY_BACKUPS = 8


def bounded_connect_config(content):
    """Edit three managed defaults only; custom values/layouts fail closed."""
    if len(content) > MAX_CONNECT_CONFIG_BYTES:
        raise CoreError('connect config exceeds 1MiB bound')
    text = content.decode('utf8')
    if any(marker in text for marker in ('\x00', '\ufeff', '\"\"\"', "'''")):
        raise CoreError('custom TOML layout; review required')
    lines = text.splitlines(keepends=True)
    headers = [i for i,line in enumerate(lines) if re.fullmatch(r'\[general\][ \t]*(?:#[^\r\n]*)?\r?\n?', line)]
    if len(headers) != 1:
        raise CoreError('one managed general table required')
    start = headers[0]+1
    end = next((i for i in range(start,len(lines)) if lines[i].lstrip().startswith('[')),len(lines))
    defaults = {'tg_connect':10, 'upstream_connect_retry_attempts':2, 'upstream_connect_budget_ms':3000}
    desired = {'tg_connect':4, 'upstream_connect_retry_attempts':2, 'upstream_connect_budget_ms':9000}
    seen = set()
    for i in range(start,end):
        for key in desired:
            if not re.match(r'\s*'+key+r'\s*=', lines[i]): continue
            match = re.fullmatch(r'(\s*'+key+r'\s*=\s*)([0-9]+)([ \t]*(?:#[^\r\n]*)?)(\r?\n)?', lines[i])
            if key in seen or match is None or int(match[2]) not in (defaults[key],desired[key]):
                raise CoreError('custom connect settings; review required')
            seen.add(key)
            lines[i] = match[1]+str(desired[key])+match[3]+(match[4] or '')
    newline = '\r\n' if lines[start-1].endswith('\r\n') else '\n'
    if not lines[start-1].endswith('\n'): lines[start-1] += newline
    lines[start:start] = [f'{key} = {value}{newline}' for key,value in desired.items() if key not in seen]
    return ''.join(lines).encode('utf8')


class ConnectPolicyService:
    def __init__(self, backend): self.backend = backend
    def version(self, path): return digest(path)
    def stop(self): return self.backend.stop()
    def start(self): return self.backend.start()
    def ready(self): return self.backend.ready()


def compatible_tls_config(content):
    """Only change the explicit legacy setting. Reject ambiguous TOML layouts."""
    key = 'tls_new_session_tickets'
    before = tomllib.loads(content.decode())
    value = before.get('censorship', {}).get(key, 0)
    if type(value) is not int or value not in (0, 1, 2):
        raise CoreError('非模板 TLS 票据值，请人工核对')
    if not value:
        return content
    changed, n = re.subn(rb'(?m)^([ \t]*tls_new_session_tickets[ \t]*=[ \t]*)[12]([ \t]*(?:#[^\r\n]*)?\r?$)',
                         rb'\g<1>0\2', content)
    before['censorship'][key] = 0
    if n != 1 or tomllib.loads(changed.decode()) != before:
        raise CoreError('无法精确定位 TLS 票据设置，已保留原配置')
    return changed


def refresh_tls_policy(base, service, rollback=False):
    """The live config commits first. A retry can finish the policy without a restart."""
    base = Path(base)
    safe_directory(base)
    policy = base/'stealth.conf'
    directory = base/'tls-policy'
    directory.mkdir(mode=0o700, exist_ok=True)
    safe_directory(directory)
    if directory.stat().st_mode & 0o077:
        raise CoreError('TLS 备份目录权限异常')
    backup = directory/'stealth.previous'
    def read_policy(path):
        safe_file(path)
        if stat.S_IMODE(path.stat().st_mode) != 0o600 or path.stat().st_size > 16384:
            raise CoreError('隐蔽策略权限或长度异常')
        data = path.read_bytes()
        values = re.findall(rb'(?m)^TLS_TICKETS=(.*)$',data)
        if values and values not in ([b'0'], [b'1'], [b'2']):
            raise CoreError('隐蔽策略票据设置异常')
        return data

    current = read_policy(policy) if policy.exists() or policy.is_symlink() else None
    original = read_policy(backup) if backup.exists() or backup.is_symlink() else current
    changed = (re.sub(rb'(?m)^TLS_TICKETS=[12]$', b'TLS_TICKETS=0',original)
               if original is not None else None)
    if current not in (original,changed):
        raise CoreError('隐蔽策略已另行修改，请人工核对')
    if original != changed and not backup.exists():
        if rollback:
            raise CoreError('没有可恢复的隐蔽策略备份')
        atomic_copy(policy,backup,0o600,hashlib.sha256(original).hexdigest())

    result = refresh_connect_policy(base,service,rollback,tls=True)
    desired = original if rollback else changed
    if desired != current:
        try:
            if read_policy(policy) != current:
                raise CoreError('隐蔽策略在维护期间变更')
            with tempfile.TemporaryDirectory(dir=directory) as name:
                stage = Path(name)/'stealth.conf'
                durable_file(stage,desired,0o600)
                atomic_copy(stage,policy,0o600,hashlib.sha256(desired).hexdigest())
        except (OSError, CoreError):
            raise CoreError('核心配置已处理，策略同步未完成，请重试相同的 tls 维护命令') from None
        if result == 'unchanged':
            return 'policy-only'
    return result


def refresh_connect_policy(base, service, rollback_only=False, *, tls=False):
    target = service.config
    safe_directory(Path(base))
    safe_file(target)
    info = target.stat()
    if stat.S_IMODE(info.st_mode) != 0o640 or info.st_gid != service.identity['group']:
        raise CoreError('custom config ownership or mode; review required')
    if not rollback_only and info.st_size > MAX_CONNECT_CONFIG_BYTES:
        raise CoreError('connect config exceeds 1MiB bound')
    directory = Path(base)/('tls-policy' if tls else 'connect-policy')
    if not directory.exists(): directory.mkdir(mode=0o700)
    transaction = CoreTransaction(target, directory, ConnectPolicyService(service),
                                  file_mode=0o640, file_owner=(info.st_uid,info.st_gid))
    if rollback_only:
        if tls and not transaction.journal.exists():
            if not (directory/'stealth.previous').exists():
                raise CoreError('没有 TLS 事务可供恢复')
            return 'unchanged'
        return transaction.rollback()
    with target.open('rb') as source:
        original = source.read(MAX_CONNECT_CONFIG_BYTES + 1)
    baseline = hashlib.sha256(original).hexdigest()
    content = compatible_tls_config(original) if tls else bounded_connect_config(original)
    expected = hashlib.sha256(content).hexdigest()
    if transaction.journal.exists() and transaction.load()['phase'] not in ('committed','recovered'):
        raise CoreError('请先执行 a tls-check --rollback --maintenance' if tls else 'unfinished connect transaction; run connect-rollback first')
    if digest(target) != baseline:
        raise CoreError('config changed while preparing connect policy')
    if expected == baseline:
        if not service.ready(): raise CoreError('backend is not ready')
        return 'unchanged'
    if (len(list(directory.glob('core.previous-*'))) >= MAX_CONNECT_POLICY_BACKUPS
            and not (directory/('core.previous-'+baseline)).exists()):
        raise CoreError('connect backup limit reached; privately archive old backups before maintenance')
    with tempfile.TemporaryDirectory(prefix='.connect-candidate-',dir=target.parent) as name:
        stage=Path(name)
        os.chown(stage,info.st_uid,info.st_gid); stage.chmod(0o750)
        candidate=stage/'telemt.toml'
        durable_file(candidate,content,0o640)
        os.chown(candidate,info.st_uid,info.st_gid)
        # Parse using the installed core before stopping the current service.
        result=subprocess.run([str(service.binary),'healthcheck','--mode','ready',str(candidate)],
            cwd=service.work,capture_output=True,timeout=12,**service.identity)
        if result.returncode or not service.running_binary_matches():
            raise CoreError('connect candidate validation or running core identity failed')
        return transaction.activate(candidate,expected,expected,baseline)


def protected_files(roots):
    files = {}
    for root in map(Path, roots):
        if root.is_symlink() or root.resolve() != root:
            raise CoreError('protected path contains a symlink')
        candidates = [root] if root.is_file() else sorted(root.rglob('*')) if root.is_dir() else []
        if not root.exists():
            raise CoreError('required protected path is missing')
        if not root.is_file() and not root.is_dir():
            raise CoreError('protected root must be a regular file or directory')
        if root.is_dir():
            safe_directory(root)
        for path in candidates:
            if path.is_symlink():
                raise CoreError('protected tree contains a symlink')
            if path.is_dir():
                safe_directory(path)
                continue
            safe_file(path)
            if path.stat().st_size > 16*1024**2 or len(files) >= 128:
                raise CoreError('protected state exceeds backup bounds')
            files[str(path)] = {'sha256': digest(path), 'mode': stat.S_IMODE(path.stat().st_mode)}
    if sum(Path(name).stat().st_size for name in files) > 32*1024**2:
        raise CoreError('protected backup exceeds total byte budget')
    return files


def save_snapshot(directory, roots):
    """Only hashes and fixed paths in the manifest; all copied secrets stay 0600."""
    files = protected_files(roots)
    folder = Path(tempfile.mkdtemp(prefix='snapshot-', dir=directory))
    try:
        for index, (name, metadata) in enumerate(sorted(files.items())):
            metadata['copy'] = str(index)
            atomic_copy(name, folder/str(index), 0o600, metadata['sha256'])
        durable_file(folder/'manifest.json', (json.dumps(files, sort_keys=True)+'\n').encode(), 0o600)
        sync_directory(folder)
        sync_directory(directory)
        return folder
    except BaseException:
        shutil.rmtree(folder)
        raise


def unchanged_snapshot(folder, roots):
    safe_directory(folder)
    safe_file(Path(folder)/'manifest.json')
    files = json.loads((Path(folder)/'manifest.json').read_text())
    current = protected_files(roots)
    expected = {name: {k: row[k] for k in ('sha256', 'mode')} for name, row in files.items()}
    if current != expected:
        raise CoreError('protected configuration changed; manual review required before rollback')
    for row in files.values():
        if not re.fullmatch(r'[0-9]{1,3}', row['copy']):
            raise CoreError('invalid snapshot member')
        source = Path(folder)/row['copy']
        safe_file(source)
        if digest(source) != row['sha256']:
            raise CoreError('protected backup checksum mismatch')


def preserve_audited_archive(directory, archive, archive_sha, binary_sha):
    """Keep exact source/license bytes without changing rollback-protected files."""
    if not re.fullmatch(r'[a-f0-9]{64}', binary_sha):
        raise CoreError('invalid audited core identity')
    directory=Path(directory)
    safe_directory(directory)
    if directory.stat().st_mode & 0o077:
        raise CoreError('audited archive storage must be private')
    target=directory/('audited-core-'+binary_sha+'.tar.gz')
    if target.exists() or target.is_symlink():
        safe_file(target)
        if stat.S_IMODE(target.stat().st_mode)!=0o600 or digest(target)!=archive_sha:
            raise CoreError('audited archive cache changed; review required')
    else:
        if len(list(directory.glob('audited-core-*.tar.gz')))>=8:
            raise CoreError('audited archive retention limit reached; archive old notices first')
        atomic_copy(archive,target,0o600,archive_sha)
    return target


def upgrade(binary, directory, archive, archive_sha, binary_sha, version, roots, service, *, audited=False):
    safe_directory(directory)
    if Path(directory).stat().st_mode & 0o077:
        raise CoreError('transaction storage must be private')
    safe_file(binary)
    tx = CoreTransaction(binary, directory, service)
    if tx.journal.exists() or tx.journal.is_symlink():
        previous = tx.load()
        if previous['phase'] in ('prepared', 'switching'):
            raise CoreError('unfinished transaction; run core-rollback first')
    old = digest(binary)
    if old == binary_sha:
        if not service.ready():
            raise CoreError('installed target core is not ready; diagnose or recover it first')
        if audited:
            # An already-installed candidate may predate source retention.
            # Attach or revalidate its exact archive without restarting it.
            archive_payload(archive,archive_sha,version,binary_sha,True)
            preserve_audited_archive(directory,archive,archive_sha,binary_sha)
        return 'unchanged'
    if len(list(Path(directory).glob('snapshot-*'))) >= 8:
        raise CoreError('snapshot retention limit reached; archive old backups before upgrading')
    payload, _ = archive_payload(archive, archive_sha, version, binary_sha, audited)
    if audited:
        preserve_audited_archive(directory,archive,archive_sha,binary_sha)
    # Stage on an executable root-owned filesystem, readable by telemt only
    # through the temporary 0755 directory; no credentials are staged here.
    with tempfile.TemporaryDirectory(prefix='.core-candidate-', dir=Path(binary).parent) as temp:
        stage = Path(temp)
        candidate = stage/'telemt'
        durable_file(candidate, payload, 0o755)
        stage.chmod(0o755)
        snapshot = save_snapshot(directory, roots)
        access = (ConfigAccessMigration(service.config.parent.parent, directory, binary,
                                       service.identity['group']) if getattr(service, 'migrate_access', False) else None)
        migrated = False
        try:
            if access is not None:
                if stat.S_IMODE(access.base.stat().st_mode) == 0o710:
                    backup = Path(directory)/('core.previous-'+old)
                    if backup.exists() or backup.is_symlink():
                        safe_file(backup)
                    # Config/key/unit snapshot and original binary are durable
                    # before the first permissions change, even before preflight.
                    atomic_copy(binary, backup, 0o600, old)
                migrated = access.prepare()
            service.validate_candidate(candidate)
            # Bind the snapshot to the exact durable journal, including recovery.
            result = tx.activate(candidate, binary_sha, 'telemt '+version, old, snapshot=snapshot.name)
            unchanged_snapshot(snapshot, roots)
            return result
        except BaseException:
            if migrated:
                access.restore()
            # A preflight failure must not consume the finite snapshot budget.
            # Keep any snapshot referenced by the durable recovery journal.
            if not tx.journal.exists() or tx.load().get('snapshot') != snapshot.name:
                shutil.rmtree(snapshot)
            raise


def rollback(binary, directory, roots, service):
    transaction = CoreTransaction(binary, directory, service)
    access = (ConfigAccessMigration(service.config.parent.parent, directory, binary,
                                   service.identity['group']) if getattr(service, 'migrate_access', False) else None)
    if not transaction.journal.exists() and access is not None and access.record.exists():
        if not access.restore():
            raise CoreError('config access recovery baseline changed; review required')
        return 'access-restored'
    value = transaction.load()
    name = value.get('snapshot', '')
    if not re.fullmatch(r'snapshot-[a-z0-9_]{8}', name):
        raise CoreError('missing or invalid transaction snapshot')
    unchanged_snapshot(Path(directory)/name, roots)
    result = transaction.rollback()
    if access is not None:
        access.restore()
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=('upgrade', 'rollback', 'refresh-health', 'rollback-health', 'refresh-connect', 'rollback-connect', 'refresh-tls', 'rollback-tls'))
    parser.add_argument('--binary', required=True)
    parser.add_argument('--directory', required=True)
    parser.add_argument('--config', required=True)
    parser.add_argument('--work', required=True)
    parser.add_argument('--token-file', required=True)
    parser.add_argument('--protect', action='append', required=True)
    parser.add_argument('--archive')
    parser.add_argument('--archive-sha')
    parser.add_argument('--binary-sha')
    parser.add_argument('--version')
    parser.add_argument('--audited',action='store_true')
    parser.add_argument('--bind')
    parser.add_argument('--direct', action='store_true')
    args = parser.parse_args()
    if args.audited and args.action!='upgrade':
        parser.error('audited package validation is only available for upgrade')
    if args.direct and args.action not in ('upgrade', 'rollback','refresh-tls','rollback-tls'):
        parser.error('standalone service supports core upgrade and rollback only')
    if os.geteuid() != 0:
        raise CoreError('root required')
    if args.action in ('refresh-health', 'rollback-health'):
        result = refresh_health(Path(args.directory).parent, args.bind, args.action == 'rollback-health')
        print('健康代理事务结果：'+result)
        return
    service = BackendService(args.binary, args.config, args.work, args.token_file,
                             unit=('telemt-dual-hop-direct.service' if args.direct else 'telemt-dual-hop-telemt.service'),
                             migrate_access=not args.direct)
    if args.action in ('refresh-tls','rollback-tls'):
        print('TLS 兼容性维护结果：'+refresh_tls_policy(Path(args.directory).parent,service,args.action=='rollback-tls'))
        return
    if args.action in ('refresh-connect','rollback-connect'):
        print('连接策略事务结果：'+refresh_connect_policy(Path(args.directory).parent,service,args.action=='rollback-connect'))
        return
    if args.action == 'upgrade':
        result = upgrade(args.binary, args.directory, args.archive, args.archive_sha,
                         args.binary_sha, args.version, args.protect, service, audited=args.audited)
    else:
        result = rollback(args.binary, args.directory, args.protect, service)
    print('核心事务结果：'+result)


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        print('核心事务失败：'+(str(error) if isinstance(error, (CoreError, InstallError)) else type(error).__name__), file=sys.stderr)
        raise SystemExit(1)
# END GENERATED CORE UPGRADE
TDH_CORE_UPGRADE_PY
  [[ -z $tmp ]] || rm -rf -- "$tmp"
  if (( result != 0 )) && [[ $action == *-tls ]]; then
    die "TLS 维护未完成。请检查 a status，保留 tls-policy 备份，必要时执行 a tls-check --rollback --maintenance。"
  fi
  (( result == 0 )) || die "核心事务未完成；请保留 core-upgrade 备份并检查状态，必要时执行 core-rollback。"
}

backend_maintenance() {
  local action=$1 value=$2
  local limit dns
  local -a arguments=()
  load_state || die "未安装节点。"
  require_current_state
  [[ $TDH_ROLE == entry ]] || die "此命令只能在入口运行。"
  case "$action" in
    drain|resume) [[ $value == 1 || $value == 2 ]] || die "后端编号只能为 1 或 2。" ;;
    health-refresh|health-rollback)
      trusted_local_directory "$(dirname "$TDH_HAPROXY_CFG")" || die "入口配置目录权限异常。"
      value=$TDH_HAPROXY_CFG ;;
    upgrade-protection)
      [[ $TDH_HAPROXY_CFG == "$TDH_BASE/haproxy.cfg" && $PORT_A == "$TDH_PUBLIC_PORT" ]] || \
        die "入口配置路径或端口与安装模板不符。"
      if ! trusted_local_directory "$TDH_BASE" || ! trusted_local_file "$TDH_HAPROXY_CFG"; then
        die "入口配置权限异常。"
      fi
      limit=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
      dns=$(awk '$1=="nameserver" && $2=="local" && $3 ~ /:53$/ {sub(/:53$/,"",$3); print $3}' "$TDH_HAPROXY_CFG")
      local dns2
      dns2=$(awk '$1=="nameserver" && $2=="backup" && $3 ~ /:53$/ {sub(/:53$/,"",$3); print $3}' "$TDH_HAPROXY_CFG")
      validate_ipv4 "$dns" || die "入口 DNS 配置与安装模板不符。"
      if [[ -n $dns2 ]]; then validate_ipv4 "$dns2" || die "入口备用 DNS 配置与安装模板不符。"; fi
      value=$TDH_HAPROXY_CFG
      arguments=("$TDH_MANAGER" "$TDH_BASE/manager-update/journal" "$limit" "$dns")
      local POLICY_ROUTE_MODE POLICY_SPILLOVER_PCT POLICY_WEIGHT_B1 POLICY_WEIGHT_B2 POLICY_SPLICE_AUTO
      local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
      local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
      local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
      local up_domain_a=$TDH_DOMAIN_A up_domain_b=$TDH_DOMAIN_B up_decoy=""
      load_entry_policy
      load_stealth_policy
      if (( STEALTH_ACTIVE )); then
        up_domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
        up_domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
        if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then up_decoy="${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT}"; fi
      fi
      exec 3< <(render_haproxy_config "$limit" "$dns" "$dns2" \
        "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO" \
        "$up_domain_a" "$up_domain_b" "$STEALTH_NON_TLS_FALLBACK" "$up_decoy") ;;
    apply-policy)
      [[ $TDH_HAPROXY_CFG == "$TDH_BASE/haproxy.cfg" && $PORT_A == "$TDH_PUBLIC_PORT" ]] || \
        die "入口配置路径或端口与安装模板不符。"
      if ! trusted_local_directory "$TDH_BASE" || ! trusted_local_file "$TDH_HAPROXY_CFG"; then
        die "入口配置权限异常。"
      fi
      limit=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
      value=$TDH_HAPROXY_CFG
      arguments=("$limit") ;;
    *) die "入口维护操作无效。" ;;
  esac
  python3 -I - "$action" "$value" "${arguments[@]}" <<'TDH_ENTRY_MAINTENANCE_PY'
# BEGIN GENERATED ENTRY MAINTENANCE
"""Fixed HAProxy runtime operations; no shell, untrusted commands or peer logins."""
import csv
import hashlib
import io
import json
import os
from pathlib import Path
import re
import socket
import stat
import subprocess
import sys
import tempfile
import time


class MaintenanceError(RuntimeError):
    """Only fixed, non-sensitive operator messages may cross the CLI boundary."""


TELEMT_ROUTES = ('telemt_a', 'telemt_b')
ALL_TELEMT_ROUTES = ('telemt_a', 'telemt_a_spillover', 'telemt_b')
# HAProxy show servers state, format 1. Operational health is a separate field.
FORCED_MAINT, FORCED_DRAIN = 0x01, 0x08


def active_telemt_routes(names):
    seen = set(names)
    if 'telemt_a_spillover' in seen:
        return ALL_TELEMT_ROUTES
    return TELEMT_ROUTES


def exchange(command):
    deadline = time.monotonic() + 3

    def set_remaining_timeout(connection):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError('HAProxy runtime response deadline')
        connection.settimeout(remaining)

    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        set_remaining_timeout(connection)
        connection.connect('/run/telemt-dual-hop/haproxy.sock')
        set_remaining_timeout(connection)
        connection.sendall((command+'\n').encode('ascii'))
        connection.shutdown(socket.SHUT_WR)
        output = bytearray()
        while True:
            set_remaining_timeout(connection)
            part = connection.recv(16384)
            if not part:
                return output.decode('ascii')
            output += part
            if len(output) > 262144:
                raise MaintenanceError('HAProxy 状态响应过大；请运行 a diagnose，未继续操作')


def forced_states(payload, server):
    lines = payload.strip().splitlines()
    if len(lines) < 2 or lines[0] != '1' or not lines[1].startswith('#'):
        raise ValueError('unexpected HAProxy server state format')
    header = lines[1].lstrip('#').split()
    backend, name, admin = (header.index(field) for field in ('be_name', 'srv_name', 'srv_admin_state'))
    states = {}
    for line in lines[2:]:
        fields = line.split()
        if not fields or fields[0].startswith('#'):
            continue
        route = fields[backend]
        if fields[name] != server or route not in ALL_TELEMT_ROUTES:
            continue
        if route in states or not fields[admin].isdecimal():
            raise ValueError('invalid HAProxy backend state')
        states[route] = int(fields[admin]) & (FORCED_MAINT | FORCED_DRAIN)
    return states


def backend_connections(index, *, address=None, port=24431, tables=Path('/proc/net')):
    """Count the fixed data endpoint across all worker generations in this netns."""
    host = socket.inet_aton(address or f'10.77.{index}.2')
    remote = f'{int.from_bytes(host, sys.byteorder):08X}:{port:04X}'
    mapped = f'{int.from_bytes(bytes.fromhex("0000ffff"), sys.byteorder):08X}'
    count = 0
    deadline = time.monotonic() + 3
    for name, target in (('tcp', remote), ('tcp6', '0'*16 + mapped + remote)):
        try:
            table = (tables/name).open(encoding='ascii')
        except FileNotFoundError:
            if name == 'tcp6' and not (tables/'if_inet6').exists():
                continue
            raise
        with table:
            header = next(table, '').split()
            if len(header) < 4 or header[2] not in ('rem_address', 'remote_address') or header[3] != 'st':
                raise ValueError('missing TCP table')
            for line in table:
                fields = line.split()
                if (len(fields) < 4 or len(fields[2]) != len(target) or not line.endswith('\n')
                        or time.monotonic() > deadline):
                    raise ValueError('incomplete TCP sample')
                # Exclude TIME_WAIT, CLOSE and LISTEN. Keep handshakes and half-closed flows.
                if fields[2] == target and fields[3] not in ('06', '07', '0A'):
                    count += 1
    return count


def maintain(action, index, request=exchange, connections=backend_connections):
    if action not in ('drain', 'resume') or index not in ('1', '2'):
        raise ValueError('fixed action and backend index required')
    pid = worker_pid(request) if action == 'drain' else None
    rows = list(csv.DictReader(io.StringIO(request('show stat').lstrip('# '))))
    routes = active_telemt_routes(row.get('pxname') for row in rows)
    peer = 'vps'+('2' if index == '1' else '1')
    if action == 'drain':
        for backend in routes:
            matches = [row for row in rows if row.get('pxname') == backend and row.get('svname') == peer]
            if len(matches) != 1 or matches[0].get('status') != 'UP':
                raise MaintenanceError('备用后端未在两条线路均为 UP，已拒绝排空；请先运行 a diagnose')
    state = 'drain' if action == 'drain' else 'ready'
    for backend in routes:
        reply = request(f'set server {backend}/vps{index} state {state}')
        if reply.strip():
            raise MaintenanceError('HAProxy 拒绝状态变更；两条线路可能只有一条已变更，请运行 a status 检查并重试原命令')
    try:
        observed = forced_states(request('show servers state'), f'vps{index}')
    except (OSError, ValueError, IndexError, MaintenanceError):
        observed = {}
    expected = FORCED_DRAIN if action == 'drain' else 0
    if observed != dict.fromkeys(routes, expected):
        raise MaintenanceError('未确认两条线路均进入目标维护状态；请运行 a status 检查后重试原命令')
    if action == 'drain':
        # Read the potentially slow cross-worker snapshot first. The final
        # health check must still catch a peer lost during that scan.
        try:
            live = connections(index)
        except (OSError, ValueError, IndexError, MaintenanceError):
            raise MaintenanceError('无法核实跨进程连接，暂勿维护。请重新排空。') from None
        rows = list(csv.DictReader(io.StringIO(request('show stat').lstrip('# '))))
        remaining = 0
        for backend in routes:
            peers = [r for r in rows if r.get('pxname')==backend and r.get('svname')==peer]
            targets = [r for r in rows if r.get('pxname')==backend and r.get('svname')=='vps'+index]
            if len(peers)!=1 or peers[0].get('status')!='UP':
                maintain('resume', index, request)
                raise MaintenanceError('备用后端状态变更，已撤销排空。请先检查两条线路。')
            if len(targets)!=1 or not (targets[0].get('scur') or '').isdigit():
                raise MaintenanceError('无法确认剩余连接，暂勿维护。请重试排空或恢复接流。')
            remaining += int(targets[0]['scur'])
        try:
            # scur on a reloaded socket excludes surviving workers. Do not add
            # the counts, as they can describe exactly the same connections.
            remaining = max(remaining, live)
            if (not pid or forced_states(request('show servers state'), 'vps'+index) != observed
                    or worker_pid(request) != pid):
                raise ValueError('worker changed')
        except (OSError, ValueError, IndexError, MaintenanceError):
            raise MaintenanceError('无法核实跨进程连接或排空状态发生变化，暂勿维护。请重新排空。') from None
        if remaining:
            raise MaintenanceError(f'已停止接收新连接，仍有 {remaining} 条连接。请稍后重新排空，暂勿重启。')
        print('两条线路当前连接均为 0，备用后端正常。' if len(routes) == 2 else '全部线路当前连接均为 0，备用后端正常。')
    return state


HEALTH_BACKEND = b'''backend telemt_health
    option tcp-check
    # Health-agent ready line: up followed by LF.
    tcp-check expect rbinary ^75700[aA]$
    default-server inter 2s fastinter 500ms fall 3 rise 2
    server vps1 10.77.1.2:19101 check
    server vps2 10.77.2.2:19101 check

'''


def tracked_health_config(original):
    """Replace the four shipped server directives in their original sections."""
    if re.search(rb'(?m)^[ \t]*backend[ \t]+telemt_health(?:\s|$)', original):
        raise MaintenanceError('发现已有健康后端；请检查运行状态或使用入口健康回退')
    updated = original
    for route, servers in ((b'a', (1, 2)), (b'b', (2, 1))):
        header = b'backend telemt_' + route + b'\n'
        old_lines, new_lines = [], []
        for position, index in enumerate(servers):
            endpoint = f'    server vps{index} 10.77.{index}.2:24431'.encode('ascii')
            backup = b' backup' if position else b''
            old_lines.append(endpoint + b' check port 19101 inter 2s fall 3 rise 2 send-proxy-v2'
                             b' agent-check agent-port 19101 agent-inter 2s' + backup + b'\n')
            new_lines.append(endpoint + f' track telemt_health/vps{index} send-proxy-v2'.encode('ascii')
                             + backup + b'\n')
        old_block = header + b''.join(old_lines)
        if updated.count(old_block) != 1:
            raise MaintenanceError('入口主备配置与已发布模板不符；请先检查自定义配置')
        updated = updated.replace(old_block, (HEALTH_BACKEND if route == b'a' else b'')
                                  + header + b''.join(new_lines), 1)
    return updated


def runtime_status(request):
    rows = csv.DictReader(io.StringIO(request('show stat').lstrip('# ')))
    statuses = {}
    for row in rows:
        key = row.get('pxname'), row.get('svname')
        if key[0] in (*ALL_TELEMT_ROUTES, 'telemt_health') and key[1] in ('vps1', 'vps2'):
            if key in statuses:
                raise MaintenanceError('HAProxy 返回重复的后端状态')
            statuses[key] = (row.get('status') or '', row.get('check_status') or '')
    return statuses


def runtime_layout(statuses, tracked):
    routes = active_telemt_routes(name for name, _ in statuses)
    backends = (*routes, 'telemt_health') if tracked else routes
    return statuses.keys() == {(name, server) for name in backends for server in ('vps1', 'vps2')}


def runtime_ready(statuses, tracked):
    return runtime_layout(statuses, tracked) and all(
        state == 'UP' and (name != 'telemt_health' or check == 'L7OK')
        for (name, _), (state, check) in statuses.items())


def checked_config(path):
    info = path.lstat()
    if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.geteuid()
            or info.st_nlink != 1 or info.st_mode & 0o022 or info.st_size > 1024**2):
        raise MaintenanceError('入口配置或备份的权限、类型或大小不符合要求')
    return path.read_bytes(), info


def publish(path, content, info, *, validate=False):
    with tempfile.NamedTemporaryFile(dir=path.parent, prefix='.haproxy-', delete=False) as stream:
        temp = Path(stream.name)
        try:
            os.fchown(stream.fileno(), info.st_uid, info.st_gid)
            os.fchmod(stream.fileno(), stat.S_IMODE(info.st_mode))
            stream.write(content)
            stream.flush()
            os.fsync(stream.fileno())
            if validate:
                subprocess.run(('/usr/sbin/haproxy', '-c', '-f', temp), check=True, timeout=8,
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            os.replace(temp, path)
            directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
            try:
                os.fsync(directory)
            finally:
                os.close(directory)
        finally:
            temp.unlink(missing_ok=True)


def reload_entry(timeout=12):
    subprocess.run(('/usr/bin/systemctl', 'reload', 'telemt-dual-hop-haproxy.service'), check=True,
                   timeout=timeout, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def confirm_upgrade(manager, journal):
    """The legacy updater validates both the staged and installed manager."""
    def read(path):
        return checked_config(path)[0]

    tx = json.loads(read(journal))
    old, installed = read(journal.with_name('before')), read(manager)
    if (hashlib.sha256(old).hexdigest(), hashlib.sha256(installed).hexdigest()) != (tx['old'], tx['new']):
        raise MaintenanceError('管理器事务摘要不一致')

    def version(data):
        match = re.search(rb'^readonly TDH_VERSION="(2\.[0-9]+\.[0-9]+)"$', data, re.M)
        return tuple(map(int, match[1].split(b'.')))

    return version(installed) > version(old)


# SHA-256 of the stock v2.2.4 config after normalizing capacity and resolver.
LEGACY_ENTRY = 'd22460099a35111486c8810fa63856ea13522f820bc581031b0f86f9ad292275'
# SHA-256 of the stock v2.2.5/v2.2.6 config after normalizing capacity and resolver.
STOCK_V225_V226_ENTRY = '8c1b0b2d5ed723b48f2de7b309d3ad35109af13bf929bb22866d6c68cf86e89d'


def legacy_entry_matches(data, limit, dns):
    normalized = data.replace(f'    maxconn {limit}\n'.encode(), b'    maxconn 1000\n')
    normalized = normalized.replace(f'    nameserver local {dns}:53\n'.encode(),
                                    b'    nameserver local 0.0.0.0:53\n')
    if hashlib.sha256(normalized).hexdigest() == LEGACY_ENTRY:
        return True
    fallback_limit = limit // 16
    source_limit = limit // 4
    pressure = limit * 3 // 4
    v225 = normalized.replace(
        f'    tcp-request connection reject if {{ fe_conn ge {pressure} }} {{ sc0_conn_cur gt {source_limit} }}\n'.encode(),
        b'    tcp-request connection reject if { fe_conn ge 750 } { sc0_conn_cur gt 250 }\n',
    )
    v225 = v225.replace(
        f'    tcp-request connection reject if {{ sc0_conn_cur,sub(sess.classified) gt {fallback_limit} }}\n'.encode(),
        b'    tcp-request connection reject if { sc0_conn_cur,sub(sess.classified) gt 62 }\n',
    )
    v225 = v225.replace(
        f' maxconn {fallback_limit} maxqueue 1 '.encode(),
        b' maxconn 62 maxqueue 1 ',
    )
    v225 = v225.replace(
        f'    tcp-request content reject if {{ be_conn gt {fallback_limit} }}\n'.encode(),
        b'    tcp-request content reject if { be_conn gt 62 }\n',
    )
    return hashlib.sha256(v225).hexdigest() == STOCK_V225_V226_ENTRY


def protection_state(request, limit):
    rows = {}
    for row in csv.DictReader(io.StringIO(request('show stat').lstrip('# '))):
        key = row.get('pxname'), row.get('svname')
        if key in rows:
            raise MaintenanceError('HAProxy 返回重复的运行状态')
        rows[key] = row
    frontend = rows.get(('mtp_tls', 'FRONTEND'), {})
    fallback = rows.get(('tls_fallback_unknown', 'apple_unknown'), {})
    cap = fallback.get('slim')
    guarded = ('tdh_hello', 'BACKEND') in rows
    if (frontend.get('status') != 'OPEN' or frontend.get('slim') != str(limit)
            or (guarded and cap != str(limit // 16)) or (not guarded and cap not in ('', '0'))):
        raise MaintenanceError('无法确认入口监听或回落容量')
    routes = active_telemt_routes(name for name, _ in rows)
    statuses = {(backend, 'vps'+index): (
        rows.get((backend, 'vps'+index), {}).get('status'),
        rows.get((backend, 'vps'+index), {}).get('check_status'))
        for backend in (*routes, 'telemt_health') for index in ('1', '2')}
    if any(not state for state, _ in statuses.values()):
        raise MaintenanceError('无法确认线路的主备状态')
    return guarded, runtime_ready(statuses, True)


def worker_pid(request):
    try:
        info = request('show info')
    except (OSError, MaintenanceError):
        return ''
    match = re.search(r'(?m)^Pid:\s*(\d+)\s*$', info)
    return match.group(1) if match else ''


def wait_protection(request, limit, guarded, *, ready, avoid_pid=''):
    # The legacy manager allows 45 seconds for its installed validation,
    # including time to restore the old file and reload if this check fails.
    deadline = time.monotonic() + 8
    while time.monotonic() < deadline:
        if avoid_pid and worker_pid(request) == avoid_pid:
            time.sleep(.1)
            continue
        try:
            running, healthy = protection_state(request, limit)
            if running == guarded and (healthy or not ready):
                return
        except (OSError, MaintenanceError):
            pass
        time.sleep(.2)
    raise MaintenanceError('未能确认入口保护和主备状态')


def reload_protection():
    # Only the shipped validation + SIGUSR2 reload is safe for existing TCP.
    commands = subprocess.check_output(
        ('/usr/bin/systemctl', 'show', '--property=ExecReload', '--value',
         'telemt-dual-hop-haproxy.service'), timeout=2, text=True)
    if re.findall(r'\{ path=(.*?) ; argv\[\]=(.*?) ;', commands) != [
        ('/usr/sbin/haproxy', '/usr/sbin/haproxy -c -f /etc/telemt-dual-hop/haproxy.cfg'),
        ('/bin/kill', '/bin/kill -USR2 $MAINPID'),
    ]:
        raise MaintenanceError('入口服务重载方式与安装模板不符')
    reload_entry(timeout=4)


def migrate_protection(path, target, limit, dns, request=exchange, reload=reload_protection):
    current, info = checked_config(path)
    previous = path.with_name(path.name + '.protection-previous')
    live_guarded, healthy = protection_state(request, limit)
    if current == target and live_guarded:
        return
    # Keep a durable snapshot before publishing. If a prior update was killed
    # between writing and reloading, use the same original to resume safely.
    has_previous = previous.exists() or previous.is_symlink()
    snapshot = checked_config(previous)[0] if has_previous else current
    if (has_previous and current not in (snapshot, target)
            and legacy_entry_matches(snapshot, limit, dns)
            and legacy_entry_matches(current, limit, dns)
            and b'\nbackend tdh_hello\n' not in snapshot
            and b'\nbackend tdh_hello\n' in current):
        # Prior v2.2.4 -> v2.2.6 migration already committed; advance baseline.
        snapshot = current
        publish(previous, snapshot, info)
    if not legacy_entry_matches(snapshot, limit, dns) or current not in (snapshot, target):
        raise MaintenanceError('入口配置与已发布模板不符，已保留现有配置')
    snapshot_guarded = b'\nbackend tdh_hello\n' in snapshot
    if not healthy or (live_guarded and not snapshot_guarded):
        raise MaintenanceError('入口运行状态不适合重载；请先结束后端维护并确认两条线路正常')
    if snapshot == current and not has_previous:
        publish(previous, snapshot, info)
    before_pid = worker_pid(request)
    attempted_reload = False
    try:
        if current != target:
            publish(path, target, info, validate=True)
        attempted_reload = True
        reload()
        wait_protection(request, limit, True, ready=True, avoid_pid=before_pid)
    except (Exception, KeyboardInterrupt):
        try:
            if checked_config(path)[0] != snapshot:
                publish(path, snapshot, info)
            if attempted_reload:
                failed_pid = worker_pid(request)
                reload()
                wait_protection(request, limit, live_guarded, ready=False, avoid_pid=failed_pid)
        except (Exception, KeyboardInterrupt):
            raise MaintenanceError('未能确认自动恢复，已保留旧配置备份；请运行 a status 核查') from None
        raise MaintenanceError('入口保护未通过检查，已恢复旧配置与运行状态') from None


def wait_runtime(request, tracked, *, require_ready):
    deadline = time.monotonic() + 15
    verify = runtime_ready if require_ready else runtime_layout
    while time.monotonic() < deadline:
        try:
            if verify(runtime_status(request), tracked):
                return
        except (OSError, MaintenanceError):
            pass
        time.sleep(.25)
    raise MaintenanceError('HAProxy 重载后未确认目标运行状态')


def migrate_health(path, rollback, request=exchange, reload=reload_entry):
    current, info = checked_config(path)
    previous = path.with_name(path.name + '.health-previous')
    have_backup = previous.exists() or previous.is_symlink()
    if have_backup:
        old, _ = checked_config(previous)
        new = tracked_health_config(old)
        if current not in (old, new):
            raise MaintenanceError('入口配置与健康迁移备份不一致；请先检查配置漂移')
    else:
        if rollback:
            raise MaintenanceError('没有可用的入口健康迁移备份')
        old, new = current, tracked_health_config(current)

    target = old if rollback else new
    live = runtime_status(request)
    live_tracked = any(name == 'telemt_health' for name, _ in live)
    if not runtime_layout(live, live_tracked) or (live_tracked and not have_backup):
        raise MaintenanceError('磁盘配置和 HAProxy 运行状态无法核对；请先运行 a status')
    verify = runtime_layout if rollback else runtime_ready
    if current == target and verify(live, not rollback):
        return 'unchanged'
    if any(state.startswith(('DRAIN', 'MAINT')) for state, _ in live.values()):
        raise MaintenanceError('检测到后端维护状态；请先结束排空或维护')
    if not rollback and not runtime_ready(live, live_tracked):
        raise MaintenanceError('两条线路的四条路径未全部 UP；请先恢复后端或结束排空')
    if not have_backup:
        publish(previous, old, info)
    try:
        if current != target:
            publish(path, target, info, validate=True)
        reload()
        wait_runtime(request, not rollback, require_ready=not rollback)
    except (Exception, KeyboardInterrupt):
        try:
            publish(path, new if live_tracked else old, info)
            reload()
            wait_runtime(request, live_tracked, require_ready=False)
        except (Exception, KeyboardInterrupt):
            raise MaintenanceError('重载与自动恢复未能确认；已保留入口健康备份，请检查 a status') from None
        raise MaintenanceError('新状态未能确认；已恢复操作前的配置和路由状态') from None
    return 'rolled-back' if rollback else 'applied'


def apply_entry_policy(path, target, limit, request=exchange, reload=reload_protection):
    current, info = checked_config(path)
    live_guarded, healthy = protection_state(request, limit)
    if current == target and live_guarded:
        return 'unchanged'
    if not healthy:
        raise MaintenanceError('入口运行状态不适合重载；请先结束后端维护并确认线路正常')
    before_pid = worker_pid(request)
    attempted_reload = False
    try:
        if current != target:
            publish(path, target, info, validate=True)
        attempted_reload = True
        reload()
        wait_protection(request, limit, True, ready=True, avoid_pid=before_pid)
    except (Exception, KeyboardInterrupt):
        try:
            if checked_config(path)[0] != current:
                publish(path, current, info)
            if attempted_reload:
                failed_pid = worker_pid(request)
                reload()
                wait_protection(request, limit, live_guarded, ready=False, avoid_pid=failed_pid)
        except (Exception, KeyboardInterrupt):
            raise MaintenanceError('策略重载与自动恢复未能确认；请运行 a status 核查') from None
        raise MaintenanceError('新策略未通过检查，已恢复旧配置与运行状态') from None
    return 'applied'


if __name__ == '__main__':
    try:
        if len(sys.argv) == 4 and sys.argv[1] == 'apply-policy':
            _, _, value, limit = sys.argv
            with os.fdopen(3, 'rb') as source:
                target = source.read(1048577)
            if not 0 < len(target) <= 1048576:
                raise MaintenanceError('入口候选配置长度异常')
            print('入口策略：'+apply_entry_policy(Path(value), target, int(limit)))
            raise SystemExit(0)
        if len(sys.argv) == 7 and sys.argv[1] == 'upgrade-protection':
            _, _, value, manager, journal, limit, dns = sys.argv
            if confirm_upgrade(Path(manager), Path(journal)):
                with os.fdopen(3, 'rb') as source:
                    target = source.read(1048577)
                if not 0 < len(target) <= 1048576:
                    raise MaintenanceError('入口候选配置长度异常')
                migrate_protection(Path(value), target, int(limit), dns)
            raise SystemExit(0)
        if len(sys.argv) != 3:
            raise ValueError('exact arguments required')
        action, value = sys.argv[1:]
        if action in ('health-refresh', 'health-rollback'):
            print('入口健康配置：'+migrate_health(Path(value), action == 'health-rollback'))
        else:
            print('后端维护状态：'+maintain(action, value))
    except Exception as error:
        detail = str(error) if isinstance(error, MaintenanceError) else '无法完成 HAProxy 操作；请运行 a status 和 a diagnose，检查两条线路后重试原命令'
        print('入口维护失败：'+detail, file=sys.stderr)
        raise SystemExit(1)
# END GENERATED ENTRY MAINTENANCE
TDH_ENTRY_MAINTENANCE_PY
}

recover_backend() {
  local action=start deadline
  if (( $# != 0 )); then
    (( $# == 1 )) || die "用法：a recover [--restart]"
    [[ $1 == --restart ]] || die "用法：a recover [--restart]"
    action=restart
  fi
  load_state || die "未安装节点。"
  require_current_state
  if [[ $TDH_ROLE == direct ]]; then
    telemt_binary_is_expected || die "单机核心身份校验失败，已取消服务操作。"
    if [[ $action == restart ]]; then warn "正在重启单机 Telemt，已有连接会断开。"; fi
    systemctl "$action" "$TDH_DIRECT_UNIT" || die "单机服务操作失败，请运行 a diagnose。"
    diagnose --wait-direct
    return
  fi
  [[ $TDH_ROLE == backend1 || $TDH_ROLE == backend2 ]] || die "此命令仅用于后端。"
  if [[ $action == restart ]]; then
    warn "正在重启本后端核心，已有连接会断开。"
  fi
  systemctl start "wg-quick@${WG_INTERFACE}.service" || die "WireGuard 启动失败，请运行 a diagnose。"
  systemctl "$action" telemt-dual-hop-telemt.service telemt-dual-hop-health-agent.service || \
    die "后端服务操作失败，请运行 a diagnose。"
  # A newly started health agent needs multiple DC samples before admitting connections.
  deadline=$(( SECONDS + 45 ))
  until health_agent_is_up "$LOCAL_WG_IP" "$TDH_AGENT_PORT"; do
    (( SECONDS < deadline )) || die "后端健康检查未在等待期限内就绪，请运行 a diagnose。"
    sleep 1
  done
  diagnose
}

queue_is_configured() {
  [[ -e ${TDH_BASE}/queue/policy.json || -L ${TDH_BASE}/queue || \
     -e ${TDH_BASE}/queue/runtime.json || -L ${TDH_BASE}/queue/runtime.json || \
     -e ${TDH_BASE}/queue/stopping || -L ${TDH_BASE}/queue/stopping || -L ${TDH_BASE}/queue/policy.json || \
     -e /etc/systemd/system/wg-quick@tdh-b1.service.d/90-telemt-queue.conf || \
     -L /etc/systemd/system/wg-quick@tdh-b1.service.d/90-telemt-queue.conf || \
     -e /etc/systemd/system/wg-quick@tdh-b2.service.d/90-telemt-queue.conf || \
     -L /etc/systemd/system/wg-quick@tdh-b2.service.d/90-telemt-queue.conf ]]
}

queue_manager_guard() {
  if queue_is_configured && ! grep -Fqx '# TDH_QUEUE_PROTOCOL=1' "$1"; then
    die "实验队列尚未撤销，目标管理器不支持它；请先 a queue disable --maintenance，再更新或回退。"
  fi
}

manage_queue() {
  load_state || die "未安装节点。"
  require_current_state
  [[ $TDH_ROLE == backend1 || $TDH_ROLE == backend2 ]] || die "队列控制目前仅支持后端单隧道；不自动切分入口两条隧道的共享带宽。"
  [[ ( $TDH_ROLE == backend1 && $WG_INTERFACE == tdh-b1 ) || \
     ( $TDH_ROLE == backend2 && $WG_INTERFACE == tdh-b2 ) ]] || die "后端接口与角色不符。"
  timeout --kill-after=2 45 python3 - "$TDH_BASE" "$WG_INTERFACE" "$TDH_MANAGER" "$@" <<'TDH_QUEUE_PY'
# BEGIN GENERATED QUEUE CONTROL
"""Opt-in backend WG egress shaping; no daemon, downloads or global networking.

The manager holds its ordinary lock for operator actions. WG PostStart/PostStop
uses a separate bounded lock, so restarting WG never deadlocks on the manager.
Failure of the optional hook must not fail the tunnel or Telemt dependency.
"""
import argparse
from contextlib import contextmanager
import ctypes
from decimal import Decimal
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys
import tempfile


class QueueError(RuntimeError):
    pass


def run(*args):
    try:
        return subprocess.run(args, check=True, capture_output=True, text=True, timeout=10).stdout.strip()
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
        raise QueueError(f'{Path(args[0]).name}操作失败；已保留恢复记录') from exc


def safe_directory(path):
    path=Path(path)
    info=path.lstat()
    if path.resolve()!=path or not stat.S_ISDIR(info.st_mode) or info.st_uid!=0 or info.st_mode & 0o022:
        raise QueueError('目录权限或类型异常')


def read_file(path, private=True, limit=65536):
    safe_directory(path.parent)
    fd=os.open(path,os.O_RDONLY|os.O_NOFOLLOW|os.O_NONBLOCK)
    with os.fdopen(fd,'rb') as stream:
        info=os.fstat(stream.fileno())
        if (not stat.S_ISREG(info.st_mode) or info.st_uid!=0 or info.st_nlink!=1 or
            info.st_mode & (0o077 if private else 0o022) or info.st_size>limit):
            raise QueueError('文件权限或类型异常')
        return stream.read(limit+1)


def durable(path, data, mode=0o600):
    safe_directory(path.parent)
    exists=path.exists() or path.is_symlink()
    if exists:read_file(path,mode==0o600)
    fd,name=tempfile.mkstemp(prefix='.queue-',dir=path.parent)
    try:
        with os.fdopen(fd,'wb') as stream:
            stream.write(data);os.fchmod(stream.fileno(),mode);stream.flush();os.fsync(stream.fileno())
        if exists:os.replace(name,path)
        else:publish_new(name,path)
        sync(path.parent)
    finally:Path(name).unlink(missing_ok=True)


def publish_new(source,target):
    # link()+unlink() leaves nlink=2 on SIGKILL between the two operations;
    # read_file must then reject our own published recovery file. Linux's
    # atomic no-replace rename preserves both exclusivity and nlink=1.
    rename=ctypes.CDLL(None,use_errno=True).renameat2
    rename.argtypes=(ctypes.c_int,ctypes.c_char_p,ctypes.c_int,ctypes.c_char_p,ctypes.c_uint)
    rename.restype=ctypes.c_int
    if rename(-100,os.fsencode(source),-100,os.fsencode(target),1)!=0:
        code=ctypes.get_errno()
        raise OSError(code,os.strerror(code))


def sync(path):
    fd=os.open(path,os.O_RDONLY|os.O_DIRECTORY|os.O_NOFOLLOW)
    try:os.fsync(fd)
    finally:os.close(fd)


def encoded(value):return (json.dumps(value,sort_keys=True)+'\n').encode()
def digest(value):return hashlib.sha256(encoded(value)).hexdigest()


def policy(interface,rate,path_mbps):
    if interface not in ('tdh-b1','tdh-b2'):
        raise QueueError('只支持后端单隧道；入口共享带宽尚未开放，不能给两条隧道各分配整机带宽')
    if any(type(v) is not int for v in (rate,path_mbps)) or not 1<=rate<=900 or not rate<path_mbps<=1000 or rate*10>path_mbps*9:
        raise QueueError('请输入1–1000Mbps内的实测路径容量，发送预算须至少预留10%，最大900Mbps')
    return {'schema':1,'interface':interface,'rate_mbps':rate,'path_mbps':path_mbps}


class KernelQueue:
    ROOT='7a00:'
    LEAF='7a01:'

    def __init__(self,interface):self.interface=interface

    def link(self):
        links=json.loads(run('ip','-d','-j','link','show'))
        rows=[v for v in links if v['ifname']==self.interface]
        if not rows:return None
        row=rows[0]
        if row.get('linkinfo',{}).get('info_kind')!='wireguard':raise QueueError('目标不是WireGuard接口')
        return {'boot':Path('/proc/sys/kernel/random/boot_id').read_text().strip(),
            'netns':os.stat('/proc/self/ns/net').st_ino,'ifindex':row['ifindex'],'txqlen':row.get('txqlen',0)}

    def shape(self):
        # Do not request -j/-s together: Ubuntu22.04 HTB prints legacy xstats.
        qdisc=run('tc','-d','qdisc','show','dev',self.interface)
        classes=run('tc','-d','class','show','dev',self.interface)
        headers=[line.strip() for line in qdisc.splitlines() if line.startswith('qdisc ')]
        if not headers:raise QueueError('缺少队列观察，拒绝修改')
        htb=[line.strip() for line in classes.splitlines() if line.startswith('class htb ')]
        other=[line for line in classes.splitlines() if line.startswith('class ') and not line.startswith(('class htb ','class fq_codel '))]
        if other:raise QueueError('发现未知分类，拒绝修改')
        # Live fq_codel flow classes and direct-packet counters are statistics,
        # not configuration. Everything else remains part of the fingerprint.
        headers=[re.sub(r' direct_packets_stat \d+| refcnt \d+','',line) for line in headers]
        return {'qdisc':headers,'class':htb}

    def fresh(self):
        link=self.link()
        if link is None:return False
        shape=self.shape()
        return len(shape['qdisc'])==1 and shape['qdisc'][0].startswith('qdisc noqueue 0: root') and not shape['class']

    def owned(self,shape,rate,complete=True):
        kinds=[re.match(r'qdisc (\S+) (\S+) ',s).groups() for s in shape['qdisc']]
        expected=[('htb',self.ROOT),('fq_codel',self.LEAF)]
        if not kinds or any(v not in expected for v in kinds) or len(kinds)!=len(set(kinds)):
            raise QueueError('队列不属于本事务，拒绝覆盖或删除')
        if ('htb',self.ROOT) not in kinds or (complete and set(kinds)!=set(expected)):
            raise QueueError('队列结构不完整')
        if any(' root' not in s for s in shape['qdisc'] if s.startswith('qdisc htb ')):
            raise QueueError('根队列结构变化')
        if any(f' parent {self.ROOT}10 ' not in s+' ' for s in shape['qdisc'] if s.startswith('qdisc fq_codel ')):
            raise QueueError('叶队列结构变化')
        if len(shape['class'])>(1 if not complete else 1) or (complete and len(shape['class'])!=1):
            raise QueueError('HTB分类发生变化')
        for line in shape['class']:
            if not line.startswith(f'class htb {self.ROOT}10 root'):
                raise QueueError('HTB分类归属异常')
            for name in ('rate','ceil'):
                found=re.search(r'\b'+name+r' (\d+(?:\.\d+)?)([KMG]?)bit\b',line)
                if not found or Decimal(found[1])*{'':1,'K':1000,'M':1000000,'G':1000000000}[found[2]]!=rate*1000000:
                    raise QueueError('队列带宽发生漂移，拒绝覆盖')
        if run('tc','filter','show','dev',self.interface,'parent',self.ROOT):
            raise QueueError('发现自定义过滤器，拒绝覆盖')

    def create(self,rate):
        run('ip','link','set','dev',self.interface,'txqueuelen','1000')
        run('tc','qdisc','add','dev',self.interface,'root','handle',self.ROOT,'htb','default','10')
        run('tc','class','add','dev',self.interface,'parent',self.ROOT,'classid',self.ROOT+'10',
            'htb','rate',f'{rate}mbit','ceil',f'{rate}mbit','quantum','1514')
        run('tc','qdisc','add','dev',self.interface,'parent',self.ROOT+'10','handle',self.LEAF,'fq_codel')

    def restore(self,rate,baseline,expected=None):
        link=self.link()
        if link is None:return
        if expected is not None and link['txqlen']!=1000:raise QueueError('接口队列长度发生漂移')
        shape=self.shape()
        if len(shape['qdisc'])==1 and shape['qdisc'][0].startswith('qdisc noqueue 0: root') and not shape['class']:
            if expected is not None or link['txqlen'] not in (baseline,1000):raise QueueError('原队列已经变化，保留现场')
            run('ip','link','set','dev',self.interface,'txqueuelen',str(baseline))
            return
        self.owned(shape,rate,complete=expected is not None)
        if expected is not None and digest(shape)!=expected:raise QueueError('队列配置发生漂移，保留现场')
        run('tc','qdisc','del','dev',self.interface,'root')
        run('ip','link','set','dev',self.interface,'txqueuelen',str(baseline))
        if not self.fresh() or self.link()['txqlen']!=baseline:raise QueueError('队列恢复未完成，保留记录')


class QueueControl:
    def __init__(self,directory,interface,manager,dropin=None):
        self.directory=Path(directory);self.interface=interface;self.manager=Path(manager)
        self.dropin=Path(dropin or f'/etc/systemd/system/wg-quick@{interface}.service.d/90-telemt-queue.conf')
        self.config=self.directory/'policy.json';self.journal=self.directory/'runtime.json'
        self.stopping=self.directory/'stopping'
        self.kernel=KernelQueue(interface)

    @contextmanager
    def locked(self,create=False):
        safe_directory(self.directory.parent)
        if create:self.directory.mkdir(mode=0o700,exist_ok=True)
        safe_directory(self.directory)
        if self.directory.stat().st_mode & 0o077:raise QueueError('队列记录目录必须为0700')
        fd=os.open(self.directory/'lock',os.O_RDWR|os.O_NOFOLLOW|os.O_NONBLOCK|(os.O_CREAT if create else 0),0o600)
        try:
            info=os.fstat(fd)
            if not stat.S_ISREG(info.st_mode) or info.st_uid!=0 or info.st_nlink!=1 or info.st_mode & 0o077:
                raise QueueError('队列锁不安全')
            try:fcntl.flock(fd,fcntl.LOCK_EX|fcntl.LOCK_NB)
            except BlockingIOError:raise QueueError('队列操作正在进行，请稍后重试') from None
            yield
        finally:os.close(fd)

    def desired(self):
        value=json.loads(read_file(self.config))
        if type(value) is not dict or type(value.get('schema')) is not int or set(value)!={'schema','interface','rate_mbps','path_mbps'} or value!=policy(self.interface,value.get('rate_mbps'),value.get('path_mbps')):
            raise QueueError('队列策略内容无效')
        return value

    def record(self,value):durable(self.journal,encoded(value))

    def prior(self,value):
        if not self.journal.exists() and not self.journal.is_symlink():return None
        record=json.loads(read_file(self.journal))
        if (type(record) is not dict or type(record.get('schema')) is not int or record.get('schema')!=1 or record.get('policy')!=digest(value) or
            type(record.get('baseline_txqlen')) is not int or not 0<=record['baseline_txqlen']<=10000 or record.get('phase') not in ('applying','active','removing') or
            type(record.get('epoch')) is not dict):raise QueueError('恢复记录与策略不一致')
        epoch=record['epoch']
        if (set(epoch)!={'boot','netns','ifindex'} or not isinstance(epoch['boot'],str) or
            not re.fullmatch('[a-f0-9-]{36}',epoch['boot']) or
            any(type(epoch[k]) is not int or epoch[k]<=0 for k in ('netns','ifindex'))):raise QueueError('接口身份记录无效')
        if record['phase'] in ('active','removing') and not re.fullmatch('[a-f0-9]{64}',record.get('fingerprint','')):
            raise QueueError('恢复记录缺少队列指纹')
        return record

    def apply(self,value):
        link=self.kernel.link()
        if link is None:raise QueueError('WireGuard接口未启动；未改变服务')
        epoch={k:link[k] for k in ('boot','netns','ifindex')}
        record=self.prior(value)
        if record and record['phase']=='removing':raise QueueError('撤销未完成，请先运行queue disable --maintenance')
        if record and record['epoch']==epoch:
            shape=self.kernel.shape()
            if record['phase']=='active':
                self.kernel.owned(shape,value['rate_mbps'])
                if digest(shape)!=record['fingerprint'] or link['txqlen']!=1000:raise QueueError('队列配置发生漂移')
                return 'unchanged'
            self.kernel.restore(value['rate_mbps'],record['baseline_txqlen'])
        if not self.kernel.fresh():raise QueueError('接口已有自定义队列；拒绝接管')
        baseline=self.kernel.link()['txqlen']
        if type(baseline) is not int or not 0<=baseline<=10000:raise QueueError('原接口队列长度超出安全恢复范围')
        record={'schema':1,'policy':digest(value),'baseline_txqlen':baseline,'epoch':epoch,'phase':'applying'}
        self.record(record)
        try:
            self.kernel.create(value['rate_mbps'])
            shape=self.kernel.shape();self.kernel.owned(shape,value['rate_mbps'])
            record.update(phase='active',fingerprint=digest(shape));self.record(record)
        except BaseException:
            self.kernel.restore(value['rate_mbps'],baseline)
            self.journal.unlink(missing_ok=True);sync(self.directory)
            raise
        return 'applied'

    def remove(self,value):
        record=self.prior(value)
        link=self.kernel.link()
        if record and link is not None:
            epoch={k:link[k] for k in ('boot','netns','ifindex')}
            if record['epoch']==epoch:
                expected=record.get('fingerprint')
                if record['phase']=='active':
                    shape=self.kernel.shape();self.kernel.owned(shape,value['rate_mbps'])
                    if digest(shape)!=expected or link['txqlen']!=1000:raise QueueError('队列配置发生漂移，保留现场')
                    record['phase']='removing';self.record(record)
                elif record['phase']=='removing' and self.kernel.fresh():
                    # TC deletion completed before an interruption; restoring
                    # only the recorded txqlen is safe and does not delete a tree.
                    expected=None
                self.kernel.restore(value['rate_mbps'],record['baseline_txqlen'],expected)
            elif not self.kernel.fresh():raise QueueError('接口身份变化且有自定义队列，保留现场')
        elif link is not None and not self.kernel.fresh():
            raise QueueError('缺少归属记录，拒绝删除队列')
        self.journal.unlink(missing_ok=True);sync(self.directory)

    def hook(self):
        if not re.fullmatch(r'/[A-Za-z0-9_./-]+',str(self.manager)):raise QueueError('管理器路径不安全')
        return ('# Managed by Telemt Dual-Hop queue protocol 1\n[Service]\n'
            f'ExecStartPost=-/usr/bin/timeout --kill-after=2 12 {self.manager} --queue-service apply\n'
            f'ExecStopPost=-/usr/bin/timeout --kill-after=2 12 {self.manager} --queue-service remove\n').encode()

    def check_hook(self):
        if self.dropin.exists() or self.dropin.is_symlink():
            if read_file(self.dropin,False)!=self.hook():raise QueueError('队列启动配置发生漂移，拒绝覆盖')

    def enable(self,rate,path_mbps):
        value=policy(self.interface,rate,path_mbps)
        if b'# TDH_QUEUE_PROTOCOL=1\n' not in read_file(self.manager,False,1048576):raise QueueError('已安装管理器不支持队列控制，请先更新管理器')
        with self.locked(True):
            if self.stopping.exists() or self.stopping.is_symlink():raise QueueError('上次撤销未完成，请先运行queue disable --maintenance')
            self.check_hook()
            new=not self.config.exists() and not self.config.is_symlink()
            if self.config.exists() or self.config.is_symlink():
                if self.desired()!=value:raise QueueError('已有不同策略，请先撤销后重新启用')
            elif not self.kernel.fresh():raise QueueError('接口未就绪或已有自定义队列；未接管')
            if not self.dropin.parent.exists():
                safe_directory(self.dropin.parent.parent);self.dropin.parent.mkdir(mode=0o755)
            safe_directory(self.dropin.parent)
            try:
                durable(self.config,encoded(value));durable(self.dropin,self.hook(),0o644)
                run('systemctl','daemon-reload')
                return self.apply(value)
            except Exception:
                # Ordinary failures undo a fresh enable after kernel rollback.
                # SIGKILL leaves the durable intent/journal for safe resumption.
                if new and not self.journal.exists() and not self.journal.is_symlink():
                    self.check_hook()
                    if self.dropin.exists():self.dropin.unlink();sync(self.dropin.parent)
                    self.config.unlink(missing_ok=True);sync(self.directory)
                    run('systemctl','daemon-reload')
                raise

    def disable(self):
        if not self.directory.exists() and not self.directory.is_symlink():
            if self.dropin.exists() or self.dropin.is_symlink():raise QueueError('缺少策略归属信息，保留启动配置')
            return 'disabled'
        with self.locked(True):
            self.check_hook()
            durable(self.stopping,b'1\n')
            if self.config.exists() or self.config.is_symlink():self.remove(self.desired())
            elif self.journal.exists() or self.journal.is_symlink():raise QueueError('缺少策略，保留恢复记录')
            elif self.kernel.link() is not None and not self.kernel.fresh():raise QueueError('缺少策略归属，拒绝清理当前队列')
            if self.dropin.exists():self.dropin.unlink();sync(self.dropin.parent)
            run('systemctl','daemon-reload')
            self.config.unlink(missing_ok=True);sync(self.directory)
            self.stopping.unlink();sync(self.directory)
        return 'disabled'

    def service(self,action):
        if not self.config.exists() and not self.config.is_symlink():return 'disabled'
        with self.locked(True):
            self.check_hook();value=self.desired()
            if action=='apply' and (self.stopping.exists() or self.stopping.is_symlink()):
                if read_file(self.stopping)!=b'1\n':raise QueueError('撤销记录无效')
                return 'removal-pending'
            return self.apply(value) if action=='apply' else self.remove(value)

    def status(self):
        if not self.directory.exists() and not self.directory.is_symlink():return {'enabled':False}
        with self.locked():
            if not self.config.exists() and not self.config.is_symlink():
                if self.journal.exists() or self.dropin.exists():raise QueueError('缺少策略，需检查恢复记录')
                return {'enabled':False}
            value=self.desired();self.check_hook();record=self.prior(value);link=self.kernel.link()
            active=False
            if record and link and record['phase']=='active':
                active=(record['epoch']=={k:link[k] for k in ('boot','netns','ifindex')} and
                    link['txqlen']==1000 and digest(self.kernel.shape())==record['fingerprint'])
            return dict(value,enabled=True,active=active,boot_hook=self.dropin.exists(),removal_pending=self.stopping.exists())


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base');parser.add_argument('interface');parser.add_argument('manager')
    parser.add_argument('action',choices=('enable','disable','status','apply','remove'))
    parser.add_argument('rate',nargs='?',type=int);parser.add_argument('path_mbps',nargs='?',type=int)
    parser.add_argument('--maintenance',action='store_true')
    parser.add_argument('--experimental',action='store_true')
    args=parser.parse_args();os.umask(0o077)
    if os.geteuid()!=0:raise QueueError('需要root权限')
    if args.action in ('enable','disable') and not args.maintenance:raise QueueError('请先排空本后端并添加--maintenance')
    if args.action=='enable' and not args.experimental:raise QueueError('尚未通过完整尾延迟门槛；只允许显式--experimental实验，不能默认用于生产')
    if args.action!='enable' and (args.rate is not None or args.path_mbps is not None):raise QueueError('参数数量无效')
    if args.interface not in ('tdh-b1','tdh-b2'):raise QueueError('只支持后端单隧道，入口共享整形尚未开放')
    control=QueueControl(Path(args.base)/'queue',args.interface,args.manager)
    result=(control.enable(args.rate,args.path_mbps) if args.action=='enable' else
            control.disable() if args.action=='disable' else control.status() if args.action=='status' else control.service(args.action))
    print(json.dumps({'queue':result},ensure_ascii=False))


if __name__=='__main__':
    try:main()
    except Exception as exc:
        print('队列操作失败：'+(str(exc) if isinstance(exc,QueueError) else type(exc).__name__)+'；代理服务不会因此重启。',file=sys.stderr)
        raise SystemExit(1)
# END GENERATED QUEUE CONTROL
TDH_QUEUE_PY
}

select_amd64_core() {
  local version expected binary_sha url
  case ${TDH_NEW_INSTALL_CORE:-replay1} in
    official)
      version=$TELEMT_VERSION expected=$TELEMT_SHA256_AMD64
      binary_sha=$TELEMT_BINARY_SHA256_AMD64
      url="https://github.com/telemt/telemt/releases/download/${version}/telemt-x86_64-linux-gnu.tar.gz" ;;
    balanced2)
      version=$TELEMT_CORE_VERSION_AMD64 expected=$TELEMT_CORE_ARCHIVE_SHA256_AMD64
      binary_sha=$TELEMT_CORE_BINARY_SHA256_AMD64 url=$TELEMT_CORE_URL_AMD64 ;;
    security2.2)
      version=$TELEMT_SECURITY2_VERSION_AMD64 expected=$TELEMT_SECURITY2_ARCHIVE_SHA256_AMD64
      binary_sha=$TELEMT_SECURITY2_BINARY_SHA256_AMD64 url=$TELEMT_SECURITY2_URL_AMD64 ;;
    replay1)
      version=$TELEMT_REPLAY1_VERSION_AMD64 expected=$TELEMT_REPLAY1_ARCHIVE_SHA256_AMD64
      binary_sha=$TELEMT_REPLAY1_BINARY_SHA256_AMD64 url=$TELEMT_REPLAY1_URL_AMD64 ;;
    audit2)
      version=$TELEMT_AUDIT2_VERSION expected=$TELEMT_AUDIT2_ARCHIVE_SHA256
      binary_sha=$TELEMT_AUDIT2_BINARY_SHA256 url=$TELEMT_AUDIT2_URL ;;
    *) die "新安装核心选择无效；仅支持 replay1、official、balanced2、security2.2 或 audit2。" ;;
  esac
  printf '%s\t%s\t%s\t%s\t%s\n' "${url##*/}" "$version" "$expected" "$binary_sha" "$url"
}

download_telemt() {
  local asset expected url tmp version binary_sha="" mode selected
  case $(uname -m) in
    x86_64|amd64)
      selected=$(select_amd64_core) || return 1
      IFS=$'\t' read -r asset version expected binary_sha url <<<"$selected"
      mode=audited
      [[ $version != "$TELEMT_VERSION" ]] || mode=official
      info "安装固定版本 Telemt ${version}（${mode}）。"
      if [[ $mode == official ]]; then
        warn "官方 ${version} 在已验证的高 RTT 单流场景存在吞吐退化；x86_64 默认核心为 replay1。"
      fi
      ;;
    aarch64|arm64)
      [[ ${TDH_NEW_INSTALL_CORE:-official} == official ]] || die "自选核心仅支持 x86_64；ARM 使用官方核心。"
      asset="telemt-aarch64-linux-gnu.tar.gz" expected=$TELEMT_SHA256_ARM64
      url="https://github.com/telemt/telemt/releases/download/${TELEMT_VERSION}/${asset}"
      version=$TELEMT_VERSION mode=official binary_sha=$TELEMT_BINARY_SHA256_ARM64
      info "ARM 使用官方 Telemt ${version}；项目定制核心仅验证了 x86_64。"
      ;;
    *) die "Telemt 不支持当前架构。" ;;
  esac
  [[ ! -e $TDH_BIN && ! -L $TDH_BIN ]] || die "已存在 Telemt 核心；新安装不会覆盖它。"
  tmp=$(mktemp -d "${TDH_BASE}/core-download.XXXXXX")
  if ! curl -q -fL --retry 3 --retry-all-errors --connect-timeout 10 --max-time 180 --max-filesize 67108864 \
      --proto '=https' --proto-redir '=https' --tlsv1.2 "$url" -o "${tmp}/${asset}"; then
    rm -rf -- "$tmp"
    die "核心下载失败；安装已停止，不会悄悄改用其他构建。"
  fi
  install -d -m 0755 "$(dirname "$TDH_BIN")"
  if ! python3 - "${tmp}/${asset}" "$TDH_BIN" "$expected" "$version" "$binary_sha" "$mode" <<'TDH_CORE_INSTALL_PY'
# BEGIN GENERATED CORE INSTALLER
"""Validate a pinned core archive and stage a fresh install; never update a node.

This source is embedded verbatim in the single-file Bash installer. All archive
bytes and members are verified before any executable is run or installed.
"""
import ctypes
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import pwd
import stat
import subprocess
import sys
import tarfile
import tempfile


class InstallError(RuntimeError):
    pass


def publish_new(source,target):
    """Atomic Linux no-replace publication without a transient second link."""
    rename=ctypes.CDLL(None,use_errno=True).renameat2
    rename.argtypes=(ctypes.c_int,ctypes.c_char_p,ctypes.c_int,ctypes.c_char_p,ctypes.c_uint)
    rename.restype=ctypes.c_int
    if rename(-100,os.fsencode(source),-100,os.fsencode(target),1)!=0:
        code=ctypes.get_errno()
        raise OSError(code,os.strerror(code))


AUDIT_FILES = {'telemt','TELEMT-LICENSE.txt','NOTICE.txt','source.patch','build-provenance.json','manifest.json'}


def checksum(path):
    value = hashlib.sha256()
    with Path(path).open('rb') as source:
        for block in iter(lambda: source.read(1024*1024), b''):
            value.update(block)
    return value.hexdigest()


def durable_file(path, content, mode):
    with Path(path).open('xb') as output:
        output.write(content)
        output.flush()
        os.fchmod(output.fileno(), mode)
        os.fsync(output.fileno())


def archive_payload(path, expected_archive, version, expected_binary='', audited=False):
    path = Path(path)
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or not 0 < info.st_size <= 64*1024**2:
        raise InstallError('invalid archive type or size')
    if checksum(path) != expected_archive:
        raise InstallError('archive checksum mismatch')
    files, names, total = {}, set(), 0
    with tarfile.open(path, mode='r|gz') as archive:
        for number, member in enumerate(archive, 1):
            name = PurePosixPath(member.name)
            if (number > 32 or name.is_absolute() or '..' in name.parts or not name.parts
                    or str(name) in names or (not member.isfile() and not member.isdir())):
                raise InstallError('unsafe or duplicate archive member')
            names.add(str(name))
            if member.isdir():
                if audited:
                    raise InstallError('unexpected directory in audited archive')
                continue
            if not 0 < member.size <= 64*1024**2:
                raise InstallError('invalid member size')
            total += member.size
            if total > 64*1024**2:
                raise InstallError('archive payload exceeds limit')
            if audited and str(name) not in AUDIT_FILES:
                raise InstallError('unexpected audited archive member')
            content = archive.extractfile(member).read(member.size+1)
            if len(content) != member.size:
                raise InstallError('incomplete archive member')
            files[str(name)] = content
    binaries = [content for name, content in files.items() if PurePosixPath(name).name == 'telemt']
    if len(binaries) != 1:
        raise InstallError('archive must contain one telemt binary')
    binary = binaries[0]
    if expected_binary and hashlib.sha256(binary).hexdigest() != expected_binary:
        raise InstallError('binary checksum mismatch')
    if audited:
        if set(files) != AUDIT_FILES:
            raise InstallError('incomplete audited archive')
        if len(binary) < 64 or binary[:6] != b'\x7fELF\x02\x01' or binary[18:20] != b'\x3e\x00':
            raise InstallError('x86_64 ELF required')
        manifest = json.loads(files['manifest.json'])
        if (manifest.get('schema') != 1 or manifest.get('version') != version
                or manifest.get('architecture') != 'x86_64' or manifest.get('os') != 'linux'
                or manifest.get('libc') != 'gnu' or manifest.get('minimum_glibc') != '2.35'
                or manifest.get('unofficial') is not True
                or set(manifest.get('files', {})) != AUDIT_FILES-{'manifest.json'}):
            raise InstallError('audited manifest identity mismatch')
        for name, metadata in manifest['files'].items():
            if (metadata.get('sha256') != hashlib.sha256(files[name]).hexdigest()
                    or metadata.get('bytes') != len(files[name])
                    or metadata.get('mode') != ('0755' if name == 'telemt' else '0644')):
                raise InstallError('audited manifest member mismatch')
    return binary, {name:files[name] for name in AUDIT_FILES-{'telemt'} if name in files}


def fresh_install(archive, target, expected_archive, version, expected_binary='', audited=False):
    target = Path(target)
    parent = target.parent
    if not target.is_absolute() or target.resolve() != target or target.exists() or target.is_symlink():
        raise InstallError('fresh install refuses an existing core or symlink')
    parent_info = parent.lstat()
    if not stat.S_ISDIR(parent_info.st_mode) or parent_info.st_uid != os.geteuid() or parent_info.st_mode & 0o022:
        raise InstallError('unsafe installation directory')
    binary, documents = archive_payload(archive, expected_archive, version, expected_binary, audited)
    identity = pwd.getpwnam('telemt')
    if identity.pw_uid == 0 or identity.pw_gid == 0:
        raise InstallError('unprivileged telemt identity required')
    with tempfile.TemporaryDirectory(prefix='.telemt-install-', dir=parent) as temporary:
        stage = Path(temporary)
        candidate = stage/'telemt'
        durable_file(candidate, binary, 0o755)
        stage.chmod(0o755)
        result = subprocess.run([str(candidate),'--version'], user=identity.pw_uid, group=identity.pw_gid,
                                extra_groups=[], cwd='/', capture_output=True, timeout=5, check=True)
        if result.stdout.strip() != ('telemt '+version).encode() or len(result.stdout) > 256:
            raise InstallError('candidate runtime version mismatch')
        if audited:
            legal = stage/'core-source-notice'
            legal.mkdir(mode=0o755)
            for name, content in documents.items():
                document = legal/name
                durable_file(document, content, 0o644)
            destination = parent/'core-source-notice'
            if destination.exists() or destination.is_symlink():
                raise InstallError('refusing to replace existing core notice')
            publish_new(legal, destination)
        # A hardlink would retain nlink=2 if killed before stage cleanup. Publish
        # exclusively without that gap; existing/concurrent targets stay intact.
        publish_new(candidate, target)
        directory = os.open(parent, os.O_RDONLY|os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    return version


if __name__ == '__main__':
    try:
        if os.geteuid() != 0 or len(sys.argv) != 7:
            raise InstallError('root and exact install arguments required')
        archive, target, archive_sha, version, binary_sha, mode = sys.argv[1:]
        if mode not in ('official','audited'):
            raise InstallError('unknown archive mode')
        fresh_install(archive, target, archive_sha, version, binary_sha, mode == 'audited')
    except Exception as error:
        # No untrusted archive fields, paths, environment or service logs escape.
        print('核心安装验证失败：'+(str(error) if isinstance(error, InstallError) else type(error).__name__), file=sys.stderr)
        raise SystemExit(1)
# END GENERATED CORE INSTALLER
TDH_CORE_INSTALL_PY
  then
    rm -rf -- "$tmp"
    die "核心未通过完整性、架构、许可清单或运行校验；安装已取消。"
  fi
  rm -rf -- "$tmp"
  ok "Telemt ${version} 已验证并安装。"
}

ensure_telemt_user() {
  local _name _password uid user_gid group_gid _comment _home shell members
  if ! getent group telemt >/dev/null; then
    groupadd --system telemt
    CREATED_TELEMT_GROUP=1
    save_state
  fi
  if ! id telemt >/dev/null 2>&1; then
    useradd --system --gid telemt --home-dir "$TDH_WORK_ROOT" --shell /usr/sbin/nologin telemt
    CREATED_TELEMT_USER=1
    save_state
  fi
  IFS=: read -r _name _password uid user_gid _comment _home shell < <(getent passwd telemt)
  [[ $uid =~ ^[0-9]+$ && $user_gid =~ ^[0-9]+$ && $uid != 0 && $user_gid != 0 ]] || \
    die "telemt 服务账号 UID/GID 无效或指向 root。"
  [[ $shell == /usr/sbin/nologin || $shell == /bin/false ]] || \
    die "检测到可登录的同名 telemt 用户；为避免泄露 Secret，拒绝复用。"
  IFS=: read -r _name _password group_gid members < <(getent group telemt)
  [[ $group_gid =~ ^[0-9]+$ && $group_gid != 0 && $user_gid == "$group_gid" ]] || \
    die "telemt 用户的主组不是专用 telemt 组。"
  [[ -z $members || $members == telemt ]] || \
    die "telemt 服务组包含其他账号；为避免泄露 Secret，拒绝复用。"
}

remove_telemt_account() {
  if [[ $CREATED_TELEMT_USER == 1 ]] && id telemt >/dev/null 2>&1; then
    userdel telemt >/dev/null 2>&1 || true
  fi
  if [[ $CREATED_TELEMT_GROUP == 1 ]] && getent group telemt >/dev/null; then
    groupdel telemt >/dev/null 2>&1 || true
  fi
}

load_upstream_mode() {
  local file="${TDH_BASE}/upstream.conf" line mode="direct"
  if [[ -f $file ]]; then
    trusted_local_file "$file" || die "upstream.conf 权限异常。"
    while IFS= read -r line || [[ -n $line ]]; do
      [[ -z $line || $line == \#* ]] && continue
      case $line in
        UPSTREAM_MODE=direct) mode=direct ;;
        UPSTREAM_MODE=me) mode=me ;;
        *) die "upstream.conf 包含非法配置项。" ;;
      esac
    done <"$file"
  fi
  printf '%s\n' "$mode"
}

load_stealth_policy() {
  local file="${TDH_BASE}/stealth.conf" line val
  STEALTH_ACTIVE=0
  STEALTH_DOMAIN_A=""
  STEALTH_DOMAIN_B=""
  STEALTH_LINK_HOST=""
  STEALTH_DECOY_MODE=none
  STEALTH_DECOY_HOST=127.0.0.1
  STEALTH_DECOY_PORT=8443
  STEALTH_UNKNOWN_SNI_ACTION=auto
  STEALTH_NON_TLS_FALLBACK=0
  STEALTH_TLS_TICKETS=0
  STEALTH_TIMING_NORM=0
  if [[ ! -f $file ]]; then return 0; fi
  trusted_local_file "$file" || die "stealth.conf 权限异常。"
  STEALTH_ACTIVE=1
  while IFS= read -r line || [[ -n $line ]]; do
    [[ -z $line || $line == \#* ]] && continue
    case $line in
      CUSTOM_DOMAIN_A=*)
        val=${line#CUSTOM_DOMAIN_A=}
        if [[ -n $val && ! $val =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]]; then die "stealth.conf CUSTOM_DOMAIN_A 无效。"; fi
        STEALTH_DOMAIN_A=$val ;;
      CUSTOM_DOMAIN_B=*)
        val=${line#CUSTOM_DOMAIN_B=}
        if [[ -n $val && ! $val =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]]; then die "stealth.conf CUSTOM_DOMAIN_B 无效。"; fi
        STEALTH_DOMAIN_B=$val ;;
      LINK_HOST=*)
        val=${line#LINK_HOST=}
        if [[ -n $val && ! $val =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]]; then die "stealth.conf LINK_HOST 无效。"; fi
        STEALTH_LINK_HOST=$val ;;
      DECOY_MODE=none|DECOY_MODE=local_nginx)
        STEALTH_DECOY_MODE=${line#DECOY_MODE=} ;;
      DECOY_HOST=*)
        val=${line#DECOY_HOST=}
        if [[ -n $val && ! $val =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]]; then die "stealth.conf DECOY_HOST 无效。"; fi
        STEALTH_DECOY_HOST=${val:-127.0.0.1} ;;
      DECOY_PORT=*)
        val=${line#DECOY_PORT=}
        if [[ ! $val =~ ^[0-9]+$ ]] || (( 10#$val < 1 || 10#$val > 65535 )); then die "stealth.conf DECOY_PORT 无效。"; fi
        STEALTH_DECOY_PORT=$(( 10#$val )) ;;
      UNKNOWN_SNI_ACTION=auto|UNKNOWN_SNI_ACTION=reject_handshake|UNKNOWN_SNI_ACTION=mask|UNKNOWN_SNI_ACTION=drop)
        STEALTH_UNKNOWN_SNI_ACTION=${line#UNKNOWN_SNI_ACTION=} ;;
      NON_TLS_FALLBACK=0|NON_TLS_FALLBACK=1)
        STEALTH_NON_TLS_FALLBACK=${line#NON_TLS_FALLBACK=} ;;
      TLS_TICKETS=0|TLS_TICKETS=1|TLS_TICKETS=2)
        STEALTH_TLS_TICKETS=${line#TLS_TICKETS=} ;;
      TIMING_NORM=0|TIMING_NORM=1)
        STEALTH_TIMING_NORM=${line#TIMING_NORM=} ;;
      *) die "stealth.conf 包含非法配置项。" ;;
    esac
  done <"$file"
}

save_stealth_policy() {
  cat <<EOF | write_private_file "${TDH_BASE}/stealth.conf" 0600
# Managed by Telemt Dual-Hop
CUSTOM_DOMAIN_A=${STEALTH_DOMAIN_A}
CUSTOM_DOMAIN_B=${STEALTH_DOMAIN_B}
LINK_HOST=${STEALTH_LINK_HOST}
DECOY_MODE=${STEALTH_DECOY_MODE}
DECOY_HOST=${STEALTH_DECOY_HOST}
DECOY_PORT=${STEALTH_DECOY_PORT}
UNKNOWN_SNI_ACTION=${STEALTH_UNKNOWN_SNI_ACTION}
NON_TLS_FALLBACK=${STEALTH_NON_TLS_FALLBACK}
TLS_TICKETS=${STEALTH_TLS_TICKETS}
TIMING_NORM=${STEALTH_TIMING_NORM}
EOF
}

stealth_python() {
  python3 -I - "$@" <<'TDH_STEALTH_PY'
"""Modular stealth, domain vetting, DNS/Cloudflare check, decoy Nginx renderer,
and 6-vector probe check. Stdlib only; no secrets in argv."""
import argparse
import datetime
import hashlib
import ipaddress
import json
import os
import re
import socket
import ssl
import statistics
import struct
import subprocess
import sys
import time

CF_IPV4_CIDRS = tuple(
    ipaddress.ip_network(cidr)
    for cidr in (
        '173.245.48.0/20',
        '103.21.244.0/22',
        '103.22.200.0/22',
        '103.24.4.0/22',
        '141.101.64.0/18',
        '108.162.192.0/18',
        '190.93.240.0/20',
        '188.114.96.0/20',
        '197.234.240.0/22',
        '198.41.128.0/17',
        '162.158.0.0/15',
        '104.16.0.0/13',
        '104.24.0.0/14',
        '172.64.0.0/13',
        '131.0.72.0/22',
    )
)

DOMAIN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
SAFE_PATH_RE = re.compile(r'^/[A-Za-z0-9._/-]+$')
HEX32_RE = re.compile(r'^[0-9a-f]{32}$')
HEX24_RE = re.compile(r'^[0-9a-f]{24}$')
WG_KEY_RE = re.compile(r'^[A-Za-z0-9+/]{43}=$')


def validate_domain(domain):
    if not isinstance(domain, str):
        raise ValueError('域名格式无效')
    value = domain.strip().lower()
    if len(value) > 253 or not DOMAIN_RE.fullmatch(value):
        raise ValueError(f'域名格式无效：{domain}')
    return value


def sanitize_domain(raw):
    if not isinstance(raw, str):
        raise ValueError('域名格式无效')
    value = raw.strip()
    if '://' in value:
        value = value.split('://', 1)[1]
    value = value.split('/', 1)[0].split('?', 1)[0].split('#', 1)[0].strip()
    if ':' in value:
        host, sep, port = value.rpartition(':')
        if sep and port.isdecimal():
            value = host
    value = value.strip().rstrip('.').lower()
    return validate_domain(value)


def check_domain_dns(raw_domain, expect_ip=None):
    domain = sanitize_domain(raw_domain)
    if expect_ip is not None:
        validate_ipv4(expect_ip)
    ips = []
    try:
        for _, _, _, _, sockaddr in socket.getaddrinfo(domain, 443, socket.AF_INET):
            ip = sockaddr[0]
            if ip not in ips:
                ips.append(ip)
    except socket.gaierror:
        ips = []
    cf_proxied = any(is_cloudflare_proxy_ip(ip) for ip in ips)
    if cf_proxied:
        status = 'cf_proxied'
        ok = False
    elif not ips:
        status = 'unresolved'
        ok = False
    elif expect_ip and expect_ip not in ips:
        status = 'ip_mismatch'
        ok = False
    else:
        status = 'ok'
        ok = True
    return {
        'ok': ok,
        'domain': domain,
        'ips': ips,
        'cloudflare_proxied': cf_proxied,
        'matches_expect_ip': (expect_ip in ips) if expect_ip else bool(ips),
        'status': status,
    }


def cert_days_left(cert_path):
    try:
        proc = subprocess.run(
            ['openssl', 'x509', '-enddate', '-noout', '-in', cert_path],
            capture_output=True, text=True, timeout=5, check=True,
        )
        line = proc.stdout.strip()
        if not line.startswith('notAfter='):
            return -1
        date_str = line.split('=', 1)[1].strip()
        dt = datetime.datetime.strptime(date_str, '%b %d %H:%M:%S %Y %Z').replace(
            tzinfo=datetime.timezone.utc
        )
        now = datetime.datetime.now(datetime.timezone.utc)
        return int((dt - now).total_seconds() // 86400)
    except (OSError, ValueError, subprocess.SubprocessError):
        return -1


def validate_ipv4(value):
    ipaddress.IPv4Address(value)
    return value


def validate_safe_path(path, label):
    if not isinstance(path, str) or not SAFE_PATH_RE.fullmatch(path) or '..' in path.split('/'):
        raise ValueError(f'{label}路径包含非法字符')
    return path


def is_cloudflare_proxy_ip(ip_str):
    try:
        addr = ipaddress.IPv4Address(ip_str)
    except ipaddress.AddressValueError:
        return False
    return any(addr in net for net in CF_IPV4_CIDRS)


def _make_ssl_context(cafile=None, verify=True, alpn=('h2', 'http/1.1')):
    if verify:
        ctx = ssl.create_default_context(cafile=cafile)
    else:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
    ctx.minimum_version = ssl.TLSVersion.TLSv1_3
    if alpn:
        ctx.set_alpn_protocols(list(alpn))
    return ctx


def _probe_tls_once(host, port, sni, timeout=5.0, cafile=None, verify=True):
    started = time.monotonic()
    ctx = _make_ssl_context(cafile=cafile, verify=verify)
    with socket.create_connection((host, port), timeout=timeout) as raw:
        raw.settimeout(timeout)
        with ctx.wrap_socket(raw, server_hostname=sni) as tls:
            elapsed_ms = round((time.monotonic() - started) * 1000, 2)
            cert = tls.getpeercert() or {}
            not_after = cert.get('notAfter')
            days_left = None
            if not_after:
                expiry = datetime.datetime.strptime(not_after, '%b %d %H:%M:%S %Y %Z').replace(
                    tzinfo=datetime.timezone.utc
                )
                days_left = (expiry - datetime.datetime.now(datetime.timezone.utc)).days
            return {
                'tls_version': tls.version(),
                'alpn': tls.selected_alpn_protocol(),
                'cipher': (tls.cipher() or (None,))[0],
                'handshake_ms': elapsed_ms,
                'not_after': not_after,
                'cert_days_left': days_left,
            }


def _probe_unknown_sni_raw(host, port, sni='unmatched-vet.invalid', timeout=5.0):
    ctx = _make_ssl_context(verify=False)
    try:
        with socket.create_connection((host, port), timeout=timeout) as raw:
            raw.settimeout(timeout)
            with ctx.wrap_socket(raw, server_hostname=sni):
                return 'cert_served'
    except ssl.SSLError as exc:
        return f'tls_alert:{exc.reason or "error"}'
    except (ConnectionResetError, BrokenPipeError, EOFError):
        return 'closed'
    except OSError as exc:
        return f'io_error:{type(exc).__name__}'


def vet_domain(domain, expect_ip=None, port=443, timeout=6.0, cafile=None):
    domain = validate_domain(domain)
    warnings = []
    try:
        infos = socket.getaddrinfo(domain, port, socket.AF_INET, socket.SOCK_STREAM)
    except socket.gaierror as exc:
        return {
            'ok': False,
            'domain': domain,
            'ips': [],
            'error': f'DNS 解析失败：{exc}',
            'warnings': warnings,
        }
    ips = list(dict.fromkeys(info[4][0] for info in infos))
    cf_proxied = any(is_cloudflare_proxy_ip(ip) for ip in ips)
    if cf_proxied:
        warnings.append(
            '检测到 Cloudflare 小黄云代理 IP！MTProxy FakeTLS 必须关闭小黄云（仅 DNS / 灰云，TTL 建议 60s），否则握手必然失败且 60TB 流量违反 Cloudflare 条款。'
        )
    expect_ip_matched = None
    target_ip = ips[0]
    if expect_ip:
        validate_ipv4(expect_ip)
        expect_ip_matched = expect_ip in ips
        if expect_ip_matched:
            target_ip = expect_ip
        else:
            warnings.append(f'域名 A 记录 {",".join(ips)} 未包含本机公网 IP {expect_ip}。')

    tls_info = None
    tls_error = None
    try:
        tls_info = _probe_tls_once(target_ip, port, domain, timeout=timeout, cafile=cafile, verify=True)
    except (OSError, ssl.SSLError) as exc:
        tls_error = str(exc)

    unknown_probe = _probe_unknown_sni_raw(target_ip, port, 'unmatched-vet.invalid', timeout=timeout)
    origin_unknown_sni = 'mask' if unknown_probe == 'cert_served' else 'reject_handshake'
    ok = (
        bool(ips)
        and not cf_proxied
        and tls_info is not None
        and tls_info['tls_version'] == 'TLSv1.3'
        and (tls_info['cert_days_left'] is None or tls_info['cert_days_left'] > 0)
        and (expect_ip_matched is None or expect_ip_matched)
    )
    return {
        'ok': ok,
        'domain': domain,
        'ips': ips,
        'target_ip': target_ip,
        'cloudflare_proxied': cf_proxied,
        'expect_ip_matched': expect_ip_matched,
        'tls': tls_info,
        'tls_error': tls_error,
        'origin_unknown_sni': origin_unknown_sni,
        'recommended_unknown_sni_action': origin_unknown_sni,
        'warnings': warnings,
    }


def build_client_hello(sni, random_bytes=None, session_id=None):
    """Build a syntactically valid TLS 1.3 ClientHello with X25519 key_share and ALPN."""
    host_bytes = validate_domain(sni).encode('ascii')
    rand = random_bytes if random_bytes is not None else os.urandom(32)
    sid = session_id if session_id is not None else os.urandom(32)
    if len(rand) != 32 or len(sid) != 32:
        raise ValueError('random/session_id must be 32 bytes')

    def ext(ext_type, payload):
        return struct.pack('!HH', ext_type, len(payload)) + payload

    # server_name (0x0000)
    sni_entry = b'\x00' + struct.pack('!H', len(host_bytes)) + host_bytes
    ext_sni = ext(0x0000, struct.pack('!H', len(sni_entry)) + sni_entry)
    # supported_groups (0x000a): x25519 (0x001d), secp256r1 (0x0017)
    ext_groups = ext(0x000A, struct.pack('!HHH', 4, 0x001D, 0x0017))
    # signature_algorithms (0x000d)
    sigalgs = struct.pack('!HHHH', 0x0403, 0x0804, 0x0401, 0x0503)
    ext_sigalgs = ext(0x000D, struct.pack('!H', len(sigalgs)) + sigalgs)
    # application_layer_protocol_negotiation (0x0010): h2, http/1.1
    alpn_list = b'\x02h2\x08http/1.1'
    ext_alpn = ext(0x0010, struct.pack('!H', len(alpn_list)) + alpn_list)
    # supported_versions (0x002b): TLS 1.3 (0x0304)
    ext_versions = ext(0x002B, b'\x02\x03\x04')
    # key_share (0x0033): X25519 32-byte share
    ks_entry = struct.pack('!HH', 0x001D, 32) + hashlib.sha256(rand + b'ks').digest()
    ext_keyshare = ext(0x0033, struct.pack('!H', len(ks_entry)) + ks_entry)

    extensions = ext_sni + ext_groups + ext_sigalgs + ext_alpn + ext_versions + ext_keyshare
    ciphers = struct.pack('!HHH', 0x1301, 0x1302, 0x1303)
    body = (
        b'\x03\x03'
        + rand
        + struct.pack('!B', len(sid))
        + sid
        + struct.pack('!H', len(ciphers))
        + ciphers
        + b'\x01\x00'
        + struct.pack('!H', len(extensions))
        + extensions
    )
    handshake = b'\x01' + len(body).to_bytes(3, 'big') + body
    return b'\x16\x03\x01' + struct.pack('!H', len(handshake)) + handshake


def _raw_exchange(host, port, payload, timeout=5.0, max_bytes=1024):
    started = time.monotonic()
    with socket.create_connection((host, port), timeout=timeout) as sock:
        sock.settimeout(timeout)
        if payload:
            sock.sendall(payload)
        try:
            data = sock.recv(max_bytes)
        except (ConnectionResetError, BrokenPipeError):
            data = b''
        except TimeoutError:
            return None, round((time.monotonic() - started) * 1000, 2), 'timeout'
        return data, round((time.monotonic() - started) * 1000, 2), 'eof' if not data else 'data'


def _median_tls_ms(host, port, domain, cafile=None, timeout=5.0, samples=5):
    times = []
    last = None
    for _ in range(samples):
        info = _probe_tls_once(host, port, domain, timeout=timeout, cafile=cafile, verify=True)
        times.append(info['handshake_ms'])
        last = info
    return round(statistics.median(times), 2), last


def stealth_check(host, port, domain, decoy_host=None, decoy_port=None, cafile=None, timeout=5.0):
    domain = validate_domain(domain)
    vectors = {}

    # 1. Valid TLS 1.3 handshake + latency median
    proxy_ms = None
    try:
        proxy_ms, info = _median_tls_ms(host, port, domain, cafile=cafile, timeout=timeout, samples=5)
        if info['tls_version'] == 'TLSv1.3':
            vectors['tls13_valid'] = {
                'status': 'pass',
                'detail': f"TLSv1.3 握手成功，ALPN={info['alpn'] or 'none'}，中位耗时 {proxy_ms} ms，证书剩余 {info['cert_days_left']} 天",
                'median_ms': proxy_ms,
                'alpn': info['alpn'],
            }
        else:
            vectors['tls13_valid'] = {
                'status': 'fail',
                'detail': f"协商版本不是 TLS 1.3：{info['tls_version']}",
            }
    except (OSError, ssl.SSLError) as exc:
        vectors['tls13_valid'] = {'status': 'fail', 'detail': f'TLS 1.3 握手失败：{exc}'}

    # 2. Plaintext HTTP probe on TLS port
    http_probe = f'GET / HTTP/1.1\r\nHost: {domain}\r\nConnection: close\r\n\r\n'.encode('ascii')
    try:
        data, elapsed, kind = _raw_exchange(host, port, http_probe, timeout=timeout)
        if kind == 'data' and data.startswith(b'HTTP/1.'):
            status_line = data.split(b'\r\n', 1)[0].decode('ascii', 'replace')
            vectors['plaintext_http'] = {
                'status': 'pass',
                'detail': f'明文 HTTP 返回 {status_line}（{elapsed} ms，符合真实 HTTPS 端口行为）',
            }
        elif kind == 'eof':
            vectors['plaintext_http'] = {
                'status': 'warn',
                'detail': '明文 HTTP 被直接断开（0 字节）；建议启用 a stealth non-tls-fallback on 或本地 Nginx 伪装站。',
            }
        elif kind == 'timeout':
            vectors['plaintext_http'] = {'status': 'fail', 'detail': '明文 HTTP 探测超时无响应'}
        else:
            vectors['plaintext_http'] = {'status': 'warn', 'detail': f'明文 HTTP 返回非预期数据（{len(data)} 字节）'}
    except OSError as exc:
        vectors['plaintext_http'] = {'status': 'fail', 'detail': f'明文 HTTP 连接失败：{exc}'}

    # 3. Unknown SNI probe (+ parity vs decoy when available)
    proxy_unknown = _probe_unknown_sni_raw(host, port, 'unmatched-probe.invalid', timeout=timeout)
    decoy_unknown = None
    parity = None
    if decoy_host and decoy_port:
        decoy_unknown = _probe_unknown_sni_raw(decoy_host, decoy_port, 'unmatched-probe.invalid', timeout=timeout)
        parity = (proxy_unknown.split(':', 1)[0] == decoy_unknown.split(':', 1)[0])
        status = 'pass' if parity else 'warn'
        detail = f'未知 SNI 代理响应={proxy_unknown}，源站响应={decoy_unknown}'
    else:
        status = 'pass' if (proxy_unknown.startswith('tls_alert') or proxy_unknown in ('closed', 'cert_served')) else 'fail'
        detail = f'未知 SNI 响应={proxy_unknown}'
    vectors['unknown_sni'] = {'status': status, 'detail': detail, 'proxy': proxy_unknown, 'decoy': decoy_unknown, 'parity': parity}

    # 4. Random garbage bytes probe (allow Telemt's 5s mask_relay_idle_timeout_ms envelope)
    garbage_timeout = max(timeout, 6.5)
    try:
        data, elapsed, kind = _raw_exchange(host, port, os.urandom(64), timeout=garbage_timeout)
        leaked = bool(data) and any(tag in data.lower() for tag in (b'telemt', b'haproxy', b'mtproxy'))
        if leaked:
            vectors['random_garbage'] = {'status': 'fail', 'detail': '随机负载响应泄露了代理标识字符串'}
        elif kind == 'timeout':
            vectors['random_garbage'] = {'status': 'fail', 'detail': f'随机负载探测超过 {garbage_timeout:.1f} 秒未处置'}
        else:
            vectors['random_garbage'] = {'status': 'pass', 'detail': f'随机负载在 {elapsed} ms 内安全处置（{kind}，{len(data or b"")} 字节）'}
    except OSError as exc:
        vectors['random_garbage'] = {'status': 'fail', 'detail': f'随机负载探测异常：{exc}'}

    # 5. Exact ClientHello replay consistency
    hello = build_client_hello(domain, random_bytes=os.urandom(32), session_id=os.urandom(32))
    try:
        r1, t1, k1 = _raw_exchange(host, port, hello, timeout=timeout)
        r2, t2, k2 = _raw_exchange(host, port, hello, timeout=timeout)
        sig1 = (k1, r1[:1] if r1 else b'')
        sig2 = (k2, r2[:1] if r2 else b'')
        if 'timeout' in (k1, k2):
            vectors['clienthello_replay'] = {'status': 'fail', 'detail': '重放 ClientHello 探测超时'}
        elif sig1 == sig2:
            vectors['clienthello_replay'] = {
                'status': 'pass',
                'detail': f'两次重放响应形状一致（{k1}，{t1} ms / {t2} ms）',
            }
        else:
            vectors['clienthello_replay'] = {
                'status': 'warn',
                'detail': f'两次重放响应形状不同（{sig1} vs {sig2}）',
            }
    except OSError as exc:
        vectors['clienthello_replay'] = {'status': 'fail', 'detail': f'重放 ClientHello 探测失败：{exc}'}

    # 6. Slowloris empty socket bounded close
    empty_timeout = min(timeout * 3, 16.0)
    try:
        _, elapsed, kind = _raw_exchange(host, port, b'', timeout=empty_timeout, max_bytes=1)
        if kind == 'eof':
            vectors['slowloris_empty'] = {'status': 'pass', 'detail': f'空连接在 {elapsed} ms 内有界关闭'}
        elif kind == 'timeout':
            vectors['slowloris_empty'] = {'status': 'fail', 'detail': f'空连接保持超过 {empty_timeout:.1f} 秒未关闭'}
        else:
            vectors['slowloris_empty'] = {'status': 'warn', 'detail': f'空连接收到非预期数据（{elapsed} ms）'}
    except OSError as exc:
        vectors['slowloris_empty'] = {'status': 'pass', 'detail': f'空连接已被对端关闭（{type(exc).__name__}）'}

    # 7. Timing parity vs local/remote decoy (optional)
    if decoy_host and decoy_port and proxy_ms is not None:
        try:
            decoy_ms, _ = _median_tls_ms(decoy_host, decoy_port, domain, cafile=cafile, timeout=timeout, samples=5)
            delta = round(abs(proxy_ms - decoy_ms), 2)
            vectors['timing_parity'] = {
                'status': 'pass' if delta <= 50.0 else 'warn',
                'detail': f'代理中位 {proxy_ms} ms vs 伪装源站中位 {decoy_ms} ms（差值 {delta} ms）',
                'proxy_ms': proxy_ms,
                'decoy_ms': decoy_ms,
                'delta_ms': delta,
            }
        except (OSError, ssl.SSLError) as exc:
            vectors['timing_parity'] = {'status': 'warn', 'detail': f'无法直接测量伪装源站时延：{exc}'}

    passed = sum(1 for v in vectors.values() if v['status'] == 'pass')
    warned = sum(1 for v in vectors.values() if v['status'] == 'warn')
    failed = sum(1 for v in vectors.values() if v['status'] == 'fail')
    return {
        'ok': failed == 0,
        'host': host,
        'port': port,
        'domain': domain,
        'passed': passed,
        'warned': warned,
        'failed': failed,
        'vectors': vectors,
    }


def _normalize_server_names(domain, extra_domains=None):
    names = [validate_domain(domain)]
    for item in extra_domains or ():
        if not item:
            continue
        cleaned = validate_domain(item)
        if cleaned not in names:
            names.append(cleaned)
    return ' '.join(names)


def render_nginx_decoy(domain, cert, key, listens, webroot, http_port=None, extra_domains=None):
    all_domains = [validate_domain(domain)]
    for item in extra_domains or ():
        if not item:
            continue
        cleaned = validate_domain(item)
        if cleaned not in all_domains:
            all_domains.append(cleaned)
    server_names = ' '.join(all_domains)
    cert = validate_safe_path(cert, '证书')
    key = validate_safe_path(key, '私钥')
    webroot = validate_safe_path(webroot, '静态站点目录')
    if not listens:
        raise ValueError('至少需要一个监听地址')
    validated_listens = []
    for item in listens:
        host, sep, port_str = item.rpartition(':')
        if not sep or not port_str.isdecimal() or not 1 <= int(port_str) <= 65535:
            raise ValueError(f'监听地址无效：{item}')
        validate_ipv4(host)
        if host == '0.0.0.0':
            raise ValueError('伪装站禁止监听 0.0.0.0，仅允许回环或 WireGuard 地址')
        validated_listens.append(f'{host}:{int(port_str)}')
    default_listens = '\n'.join(f'    listen {addr} ssl default_server;' for addr in validated_listens)
    site_listens = '\n'.join(f'    listen {addr} ssl;' for addr in validated_listens)
    https_blocks = []
    for idx, d in enumerate(all_domains):
        doc_root = webroot if idx == 0 else f'{webroot}/sites/{d}'
        sites_guard = '\n    location ^~ /sites/ {\n        return 404;\n    }\n' if idx == 0 else ''
        https_blocks.append(f'''server {{
{site_listens}
    http2 on;
    server_name {d};

    ssl_certificate {cert};
    ssl_certificate_key {key};
    ssl_protocols TLSv1.3;
    ssl_ecdh_curve X25519:prime256v1:secp384r1;
    ssl_session_tickets on;
    ssl_session_timeout 1d;

    gzip on;
    gzip_types text/plain text/css application/json image/svg+xml;

    server_tokens off;
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Content-Type-Options nosniff always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;

    root {doc_root};
    index index.html;

    error_page 404 /404.html;
    location = /404.html {{
        internal;
    }}
{sites_guard}
    location /assets/ {{
        add_header Cache-Control "public, max-age=86400" always;
        try_files $uri =404;
    }}

    location / {{
        try_files $uri $uri/ =404;
    }}
}}''')
    https_section = '\n\n'.join(https_blocks)
    http_block = ''
    if http_port is not None:
        if not 1 <= int(http_port) <= 65535:
            raise ValueError('HTTP 端口无效')
        http_block = f'''
server {{
    listen {int(http_port)} default_server;
    server_name _;
    server_tokens off;
    return 444;
}}

server {{
    listen {int(http_port)};
    server_name {server_names};
    server_tokens off;

    location /.well-known/acme-challenge/ {{
        root {webroot};
    }}

    location / {{
        return 301 https://$host$request_uri;
    }}
}}
'''
    return f'''# Managed by Telemt Dual-Hop
server {{
{default_listens}
    server_name _;
    ssl_reject_handshake on;
}}

{https_section}
{http_block}'''


def render_nginx_acme_http(domain, webroot, http_port=80, extra_domains=None):
    server_names = _normalize_server_names(domain, extra_domains)
    webroot = validate_safe_path(webroot, '静态站点目录')
    if not 1 <= int(http_port) <= 65535:
        raise ValueError('HTTP 端口无效')
    return f'''# Managed by Telemt Dual-Hop (temporary ACME HTTP-01)
server {{
    listen {int(http_port)} default_server;
    server_name _;
    server_tokens off;
    return 444;
}}

server {{
    listen {int(http_port)};
    server_name {server_names};
    server_tokens off;

    location /.well-known/acme-challenge/ {{
        root {webroot};
    }}

    location / {{
        return 444;
    }}
}}
'''


def _decoy_archetype(domain, exclude_arch=None, exclude_palette=None):
    import hashlib
    digest = hashlib.sha256(domain.encode('ascii')).digest()
    palettes = [
        ('#0f172a', '#2563eb', '#f8fafc', '#e2e8f0', '#475569'),
        ('#18181b', '#0f766e', '#fafafa', '#e4e4e7', '#52525b'),
        ('#1e293b', '#4f46e5', '#f9fafb', '#e5e7eb', '#4b5563'),
        ('#1c1917', '#b45309', '#fafaf9', '#e7e5e4', '#57534e'),
    ]
    archetypes = [
        {
            'kind': 'Service Status',
            'tagline': 'Operational updates, scheduled maintenance, and regional availability.',
            'lead': 'Core APIs, webhooks, and static asset pipelines are running within expected latency budgets.',
            'badge': 'All Systems Operational',
            'nav': ('Overview', 'Components', 'Changelog', 'Contact'),
            'rows': [
                ('Public REST API', 'Operational', '99.98%'),
                ('Edge Asset Delivery', 'Operational', '99.99%'),
                ('Event Webhook Queue', 'Operational', '99.95%'),
                ('Scheduled Batch Jobs', 'Operational', '99.97%'),
            ],
            'notes': [
                ('TLS policy updated', 'Standardized HTTPS cipher negotiation and enabled strict transport headers across all edge endpoints.'),
                ('Cache efficiency review', 'Reduced origin read amplification by tuning immutable asset headers and compression thresholds.'),
                ('Database maintenance complete', 'Routine index compaction and read-replica failover drill completed with zero downtime.'),
            ],
        },
        {
            'kind': 'Developer Docs',
            'tagline': 'Reference guides, client SDK conventions, and integration checklists.',
            'lead': 'Build reliable integrations using versioned JSON payloads, idempotency keys, and exponential backoff.',
            'badge': 'Docs v3.4',
            'nav': ('Quickstart', 'Authentication', 'Webhooks', 'Limits'),
            'rows': [
                ('GET /v3/health', 'JSON', 'Unauthenticated'),
                ('POST /v3/events', 'JSON', 'Bearer Token'),
                ('GET /v3/resources', 'Paginated', 'Bearer Token'),
                ('DELETE /v3/jobs/{id}', 'Async 202', 'Write Scope'),
            ],
            'notes': [
                ('Rate limit headers', 'Responses include remaining quota and reset timestamps so clients can pace retries smoothly.'),
                ('Idempotent writes', 'Supply a client-generated Idempotency-Key header on POST requests to avoid duplicate processing.'),
                ('Pagination cursors', 'Prefer opaque cursor tokens over numeric offsets for consistent reads on active datasets.'),
            ],
        },
        {
            'kind': 'Engineering Notes',
            'tagline': 'Architecture memos, reliability postmortems, and performance benchmarks.',
            'lead': 'Concise notes from maintaining small, predictable Linux services with minimal moving parts.',
            'badge': 'Field Notes',
            'nav': ('Articles', 'Runbooks', 'Benchmarks', 'Archive'),
            'rows': [
                ('Tail latency budgeting', 'Networking', 'Published'),
                ('Safe rolling reloads', 'Operations', 'Published'),
                ('Structured log rotation', 'Observability', 'Published'),
                ('Capacity headroom math', 'Planning', 'Draft'),
            ],
            'notes': [
                ('Keep configuration declarative', 'Generate service configs from validated inputs, keep atomic backups, and fail closed on syntax errors.'),
                ('Measure p99 alongside averages', 'Throughput averages hide queuing spikes; track socket retransmits and handshake latency together.'),
                ('Design for clean restarts', 'Graceful reload paths and bounded shutdown timeouts prevent stale listeners during routine updates.'),
            ],
        },
        {
            'kind': 'Infrastructure Portal',
            'tagline': 'Platform summary, release cadence, and operational contacts.',
            'lead': 'Lightweight documentation and release information for hosted web and data processing services.',
            'badge': 'Platform Online',
            'nav': ('Summary', 'Releases', 'Security', 'Support'),
            'rows': [
                ('US-West Region', 'Healthy', 'Low Load'),
                ('US-East Region', 'Healthy', 'Normal Load'),
                ('Certificate Automation', 'Active', 'Auto-Renew'),
                ('Telemetry Pipeline', 'Healthy', 'Synced'),
            ],
            'notes': [
                ('Quarterly security baseline', 'Automated dependency audits, least-privilege service accounts, and loopback-only management endpoints.'),
                ('Backup verification', 'Encrypted snapshots are checksum-verified and restore-tested on isolated hosts every month.'),
                ('Maintenance window', 'Non-disruptive updates roll out continuously; disruptive kernel updates require scheduled approval.'),
            ],
        },
    ]
    prefix = domain.split('.', 1)[0].lower()
    if prefix in ('status', 'health', 'uptime', 'monitor', 'ping'):
        arch_idx = 0
    elif prefix in ('docs', 'doc', 'dev', 'api', 'sdk', 'ref', 'wiki', 'help', 'guide'):
        arch_idx = 1
    elif prefix in ('blog', 'notes', 'news', 'post', 'log', 'eng', 'journal', 'www'):
        arch_idx = 2
    elif prefix in ('portal', 'app', 'cloud', 'infra', 'console', 'cdn', 'static', 'assets', 'hub'):
        arch_idx = 3
    else:
        arch_idx = digest[0] % len(archetypes)
    pal_idx = digest[1] % len(palettes)
    if exclude_arch is not None and arch_idx == exclude_arch:
        arch_idx = (arch_idx + 1) % len(archetypes)
    if exclude_palette is not None and pal_idx == exclude_palette:
        pal_idx = (pal_idx + 1) % len(palettes)
    return archetypes[arch_idx], palettes[pal_idx], int(digest[2] % 900 + 100), arch_idx, pal_idx


def _write_single_decoy_site(domain, target_dir, arch, palette, build_num):
    fg, accent, bg, border, muted = palette
    host_label = domain
    parent_parts = domain.split('.')
    brand = parent_parts[-2].capitalize() if len(parent_parts) >= 2 else domain.capitalize()
    initial = brand[:1].upper() or 'S'
    nav_html = ''.join(f'<a href="#section-{i}">{label}</a>' for i, label in enumerate(arch['nav']))
    rows_html = ''.join(
        f'<tr><td>{c1}</td><td><span class="pill">{c2}</span></td><td class="num">{c3}</td></tr>'
        for c1, c2, c3 in arch['rows']
    )
    notes_html = ''.join(
        f'<article class="card"><h3>{title}</h3><p>{body}</p></article>'
        for title, body in arch['notes']
    )
    css = f'''*, *::before, *::after {{ box-sizing: border-box; }}
body {{
  margin: 0;
  font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
  color: {fg};
  background: {bg};
  line-height: 1.6;
}}
.wrap {{ max-width: 920px; margin: 0 auto; padding: 0 24px; }}
header {{
  background: #ffffff;
  border-bottom: 1px solid {border};
}}
.topbar {{
  display: flex;
  align-items: center;
  justify-content: space-between;
  height: 64px;
}}
.brand {{
  display: inline-flex;
  align-items: center;
  gap: 10px;
  font-weight: 700;
  font-size: 1.05rem;
  color: {fg};
  text-decoration: none;
}}
.logo {{
  width: 28px;
  height: 28px;
  border-radius: 7px;
  background: {accent};
  color: #ffffff;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-size: 0.9rem;
}}
nav a {{
  color: {muted};
  text-decoration: none;
  margin-left: 20px;
  font-size: 0.92rem;
}}
nav a:hover {{ color: {accent}; }}
.hero {{ padding: 48px 0 32px; }}
.badge {{
  display: inline-block;
  font-size: 0.78rem;
  font-weight: 600;
  color: {accent};
  background: #ffffff;
  border: 1px solid {border};
  border-radius: 999px;
  padding: 4px 12px;
  margin-bottom: 16px;
}}
h1 {{ margin: 0 0 12px; font-size: 2rem; line-height: 1.25; letter-spacing: -0.02em; }}
.lead {{ color: {muted}; font-size: 1.05rem; max-width: 660px; margin: 0; }}
section {{ padding: 20px 0; }}
h2 {{ font-size: 1.15rem; margin: 0 0 14px; }}
.panel {{
  background: #ffffff;
  border: 1px solid {border};
  border-radius: 10px;
  overflow: hidden;
}}
table {{ width: 100%; border-collapse: collapse; font-size: 0.94rem; }}
th, td {{ text-align: left; padding: 12px 16px; border-bottom: 1px solid {border}; }}
tr:last-child td {{ border-bottom: 0; }}
th {{ color: {muted}; font-weight: 600; font-size: 0.82rem; text-transform: uppercase; letter-spacing: 0.04em; }}
.num {{ text-align: right; color: {muted}; font-variant-numeric: tabular-nums; }}
.pill {{
  display: inline-block;
  font-size: 0.78rem;
  padding: 2px 9px;
  border-radius: 999px;
  border: 1px solid {border};
  color: {fg};
  background: {bg};
}}
.grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 16px; }}
.card {{
  background: #ffffff;
  border: 1px solid {border};
  border-radius: 10px;
  padding: 18px 20px;
}}
.card h3 {{ margin: 0 0 8px; font-size: 0.98rem; }}
.card p {{ margin: 0; color: {muted}; font-size: 0.9rem; }}
footer {{
  margin-top: 40px;
  padding: 24px 0 40px;
  border-top: 1px solid {border};
  color: {muted};
  font-size: 0.85rem;
  display: flex;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 8px;
}}
.err {{ padding: 80px 0; text-align: center; }}
.err a {{ color: {accent}; text-decoration: none; font-weight: 600; }}
@media (max-width: 600px) {{
  nav {{ display: none; }}
  h1 {{ font-size: 1.55rem; }}
}}
'''
    favicon = (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
        f'<rect width="32" height="32" rx="7" fill="{accent}"/>'
        f'<text x="16" y="21" text-anchor="middle" font-family="system-ui,sans-serif" '
        f'font-size="16" font-weight="700" fill="#ffffff">{initial}</text></svg>\n'
    )
    index_html = f'''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{brand} — {arch['kind']}</title>
  <meta name="description" content="{arch['tagline']}">
  <link rel="icon" type="image/svg+xml" href="/favicon.svg">
  <link rel="stylesheet" href="/assets/style.css">
</head>
<body>
  <header>
    <div class="wrap topbar">
      <a class="brand" href="/"><span class="logo">{initial}</span><span>{brand}</span></a>
      <nav>{nav_html}</nav>
    </div>
  </header>
  <main class="wrap">
    <div class="hero" id="section-0">
      <span class="badge">{arch['badge']}</span>
      <h1>{arch['kind']}</h1>
      <p class="lead">{arch['lead']}</p>
    </div>
    <section id="section-1">
      <h2>Overview</h2>
      <div class="panel">
        <table>
          <thead><tr><th>Item</th><th>State</th><th class="num">Metric</th></tr></thead>
          <tbody>{rows_html}</tbody>
        </table>
      </div>
    </section>
    <section id="section-2">
      <h2>Recent Updates</h2>
      <div class="grid">{notes_html}</div>
    </section>
  </main>
  <footer class="wrap" id="section-3">
    <span>{host_label}</span>
    <span>v{build_num // 100}.{(build_num // 10) % 10}.{build_num % 10} · {brand}</span>
  </footer>
</body>
</html>
'''
    not_found_html = f'''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>404 — Not Found</title>
  <link rel="icon" type="image/svg+xml" href="/favicon.svg">
  <link rel="stylesheet" href="/assets/style.css">
</head>
<body>
  <main class="wrap err">
    <h1>404</h1>
    <p class="lead" style="margin: 0 auto 20px;">The requested resource could not be found on {host_label}.</p>
    <a href="/">Return to overview</a>
  </main>
</body>
</html>
'''
    robots_txt = 'User-agent: *\nDisallow: /internal/\nAllow: /\n'

    assets_dir = os.path.join(target_dir, 'assets')
    os.makedirs(assets_dir, mode=0o755, exist_ok=True)
    os.chmod(target_dir, 0o755)
    os.chmod(assets_dir, 0o755)
    files = {
        os.path.join(target_dir, 'index.html'): index_html,
        os.path.join(target_dir, '404.html'): not_found_html,
        os.path.join(target_dir, 'robots.txt'): robots_txt,
        os.path.join(target_dir, 'favicon.svg'): favicon,
        os.path.join(assets_dir, 'style.css'): css,
    }
    for path, content in files.items():
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(content)
        os.chmod(path, 0o644)


def write_decoy_site(domain, webroot, extra_domains=None):
    domain = validate_domain(domain)
    webroot = validate_safe_path(webroot, '静态站点目录')
    extra_list = []
    for item in extra_domains or ():
        if not item:
            continue
        cleaned = validate_domain(item)
        if cleaned != domain and cleaned not in extra_list:
            extra_list.append(cleaned)
    arch, palette, build_num, primary_arch_idx, primary_pal_idx = _decoy_archetype(domain)
    _write_single_decoy_site(domain, webroot, arch, palette, build_num)
    if extra_list:
        sites_root = os.path.join(webroot, 'sites')
        os.makedirs(sites_root, mode=0o755, exist_ok=True)
        os.chmod(sites_root, 0o755)
        for extra in extra_list:
            sub_dir = os.path.join(sites_root, extra)
            e_arch, e_palette, e_build, _, _ = _decoy_archetype(
                extra, exclude_arch=primary_arch_idx, exclude_palette=primary_pal_idx
            )
            _write_single_decoy_site(extra, sub_dir, e_arch, e_palette, e_build)
    return arch['kind']


def default_decoy_html(domain):
    domain = validate_domain(domain)
    return f'''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{domain}</title>
  <style>
    body {{ font-family: system-ui, -apple-system, sans-serif; max-width: 640px; margin: 12vh auto; padding: 0 24px; color: #222; line-height: 1.6; }}
    h1 {{ font-size: 1.6rem; font-weight: 600; margin-bottom: 0.4rem; }}
    p {{ color: #555; }}
    .meta {{ font-size: 0.85rem; color: #888; margin-top: 2rem; border-top: 1px solid #eee; padding-top: 1rem; }}
  </style>
</head>
<body>
  <h1>{domain}</h1>
  <p>Static documentation endpoint. All services are operating normally.</p>
  <div class="meta">Status: OK</div>
</body>
</html>
'''


def _print_vet(res, as_json):
    if as_json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
        return
    print(f"域名体检：{res['domain']}  结果：{'通过' if res['ok'] else '未通过'}")
    print(f"  A 记录：{', '.join(res.get('ips') or []) or '无'}")
    if res.get('cloudflare_proxied'):
        print('  [警告] 检测到 Cloudflare 小黄云代理 IP！')
    if res.get('tls'):
        t = res['tls']
        print(f"  TLS：{t['tls_version']} / ALPN={t['alpn']} / 握手 {t['handshake_ms']} ms / 证书剩余 {t['cert_days_left']} 天")
    elif res.get('tls_error'):
        print(f"  TLS 错误：{res['tls_error']}")
    if res.get('recommended_unknown_sni_action'):
        print(f"  未知 SNI 源站行为：{res['origin_unknown_sni']}（推荐 unknown_sni_action = \"{res['recommended_unknown_sni_action']}\"）")
    for w in res.get('warnings') or ():
        print(f'  [注意] {w}')


def _print_stealth_check(res, as_json):
    if as_json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
        return
    labels = {
        'tls13_valid': '1. 合法 TLS 1.3 握手',
        'plaintext_http': '2. 明文 HTTP 探测',
        'unknown_sni': '3. 未知 SNI 探测',
        'random_garbage': '4. 随机垃圾负载',
        'clienthello_replay': '5. ClientHello 重放',
        'slowloris_empty': '6. 慢速空连接',
        'timing_parity': '7. 时延一致性',
    }
    badge = {'pass': '通过', 'warn': '提醒', 'fail': '失败'}
    print(f"主动探测自检：{res['host']}:{res['port']} (SNI={res['domain']})")
    for key, label in labels.items():
        if key in res['vectors']:
            item = res['vectors'][key]
            print(f"  [{badge[item['status']]}] {label}：{item['detail']}")
    print(f"汇总：通过 {res['passed']} / 提醒 {res['warned']} / 失败 {res['failed']}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)

    p_vet = sub.add_parser('vet-domain')
    p_vet.add_argument('domain')
    p_vet.add_argument('--expect-ip')
    p_vet.add_argument('--port', type=int, default=443)
    p_vet.add_argument('--cafile')
    p_vet.add_argument('--json', action='store_true')

    p_chk = sub.add_parser('stealth-check')
    p_chk.add_argument('--host', required=True)
    p_chk.add_argument('--port', type=int, required=True)
    p_chk.add_argument('--domain', required=True)
    p_chk.add_argument('--decoy-host')
    p_chk.add_argument('--decoy-port', type=int)
    p_chk.add_argument('--cafile')
    p_chk.add_argument('--timeout', type=float, default=5.0)
    p_chk.add_argument('--json', action='store_true')

    p_ngx = sub.add_parser('render-nginx-decoy')
    p_ngx.add_argument('--domain', required=True)
    p_ngx.add_argument('--cert', required=True)
    p_ngx.add_argument('--key', required=True)
    p_ngx.add_argument('--listen', action='append', required=True)
    p_ngx.add_argument('--webroot', required=True)
    p_ngx.add_argument('--http-port', type=int)
    p_ngx.add_argument('--extra-domain', action='append', default=[])
    p_ngx.add_argument('--html', action='store_true')

    p_san = sub.add_parser('sanitize-domain')
    p_san.add_argument('domain')

    p_dns = sub.add_parser('dns-check')
    p_dns.add_argument('domain')
    p_dns.add_argument('--expect-ip')
    p_dns.add_argument('--json', action='store_true')

    p_acme = sub.add_parser('render-nginx-acme')
    p_acme.add_argument('--domain', required=True)
    p_acme.add_argument('--webroot', required=True)
    p_acme.add_argument('--http-port', type=int, default=80)
    p_acme.add_argument('--extra-domain', action='append', default=[])

    p_cert = sub.add_parser('cert-days')
    p_cert.add_argument('cert_path')

    p_site = sub.add_parser('render-decoy-site')
    p_site.add_argument('--domain', required=True)
    p_site.add_argument('--webroot', required=True)
    p_site.add_argument('--extra-domain', action='append', default=[])

    args = parser.parse_args(argv)
    try:
        if args.cmd == 'vet-domain':
            res = vet_domain(args.domain, expect_ip=args.expect_ip, port=args.port, cafile=args.cafile)
            _print_vet(res, args.json)
            return 0 if res['ok'] else 1
        if args.cmd == 'stealth-check':
            res = stealth_check(
                args.host, args.port, args.domain,
                decoy_host=args.decoy_host, decoy_port=args.decoy_port,
                cafile=args.cafile, timeout=args.timeout,
            )
            _print_stealth_check(res, args.json)
            return 0 if res['ok'] else 1
        if args.cmd == 'render-nginx-decoy':
            if args.html:
                sys.stdout.write(default_decoy_html(args.domain))
            else:
                sys.stdout.write(render_nginx_decoy(args.domain, args.cert, args.key, args.listen, args.webroot, args.http_port, extra_domains=args.extra_domain))
            return 0
        if args.cmd == 'sanitize-domain':
            print(sanitize_domain(args.domain))
            return 0
        if args.cmd == 'dns-check':
            res = check_domain_dns(args.domain, expect_ip=args.expect_ip)
            if args.json:
                print(json.dumps(res, ensure_ascii=False, indent=2))
            else:
                ips_str = ', '.join(res['ips']) or '无'
                print(f"域名 {res['domain']} -> A 记录: {ips_str} ({res['status']})")
            return 0 if res['ok'] else 1
        if args.cmd == 'render-nginx-acme':
            sys.stdout.write(render_nginx_acme_http(args.domain, args.webroot, args.http_port, extra_domains=args.extra_domain))
            return 0
        if args.cmd == 'cert-days':
            print(cert_days_left(args.cert_path))
            return 0
        if args.cmd == 'render-decoy-site':
            print(write_decoy_site(args.domain, args.webroot, extra_domains=args.extra_domain))
            return 0
    except ValueError as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_STEALTH_PY
}

write_telemt_config() {
  local bind_ip=$1 bind_port=$2 api_port=$3 public_port=$4
  local config="${TDH_CONFIG_DIR}/telemt.toml" work="${TDH_WORK_ROOT}/telemt" tmp
  local proxy_settings='proxy_protocol = false' extra_domain="" extra_user=""
  local idle_timeout=12 handshake_timeout=12 upstream_mode upstream_block='use_middle_proxy = false'
  local mem_mb pool_size
  local domain_a=$TDH_DOMAIN_A domain_b=$TDH_DOMAIN_B public_host=$ENTRY_PUBLIC_IP
  local mask_port=443 extra_censorship="" resolved_sni_action
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  local mask_settings="mask_dynamic = false
mask_host = \"${TDH_DOMAIN_A}\"
unknown_sni_action = \"reject_handshake\""
  load_stealth_policy
  if (( STEALTH_ACTIVE )); then
    domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
    public_host=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
  fi
  upstream_mode=$(load_upstream_mode)
  if [[ $upstream_mode == me ]]; then
    mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 1024)
    [[ $mem_mb =~ ^[0-9]+$ ]] || mem_mb=1024
    if (( 10#$mem_mb <= 1536 )); then pool_size=2; else pool_size=4; fi
    upstream_block="use_middle_proxy = true
me2dc_fallback = true
me2dc_fast = true
middle_proxy_pool_size = ${pool_size}"
  fi
  if [[ $TDH_ROLE != direct ]]; then
    proxy_settings="proxy_protocol = true
proxy_protocol_header_timeout_ms = 500
proxy_protocol_trusted_cidrs = [\"${ENTRY_WG_IP}/32\"]"
    extra_domain=$'\n'"tls_domains = [\"${domain_b}\"]"
    extra_user=$'\n'"line_b = \"${SECRET_B}\""
    idle_timeout=15 handshake_timeout=15
    mask_settings='mask_dynamic = true
unknown_sni_action = "mask"'
  fi
  if (( STEALTH_ACTIVE )); then
    if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
      mask_port=$STEALTH_DECOY_PORT
      if [[ $STEALTH_UNKNOWN_SNI_ACTION == auto ]]; then
        resolved_sni_action=reject_handshake
      else
        resolved_sni_action=$STEALTH_UNKNOWN_SNI_ACTION
      fi
      mask_settings="mask_dynamic = false
mask_host = \"${STEALTH_DECOY_HOST}\"
unknown_sni_action = \"${resolved_sni_action}\""
    else
      if [[ $STEALTH_UNKNOWN_SNI_ACTION == auto ]]; then
        if [[ $TDH_ROLE == direct ]]; then resolved_sni_action=reject_handshake; else resolved_sni_action=mask; fi
      else
        resolved_sni_action=$STEALTH_UNKNOWN_SNI_ACTION
      fi
      if [[ $TDH_ROLE == direct ]]; then
        mask_settings="mask_dynamic = false
mask_host = \"${domain_a}\"
unknown_sni_action = \"${resolved_sni_action}\""
      else
        mask_settings="mask_dynamic = true
unknown_sni_action = \"${resolved_sni_action}\""
      fi
    fi
    if [[ $STEALTH_TLS_TICKETS == 1 || $STEALTH_TLS_TICKETS == 2 ]]; then
      extra_censorship+=$'\n'"tls_new_session_tickets = ${STEALTH_TLS_TICKETS}"
    fi
    if [[ $STEALTH_TIMING_NORM == 1 ]]; then
      if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
        extra_censorship+=$'\n'"server_hello_delay_min_ms = 2"$'\n'"server_hello_delay_max_ms = 10"$'\n'"mask_timing_normalization_enabled = true"$'\n'"mask_timing_normalization_floor_ms = 3"$'\n'"mask_timing_normalization_ceiling_ms = 14"$'\n'"mask_shape_hardening = true"$'\n'"mask_shape_above_cap_blur = true"
      else
        extra_censorship+=$'\n'"server_hello_delay_min_ms = 8"$'\n'"server_hello_delay_max_ms = 24"$'\n'"mask_timing_normalization_enabled = true"$'\n'"mask_timing_normalization_floor_ms = 8"$'\n'"mask_timing_normalization_ceiling_ms = 30"$'\n'"mask_shape_hardening = true"$'\n'"mask_shape_above_cap_blur = true"
      fi
    fi
  fi
  validate_connection_limit "${BACKEND_MAX_CONNECTIONS:-}" || die "后端容量上限无效。"
  validate_direct_buffer_budget "${BACKEND_BUFFER_BUDGET_BYTES:-}" || die "Direct-DC 缓冲预算无效。"
  install -d -o telemt -g telemt -m 0750 "$work" "${work}/tlsfront"
  tmp=$(mktemp "${TDH_CONFIG_DIR}/telemt.XXXXXX")
  cat >"$tmp" <<EOF
[general]
config_strict = true
fast_mode = true
tg_connect = 4
upstream_connect_retry_attempts = 2
upstream_connect_budget_ms = 9000
${upstream_block}
beobachten = false
log_level = "normal"
direct_relay_buffer_budget_max_bytes = ${BACKEND_BUFFER_BUDGET_BYTES}

[general.modes]
classic = false
secure = false
tls = true

[general.links]
show = "*"
public_host = "${public_host}"
public_port = ${public_port}

[server]
port = ${bind_port}
max_connections = ${BACKEND_MAX_CONNECTIONS}
listen_backlog = 4096
${proxy_settings}

[server.conntrack_control]
inline_conntrack_control = false

[timeouts]
client_first_byte_idle_secs = ${idle_timeout}
client_handshake = ${handshake_timeout}
client_keepalive = 20
client_ack = 90

[server.api]
enabled = true
listen = "127.0.0.1:${api_port}"
whitelist = ["127.0.0.1/32", "::1/128"]
auth_header = "Bearer ${API_TOKEN}"
read_only = true
minimal_runtime_enabled = false
minimal_runtime_cache_ttl_ms = 1000

[[server.listeners]]
ip = "${bind_ip}"

[network]
ipv4 = true
ipv6 = false
prefer = 4

[censorship]
tls_domain = "${domain_a}"${extra_domain}
mask = true
mask_port = ${mask_port}
${mask_settings}
tls_emulation = true
tls_front_dir = "tlsfront"${extra_censorship}

[access.users]
line_a = "${SECRET_A}"${extra_user}

[[upstreams]]
type = "direct"
weight = 1
enabled = true
EOF
  chown root:telemt "$tmp"
  chmod 0640 "$tmp"
  mv -f "$tmp" "$config"
}

write_telemt_unit() {
  local interface=${1:-} unit=telemt-dual-hop-telemt.service description='Telemt Dual-Hop backend'
  local network_order=network-online.target capability="" requirement=""
  local restart_policy='RestartSec=5s'
  local mem_high mem_max
  read -r mem_high mem_max < <(calculate_service_memory_limits) || die "无法计算服务内存上限。"
  local config="${TDH_CONFIG_DIR}/telemt.toml" work="${TDH_WORK_ROOT}/telemt"
  if [[ $TDH_ROLE == direct ]]; then
    unit=$TDH_DIRECT_UNIT description='Telemt standalone MTProxy' capability=CAP_NET_BIND_SERVICE
    restart_policy='RestartSec=1s
RestartSteps=4
RestartMaxDelaySec=15s'
  else
    network_order+=" wg-quick@${interface}.service"
    requirement=$'\n'"Requires=wg-quick@${interface}.service"
  fi
  cat >"/etc/systemd/system/${unit}" <<EOF
[Unit]
Description=${description}
Wants=network-online.target
After=${network_order}${requirement}
StartLimitIntervalSec=0

[Service]
Type=simple
User=telemt
Group=telemt
WorkingDirectory=${work}
ExecStart=${TDH_BIN} ${config}
Restart=always
${restart_policy}
UMask=0077
LogRateLimitIntervalSec=30s
LogRateLimitBurst=200
LimitNOFILE=262144
MemoryHigh=${mem_high}
MemoryMax=${mem_max}
NoNewPrivileges=true
CapabilityBoundingSet=${capability}
AmbientCapabilities=${capability}
PrivateTmp=true
PrivateDevices=true
ProtectSystem=strict
ProtectHome=true
ProtectKernelTunables=true
ProtectKernelModules=true
ProtectControlGroups=true
RestrictSUIDSGID=true
RestrictAddressFamilies=AF_UNIX AF_INET AF_NETLINK
LockPersonality=true
ReadWritePaths=${work}

[Install]
WantedBy=multi-user.target
EOF
  chmod 0644 "/etc/systemd/system/${unit}"
}

write_health_agent() {
  local bind_ip=$1 interface=$2
  install -d -m 0755 /usr/local/lib/telemt-dual-hop
  printf '%s\n' "$API_TOKEN" | write_private_file "${TDH_CONFIG_DIR}/api.token" 0640
  chown root:telemt "${TDH_CONFIG_DIR}/api.token"
  cat >/usr/local/lib/telemt-dual-hop/health_agent.py <<'PY'
#!/usr/bin/env python3
import concurrent.futures, json, os, selectors, socket, threading, time, urllib.error, urllib.request
from http.client import HTTPException

BIND = os.environ["TDH_BIND_IP"]
with open(os.environ["TDH_API_TOKEN_FILE"], encoding="ascii") as token_file:
    API_TOKEN = token_file.read().strip()
AGENT_PORT = int(os.environ["TDH_AGENT_PORT"])
API_PORT = int(os.environ["TDH_API_PORT"])
TELEMT_PORT = int(os.environ.get("TDH_TELEMT_PORT", "24431"))
DCS = tuple(value for value in os.environ["TDH_DC_IPV4"].split(",") if value)
DC_PORT = int(os.environ["TDH_DC_PORT"])
API_READY = False
DC_READY = False
API_CHECKED = None
DC_CHECKED = None
API_MAX_AGE = 5
DC_MAX_AGE = 25
# Progress deadlines cover the complete check, not each socket read. A peer
# sending a byte before every urllib timeout can otherwise strand a live thread.
API_PROGRESS_TIMEOUT = 15
DC_PROGRESS_TIMEOUT = 45
READY_LOCK = threading.Lock()
sel = selectors.DefaultSelector()
sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
sock.bind((BIND, AGENT_PORT)); sock.listen(64); sock.setblocking(False)
sel.register(sock, selectors.EVENT_READ)

def healthy(http, api_port):
    request = urllib.request.Request(
        f"http://127.0.0.1:{api_port}/v1/health/ready",
        headers={"Authorization": f"Bearer {API_TOKEN}"},
    )
    try:
        with http.open(request, timeout=2) as response:
            raw = response.read(16385)
            if len(raw) > 16384:
                return False
            payload = json.loads(raw)
        return (response.status == 200 and isinstance(payload, dict) and payload.get("ok") is True
                and isinstance(payload.get("data"), dict) and payload["data"].get("ready") is True)
    except urllib.error.HTTPError as error:
        error.close()
        return False
    except (OSError, ValueError, urllib.error.URLError, HTTPException):
        return False

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        # A local readiness endpoint must not forward its bearer token elsewhere.
        return None


class HealthGate:
    """Consecutive samples plus a down-state cooldown; stale results expire separately."""
    def __init__(self, fall, rise, cooldown):
        self.fall, self.rise, self.cooldown = fall, rise, cooldown
        self.up = False
        self.good = self.bad = 0
        self.retry_after = 0

    def sample(self, good, now):
        if good:
            self.bad = 0
            self.good += 1
            if self.good >= self.rise and now >= self.retry_after:
                self.up = True
        else:
            self.good = 0
            self.bad += 1
            if self.up and self.bad >= self.fall:
                self.up = False
                self.retry_after = now + self.cooldown
        return self.up


def dc_quorum(results):
    # One impaired DC must not evict a backend serving the other DCs.
    # This TCP reachability vote is NOT an MTProto or per-DC protocol guarantee.
    results = tuple(results)
    return bool(results) and sum(value is True for value in results) >= len(results) // 2 + 1


def listener_alive():
    # Non-invasive check: opening a raw TCP connection to the PROXYv2 listener
    # every second logs proxy_protocol_untrusted and pollutes bad-connect stats.
    return listener_matches_account(TELEMT_PORT, BIND)


def listener_matches_account(port, ip="127.0.0.1"):
    # Both production units run as telemt. Check the listening UID without
    # granting the health agent root or executing a helper on every tick.
    try:
        octets = ip.split(".")
        if len(octets) != 4 or not all(o.isascii() and o.isdecimal() and 0 <= int(o) <= 255 for o in octets):
            return False
        expected = f"{''.join(f'{int(o):02X}' for o in reversed(octets))}:{port:04X}"
        with open("/proc/net/tcp", encoding="ascii") as table:
            next(table, None)
            for line in table:
                fields = line.split()
                if len(fields) < 10:
                    return False
                if fields[3] != "0A":
                    # The kernel lists listening sockets before established ones.
                    break
                if fields[1] == expected:
                    return int(fields[7]) == os.geteuid()
    except (OSError, ValueError):
        pass
    return False


def monitor_api():
    global API_READY, API_CHECKED
    # Never inherit HTTP(S)_PROXY for the loopback API or expose its bearer token.
    http = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
    gate = HealthGate(fall=3, rise=2, cooldown=10)
    while True:
        current = listener_matches_account(API_PORT) and healthy(http, API_PORT) and listener_alive()
        with READY_LOCK:
            API_CHECKED = time.monotonic()
            API_READY = gate.sample(current, API_CHECKED)
        time.sleep(1)

def probe_dc(address):
    try:
        with socket.create_connection((address, DC_PORT), timeout=3):
            return True
    except OSError:
        return False

def monitor_dcs():
    global DC_READY, DC_CHECKED
    gate = HealthGate(fall=2, rise=3, cooldown=30)
    while True:
        if DCS:
            with concurrent.futures.ThreadPoolExecutor(max_workers=len(DCS)) as executor:
                current = dc_quorum(executor.map(probe_dc, DCS))
        else:
            current = False
        with READY_LOCK:
            DC_CHECKED = time.monotonic()
            DC_READY = gate.sample(current, DC_CHECKED)
        time.sleep(10)

def ready(now=None):
    # A stalled/crashed monitor must never leave a permanently healthy flag.
    with READY_LOCK:
        # Read the clock after locking so a monitor cannot publish a newer timestamp.
        if now is None:
            now = time.monotonic()
        return (API_READY and DC_READY and API_CHECKED is not None and DC_CHECKED is not None
                and 0 <= now - API_CHECKED <= API_MAX_AGE and 0 <= now - DC_CHECKED <= DC_MAX_AGE)


def monitors_progressing(now, started):
    with READY_LOCK:
        # As with ready(), sample after locking: a freshly published timestamp
        # must not look as though it came from the future.
        if now is None:
            now = time.monotonic()
        return all(0 <= now - (checked if checked is not None else started) <= limit
                   for checked, limit in ((API_CHECKED, API_PROGRESS_TIMEOUT),
                                          (DC_CHECKED, DC_PROGRESS_TIMEOUT)))


started = time.monotonic()
monitors = [threading.Thread(target=target, daemon=True) for target in (monitor_api, monitor_dcs)]
for monitor in monitors:
    monitor.start()

while True:
    if any(not monitor.is_alive() for monitor in monitors):
        # Let the existing systemd restart policy replace a failed monitor thread.
        raise SystemExit("health monitor stopped")
    if not monitors_progressing(None, started):
        # Staleness already closes admission. Recover the stuck worker through
        # the existing service restart policy; ordinary unhealthy votes do not
        # trigger restarts, and no check is silently declared healthy.
        raise SystemExit("health monitor progress deadline")
    for key, _ in sel.select(timeout=1):
        listener = key.fileobj
        try:
            conn, _ = listener.accept()
        except (BlockingIOError, OSError):
            continue
        with conn:
            try:
                conn.settimeout(1)
                current = ready()
                conn.sendall(b"up\n" if current else b"down\n")
            except OSError:
                pass
PY
  chmod 0755 /usr/local/lib/telemt-dual-hop/health_agent.py
  cat >/etc/systemd/system/telemt-dual-hop-health-agent.service <<EOF
[Unit]
Description=Telemt Dual-Hop HAProxy health agent
After=network-online.target wg-quick@${interface}.service telemt-dual-hop-telemt.service
Requires=wg-quick@${interface}.service
Wants=telemt-dual-hop-telemt.service
StartLimitIntervalSec=0

[Service]
Type=simple
User=telemt
Group=telemt
Environment=TDH_BIND_IP=${bind_ip}
Environment=TDH_AGENT_PORT=${TDH_AGENT_PORT}
Environment=TDH_API_PORT=${TDH_API_PORT}
Environment=TDH_DC_IPV4=${TDH_TG_DC_IPV4}
Environment=TDH_DC_PORT=${TDH_TG_DC_PORT}
Environment=TDH_API_TOKEN_FILE=${TDH_CONFIG_DIR}/api.token
ExecStart=/usr/bin/python3 /usr/local/lib/telemt-dual-hop/health_agent.py
Restart=always
RestartSec=5s
UMask=0077
LogRateLimitIntervalSec=30s
LogRateLimitBurst=100
NoNewPrivileges=true
CapabilityBoundingSet=
AmbientCapabilities=
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
PrivateDevices=true
ProtectKernelTunables=true
ProtectKernelModules=true
ProtectControlGroups=true
RestrictSUIDSGID=true
RestrictAddressFamilies=AF_UNIX AF_INET AF_NETLINK
LockPersonality=true

[Install]
WantedBy=multi-user.target
EOF
  chmod 0644 /etc/systemd/system/telemt-dual-hop-health-agent.service
}

write_backend_wg() {
  local interface=$1 local_ip=$2 entry_ip=$3 entry_pub=$4 psk=$5 listen_port=$6
  local private_file="${TDH_KEY_DIR}/backend.key" config="/etc/wireguard/${interface}.conf"
  [[ -s $private_file ]] || { wg genkey >"$private_file"; chmod 0600 "$private_file"; }
  install -d -m 0700 /etc/wireguard
  cat >"$config" <<EOF
[Interface]
Address = ${local_ip}/30
ListenPort = ${listen_port}
PrivateKey = $(<"$private_file")
SaveConfig = false

[Peer]
PublicKey = ${entry_pub}
PresharedKey = ${psk}
AllowedIPs = ${entry_ip}/32
EOF
  chmod 0600 "$config"
}

write_entry_wg() {
  local idx=$1 peer_ip peer_pub peer_port peer_public interface local_ip private psk
  if [[ $idx == 1 ]]; then
    peer_ip="10.77.1.2" peer_pub=$B1_WG_PUB peer_port=$B1_WG_PORT peer_public=$B1_PUBLIC_IP
    interface="tdh1" local_ip="10.77.1.1" private="${TDH_KEY_DIR}/entry-b1.key" psk="${TDH_KEY_DIR}/entry-b1.psk"
  else
    peer_ip="10.77.2.2" peer_pub=$B2_WG_PUB peer_port=$B2_WG_PORT peer_public=$B2_PUBLIC_IP
    interface="tdh2" local_ip="10.77.2.1" private="${TDH_KEY_DIR}/entry-b2.key" psk="${TDH_KEY_DIR}/entry-b2.psk"
  fi
  cat >"/etc/wireguard/${interface}.conf" <<EOF
[Interface]
Address = ${local_ip}/30
PrivateKey = $(<"$private")
SaveConfig = false

[Peer]
PublicKey = ${peer_pub}
PresharedKey = $(<"$psk")
Endpoint = ${peer_public}:${peer_port}
AllowedIPs = ${peer_ip}/32
PersistentKeepalive = 25
EOF
  chmod 0600 "/etc/wireguard/${interface}.conf"
}

read_ufw_status() {
  local status
  if ! command -v ufw >/dev/null 2>&1; then return 0; fi
  status=$(LC_ALL=C LANGUAGE=C ufw status) || return 1
  case ${status%%$'\n'*} in
    'Status: active') printf '%s\n' "$status" ;;
    'Status: inactive') ;;
    *) return 1 ;;
  esac
}

ufw_inbound_action() {
  local status=$1 target=$2 source=${3:-} alternate=${4:-}
  # UFW separates columns with padding, but a long destination may use only one space.
  awk -v target="$target" -v source="$source" -v alternate="$alternate" '
    {
      if (index($0, target " ") == 1) rest = substr($0, length(target) + 2)
      else if (alternate != "" && index($0, alternate " ") == 1) rest = substr($0, length(alternate) + 2)
      else next
      sub(/^[[:space:]]+/, "", rest)
      split(rest, columns, /[[:space:]]+/)
      if (columns[1] !~ /^(ALLOW|DENY|REJECT|LIMIT)$/ || columns[2] ~ /^(OUT|FWD)$/) next
      sub(/^[^[:space:]]+[[:space:]]+/, "", rest)
      sub(/[[:space:]]+#.*$/, "", rest)
      sub(/[[:space:]]+\(log(-all)?\)[[:space:]]*$/, "", rest)
      sub(/[[:space:]]+$/, "", rest)
      sub(/\/32$/, "", rest)
      if (rest == source || (source == "" && columns[1] == "ALLOW")) {print columns[1]; exit}
    }' <<<"$status"
}

open_firewall_entry() {
  local status need_port_a=1
  status=$(read_ufw_status) || die "无法读取 UFW 状态，入口部署已停止。"
  [[ -n $status ]] || return 0
  if [[ $UFW_ADDED_A == 1 ]] && awk -v port="$PORT_A/tcp" '
    $1 == port && $2 == "(v6)" && $3 == "ALLOW" && $4 == "Anywhere" && $5 == "(v6)" &&
      $6 == "#" && $7 == "telemt-dual-hop" && $8 == "A" && NF == 8 {found=1}
    END {exit !found}' <<<"$status"; then
    ufw --force delete allow from ::/0 to any port "$PORT_A" proto tcp comment 'telemt-dual-hop A' >/dev/null || \
      die "无法清理本脚本旧版的 IPv6 TCP $PORT_A 放行规则。"
  fi
  case $(ufw_inbound_action "$status" "$PORT_A/tcp" "Anywhere") in
    ALLOW) need_port_a=0 ;;
    '') ;;
    *) die "UFW 已为 TCP $PORT_A 配置其他入站动作，请先确认规则。" ;;
  esac
  # Preserve any existing source restriction. The listener is IPv4-only.
  if (( need_port_a )) && [[ $(ufw_inbound_action "$status" "$PORT_A/tcp") == ALLOW ]]; then need_port_a=0; fi
  if (( need_port_a )); then
    ufw allow from 0.0.0.0/0 to any port "$PORT_A" proto tcp comment 'telemt-dual-hop A' >/dev/null
    UFW_ADDED_A=1
    save_state
  fi
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
    ufw allow in on tdh1 from 10.77.1.2 to 10.77.1.1 port "$STEALTH_DECOY_PORT" proto tcp comment 'telemt-dual-hop decoy' >/dev/null 2>&1 || true
    ufw allow in on tdh2 from 10.77.2.2 to 10.77.2.1 port "$STEALTH_DECOY_PORT" proto tcp comment 'telemt-dual-hop decoy' >/dev/null 2>&1 || true
  fi
}

open_firewall_direct() {
  local status
  status=$(read_ufw_status) || die "无法读取 UFW 状态，单机部署已停止。"
  [[ -n $status ]] || return 0
  case $(ufw_inbound_action "$status" "$PORT_A/tcp" "Anywhere") in
    ALLOW) return 0 ;;
    '') ;;
    *) die "UFW 已为 TCP $PORT_A 设置其他入站动作，请先确认规则。" ;;
  esac
  if [[ $(ufw_inbound_action "$status" "$PORT_A/tcp") == ALLOW ]]; then return 0; fi
  # Record cleanup intent before touching UFW. Rollback checks the current rule
  # still carries the exact project comment before attempting removal.
  UFW_ADDED_A=1
  save_state
  ufw allow from 0.0.0.0/0 to any port "$PORT_A" proto tcp comment 'telemt-dual-hop direct' >/dev/null || \
    die "无法添加单机 TCP $PORT_A 放行规则。"
}

open_firewall_backend() {
  local status port destination
  status=$(read_ufw_status) || die "无法读取 UFW 状态，后端部署已停止。"
  [[ -n $status ]] || return 0
  case $(ufw_inbound_action "$status" "$BACKEND_WG_PORT/udp" "$ENTRY_PUBLIC_IP") in
    ALLOW) ;;
    '')
      ufw allow from "$ENTRY_PUBLIC_IP" to any port "$BACKEND_WG_PORT" proto udp comment 'telemt-dual-hop WG' >/dev/null
      UFW_ADDED_WG=1
      save_state ;;
    *) die "UFW 已为入口地址到 WireGuard UDP $BACKEND_WG_PORT 配置其他动作，请先确认规则。" ;;
  esac
  for port in "$TDH_TELEMT_PORT" "$TDH_AGENT_PORT"; do
    destination="$port/tcp on $WG_INTERFACE"
    case $(ufw_inbound_action "$status" "$LOCAL_WG_IP $destination" "$ENTRY_WG_IP" "$destination") in
      ALLOW) ;;
      '')
        ufw allow in on "$WG_INTERFACE" from "$ENTRY_WG_IP" to "$LOCAL_WG_IP" port "$port" proto tcp \
          comment 'telemt-dual-hop private' >/dev/null
        case $port in
          "$TDH_TELEMT_PORT") UFW_ADDED_P24431=1 ;;
          "$TDH_AGENT_PORT") UFW_ADDED_P19101=1 ;;
        esac
        save_state ;;
      *) die "UFW 已为 $WG_INTERFACE TCP $port 配置其他入站动作，请先确认规则。" ;;
    esac
  done
}

tuning_is_active() {
  [[ $(sysctl -n net.core.default_qdisc 2>/dev/null || true) == fq && \
     $(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true) == bbr ]]
}

check_tuning_support() {
  local unavailable=""
  if ! modprobe sch_fq >/dev/null 2>&1; then
    unavailable=fq
  elif ! modprobe tcp_bbr >/dev/null 2>&1 || \
       ! sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -qw bbr; then
    unavailable=BBR
  fi
  [[ -n $unavailable ]] || return 0
  if [[ ${1:-} == optional ]]; then return 1; fi
  die "当前内核缺少 $unavailable 支持；请确认当前内核及匹配的模块后重试。"
}

apply_tuning() {
  local somax syn_backlog mem_mb conntrack_max current_conntrack
  check_tuning_support
  if [[ -z $PREV_SOMAX ]]; then
    PREV_QDISC=$(sysctl -n net.core.default_qdisc 2>/dev/null || true)
    PREV_CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true)
    PREV_SOMAX=$(sysctl -n net.core.somaxconn 2>/dev/null || true)
    PREV_SYN_BACKLOG=$(sysctl -n net.ipv4.tcp_max_syn_backlog 2>/dev/null || true)
    PREV_KEEPALIVE_TIME=$(sysctl -n net.ipv4.tcp_keepalive_time 2>/dev/null || true)
    PREV_KEEPALIVE_INTVL=$(sysctl -n net.ipv4.tcp_keepalive_intvl 2>/dev/null || true)
    PREV_KEEPALIVE_PROBES=$(sysctl -n net.ipv4.tcp_keepalive_probes 2>/dev/null || true)
    save_state
  fi
  somax=$(sysctl -n net.core.somaxconn 2>/dev/null || echo 4096)
  syn_backlog=$(sysctl -n net.ipv4.tcp_max_syn_backlog 2>/dev/null || echo 4096)
  # Match the 4096 listener backlog; preserve any larger operator setting.
  # Hundreds of users on a single vCPU do not justify a 65k/32k queue floor.
  if (( somax < 4096 )); then somax=4096; fi
  if (( syn_backlog < 4096 )); then syn_backlog=4096; fi
  install -d -m 0755 /etc/modules-load.d
  cat >/etc/modules-load.d/90-telemt-dual-hop.conf <<'EOF'
sch_fq
tcp_bbr
EOF
  cat >/etc/sysctl.d/90-telemt-dual-hop.conf <<EOF
# Telemt Dual-Hop conservative tuning
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.core.somaxconn = ${somax}
net.ipv4.tcp_max_syn_backlog = ${syn_backlog}
net.ipv4.tcp_keepalive_time = 120
net.ipv4.tcp_keepalive_intvl = 15
net.ipv4.tcp_keepalive_probes = 4
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_notsent_lowat = 131072
net.ipv4.tcp_ecn = 0
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_tw_reuse = 1
net.ipv4.ip_local_port_range = 10000 65535
vm.swappiness = 10
vm.vfs_cache_pressure = 50
EOF
  if [[ -e /proc/sys/net/netfilter/nf_conntrack_max ]]; then
    mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 1024)
    [[ $mem_mb =~ ^[0-9]+$ ]] || mem_mb=1024
    if (( 10#$mem_mb <= 1536 )); then conntrack_max=131072; else conntrack_max=262144; fi
    current_conntrack=$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || true)
    if [[ $current_conntrack =~ ^[0-9]+$ ]] && (( 10#$current_conntrack > conntrack_max )); then
      conntrack_max=$(( 10#$current_conntrack ))
    fi
    cat >>/etc/sysctl.d/90-telemt-dual-hop.conf <<EOF
net.netfilter.nf_conntrack_max = ${conntrack_max}
net.netfilter.nf_conntrack_tcp_timeout_established = 3600
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 30
net.netfilter.nf_conntrack_tcp_timeout_fin_wait = 30
net.netfilter.nf_conntrack_tcp_timeout_close_wait = 15
EOF
  fi
  sysctl -p /etc/sysctl.d/90-telemt-dual-hop.conf >/dev/null || \
    die "无法应用 BBR/fq 或 TCP 调优参数。"
  tuning_is_active || die "BBR/fq 写入后未实际生效；安装已停止。"
  apply_live_fq_qdisc
  ok "BBR / 默认 qdisc=fq 已写入；实际接口队列和连接拥塞算法请用 a perf 核实。"
}

apply_live_fq_qdisc() {
  local dev
  if systemd-detect-virt --container --quiet 2>/dev/null; then return 0; fi
  command -v tc >/dev/null 2>&1 && command -v ip >/dev/null 2>&1 || return 0
  dev=$(ip -4 route show default 2>/dev/null | awk 'NR==1{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
  [[ -n $dev ]] || return 0
  tc qdisc replace dev "$dev" root fq >/dev/null 2>&1 || true
}

restore_tuning() {
  if [[ -n $PREV_QDISC ]]; then sysctl -w "net.core.default_qdisc=${PREV_QDISC}" >/dev/null 2>&1 || true; fi
  if [[ -n $PREV_CC ]]; then sysctl -w "net.ipv4.tcp_congestion_control=${PREV_CC}" >/dev/null 2>&1 || true; fi
  if [[ -n $PREV_SOMAX ]]; then sysctl -w "net.core.somaxconn=${PREV_SOMAX}" >/dev/null 2>&1 || true; fi
  if [[ -n $PREV_SYN_BACKLOG ]]; then sysctl -w "net.ipv4.tcp_max_syn_backlog=${PREV_SYN_BACKLOG}" >/dev/null 2>&1 || true; fi
  if [[ -n $PREV_KEEPALIVE_TIME ]]; then sysctl -w "net.ipv4.tcp_keepalive_time=${PREV_KEEPALIVE_TIME}" >/dev/null 2>&1 || true; fi
  if [[ -n $PREV_KEEPALIVE_INTVL ]]; then sysctl -w "net.ipv4.tcp_keepalive_intvl=${PREV_KEEPALIVE_INTVL}" >/dev/null 2>&1 || true; fi
  if [[ -n $PREV_KEEPALIVE_PROBES ]]; then sysctl -w "net.ipv4.tcp_keepalive_probes=${PREV_KEEPALIVE_PROBES}" >/dev/null 2>&1 || true; fi
}

ensure_low_ram_swap() {
  local mem_mb swap_mb fstype free_kb
  if systemd-detect-virt --container --quiet 2>/dev/null; then return 0; fi
  mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 0)
  swap_mb=$(awk '/SwapTotal/{print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 0)
  [[ $mem_mb =~ ^[0-9]+$ && $swap_mb =~ ^[0-9]+$ ]] || return 0
  if (( 10#$mem_mb == 0 || 10#$mem_mb > 1536 || 10#$swap_mb >= 512 )); then return 0; fi
  if [[ -e /swapfile || -L /swapfile ]]; then
    warn "已存在 /swapfile，跳过自动创建虚拟内存。"
    return 0
  fi
  fstype=$(findmnt -n -o FSTYPE / 2>/dev/null || true)
  case $fstype in ext4|xfs) ;; *) return 0 ;; esac
  free_kb=$(df -Pk / 2>/dev/null | awk 'END {print $4}')
  if [[ ! $free_kb =~ ^[0-9]+$ ]] || (( 10#$free_kb < 3145728 )); then
    warn "根分区可用空间不足 3 GiB，跳过自动创建 1 GiB 虚拟内存。"
    return 0
  fi
  info "检测到低内存节点（${mem_mb} MiB），创建 1 GiB 虚拟内存作为 OOM 缓冲……"
  if ! dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none || \
     ! chmod 0600 /swapfile || \
     ! mkswap /swapfile >/dev/null || \
     ! swapon /swapfile; then
    swapoff /swapfile >/dev/null 2>&1 || true
    rm -f -- /swapfile
    warn "未能创建或启用 /swapfile，继续使用当前内存配置。"
    return 0
  fi
  if [[ -f /etc/fstab ]] && ! grep -Fqx '/swapfile none swap sw 0 0 # telemt-dual-hop' /etc/fstab; then
    printf '/swapfile none swap sw 0 0 # telemt-dual-hop\n' >>/etc/fstab
  fi
  if [[ -d $TDH_BASE ]]; then
    printf '1024\n' | write_private_file "${TDH_BASE}/swapfile.managed" 0600
  fi
  ok "已启用 1 GiB 虚拟内存（/swapfile）。"
}

configure_journald_limit() {
  local dir=/etc/systemd/journald.conf.d file=/etc/systemd/journald.conf.d/90-telemt-dual-hop.conf
  [[ -d /run/systemd/system ]] || return 0
  if [[ -e $file || -L $file ]]; then
    if [[ -L $file ]] || ! grep -Fqx '# Managed by Telemt Dual-Hop' "$file" 2>/dev/null; then
      return 0
    fi
  fi
  if ! install -d -m 0755 "$dir"; then
    warn "未能创建 journald 配置目录，已跳过日志上限设置。"
    return 0
  fi
  cat >"$file" <<'EOF' || { warn "未能写入 journald 日志上限配置。"; return 0; }
# Managed by Telemt Dual-Hop
[Journal]
SystemMaxUse=100M
MaxRetentionSec=7day
EOF
  chmod 0644 "$file" || true
  systemctl restart systemd-journald >/dev/null 2>&1 || true
}

ensure_pmtu_probing() {
  local file=/etc/sysctl.d/91-telemt-dual-hop-pmtu.conf
  [[ -w /proc/sys/net/ipv4/tcp_mtu_probing ]] || return 0
  if [[ -f $file && $(sysctl -n net.ipv4.tcp_mtu_probing 2>/dev/null || echo 0) == 1 ]]; then
    return 0
  fi
  cat >"$file" <<'EOF' || { warn "未能写入 PMTU 探测配置，已跳过。"; return 0; }
# Managed by Telemt Dual-Hop (on-demand PMTU blackhole recovery)
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_base_mss = 1024
EOF
  chmod 0644 "$file" || true
  if ! sysctl -p "$file" >/dev/null 2>&1; then
    warn "PMTU 探测应用失败，已跳过。"
  fi
}

manage_pmtu() {
  local action=${1:-status} file=/etc/sysctl.d/91-telemt-dual-hop-pmtu.conf current persisted="未持久化" desc
  case $action in
    on)
      [[ -e /proc/sys/net/ipv4/tcp_mtu_probing ]] || die "当前内核不支持 tcp_mtu_probing。"
      cat >"$file" <<'EOF'
# Managed by Telemt Dual-Hop (on-demand PMTU blackhole recovery)
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_base_mss = 1024
EOF
      chmod 0644 "$file"
      sysctl -p "$file" >/dev/null || die "无法应用 PMTU 探测设置。"
      [[ $(sysctl -n net.ipv4.tcp_mtu_probing 2>/dev/null) == 1 ]] || die "PMTU 探测写入后未生效。"
      ok "已启用按需 PMTU 黑洞探测（tcp_mtu_probing=1, tcp_base_mss=1024）。" ;;
    off)
      rm -f -- "$file"
      if [[ -w /proc/sys/net/ipv4/tcp_mtu_probing ]]; then
        sysctl -w net.ipv4.tcp_mtu_probing=0 >/dev/null || die "无法关闭 PMTU 探测。"
      fi
      ok "已关闭按需 PMTU 黑洞探测（tcp_mtu_probing=0）。" ;;
    status)
      current=$(sysctl -n net.ipv4.tcp_mtu_probing 2>/dev/null || echo unknown)
      case $current in
        0) desc="关闭（默认）" ;;
        1) desc="按需探测（黑洞触发）" ;;
        2) desc="始终启用" ;;
        *) desc="未知" ;;
      esac
      if [[ -f $file ]]; then persisted="已持久化（$file）"; fi
      printf 'PMTU 黑洞探测：tcp_mtu_probing=%s（%s），%s\n' "$current" "$desc" "$persisted"
      printf '适用场景：TLS 握手成功但大文件卡住/静默丢弃超过 MTU 的数据包时开启。\n' ;;
    *)
      die "用法：a pmtu [status|on|off]" ;;
  esac
}

apply_wg_nic_offload() {
  local dev features
  case ${TDH_ROLE:-} in entry|backend1|backend2) ;; *) return 0 ;; esac
  if systemd-detect-virt --container --quiet 2>/dev/null; then return 0; fi
  if ! command -v ethtool >/dev/null; then
    [[ ${1:-} != verify ]] && return 0
    return 1
  fi
  dev=$(timeout 2 ip -4 route show default 2>/dev/null | awk 'NR==1{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}') || return 1
  [[ -n $dev ]] || return 1
  features=$(timeout 2 ethtool -k "$dev" 2>/dev/null) || return 1
  # Unsupported or fixed features are never changed.
  if grep -Eq '^rx-udp-gro-forwarding:[[:space:]]+(on|off)$' <<<"$features"; then
    if grep -q '^rx-udp-gro-forwarding: on' <<<"$features" && ! grep -q '^rx-gro-list: on' <<<"$features"; then return 0; fi
    local args=(rx-udp-gro-forwarding on)
    if grep -qx 'rx-gro-list: on' <<<"$features"; then args+=(rx-gro-list off); fi
    timeout 2 ethtool -K "$dev" "${args[@]}" >/dev/null 2>&1 || return 1
    features=$(timeout 2 ethtool -k "$dev" 2>/dev/null) || return 1
    grep -q '^rx-udp-gro-forwarding: on' <<<"$features" && ! grep -q '^rx-gro-list: on' <<<"$features" || return 1
  fi
}

offload_dropin() {
  # A manager rollback to a pre-hook version must not invoke an unknown command.
  cat <<EOF
# Managed by Telemt Dual-Hop
[Service]
ExecStartPost=-/bin/sh -c 'grep -q -- "--apply-wg-offload)" ${TDH_MANAGER} && exec ${TDH_MANAGER} --apply-wg-offload'
EOF
}

managed_offload_file() {
  local file=$1 hash
  trusted_local_file "$file" || return 1
  if cmp -s "$file" <(offload_dropin); then return 0; fi
  hash=$(sha256sum -- "$file") || return 1
  [[ ${hash%% *} == 2b02a291b532b7db6543d154afed2b72d1ab4b8ae048270c6cdf8eac5dfb7233 ]] ||
    cmp -s "$file" <(printf '# Managed by Telemt Dual-Hop\n[Service]\nExecStartPost=-%s --apply-wg-offload\n' "$TDH_MANAGER")
}

install_wg_offload_dropin() {
  local iface=$1 dir file tmp
  [[ $iface =~ ^tdh(-b)?[12]$ ]] || return 0
  if systemd-detect-virt --container --quiet 2>/dev/null; then return 0; fi
  [[ -d /etc/systemd/system ]] || return 0
  dir="/etc/systemd/system/wg-quick@${iface}.service.d"
  file="${dir}/80-telemt-offload.conf"
  if [[ ! -e $dir && ! -L $dir ]]; then mkdir -m 0755 "$dir" || return 1; fi
  trusted_local_directory "$dir" || return 1
  if [[ -e $file || -L $file ]]; then
    managed_offload_file "$file" || return 1
    if cmp -s "$file" <(offload_dropin); then return 0; fi
  fi
  tmp=$(mktemp "$dir/.tdh-offload.XXXXXX") || return 1
  if ! { offload_dropin >"$tmp" && chmod 0644 "$tmp" && mv -fT -- "$tmp" "$file"; }; then
    rm -f -- "$tmp"
    return 1
  fi
  OFFLOAD_CHANGED=1
}

remove_wg_offload_dropin() {
  local iface=$1 dir file
  dir="/etc/systemd/system/wg-quick@${iface}.service.d"
  file="${dir}/80-telemt-offload.conf"
  if trusted_local_directory "$dir" && managed_offload_file "$file"; then
    rm -f -- "$file"
  fi
  rmdir --ignore-fail-on-non-empty "$dir" 2>/dev/null || true
}

tls_maintenance_needed() {
  [[ $TDH_ROLE != entry ]] || return 0
  if grep -Eq '"phase": "(prepared|switching)"' "$TDH_BASE/tls-policy/transaction.json" 2>/dev/null; then
    printf 'rollback-tls'
  elif { grep -Eq '^TLS_TICKETS=[12]$' "$TDH_BASE/stealth.conf" 2>/dev/null ||
       grep -Eq '^[[:space:]]*tls_new_session_tickets[[:space:]]*=[[:space:]]*[12]([[:space:]#]|$)' "$TDH_CONFIG_DIR/telemt.toml" 2>/dev/null; }; then
    printf 'refresh-tls'
  fi
}

maintenance_notices() {
  local path='5 → 5'
  if [[ $TDH_ROLE == backend* ]]; then path='4 → 4'; fi
  case $(tls_maintenance_needed) in
    rollback-tls) printf '维护提醒：TLS 维护中断。维护窗口在面板 %s 恢复，或执行 a tls-check --rollback --maintenance。中转后端先排空。\n' "$path" ;;
    refresh-tls) printf '维护提醒：旧 TLS 票据可能影响握手。维护窗口在面板 %s 修复，或执行 a tls-check --maintenance。中转后端先排空。\n' "$path" ;;
  esac
  if [[ -f $TDH_BASE/manager-update/tuning.pending ]]; then
    printf '维护提醒：网卡优化未完全核实，检查 ethtool 和自定义网络设置后运行 a wg-offload。代理未重启。\n'
  fi
}

refresh_managed_sysctl_tuning() {
  local file=/etc/sysctl.d/90-telemt-dual-hop.conf tmp
  [[ $(id -u) -eq 0 ]] || return 0
  if systemd-detect-virt --container --quiet 2>/dev/null; then return 0; fi
  trusted_local_file "$file" || return 0
  grep -Fqx '# Telemt Dual-Hop conservative tuning' "$file" 2>/dev/null || return 0
  if grep -Fqx 'net.ipv4.tcp_notsent_lowat = 131072' "$file" 2>/dev/null; then return 0; fi
  tmp=$(mktemp /etc/sysctl.d/.tdh-sysctl.XXXXXX) || return 0
  if ! awk '
    BEGIN { has_fin=0; has_lowat=0; has_ecn=0 }
    /^net\.ipv4\.tcp_keepalive_time = / { print "net.ipv4.tcp_keepalive_time = 120"; next }
    /^net\.ipv4\.tcp_keepalive_intvl = / { print "net.ipv4.tcp_keepalive_intvl = 15"; next }
    /^net\.ipv4\.tcp_keepalive_probes = / { print "net.ipv4.tcp_keepalive_probes = 4"; next }
    /^net\.ipv4\.tcp_fin_timeout = / { has_fin=1 }
    /^net\.ipv4\.tcp_notsent_lowat = / { has_lowat=1 }
    /^net\.ipv4\.tcp_ecn = / { has_ecn=1 }
    /^net\.ipv4\.tcp_slow_start_after_idle = / {
      if (!has_fin) { print "net.ipv4.tcp_fin_timeout = 15"; has_fin=1 }
      if (!has_lowat) { print "net.ipv4.tcp_notsent_lowat = 131072"; has_lowat=1 }
      if (!has_ecn) { print "net.ipv4.tcp_ecn = 0"; has_ecn=1 }
    }
    { print }
    END {
      if (!has_fin) print "net.ipv4.tcp_fin_timeout = 15"
      if (!has_lowat) print "net.ipv4.tcp_notsent_lowat = 131072"
      if (!has_ecn) print "net.ipv4.tcp_ecn = 0"
    }
  ' "$file" >"$tmp"; then
    rm -f -- "$tmp"
    return 0
  fi
  if chmod 0644 "$tmp" && mv -fT -- "$tmp" "$file"; then
    sysctl -p "$file" >/dev/null 2>&1 || true
  else
    rm -f -- "$tmp"
  fi
}

refresh_managed_decoy_site() {
  local domain port acme_mode domain_b="" webroot=/var/www/telemt-decoy cert_dir="${TDH_BASE}/decoy"
  local site_avail=/etc/nginx/sites-available/telemt-decoy.conf site_en=/etc/nginx/sites-enabled/telemt-decoy.conf
  local cand backup need_refresh=0
  local -a listen_args=() extra_http=() extra_domain_args=()
  [[ $(id -u) -eq 0 ]] || return 0
  case ${TDH_ROLE:-} in entry|direct) ;; *) return 0 ;; esac
  if systemd-detect-virt --container --quiet 2>/dev/null; then return 0; fi
  command -v nginx >/dev/null 2>&1 || return 0
  trusted_local_file "${TDH_BASE}/decoy.managed" || return 0
  [[ -f ${cert_dir}/fullchain.pem && -f ${cert_dir}/privkey.pem ]] || return 0
  trusted_local_file "$site_avail" || return 0
  [[ $(head -n 1 "$site_avail" 2>/dev/null || true) == '# Managed by Telemt Dual-Hop' ]] || return 0
  read -r domain port acme_mode domain_b <"${TDH_BASE}/decoy.managed" || return 0
  [[ -n $domain && $port =~ ^[0-9]+$ ]] || return 0
  case $acme_mode in http01|cf-dns) ;; *) return 0 ;; esac
  listen_args=(--listen "127.0.0.1:${port}")
  if [[ $TDH_ROLE == entry ]]; then
    if timeout 2 ip -4 addr show dev tdh1 2>/dev/null | grep -Fq '10.77.1.1/'; then
      listen_args+=(--listen "10.77.1.1:${port}")
    fi
    if timeout 2 ip -4 addr show dev tdh2 2>/dev/null | grep -Fq '10.77.2.1/'; then
      listen_args+=(--listen "10.77.2.1:${port}")
    fi
  fi
  if [[ $acme_mode == http01 ]]; then extra_http=(--http-port 80); fi
  if [[ -n $domain_b && $domain_b != "$domain" ]]; then extra_domain_args=(--extra-domain "$domain_b"); fi
  cand=$(mktemp "${TDH_BASE}/.decoy-cand.XXXXXX") || return 0
  if ! stealth_python render-nginx-decoy --domain "$domain" --cert "${cert_dir}/fullchain.pem" \
       --key "${cert_dir}/privkey.pem" "${listen_args[@]}" --webroot "$webroot" \
       "${extra_http[@]}" "${extra_domain_args[@]}" >"$cand" 2>/dev/null; then
    rm -f -- "$cand"
    return 0
  fi
  if ! cmp -s "$cand" "$site_avail"; then need_refresh=1; fi
  if [[ -n $domain_b && $domain_b != "$domain" && ! -f ${webroot}/sites/${domain_b}/index.html ]]; then
    need_refresh=1
  fi
  if (( ! need_refresh )); then
    rm -f -- "$cand"
    return 0
  fi
  (umask 022; stealth_python render-decoy-site --domain "$domain" --webroot "$webroot" "${extra_domain_args[@]}" >/dev/null) || true
  backup=$(mktemp "${TDH_BASE}/.decoy-bak.XXXXXX") || { rm -f -- "$cand"; return 0; }
  if ! cp -p -- "$site_avail" "$backup"; then
    rm -f -- "$cand" "$backup"
    return 0
  fi
  if chmod 0644 "$cand" && mv -fT -- "$cand" "$site_avail"; then
    if [[ ! -L $site_en ]]; then ln -sfT -- "$site_avail" "$site_en" || true; fi
    if timeout 5 nginx -t >/dev/null 2>&1; then
      timeout 5 systemctl reload nginx.service >/dev/null 2>&1 || true
    else
      mv -fT -- "$backup" "$site_avail" || true
      rm -f -- "$backup"
      return 0
    fi
  else
    rm -f -- "$cand"
  fi
  rm -f -- "$backup"
}

post_update_migrate() {
  local mode=${1:-update} pending="$TDH_BASE/manager-update/tuning.pending" failed=0 OFFLOAD_CHANGED=0 iface
  local -a interfaces=()
  if systemd-detect-virt --container --quiet 2>/dev/null; then
    if [[ $mode == manual ]]; then info "容器内不修改宿主网卡。"; fi
    return 0
  fi
  refresh_managed_sysctl_tuning
  refresh_managed_decoy_site
  case $TDH_ROLE in
    entry) interfaces=(tdh1 tdh2) ;;
    backend1|backend2) interfaces=("$WG_INTERFACE") ;;
    direct) ;;
    *) return 1 ;;
  esac
  # No package installation, custom queue replacement or service restart in a signed update.
  if [[ $mode == manual && $TDH_ROLE != direct ]] && ! command -v ethtool >/dev/null; then
    apt_get_with_lock_wait update -qq && apt_get_with_lock_wait install -y --no-install-recommends ethtool || failed=1
  fi
  for iface in "${interfaces[@]}"; do
    install_wg_offload_dropin "$iface" || failed=1
  done
  if (( OFFLOAD_CHANGED )) || [[ -f $pending ]]; then
    timeout 4 systemctl daemon-reload >/dev/null 2>&1 || failed=1
  fi
  if (( ! failed )); then apply_wg_nic_offload verify || failed=1; fi
  # A live queue may hold traffic. Only explicit maintenance may replace a stock root.
  local dev qdisc
  dev=$(timeout 2 ip -4 route show default 2>/dev/null | awk 'NR==1{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}') || dev=''
  qdisc=$(timeout 2 tc qdisc show dev "$dev" 2>/dev/null) || qdisc=''
  if [[ $mode == manual ]] && grep -Eq '^qdisc (fq_codel|pfifo_fast) 0: root([[:space:]]|$)' <<<"$qdisc"; then
    timeout 3 tc qdisc replace dev "$dev" root fq >/dev/null 2>&1 || failed=1
    qdisc=$(timeout 2 tc qdisc show dev "$dev" 2>/dev/null) || qdisc=''
  fi
  grep -Eq '^qdisc (fq|mq|noqueue) .* root([[:space:]]|$)' <<<"$qdisc" || failed=1
  if (( failed )); then
    if [[ ! -d $TDH_BASE/manager-update ]]; then install -d -m 0700 "$TDH_BASE/manager-update"; fi
    printf 'pending\n' | write_private_file "$pending" 0600
    if [[ $mode == manual ]]; then die "网卡优化尚未完全核实，已保留自定义配置。"; fi
  else
    if [[ -f $pending ]]; then rm -f -- "$pending"; fi
    if [[ $mode == manual ]]; then ok "已按网卡支持情况核对卸载设置，队列状态请用 a perf 查看。"; fi
  fi
}

manage_upstream() {
  local action=${1:-status} maint=${2:-} current target conf="${TDH_BASE}/upstream.conf"
  local config="${TDH_CONFIG_DIR}/telemt.toml" backup_conf="" had_conf=0 backup_toml=""
  local unit bind_ip bind_port attempt ready=0
  load_state || die "尚未安装。"
  require_current_state
  case $TDH_ROLE in
    direct) unit=$TDH_DIRECT_UNIT bind_ip=0.0.0.0 bind_port=$PORT_A ;;
    backend1|backend2) unit=telemt-dual-hop-telemt.service bind_ip=$LOCAL_WG_IP bind_port=$TDH_TELEMT_PORT ;;
    *) die "a upstream 仅适用于单机直连或后端节点。" ;;
  esac
  current=$(load_upstream_mode)
  if [[ $action == status ]]; then
    if [[ $current == me ]]; then
      printf '上游模式：Middle-End 池（me，已启用 me2dc_fallback + me2dc_fast）\n'
    else
      printf '上游模式：Direct-DC 直连（direct，默认）\n'
    fi
    return 0
  fi
  case $action in
    direct|me) target=$action ;;
    *) die "用法：a upstream [status|direct|me] --maintenance" ;;
  esac
  [[ $maint == --maintenance ]] || die "切换上游模式会重启 Telemt 并短暂断开当前连接，请加 --maintenance 确认（中转后端请先在入口排空）。"
  if [[ $current == "$target" ]]; then
    ok "当前已处于 ${target} 上游模式，无需重启。"
    return 0
  fi
  warn "正在切换上游模式 ${current} -> ${target}，将重启 ${unit}……"
  if [[ -f $conf ]]; then
    had_conf=1
    backup_conf=$(mktemp "${TDH_BASE}/upstream.conf.XXXXXX")
    cp -pf -- "$conf" "$backup_conf"
  fi
  backup_toml=$(mktemp "${TDH_CONFIG_DIR}/telemt.toml.XXXXXX")
  cp -pf -- "$config" "$backup_toml"
  printf 'UPSTREAM_MODE=%s\n' "$target" | write_private_file "$conf" 0600
  write_telemt_config "$bind_ip" "$bind_port" "$TDH_API_PORT" "$PORT_A"
  if systemctl restart "$unit"; then
    for ((attempt=1; attempt<=15; attempt++)); do
      if [[ $TDH_ROLE == direct ]]; then
        if wait_for_direct_ready 2 >/dev/null 2>&1; then ready=1; break; fi
      else
        if health_agent_is_up "$LOCAL_WG_IP" "$TDH_AGENT_PORT"; then ready=1; break; fi
      fi
      sleep 2
    done
  fi
  if (( ! ready )); then
    warn "新上游模式未能通过就绪检查，正在回滚……"
    if (( had_conf )); then
      mv -fT -- "$backup_conf" "$conf"
    else
      rm -f -- "$conf"
    fi
    mv -fT -- "$backup_toml" "$config"
    systemctl restart "$unit" >/dev/null 2>&1 || true
    die "切换上游模式失败，已恢复原配置。"
  fi
  rm -f -- "$backup_toml" ${backup_conf:+"$backup_conf"}
  ok "已切换到 ${target} 上游模式并通过就绪检查。"
}

check_clock_sync() {
  local synced offset
  command -v timedatectl >/dev/null 2>&1 || return 2
  synced=$(timeout 2 timedatectl show -p NTPSynchronized --value 2>/dev/null || true)
  case $synced in
    no) return 1 ;;
    yes)
      if command -v chronyc >/dev/null 2>&1; then
        offset=$(timeout 2 chronyc tracking 2>/dev/null | awk '/System time/{print $4; exit}' || true)
        if [[ -n $offset ]] && awk -v v="$offset" 'BEGIN{exit !(v+0 >= 30)}'; then
          return 1
        fi
      fi
      return 0 ;;
    *) return 2 ;;
  esac
}

wireguard_handshake_is_fresh() {
  local interface=$1 max_age=${2:-180} latest now
  latest=$(wg show "$interface" latest-handshakes 2>/dev/null | awk 'BEGIN{m=0} $2>m{m=$2} END{print m}')
  [[ $latest =~ ^[0-9]+$ ]] || return 1
  now=$(date +%s)
  (( latest > 0 && now >= latest && now - latest <= max_age ))
}

telemt_binary_is_expected() {
  local version expected checksum binary=${2:-$TDH_BIN}
  [[ -x $binary ]] || return 1
  trusted_local_file "$binary" || return 1
  trusted_local_directory "$(dirname "$binary")" || return 1
  # Authenticate existing bytes BEFORE executing even --version as root.
  checksum=$(sha256sum "$binary" | awk '{print $1}')
  case $(uname -m):$checksum in
    x86_64:"$TELEMT_BINARY_SHA256_AMD64"|amd64:"$TELEMT_BINARY_SHA256_AMD64"|aarch64:"$TELEMT_BINARY_SHA256_ARM64"|arm64:"$TELEMT_BINARY_SHA256_ARM64") expected="telemt ${TELEMT_VERSION}" ;;
    x86_64:"$TELEMT_PREVIOUS_BINARY_SHA256_AMD64"|amd64:"$TELEMT_PREVIOUS_BINARY_SHA256_AMD64"|aarch64:"$TELEMT_PREVIOUS_BINARY_SHA256_ARM64"|arm64:"$TELEMT_PREVIOUS_BINARY_SHA256_ARM64") expected="telemt ${TELEMT_PREVIOUS_VERSION}" ;;
    x86_64:"$TELEMT_LEGACY_BINARY_SHA256_AMD64"|amd64:"$TELEMT_LEGACY_BINARY_SHA256_AMD64"|aarch64:"$TELEMT_LEGACY_BINARY_SHA256_ARM64"|arm64:"$TELEMT_LEGACY_BINARY_SHA256_ARM64") expected="telemt ${TELEMT_LEGACY_VERSION}" ;;
    x86_64:"$TELEMT_CORE_BINARY_SHA256_AMD64"|amd64:"$TELEMT_CORE_BINARY_SHA256_AMD64") expected="telemt ${TELEMT_CORE_VERSION_AMD64}" ;;
    x86_64:"$TELEMT_SECURITY2_BINARY_SHA256_AMD64"|amd64:"$TELEMT_SECURITY2_BINARY_SHA256_AMD64") expected="telemt ${TELEMT_SECURITY2_VERSION_AMD64}" ;;
    x86_64:"$TELEMT_REPLAY1_BINARY_SHA256_AMD64"|amd64:"$TELEMT_REPLAY1_BINARY_SHA256_AMD64") expected="telemt ${TELEMT_REPLAY1_VERSION_AMD64}" ;;
    x86_64:"$TELEMT_AUDIT2_BINARY_SHA256"|amd64:"$TELEMT_AUDIT2_BINARY_SHA256") expected="telemt ${TELEMT_AUDIT2_VERSION}" ;;
    *) return 1 ;;
  esac
  version=$(timeout 5 "$binary" --version 2>/dev/null) || return 1
  [[ $version == "$expected" ]] || return 1
  if [[ ${1:-} == --print-version ]]; then printf '%s\n' "$version"; fi
}

load_entry_policy() {
  local file="${TDH_BASE}/entry-policy.conf" line
  POLICY_ROUTE_MODE=failover
  POLICY_SPILLOVER_PCT=70
  POLICY_WEIGHT_B1=70
  POLICY_WEIGHT_B2=30
  POLICY_SPLICE_AUTO=0
  if [[ ! -f $file ]]; then return 0; fi
  trusted_local_file "$file" || die "entry-policy.conf 权限异常。"
  while IFS= read -r line || [[ -n $line ]]; do
    [[ -z $line || $line == \#* ]] && continue
    case $line in
      ROUTE_MODE=failover|ROUTE_MODE=spillover|ROUTE_MODE=weighted)
        POLICY_ROUTE_MODE=${line#ROUTE_MODE=} ;;
      SPILLOVER_PCT=*)
        local pct=${line#SPILLOVER_PCT=}
        if [[ ! $pct =~ ^[0-9]+$ ]] || (( 10#$pct < 30 || 10#$pct > 95 )); then die "entry-policy.conf SPILLOVER_PCT 无效。"; fi
        POLICY_SPILLOVER_PCT=$(( 10#$pct )) ;;
      WEIGHT_B1=*)
        local w1=${line#WEIGHT_B1=}
        if [[ ! $w1 =~ ^[0-9]+$ ]] || (( 10#$w1 < 1 || 10#$w1 > 256 )); then die "entry-policy.conf WEIGHT_B1 无效。"; fi
        POLICY_WEIGHT_B1=$(( 10#$w1 )) ;;
      WEIGHT_B2=*)
        local w2=${line#WEIGHT_B2=}
        if [[ ! $w2 =~ ^[0-9]+$ ]] || (( 10#$w2 < 1 || 10#$w2 > 256 )); then die "entry-policy.conf WEIGHT_B2 无效。"; fi
        POLICY_WEIGHT_B2=$(( 10#$w2 )) ;;
      SPLICE_AUTO=0|SPLICE_AUTO=1)
        POLICY_SPLICE_AUTO=${line#SPLICE_AUTO=} ;;
      *) die "entry-policy.conf 包含非法配置项。" ;;
    esac
  done <"$file"
}

save_entry_policy() {
  local route_mode=$1 spillover_pct=$2 weight_b1=$3 weight_b2=$4 splice_auto=$5
  cat <<EOF | write_private_file "${TDH_BASE}/entry-policy.conf" 0600
# Managed by Telemt Dual-Hop
ROUTE_MODE=${route_mode}
SPILLOVER_PCT=${spillover_pct}
WEIGHT_B1=${weight_b1}
WEIGHT_B2=${weight_b2}
SPLICE_AUTO=${splice_auto}
EOF
}

extract_haproxy_nameservers() {
  local dns="" dns2="" candidate
  local -a nameservers=()
  if [[ -f $TDH_HAPROXY_CFG ]]; then
    dns=$(awk '$1=="nameserver" && $2=="local" && $3 ~ /:53$/ {sub(/:53$/,"",$3); print $3; exit}' "$TDH_HAPROXY_CFG" 2>/dev/null || true)
    dns2=$(awk '$1=="nameserver" && $2=="backup" && $3 ~ /:53$/ {sub(/:53$/,"",$3); print $3; exit}' "$TDH_HAPROXY_CFG" 2>/dev/null || true)
    if validate_ipv4 "${dns:-}" 2>/dev/null; then
      if [[ -n $dns2 ]] && ! validate_ipv4 "${dns2:-}" 2>/dev/null; then dns2=""; fi
      printf '%s\n%s\n' "$dns" "$dns2"
      return 0
    fi
  fi
  dns="" dns2=""
  mapfile -t nameservers < <(awk '/^nameserver[[:space:]]+[0-9.]+/{print $2}' /etc/resolv.conf 2>/dev/null || true)
  for candidate in "${nameservers[@]}"; do
    validate_ipv4 "${candidate:-}" 2>/dev/null || continue
    if [[ -z $dns ]]; then
      dns=$candidate
    elif [[ $candidate != "$dns" && -z $dns2 ]]; then
      dns2=$candidate
      break
    fi
  done
  [[ -n $dns ]] || dns="1.1.1.1"
  printf '%s\n%s\n' "$dns" "$dns2"
}

render_haproxy_config() {
  local maxconn=$1 dns=$2 dns2=${3:-}
  local route_mode=${4:-failover} spillover_pct=${5:-70} weight_b1=${6:-70} weight_b2=${7:-30} splice_auto=${8:-0}
  local domain_a=${9:-$TDH_DOMAIN_A} domain_b=${10:-$TDH_DOMAIN_B} non_tls_fallback=${11:-0} decoy_addr=${12:-}
  local fallback_limit pending_limit source_limit pressure backup_ns=""
  local maxpipes_line="" splice_line="" spillover_acl="" spillover_backend="" backend_a_block=""
  local content_rules fallback_a_target fallback_b_target fallback_u_target
  local pipes spillover_cap
  # Limit unfinished handshakes separately from established sessions behind NAT.
  # The broader per-source cap applies only under global pressure.
  fallback_limit=$((maxconn / 16))
  pending_limit=$((maxconn / 16))
  source_limit=$((maxconn / 4))
  pressure=$((maxconn * 3 / 4))
  if [[ -n $dns2 && $dns2 != "$dns" ]]; then
    backup_ns=$'\n'"    nameserver backup ${dns2}:53"
  fi
  if [[ $splice_auto == 1 ]]; then
    pipes=$((maxconn / 4))
    if (( pipes < 64 )); then pipes=64; elif (( pipes > 512 )); then pipes=512; fi
    maxpipes_line=$'\n'"    maxpipes ${pipes}"
    splice_line=$'\n'"    option splice-auto"
  fi
  if [[ $non_tls_fallback == 1 ]]; then
    content_rules="    tcp-request content track-sc1 src table tdh_hello if { req.ssl_hello_type 1 }
    tcp-request content accept if { req.ssl_hello_type 1 }
    tcp-request content accept if { req.payload(0,1) -m found }
    tcp-request content reject"
  else
    content_rules="    tcp-request content reject unless { req.ssl_hello_type 1 }
    tcp-request content track-sc1 src table tdh_hello"
  fi
  if [[ -n $decoy_addr ]]; then
    fallback_a_target="${decoy_addr} maxconn ${fallback_limit} maxqueue 1 check inter 10s fall 3 rise 2 backup"
    fallback_b_target="${decoy_addr} maxconn ${fallback_limit} maxqueue 1 check inter 10s fall 3 rise 2 backup"
    fallback_u_target="${decoy_addr} maxconn ${fallback_limit} maxqueue 1 check inter 10s fall 3 rise 2"
  else
    fallback_a_target="${domain_a}:443 maxconn ${fallback_limit} maxqueue 1 check inter 10s fall 3 rise 2 backup resolvers system_dns resolve-prefer ipv4 init-addr libc,none"
    fallback_b_target="${domain_b}:443 maxconn ${fallback_limit} maxqueue 1 check inter 10s fall 3 rise 2 backup resolvers system_dns resolve-prefer ipv4 init-addr libc,none"
    fallback_u_target="${domain_a}:443 maxconn ${fallback_limit} maxqueue 1 check inter 10s fall 3 rise 2 resolvers system_dns resolve-prefer ipv4 init-addr libc,none"
  fi
  if [[ $route_mode == spillover ]]; then
    spillover_cap=$((maxconn * spillover_pct / 100))
    if (( spillover_cap < 1 )); then spillover_cap=1; fi
    spillover_acl=$'\n'"    acl vps1_busy srv_conn(telemt_a/vps1) ge ${spillover_cap}"$'\n'"    use_backend telemt_a_spillover if sni_line_a vps1_busy"
    spillover_backend=$'\n\n'"backend telemt_a_spillover${splice_line}
    server vps2 10.77.2.2:${TDH_TELEMT_PORT} track telemt_health/vps2 send-proxy-v2 tcp-ut 90s
    server vps1 10.77.1.2:${TDH_TELEMT_PORT} track telemt_health/vps1 send-proxy-v2 backup tcp-ut 90s
    server apple_a ${fallback_a_target}"
  fi
  if [[ $route_mode == weighted ]]; then
    backend_a_block="backend telemt_a${splice_line}
    balance leastconn
    server vps1 10.77.1.2:${TDH_TELEMT_PORT} track telemt_health/vps1 send-proxy-v2 weight ${weight_b1} tcp-ut 90s
    server vps2 10.77.2.2:${TDH_TELEMT_PORT} track telemt_health/vps2 send-proxy-v2 weight ${weight_b2} tcp-ut 90s
    server apple_a ${fallback_a_target}"
  else
    backend_a_block="backend telemt_a${splice_line}
    server vps1 10.77.1.2:${TDH_TELEMT_PORT} track telemt_health/vps1 send-proxy-v2 tcp-ut 90s
    server vps2 10.77.2.2:${TDH_TELEMT_PORT} track telemt_health/vps2 send-proxy-v2 backup tcp-ut 90s
    server apple_a ${fallback_a_target}"
  fi
  cat <<EOF
global
    log stdout format raw local0 warning
    zero-warning
    maxconn ${maxconn}${maxpipes_line}
    stats socket /run/telemt-dual-hop/haproxy.sock mode 600 level admin
    user haproxy
    group haproxy

defaults
    log global
    mode tcp
    option dontlog-normal
    option tcp-smart-connect
    option clitcpka
    option srvtcpka
    timeout connect 5s
    timeout client 12h
    timeout server 12h
    timeout client-fin 30s
    timeout server-fin 30s
    timeout queue 1s
    timeout check 3s

resolvers system_dns
    nameserver local ${dns}:53${backup_ns}
    resolve_retries 3
    timeout resolve 2s
    timeout retry 1s
    hold valid 10m

frontend mtp_tls
    bind 0.0.0.0:${PORT_A} tcp-ut 90s
    maxconn ${maxconn}
    option tcp-smart-accept
    stick-table type ip size 64k expire 30s store conn_cur
    tcp-request connection track-sc0 src
    tcp-request connection reject if { fe_conn ge ${pressure} } { sc0_conn_cur gt ${source_limit} }
    tcp-request connection set-var(sess.classified) src_conn_cur(tdh_hello)
    tcp-request connection reject if { sc0_conn_cur,sub(sess.classified) gt ${pending_limit} }
    tcp-request inspect-delay 3s
${content_rules}
    acl sni_line_a req.ssl_sni -i ${domain_a}
    acl sni_line_b req.ssl_sni -i ${domain_b}${spillover_acl}
    use_backend telemt_a if sni_line_a
    use_backend telemt_b if sni_line_b
    default_backend tls_fallback_unknown

backend telemt_health
    option tcp-check
    # Health-agent ready line: up followed by LF.
    tcp-check expect rbinary ^75700[aA]\$
    default-server inter 2s fastinter 500ms fall 3 rise 2
    server vps1 10.77.1.2:${TDH_AGENT_PORT} check
    server vps2 10.77.2.2:${TDH_AGENT_PORT} check

${backend_a_block}${spillover_backend}

backend telemt_b${splice_line}
    server vps2 10.77.2.2:${TDH_TELEMT_PORT} track telemt_health/vps2 send-proxy-v2 tcp-ut 90s
    server vps1 10.77.1.2:${TDH_TELEMT_PORT} track telemt_health/vps1 send-proxy-v2 backup tcp-ut 90s
    server apple_b ${fallback_b_target}

backend tls_fallback_unknown
    timeout server 60s
    timeout tunnel 60s
    tcp-request content reject if { be_conn gt ${fallback_limit} }
    server apple_unknown ${fallback_u_target}

# Counter only. A connection enters this table once its ClientHello is complete.
backend tdh_hello
    stick-table type ip size 64k expire 30s store conn_cur
EOF
}

write_haproxy_config() {
  local maxconn dns="" dns2="" tmp decoy_addr="" domain_a=$TDH_DOMAIN_A domain_b=$TDH_DOMAIN_B
  local -a ns_lines=()
  local POLICY_ROUTE_MODE POLICY_SPILLOVER_PCT POLICY_WEIGHT_B1 POLICY_WEIGHT_B2 POLICY_SPLICE_AUTO
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  maxconn=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
  load_entry_policy
  load_stealth_policy
  if (( STEALTH_ACTIVE )); then
    domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
    if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
      decoy_addr="${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT}"
    fi
  fi
  mapfile -t ns_lines < <(extract_haproxy_nameservers)
  dns=${ns_lines[0]:-1.1.1.1}
  dns2=${ns_lines[1]:-}
  tmp=$(mktemp "${TDH_BASE}/haproxy.cfg.XXXXXX")
  render_haproxy_config "$maxconn" "$dns" "$dns2" \
    "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO" \
    "$domain_a" "$domain_b" "$STEALTH_NON_TLS_FALLBACK" "$decoy_addr" >"$tmp"
  chmod 0640 "$tmp"
  chown root:haproxy "$tmp"
  if ! haproxy -c -f "$tmp"; then
    rm -f "$tmp"
    die "HAProxy 配置校验失败；保留原有有效配置。"
  fi
  mv -fT -- "$tmp" "$TDH_HAPROXY_CFG"
}

manage_entry_route() {
  local action=${1:-status} arg1=${2:-} arg2=${3:-}
  local maxconn dns dns2 domain_a domain_b decoy_addr=""
  local -a ns_lines=()
  local POLICY_ROUTE_MODE POLICY_SPILLOVER_PCT POLICY_WEIGHT_B1 POLICY_WEIGHT_B2 POLICY_SPLICE_AUTO
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  local new_mode new_pct new_w1 new_w2
  load_state || die "尚未安装。"
  require_current_state
  [[ $TDH_ROLE == entry ]] || die "a route 仅适用于入口节点。"
  load_entry_policy
  load_stealth_policy
  domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
  domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
  if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then decoy_addr="${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT}"; fi
  new_mode=$POLICY_ROUTE_MODE new_pct=$POLICY_SPILLOVER_PCT
  new_w1=$POLICY_WEIGHT_B1 new_w2=$POLICY_WEIGHT_B2
  case $action in
    status)
      case $POLICY_ROUTE_MODE in
        failover)
          printf '线路分流模式：failover（双线路互备，线路 A 主走后端 A / 线路 B 主走后端 B，splice-auto=%s）\n' "$POLICY_SPLICE_AUTO" ;;
        weighted)
          printf '线路 A 分流模式：weighted（权重=%s:%s，splice-auto=%s）\n' "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO" ;;
        *)
          printf '线路 A 分流模式：%s（溢流阈值=%s%%，权重=%s:%s，splice-auto=%s）\n' \
            "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO" ;;
      esac
      return 0 ;;
    failover)
      new_mode=failover ;;
    spillover)
      new_mode=spillover
      if [[ -n $arg1 ]]; then
        if [[ ! $arg1 =~ ^[0-9]+$ ]] || (( 10#$arg1 < 30 || 10#$arg1 > 95 )); then die "溢流阈值必须是 30-95 的整数。"; fi
        new_pct=$(( 10#$arg1 ))
      fi ;;
    weighted)
      new_mode=weighted
      if [[ -n $arg1 || -n $arg2 ]]; then
        if [[ ! $arg1 =~ ^[0-9]+$ || ! $arg2 =~ ^[0-9]+$ ]] || \
           (( 10#$arg1 < 1 || 10#$arg1 > 256 || 10#$arg2 < 1 || 10#$arg2 > 256 )); then
          die "权重必须是 1-256 的两个整数，例如：a route weighted 70 30"
        fi
        new_w1=$(( 10#$arg1 )) new_w2=$(( 10#$arg2 ))
      fi ;;
    *)
      die "用法：a route [status|failover|spillover [30-95]|weighted [w1 w2]]" ;;
  esac
  maxconn=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
  mapfile -t ns_lines < <(extract_haproxy_nameservers)
  dns=${ns_lines[0]:-1.1.1.1}
  dns2=${ns_lines[1]:-}
  exec 3< <(render_haproxy_config "$maxconn" "$dns" "$dns2" "$new_mode" "$new_pct" "$new_w1" "$new_w2" "$POLICY_SPLICE_AUTO" "$domain_a" "$domain_b" "$STEALTH_NON_TLS_FALLBACK" "$decoy_addr")
  backend_maintenance apply-policy ""
  save_entry_policy "$new_mode" "$new_pct" "$new_w1" "$new_w2" "$POLICY_SPLICE_AUTO"
  ok "已平滑切换线路 A 分流模式为 ${new_mode}（现有连接保持不断开）。"
}

manage_entry_splice() {
  local action=${1:-status} maxconn dns dns2 new_splice pipe_info domain_a domain_b decoy_addr=""
  local -a ns_lines=()
  local POLICY_ROUTE_MODE POLICY_SPILLOVER_PCT POLICY_WEIGHT_B1 POLICY_WEIGHT_B2 POLICY_SPLICE_AUTO
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_state || die "尚未安装。"
  require_current_state
  [[ $TDH_ROLE == entry ]] || die "a splice 仅适用于入口节点。"
  load_entry_policy
  load_stealth_policy
  domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
  domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
  if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then decoy_addr="${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT}"; fi
  case $action in
    status)
      pipe_info="（未读取到运行中管道统计）"
      if [[ -S /run/telemt-dual-hop/haproxy.sock ]]; then
        pipe_info=$(printf 'show info\n' | timeout 2 socat - UNIX-CONNECT:/run/telemt-dual-hop/haproxy.sock 2>/dev/null | \
          awk -F': ' '/^(Maxpipes|PipesUsed|PipesFree): /{printf "%s=%s ", $1, $2}' || true)
        [[ -n $pipe_info ]] || pipe_info="（未读取到运行中管道统计）"
      fi
      printf 'HAProxy 零拷贝 splice-auto：%s %s\n' "$([[ $POLICY_SPLICE_AUTO == 1 ]] && echo 开启 || echo 关闭)" "$pipe_info"
      return 0 ;;
    on)
      haproxy -vv 2>/dev/null | grep -Fq '+LINUX_SPLICE' || die "当前 HAProxy 未编译 +LINUX_SPLICE 支持。"
      new_splice=1 ;;
    off)
      new_splice=0 ;;
    *)
      die "用法：a splice [status|on|off]" ;;
  esac
  maxconn=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
  mapfile -t ns_lines < <(extract_haproxy_nameservers)
  dns=${ns_lines[0]:-1.1.1.1}
  dns2=${ns_lines[1]:-}
  exec 3< <(render_haproxy_config "$maxconn" "$dns" "$dns2" "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$new_splice" "$domain_a" "$domain_b" "$STEALTH_NON_TLS_FALLBACK" "$decoy_addr")
  backend_maintenance apply-policy ""
  save_entry_policy "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$new_splice"
  ok "已平滑切换 HAProxy splice-auto=${new_splice}（现有连接保持不断开）。"
}

manage_stealth() {
  local action=${1:-status} domain="" domain_b="" link_host="" decoy_mode=remote decoy_host=127.0.0.1 decoy_port=8443
  local unknown_sni=auto maint=0 non_tls=1 tickets=0 timing=1 maxconn dns dns2 decoy_addr=""
  local -a ns_lines=()
  local POLICY_ROUTE_MODE POLICY_SPILLOVER_PCT POLICY_WEIGHT_B1 POLICY_WEIGHT_B2 POLICY_SPLICE_AUTO
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_state || die "尚未安装。"
  require_current_state
  load_stealth_policy
  case $action in
    status)
      printf '隐蔽配置：%s\n' "$([[ $STEALTH_ACTIVE == 1 ]] && echo 已启用 || echo 默认模板)"
      printf '  伪装域名 A：%s\n' "${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}"
      if [[ $TDH_ROLE != direct ]]; then
        printf '  伪装域名 B：%s\n' "${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}"
      fi
      printf '  链接地址：%s\n' "${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}"
      printf '  源站模式：%s（%s:%s）\n' "$STEALTH_DECOY_MODE" "$STEALTH_DECOY_HOST" "$STEALTH_DECOY_PORT"
      printf '  未知 SNI：%s | 非 TLS 回落：%s | 会话票据：%s | 时延归一化：%s\n' \
        "$STEALTH_UNKNOWN_SNI_ACTION" "$STEALTH_NON_TLS_FALLBACK" "$STEALTH_TLS_TICKETS" "$STEALTH_TIMING_NORM"
      printf '  提示：如使用 Cloudflare 域名，务必保持「仅 DNS（灰云）」，TTL 自动即可，切勿开启小黄云。\n' ;;
    vet)
      shift || true
      domain=${1:-}
      [[ -n $domain ]] || die "用法：a stealth vet <域名> [--self]"
      shift || true
      if [[ ${1:-} == --self ]]; then
        stealth_python vet-domain "$domain" --expect-ip "$ENTRY_PUBLIC_IP"
      else
        stealth_python vet-domain "$domain"
      fi ;;
    non-tls-fallback)
      [[ $TDH_ROLE == entry ]] || die "non-tls-fallback 仅适用于入口节点。"
      case ${2:-} in
        on) STEALTH_NON_TLS_FALLBACK=1 ;;
        off) STEALTH_NON_TLS_FALLBACK=0 ;;
        *) die "用法：a stealth non-tls-fallback on|off" ;;
      esac
      load_entry_policy
      domain=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
      domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
      if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then decoy_addr="${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT}"; fi
      maxconn=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
      mapfile -t ns_lines < <(extract_haproxy_nameservers)
      dns=${ns_lines[0]:-1.1.1.1}
      dns2=${ns_lines[1]:-}
      exec 3< <(render_haproxy_config "$maxconn" "$dns" "$dns2" "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO" "$domain" "$domain_b" "$STEALTH_NON_TLS_FALLBACK" "$decoy_addr")
      backend_maintenance apply-policy ""
      save_stealth_policy
      ok "已平滑切换非 TLS 回落为 ${STEALTH_NON_TLS_FALLBACK}（现有连接不断开）。" ;;
    enable)
      shift || true
      domain=${1:-}
      [[ -n $domain ]] || die "用法：a stealth enable <域名> [--domain-b FQDN] [--link-host FQDN] [--decoy local|remote] [--decoy-host IP] [--decoy-port PORT] [--unknown-sni auto|reject_handshake|mask] --maintenance"
      shift || true
      while (( $# )); do
        case $1 in
          --domain-b) domain_b=${2:-}; shift 2 ;;
          --link-host) link_host=${2:-}; shift 2 ;;
          --decoy)
            case ${2:-} in
              local|local_nginx) decoy_mode=local_nginx ;;
              remote|none) decoy_mode=none ;;
              *) die "--decoy 仅支持 local 或 remote。" ;;
            esac
            shift 2 ;;
          --decoy-host) decoy_host=${2:-}; shift 2 ;;
          --decoy-port) decoy_port=${2:-}; shift 2 ;;
          --unknown-sni) unknown_sni=${2:-}; shift 2 ;;
          --maintenance) maint=1; shift ;;
          *) die "未知参数：$1" ;;
        esac
      done
      [[ $domain =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]] || die "域名格式无效。"
      if [[ -n $domain_b && ! $domain_b =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]]; then die "domain-b 格式无效。"; fi
      if [[ -n $link_host && ! $link_host =~ ^[a-z0-9]([a-z0-9.-]{0,251}[a-z0-9])?$ ]]; then die "link-host 格式无效。"; fi
      if [[ ! $decoy_port =~ ^[0-9]+$ ]] || (( 10#$decoy_port < 1 || 10#$decoy_port > 65535 )); then die "decoy-port 无效。"; fi
      case $unknown_sni in auto|reject_handshake|mask|drop) ;; *) die "--unknown-sni 参数无效。"; ;; esac
      STEALTH_DOMAIN_A=$domain
      STEALTH_DOMAIN_B=${domain_b:-$domain}
      STEALTH_LINK_HOST=$link_host
      STEALTH_DECOY_MODE=$decoy_mode
      STEALTH_DECOY_HOST=$decoy_host
      STEALTH_DECOY_PORT=$(( 10#$decoy_port ))
      STEALTH_UNKNOWN_SNI_ACTION=$unknown_sni
      STEALTH_NON_TLS_FALLBACK=$non_tls
      STEALTH_TLS_TICKETS=$tickets
      STEALTH_TIMING_NORM=$timing
      local display_domains=$STEALTH_DOMAIN_A
      if [[ -n $STEALTH_DOMAIN_B && $STEALTH_DOMAIN_B != "$STEALTH_DOMAIN_A" ]]; then
        display_domains="${STEALTH_DOMAIN_A} / ${STEALTH_DOMAIN_B}"
      fi
      if [[ $TDH_ROLE == entry ]]; then
        if [[ $INSTALL_PHASE != ready ]]; then
          save_stealth_policy
          ok "已保存入口伪装配置（${display_domains}），将在生成加入码与启用集群时生效。"
        else
          load_entry_policy
          if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then decoy_addr="${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT}"; fi
          maxconn=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
          mapfile -t ns_lines < <(extract_haproxy_nameservers)
          dns=${ns_lines[0]:-1.1.1.1}
          dns2=${ns_lines[1]:-}
          exec 3< <(render_haproxy_config "$maxconn" "$dns" "$dns2" "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO" "$STEALTH_DOMAIN_A" "$STEALTH_DOMAIN_B" "$STEALTH_NON_TLS_FALLBACK" "$decoy_addr")
          backend_maintenance apply-policy ""
          save_stealth_policy
          if [[ $STEALTH_DECOY_MODE == local_nginx ]] && [[ -n $(read_ufw_status 2>/dev/null || true) ]]; then
            ufw allow in on tdh1 from 10.77.1.2 to 10.77.1.1 port "$STEALTH_DECOY_PORT" proto tcp comment 'telemt-dual-hop decoy' >/dev/null 2>&1 || true
            ufw allow in on tdh2 from 10.77.2.2 to 10.77.2.1 port "$STEALTH_DECOY_PORT" proto tcp comment 'telemt-dual-hop decoy' >/dev/null 2>&1 || true
          fi
          ok "入口已平滑切换隐蔽配置（${display_domains}），现有连接保持不断开。"
        fi
      else
        (( maint )) || die "在单机或后端启用隐蔽配置会重启 Telemt，请加 --maintenance 确认（中转后端请先在入口排空）。"
        local unit=$TDH_DIRECT_UNIT bind_ip=0.0.0.0 bind_port=$PORT_A backup_conf="" had_conf=0 backup_toml="" ready=0 attempt
        if [[ $TDH_ROLE != direct ]]; then unit=telemt-dual-hop-telemt.service bind_ip=$LOCAL_WG_IP bind_port=$TDH_TELEMT_PORT; fi
        if [[ -f ${TDH_BASE}/stealth.conf ]]; then
          had_conf=1
          backup_conf=$(mktemp "${TDH_BASE}/stealth.conf.XXXXXX")
          cp -pf -- "${TDH_BASE}/stealth.conf" "$backup_conf"
        fi
        backup_toml=$(mktemp "${TDH_CONFIG_DIR}/telemt.toml.XXXXXX")
        cp -pf -- "${TDH_CONFIG_DIR}/telemt.toml" "$backup_toml"
        save_stealth_policy
        write_telemt_config "$bind_ip" "$bind_port" "$TDH_API_PORT" "$PORT_A"
        if systemctl restart "$unit"; then
          for ((attempt=1; attempt<=15; attempt++)); do
            if [[ $TDH_ROLE == direct ]]; then
              if wait_for_direct_ready 2 >/dev/null 2>&1; then ready=1; break; fi
            else
              if health_agent_is_up "$LOCAL_WG_IP" "$TDH_AGENT_PORT"; then ready=1; break; fi
            fi
            sleep 2
          done
        fi
        if (( ! ready )); then
          if (( had_conf )); then mv -fT -- "$backup_conf" "${TDH_BASE}/stealth.conf"; else rm -f -- "${TDH_BASE}/stealth.conf"; fi
          mv -fT -- "$backup_toml" "${TDH_CONFIG_DIR}/telemt.toml"
          systemctl restart "$unit" >/dev/null 2>&1 || true
          die "隐蔽配置重启后未就绪，已恢复原配置。"
        fi
        rm -f -- "$backup_toml" ${backup_conf:+"$backup_conf"}
        ok "已启用隐蔽配置（${display_domains}）并通过就绪检查。"
      fi ;;
    reset)
      if [[ $TDH_ROLE == entry ]]; then
        if [[ $INSTALL_PHASE != ready ]]; then
          rm -f -- "${TDH_BASE}/stealth.conf"
          ok "已恢复入口默认伪装模板（将在生成加入码与启用集群时生效）。"
        else
          load_entry_policy
          maxconn=$(configured_cluster_connection_limit) || die "集群容量参数无效。"
          mapfile -t ns_lines < <(extract_haproxy_nameservers)
          dns=${ns_lines[0]:-1.1.1.1}
          dns2=${ns_lines[1]:-}
          exec 3< <(render_haproxy_config "$maxconn" "$dns" "$dns2" "$POLICY_ROUTE_MODE" "$POLICY_SPILLOVER_PCT" "$POLICY_WEIGHT_B1" "$POLICY_WEIGHT_B2" "$POLICY_SPLICE_AUTO")
          backend_maintenance apply-policy ""
          rm -f -- "${TDH_BASE}/stealth.conf"
          ok "已平滑恢复入口默认伪装模板。"
        fi
      else
        [[ ${2:-} == --maintenance ]] || die "恢复默认伪装配置会重启 Telemt，请加 --maintenance。"
        local unit=$TDH_DIRECT_UNIT bind_ip=0.0.0.0 bind_port=$PORT_A
        if [[ $TDH_ROLE != direct ]]; then unit=telemt-dual-hop-telemt.service bind_ip=$LOCAL_WG_IP bind_port=$TDH_TELEMT_PORT; fi
        rm -f -- "${TDH_BASE}/stealth.conf"
        write_telemt_config "$bind_ip" "$bind_port" "$TDH_API_PORT" "$PORT_A"
        systemctl restart "$unit"
        ok "已恢复默认 Telemt 伪装配置。"
      fi ;;
    *)
      die "用法：a stealth [status|vet <域名>|enable <域名> [选项]|non-tls-fallback on|off|reset]" ;;
  esac
}

manage_decoy() {
  local action=${1:-status} domain="" domain_b="" acme_mode=http01 port=8443 email=""
  local webroot=/var/www/telemt-decoy cert_dir="${TDH_BASE}/decoy"
  local site_avail=/etc/nginx/sites-available/telemt-decoy.conf site_en=/etc/nginx/sites-enabled/telemt-decoy.conf
  local default_en=/etc/nginx/sites-enabled/default default_avail=/etc/nginx/sites-available/default
  local default_marker="${TDH_BASE}/decoy.disabled-default"
  local -a listen_args=() extra_domain_args=() acme_domain_args=()
  load_state || die "尚未安装。"
  require_current_state
  case $action in
    status)
      if systemctl is-active --quiet nginx.service 2>/dev/null; then
        ok "Nginx 伪装站服务运行中。"
      else
        warn "Nginx 伪装站服务未运行。"
      fi
      if [[ -f ${cert_dir}/fullchain.pem ]]; then
        local days
        days=$(stealth_python cert-days "${cert_dir}/fullchain.pem" 2>/dev/null || echo -1)
        printf '证书有效期剩余：%s 天\n' "$days"
        openssl x509 -enddate -noout -in "${cert_dir}/fullchain.pem" 2>/dev/null || true
      fi
      if [[ -f ${TDH_BASE}/decoy.managed ]]; then
        printf '托管记录：%s\n' "$(<"${TDH_BASE}/decoy.managed")"
      fi ;;
    remove)
      rm -f -- "$site_en" "$site_avail" "${TDH_BASE}/decoy.managed" \
        /etc/systemd/system/nginx.service.d/90-telemt-wg.conf
      rmdir --ignore-fail-on-non-empty /etc/systemd/system/nginx.service.d 2>/dev/null || true
      if [[ -f $default_marker && ! -e $default_en && -f $default_avail ]]; then
        ln -sfT -- "$default_avail" "$default_en" || true
      fi
      rm -f -- "$default_marker"
      safe_remove_tree "$webroot"
      if command -v ufw >/dev/null 2>&1; then
        ufw --force delete allow from 0.0.0.0/0 to any port 80 proto tcp comment 'telemt-dual-hop acme' >/dev/null 2>&1 || true
      fi
      if command -v nginx >/dev/null 2>&1 && nginx -t >/dev/null 2>&1; then
        systemctl reload nginx >/dev/null 2>&1 || true
      fi
      systemctl daemon-reload >/dev/null 2>&1 || true
      ok "已移除托管的本地 Nginx 伪装站。" ;;
    setup)
      shift || true
      domain=${1:-}
      [[ -n $domain ]] || die "用法：a decoy setup <域名> [--domain-b FQDN] [--acme http01|cf-dns] [--port 8443] [--email EMAIL]"
      shift || true
      while (( $# )); do
        case $1 in
          --domain-b) domain_b=${2:-}; shift 2 ;;
          --acme) acme_mode=${2:-}; shift 2 ;;
          --port) port=${2:-}; shift 2 ;;
          --email) email=${2:-}; shift 2 ;;
          *) die "未知参数：$1" ;;
        esac
      done
      domain=$(stealth_python sanitize-domain "$domain") || die "域名格式无效。"
      if [[ -n $domain_b ]]; then
        domain_b=$(stealth_python sanitize-domain "$domain_b") || die "备用线路域名格式无效。"
        if [[ $domain_b == "$domain" ]]; then domain_b=""; fi
      fi
      acme_domain_args=(-d "$domain")
      if [[ -n $domain_b ]]; then
        extra_domain_args=(--extra-domain "$domain_b")
        acme_domain_args+=(-d "$domain_b")
      fi
      if [[ ! $port =~ ^[0-9]+$ ]] || (( 10#$port < 1024 || 10#$port > 65535 )); then die "伪装端口需为 1024-65535。"; fi
      case $acme_mode in cf-dns|http01) ;; *) die "--acme 仅支持 http01 或 cf-dns。"; ;; esac
      if ! command -v nginx >/dev/null 2>&1 || ! command -v crontab >/dev/null 2>&1; then
        info "正在安装轻量 Nginx 与 cron 续期依赖……"
        apt_get_with_lock_wait update -qq
        apt_get_with_lock_wait install -y --no-install-recommends nginx-light cron || \
          apt_get_with_lock_wait install -y --no-install-recommends nginx cron
      fi
      (umask 022; install -d -m 0755 /var/www "$webroot" "$webroot/.well-known" "$webroot/.well-known/acme-challenge" /etc/nginx/sites-available /etc/nginx/sites-enabled)
      install -d -m 0700 "$cert_dir"
      (umask 022; stealth_python render-decoy-site --domain "$domain" --webroot "$webroot" "${extra_domain_args[@]}" >/dev/null)
      local has_wg1=0 has_wg2=0
      listen_args=(--listen "127.0.0.1:${port}")
      if [[ $TDH_ROLE == entry ]]; then
        if ip -4 addr show dev tdh1 2>/dev/null | grep -Fq '10.77.1.1/'; then
          listen_args+=(--listen "10.77.1.1:${port}")
          has_wg1=1
        fi
        if ip -4 addr show dev tdh2 2>/dev/null | grep -Fq '10.77.2.1/'; then
          listen_args+=(--listen "10.77.2.1:${port}")
          has_wg2=1
        fi
      fi
      local -a extra_http=()
      if [[ $acme_mode == http01 ]]; then extra_http=(--http-port 80); fi
      if [[ ! -x /root/.acme.sh/acme.sh ]]; then
        info "正在安装 acme.sh 证书工具……"
        install -d -m 0700 /root/.acme.sh
        if [[ -n $email ]]; then
          (umask 022; curl -q -fsSL --proto '=https' --tlsv1.2 https://get.acme.sh | HOME=/root sh -s -- "email=$email") >/dev/null
        else
          (umask 022; curl -q -fsSL --proto '=https' --tlsv1.2 https://get.acme.sh | HOME=/root sh -s) >/dev/null
        fi
        chmod 0700 /root/.acme.sh || true
      fi
      if [[ -L $default_en ]] && [[ $(readlink -f "$default_en" 2>/dev/null || true) == "$default_avail" ]]; then
        rm -f -- "$default_en"
        printf '1\n' | write_private_file "$default_marker" 0600
      fi
      local issue_rc=0
      if [[ $acme_mode == http01 ]]; then
        # Temporarily bootstrap HTTP-80 challenge endpoint BEFORE calling acme.sh.
        stealth_python render-nginx-acme --domain "$domain" --webroot "$webroot" --http-port 80 "${extra_domain_args[@]}" >"$site_avail"
        chmod 0644 "$site_avail"
        ln -sfT -- "$site_avail" "$site_en"
        nginx -t || die "临时 HTTP-01 Nginx 配置校验失败（请检查是否已有其他程序占用 80 端口）。"
        systemctl enable --now nginx.service
        systemctl reload nginx.service
        if [[ -n $(read_ufw_status 2>/dev/null || true) ]]; then
          ufw allow from 0.0.0.0/0 to any port 80 proto tcp comment 'telemt-dual-hop acme' >/dev/null 2>&1 || true
        fi
        info "正在通过 Let's Encrypt HTTP-01 自动申请 ${domain}${domain_b:+ / $domain_b} 证书……"
        issue_rc=0
        (umask 022; HOME=/root /root/.acme.sh/acme.sh --issue -w "$webroot" "${acme_domain_args[@]}" --keylength ec-384 --server letsencrypt) || issue_rc=$?
        if (( issue_rc != 0 && issue_rc != 2 )); then
          rm -f -- "$site_en" "$site_avail"
          if [[ -f $default_marker && ! -e $default_en && -f $default_avail ]]; then
            ln -sfT -- "$default_avail" "$default_en" || true
            rm -f -- "$default_marker"
          fi
          if command -v nginx >/dev/null 2>&1 && nginx -t >/dev/null 2>&1; then
            systemctl reload nginx >/dev/null 2>&1 || true
          fi
          die "HTTP-01 证书申请失败。请确认 DNS 已解析到本机（灰色仅 DNS）、云厂商安全组放行 TCP 80，或改用 Cloudflare DNS API。"
        fi
      else
        if [[ -z ${CF_Token:-} ]]; then
          info "获取方式：Cloudflare → 我的个人资料 → API 令牌 → 创建令牌（编辑区域 DNS）"
          CF_Token=$(prompt_secret "请粘贴 Cloudflare API Token（输入隐藏）")
          export CF_Token
        fi
        info "正在通过 Cloudflare DNS API（Let's Encrypt）申请 ${domain}${domain_b:+ / $domain_b} 证书……"
        issue_rc=0
        HOME=/root /root/.acme.sh/acme.sh --issue --dns dns_cf "${acme_domain_args[@]}" --keylength ec-384 --server letsencrypt || issue_rc=$?
        if (( issue_rc != 0 && issue_rc != 2 )); then
          if [[ -f $default_marker && ! -e $default_en && -f $default_avail ]]; then
            ln -sfT -- "$default_avail" "$default_en" || true
            rm -f -- "$default_marker"
          fi
          die "Cloudflare DNS API 证书申请失败，请检查 Token 权限与域名归属。"
        fi
      fi
      HOME=/root /root/.acme.sh/acme.sh --install-cert -d "$domain" --ecc \
        --key-file "${cert_dir}/privkey.pem" \
        --fullchain-file "${cert_dir}/fullchain.pem" \
        --reloadcmd "systemctl try-reload-or-restart nginx"
      chmod 0600 "${cert_dir}/privkey.pem"
      if (( has_wg1 && has_wg2 )); then
        install -d -m 0755 /etc/systemd/system/nginx.service.d
        cat >/etc/systemd/system/nginx.service.d/90-telemt-wg.conf <<'EOF'
[Unit]
After=wg-quick@tdh1.service wg-quick@tdh2.service
Wants=wg-quick@tdh1.service wg-quick@tdh2.service
EOF
        chmod 0644 /etc/systemd/system/nginx.service.d/90-telemt-wg.conf
        systemctl daemon-reload
      fi
      stealth_python render-nginx-decoy --domain "$domain" --cert "${cert_dir}/fullchain.pem" \
        --key "${cert_dir}/privkey.pem" "${listen_args[@]}" --webroot "$webroot" "${extra_http[@]}" "${extra_domain_args[@]}" >"$site_avail"
      chmod 0644 "$site_avail"
      ln -sfT -- "$site_avail" "$site_en"
      nginx -t || die "Nginx 伪装配置校验失败。"
      systemctl enable --now nginx.service
      systemctl reload nginx.service
      printf '%s %s %s%s\n' "$domain" "$port" "$acme_mode" "${domain_b:+ $domain_b}" | write_private_file "${TDH_BASE}/decoy.managed" 0600
      ok "本地 Nginx TLS 1.3 伪装站已就绪（${domain}${domain_b:+ / $domain_b} -> 仅回环/WG:${port}，证书方式：${acme_mode}）。" ;;
    *)
      die "用法：a decoy [status|setup <域名> [--domain-b FQDN] [--acme http01|cf-dns] [--port 8443]|remove]" ;;
  esac
}

run_stealth_check() {
  local host=127.0.0.1 port="" domain="" as_json=0
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_state || die "尚未安装。"
  require_current_state
  load_stealth_policy
  port=$PORT_A
  domain=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
  while (( $# )); do
    case $1 in
      --host) host=${2:-}; shift 2 ;;
      --port) port=${2:-}; shift 2 ;;
      --domain) domain=${2:-}; shift 2 ;;
      --json) as_json=1; shift ;;
      *) die "用法：a stealth-check [--host IP] [--port PORT] [--domain SNI] [--json]" ;;
    esac
  done
  local -a args=(stealth-check --host "$host" --port "$port" --domain "$domain")
  if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
    args+=(--decoy-host "$STEALTH_DECOY_HOST" --decoy-port "$STEALTH_DECOY_PORT")
  fi
  if (( as_json )); then args+=(--json); fi
  stealth_python "${args[@]}"
}

write_haproxy_unit() {
  local mem_high mem_max
  read -r mem_high mem_max < <(calculate_service_memory_limits) || die "无法计算服务内存上限。"
  cat >/etc/systemd/system/telemt-dual-hop-haproxy.service <<EOF
[Unit]
Description=Telemt Dual-Hop dedicated HAProxy
After=network-online.target wg-quick@tdh1.service wg-quick@tdh2.service
Wants=network-online.target wg-quick@tdh1.service wg-quick@tdh2.service
StartLimitIntervalSec=0

[Service]
Type=notify
RuntimeDirectory=telemt-dual-hop
RuntimeDirectoryMode=0750
ExecStart=/usr/sbin/haproxy -Ws -f ${TDH_HAPROXY_CFG} -p /run/telemt-dual-hop/haproxy.pid
ExecReload=/usr/sbin/haproxy -c -f ${TDH_HAPROXY_CFG}
ExecReload=/bin/kill -USR2 \$MAINPID
KillMode=mixed
Restart=always
RestartSec=5s
UMask=0077
LogRateLimitIntervalSec=30s
LogRateLimitBurst=100
LimitNOFILE=524288
MemoryHigh=${mem_high}
MemoryMax=${mem_max}
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ProtectKernelTunables=true
ProtectKernelModules=true
ProtectControlGroups=true
RestrictSUIDSGID=true
RestrictAddressFamilies=AF_UNIX AF_INET AF_NETLINK
LockPersonality=true
ReadWritePaths=/run/telemt-dual-hop

[Install]
WantedBy=multi-user.target
EOF
  chmod 0644 /etc/systemd/system/telemt-dual-hop-haproxy.service
}

telemt_listener_is_owned() {
  local address=$1 port=$2 pid unit
  validate_port "$port" || return 1
  case $TDH_ROLE in
    direct) unit=$TDH_DIRECT_UNIT ;;
    backend1|backend2) unit=telemt-dual-hop-telemt.service ;;
    *) return 1 ;;
  esac
  pid=$(timeout 2 systemctl show "$unit" --property=MainPID --value) || return 1
  [[ $pid =~ ^[1-9][0-9]*$ && /proc/$pid/exe -ef $TDH_BIN ]] || return 1
  timeout 2 ss -H -ltnp "sport = :$port" 2>/dev/null | \
    awk -v addr="$address:$port" -v owner="pid=$pid," '
      $4 == addr && index($0, owner) {found++}
      END {exit !(NR == 1 && found == 1)}
    '
}

telemt_api_is_owned() {
  telemt_listener_is_owned 127.0.0.1 "$TDH_API_PORT"
}

query_telemt_api() {
  local api_port=$1 endpoint=$2 budget=${3:-5} escaped_token
  validate_port "$api_port" || return 1
  [[ $api_port == "$TDH_API_PORT" && $API_TOKEN =~ ^[a-f0-9]{64}$ ]] || return 1
  local started=$SECONDS
  telemt_api_is_owned || return 1
  budget=$((budget - (SECONDS - started)))
  (( budget > 0 )) || return 1
  escaped_token=${API_TOKEN//\\/\\\\}
  escaped_token=${escaped_token//\"/\\\"}
  # Loopback credentials must never inherit proxies, .curlrc or appear in argv.
  {
    if [[ -n $API_TOKEN ]]; then printf 'header = "Authorization: Bearer %s"\n' "$escaped_token"; fi
  } | curl -q --noproxy '*' --config - -fsS --connect-timeout 2 --max-time "$budget" \
      "http://127.0.0.1:${api_port}${endpoint}"
}

query_telemt_link() {
  local api_port=$1 username=$2 domain=$3 domain_hex
  domain_hex=$(printf '%s' "$domain" | od -An -tx1 | tr -d ' \n')
  query_telemt_api "$api_port" /v1/users "${4:-5}" | \
    jq -er --arg username "$username" --arg suffix "$domain_hex" \
      'first(.data[] | select(.username == $username) | .links.tls[]? | select(ascii_downcase | endswith($suffix)))'
}

check_watch_paths() {
  local file
  for file in /etc/systemd/system/"$TDH_WATCH".{service,timer}; do
    [[ -e $file || -L $file ]] || continue
    if [[ $1 == fresh || -L $file || ! -f $file ]] || ! trusted_local_file "$file" ||
       ! grep -Fxq '# TDH_DIRECT_WATCH=1' "$file"; then
      warn "已保留非本脚本管理的自动恢复文件：$file"
      return 1
    fi
  done
}

enable_direct_watch() {
  local path=/etc/systemd/system/$TDH_WATCH
  check_watch_paths managed || die "自动恢复路径冲突。"
  grep -Fxq '# TDH_DIRECT_WATCH=1' "$TDH_MANAGER" || die "请先更新已安装的管理脚本。"
  if [[ ! -e $path.service ]]; then
    cat >"$path.service" <<EOF
# TDH_DIRECT_WATCH=1
[Unit]
Description=Check standalone Telemt local accept queues
ConditionPathExists=$TDH_STATE

[Service]
Type=oneshot
ExecStart=$TDH_MANAGER --direct-watch
TimeoutStartSec=50s
UMask=0077
NoNewPrivileges=yes
PrivateTmp=yes
ProtectHome=yes
ProtectSystem=strict
ReadWritePaths=/run/lock
RuntimeDirectory=$TDH_WATCH
RuntimeDirectoryMode=0700
RuntimeDirectoryPreserve=yes
RestrictAddressFamilies=AF_UNIX AF_INET AF_NETLINK
EOF
    chmod 0644 "$path.service"
  fi
  if [[ ! -e $path.timer ]]; then
    cat >"$path.timer" <<EOF
# TDH_DIRECT_WATCH=1
[Unit]
Description=Periodic standalone Telemt liveness check

[Timer]
OnActiveSec=45s
OnUnitInactiveSec=45s
AccuracySec=3s

[Install]
WantedBy=timers.target
EOF
    chmod 0644 "$path.timer"
  fi
  systemctl daemon-reload
  systemctl --quiet enable --now "$TDH_WATCH.timer"
}

disable_direct_watch() {
  local path=/etc/systemd/system/$TDH_WATCH
  check_watch_paths managed || return 1
  [[ -e $path.timer || -e $path.service ]] || return 0
  if [[ -e $path.timer ]]; then systemctl disable --now "$TDH_WATCH.timer" || return 1; fi
  if [[ -e $path.service ]]; then systemctl stop "$TDH_WATCH.service" || return 1; fi
  rm -f -- "$path.timer" "$path.service" || return 1
  if [[ -d /run/$TDH_WATCH && ! -L /run/$TDH_WATCH && $(stat -c %u:%a "/run/$TDH_WATCH") == 0:700 ]]; then
    rm -f -- "/run/$TDH_WATCH/attempts" "/run/$TDH_WATCH/attempts.tmp" || return 1
    rmdir -- "/run/$TDH_WATCH" || return 1
  fi
  systemctl daemon-reload
}

direct_watch() {
  local invocation response rc
  TDH_ROLE=direct
  systemctl is-active --quiet "$TDH_DIRECT_UNIT" || return 0
  invocation=$(systemctl show -p InvocationID --value "$TDH_DIRECT_UNIT") || return 0
  [[ $invocation =~ ^[0-9a-f]{32}$ ]] && telemt_api_is_owned || return 0
  # No token. Any HTTP response (including 401 or 503) proves local progress.
  rc=0
  response=$(curl -q --noproxy '*' -s -o /dev/null -w '%{http_code}' --max-time 3 \
    "http://127.0.0.1:$TDH_API_PORT/v1/health/ready") || rc=$?
  [[ $rc == 28 && $response == 000 ]] || return 0
  acquire_lock --skip-busy
  load_state && state_is_current && [[ $TDH_ROLE == direct && $INSTALL_PHASE == ready && -n $LINK_A ]] || return 0
  telemt_binary_is_expected && telemt_api_is_owned || return 0
  [[ -d /run/$TDH_WATCH && ! -L /run/$TDH_WATCH && $(stat -c %u:%a "/run/$TDH_WATCH") == 0:700 ]] || return 0
  python3 -I - "$TDH_DIRECT_UNIT" "$invocation" "$TDH_BIN" "$TDH_API_PORT" "$PORT_A" "/run/$TDH_WATCH" <<'PY'
from contextlib import ExitStack
from pathlib import Path
import os, re, socket, subprocess, sys, time

unit, invocation, binary, api, public, directory = sys.argv[1:]
history = Path(directory) / "attempts"

def current():
    fields = subprocess.check_output(["systemctl", "show", unit, "-p", "InvocationID",
                                      "-p", "MainPID", "-p", "SubState"], text=True, timeout=3)
    state = dict(line.split("=", 1) for line in fields.splitlines())
    pid = int(state["MainPID"])
    if (state["InvocationID"] != invocation or state["SubState"] != "running" or pid <= 1
            or not os.path.samefile(f"/proc/{pid}/exe", binary)):
        sys.exit(0)
    for port, address in ((api, "127.0.0.1"), (public, "0.0.0.0")):
        rows = subprocess.check_output(["ss", "-H", "-ltnp", f"sport = :{port}"],
                                       text=True, timeout=3).splitlines()
        if len(rows) != 1 or rows[0].split()[3] != f"{address}:{port}" or f"pid={pid}," not in rows[0]:
            sys.exit(0)
    return pid

def traffic_bytes(pid, port):
    try:
        output = subprocess.check_output(
            ["ss", "-Htinpe", "state", "established", f"sport = :{port}"],
            text=True, stderr=subprocess.DEVNULL, timeout=3,
        )
    except (OSError, subprocess.SubprocessError):
        return {}
    result = {}
    key = None
    owner = f"pid={pid},"
    for line in output.splitlines():
        if line and not line[0].isspace():
            key = None
            if owner in line:
                cookie = re.search(r"\bsk:([0-9a-fA-F]{1,16})(?=\s|$)", line)
                if cookie and int(cookie[1], 16):
                    key = cookie[1].lower()
        elif key is not None:
            acked = re.search(r"\bbytes_acked:(\d{1,20})(?=\s|$)", line)
            recvd = re.search(r"\bbytes_received:(\d{1,20})(?=\s|$)", line)
            total = (int(acked[1]) if acked else 0) + (int(recvd[1]) if recvd else 0)
            result[key] = total
    return result

def traffic_advanced(before, after):
    for key, latest in after.items():
        if key in before and latest > before[key]:
            return True
    if after and sum(after.values()) >= sum(before.values()) + 4096:
        return True
    return False

def uptime():
    return int(time.clock_gettime(time.CLOCK_BOOTTIME))

now = uptime()
attempts = [int(t) for t in history.read_text().split()] if history.exists() else []
attempts = [t for t in attempts if now - t < 3600]
if len(attempts) >= 2 or any(now - t < 600 for t in attempts):
    sys.exit(0)
pid = current()
before_traffic = traffic_bytes(pid, public)
with ExitStack() as stack:
    waiting = set()
    for port in (api, public):
        try:
            sock = stack.enter_context(socket.create_connection(("127.0.0.1", int(port)), 2))
        except OSError:
            sys.exit(0)
        waiting.add((f"0100007F:{int(port):04X}", f"0100007F:{sock.getsockname()[1]:04X}"))
    # On x86_64 Linux the server side of a queued connection has inode 0.
    # Stop immediately if either exact socket was accepted or disappeared.
    for _ in range(3):
        time.sleep(4)
        pending = set()
        with open("/proc/net/tcp") as table:
            for line in table:
                cols = line.split()
                if len(cols) >= 10 and cols[3] == "01" and cols[9] == "0":
                    pending.add((cols[1], cols[2]))
        if not waiting.issubset(pending):
            sys.exit(0)
    pid = current()
    after_traffic = traffic_bytes(pid, public)
    if traffic_advanced(before_traffic, after_traffic):
        sys.exit(0)
    temp = history.with_suffix(".tmp")
    temp.write_text(" ".join(map(str, [*attempts, uptime()])))
    temp.replace(history)
    print("单机管理与代理端口均持续未接收本地连接，尝试重启服务。", flush=True)
    subprocess.run(["systemctl", "--job-mode=fail", "try-restart", unit], check=True, timeout=20)
PY
}

direct_api_is_ready() {
  query_telemt_api "$TDH_API_PORT" /v1/health/ready "${1:-5}" | \
    jq -e '.ok == true and .data.ready == true' >/dev/null
}

wait_for_direct_ready() {
  local deadline=$((SECONDS + ${1:-60})) remaining link target_domain=$TDH_DOMAIN_A
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if (( STEALTH_ACTIVE )) && [[ -n $STEALTH_DOMAIN_A ]]; then target_domain=$STEALTH_DOMAIN_A; fi
  while (( (remaining = deadline - SECONDS) > 0 )); do
    if (( remaining > 5 )); then remaining=5; fi
    if direct_api_is_ready "$remaining" 2>/dev/null; then
      remaining=$((deadline - SECONDS))
      (( remaining > 0 )) || break
      if (( remaining > 5 )); then remaining=5; fi
      if link=$(query_telemt_link "$TDH_API_PORT" line_a "$target_domain" "$remaining" 2>/dev/null) &&
         [[ -n $link ]]; then
        printf '%s\n' "$link"
        return 0
      fi
    fi
    if (( SECONDS < deadline )); then sleep 1; fi
  done
  return 1
}

join_core_version_is_compatible() {
  [[ $1 == "$TELEMT_VERSION" || $1 == "$TELEMT_PREVIOUS_VERSION" ]]
}

# The two relay links must come from the same authenticated /v1/users snapshot.
wait_backend_links() {
  local deadline=$((SECONDS+${1:-60})) remaining suffix_a suffix_b pair
  local domain_a=$TDH_DOMAIN_A domain_b=$TDH_DOMAIN_B
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if (( STEALTH_ACTIVE )); then
    domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    domain_b=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
  fi
  RESPONSE_LINK_A='' RESPONSE_LINK_B=''
  suffix_a=$(printf '%s' "$domain_a" | od -An -tx1 | tr -d ' \n')
  suffix_b=$(printf '%s' "$domain_b" | od -An -tx1 | tr -d ' \n')
  while (( (remaining=deadline-SECONDS) > 0 )); do
    if (( remaining > 5 )); then remaining=5; fi
    if pair=$(query_telemt_api "$TDH_API_PORT" /v1/users "$remaining" 2>/dev/null |
        jq -er --arg a "$suffix_a" --arg b "$suffix_b" '
          def link($name;$domain): first(.data[] | select(.username==$name)
            | .links.tls[]? | select(ascii_downcase | endswith($domain)));
          [link("line_a";$a),link("line_b";$b)] | select(length==2) | @tsv' 2>/dev/null) &&
       [[ $pair == *$'\t'* && $pair != *$'\n'* ]]; then
      IFS=$'\t' read -r RESPONSE_LINK_A RESPONSE_LINK_B <<<"$pair"
      [[ -n $RESPONSE_LINK_A && -n $RESPONSE_LINK_B ]] && return 0
    fi
    [[ ${2:-} != once ]] || break
    if (( SECONDS < deadline )); then sleep 1; fi
  done
  RESPONSE_LINK_A='' RESPONSE_LINK_B=''
  return 1
}

bbr_socket_version() {
  # TCP_CC_INFO returns the running socket's congestion-control diagnostics.
  timeout 3 python3 -I - <<'PY'
import socket
with socket.socket() as listener, socket.socket() as client:
    listener.bind(("127.0.0.1", 0))
    listener.listen(1)
    client.settimeout(1)
    client.connect(listener.getsockname())
    with listener.accept()[0] as peer:
        algorithm = client.getsockopt(socket.IPPROTO_TCP, socket.TCP_CONGESTION, 16).split(b"\0")[0]
        if algorithm not in (b"bbr", b"bbr2", b"bbr3"):
            print("off")
        else:
            info = client.getsockopt(socket.IPPROTO_TCP, getattr(socket, "TCP_CC_INFO", 26), 128)
            if len(info) == 20 and algorithm == b"bbr":
                print(1)
            elif len(info) >= 52 and info[39] in (2, 3):
                print(info[39])
            else:
                print("unknown")
PY
}

show_bbr_status() {
  local version
  version=$(bbr_socket_version 2>/dev/null) || version=unknown
  if [[ $version == off ]]; then version=未启用; fi
  printf '内核 %s，TCP 默认算法 %s，回环新连接 BBR 版本 %s\n' \
    "$(uname -r)" "$(sysctl -n net.ipv4.tcp_congestion_control)" "$version"
  if [[ -f $TDH_BBR_GUARD ]]; then
    info "原生内核仍是回退项。下次启动项请查看 grub-editenv list。"
  fi
}

bbr_trial_pending() {
  [[ -f $TDH_BBR_GUARD && -f /etc/systemd/system/$TDH_BBR_UNIT ]] || return 1
  local boot entry
  boot=$(timeout 2 grub-editenv list 2>/dev/null) || return 1
  entry=$(grub_kernel_entry "$TDH_BBR_KERNEL" 2>/dev/null) || return 1
  grep -Fxq "next_entry=$entry" <<<"$boot"
}

panel_bbr_status() {
  local actual caption color=$C_YELLOW
  actual=$(bbr_socket_version 2>/dev/null) || actual=unknown
  case $actual in
    3) caption='已启用'; color=$C_GREEN ;;
    *)
      if bbr_trial_pending; then
        caption='等待重启 · 已安排试用'
      else
        case $actual in
          1|2) caption="未启用 · 当前 BBRv$actual" ;;
          off) caption='未启用' ;;
          *) caption='版本未核实' ;;
        esac
      fi ;;
  esac
  printf '  BBRv3       %s%s%s\n' "$color" "$caption" "$C_RESET"
}

grub_kernel_entry() {
  python3 - "$1" <<'PY'
from pathlib import Path
import re, sys
release = sys.argv[1]
if not re.fullmatch(r'[a-zA-Z0-9.+_-]+', release):
    raise SystemExit(1)
cfg = Path('/boot/grub/grub.cfg').read_text()
menus = re.findall(r"'(gnulinux-advanced-[A-Za-z0-9_-]+)'", cfg)
items = re.findall(r"'(gnulinux-" + re.escape(release) + r"-advanced-[A-Za-z0-9_-]+)'", cfg)
if len(menus) != 1 or len(items) != 1:
    raise SystemExit(1)
print(menus[0] + '>' + items[0])
PY
}

boot_stock_once() {
  local release entry env
  if ! load_state || [[ ( $TDH_ROLE != direct && $TDH_ROLE != entry ) || ! -f $TDH_BASE/stock-kernel ]]; then
    die "没有原生内核记录。"
  fi
  read -r release <"$TDH_BASE/stock-kernel"
  [[ $release == 6.12.*-amd64 && -s /boot/vmlinuz-$release && -s /boot/initrd.img-$release ]] || die "原生内核已变更，请核对 GRUB。"
  entry=$(grub_kernel_entry "$release") || die "未找到唯一的原生内核启动项。"
  env=$(grub-editenv list) || die "无法读取 GRUB。"
  if grep -q '^next_entry=.' <<<"$env"; then
    [[ -f $TDH_BBR_GUARD && $env == *"next_entry=$(grub_kernel_entry "$TDH_BBR_KERNEL")"* ]] || die "已有其他待启动项。"
  fi
  grub-reboot "$entry"
  ok "下次开机将启动原生内核 $release 一次。"
}

confirm_bbr_kernel() {
  load_state && [[ ( $TDH_ROLE == direct || $TDH_ROLE == entry ) && $(uname -r) == "$TDH_BBR_KERNEL" ]] || return 1
  local release entry
  read -r release <"$TDH_BASE/stock-kernel"
  entry=$(grub_kernel_entry "$release") || return 1
  [[ $(cat "$TDH_BBR_GUARD") == "GRUB_DEFAULT='$entry'" ]] || return 1
  [[ $(bbr_socket_version) == 3 ]] && tuning_is_active || return 1
  if [[ $TDH_ROLE == direct ]]; then
    diagnose --wait-direct >/dev/null || return 1
  else
    systemctl is-active --quiet wg-quick@tdh1.service wg-quick@tdh2.service telemt-dual-hop-haproxy.service || return 1
    wait_haproxy_backends || return 1
    tcp_port_is_bound_only_to 0.0.0.0 "$PORT_A" || return 1
  fi
  # Only a verified boot can release the temporary stock default.
  mv -T "$TDH_BBR_GUARD" "$TDH_BBR_GUARD.confirming"
  if ! update-grub || ! awk -v kernel="/vmlinuz-$TDH_BBR_KERNEL" '
      $1 == "linux" {found = index($2, kernel) > 0; exit}
      END {exit !found}' /boot/grub/grub.cfg; then
    mv -T "$TDH_BBR_GUARD.confirming" "$TDH_BBR_GUARD"
    update-grub || true
    return 1
  fi
  rm -f -- "$TDH_BBR_GUARD.confirming"
  systemctl disable "$TDH_BBR_UNIT"
  rm -f -- "/etc/systemd/system/$TDH_BBR_UNIT"
  systemctl daemon-reload
}

confirm_direct_kernel() {
  confirm_bbr_kernel "$@"
}

prepare_bbr_kernel() (
  local release boot_entry test_entry env tmp source secure_boot downloaded=0 dep_unit="$TDH_DIRECT_UNIT"
  case ${TDH_ROLE:-direct} in
    direct) dep_unit=$TDH_DIRECT_UNIT ;;
    entry) dep_unit=telemt-dual-hop-haproxy.service ;;
    *) warn "WireGuard 后端使用 UDP 外层传输，保留原生 Debian 13 内核以维持最佳稳定性。"; return 1 ;;
  esac
  release=$(uname -r)
  if [[ $(bbr_socket_version 2>/dev/null) == 3 ]]; then ok "新连接已使用 BBRv3。"; return 0; fi
  if [[ $release != 6.12.*-amd64 || ! -s /boot/vmlinuz-$release || ! -s /boot/initrd.img-$release ||
        ! -f /boot/grub/grub.cfg || ! -x $TDH_MANAGER ||
        -e /boot/vmlinuz-$TDH_BBR_KERNEL || -d /var/lib/dkms && -n $(ls -A /var/lib/dkms 2>/dev/null) ]]; then
    warn "当前内核、引导或驱动环境不符合换核条件，继续使用当前内核。"
    return 0
  fi
  case $(systemd-detect-virt --vm) in kvm|qemu) ;; *) warn "仅在 KVM/QEMU 上准备 BBRv3，继续使用当前内核。"; return 0 ;; esac
  if systemd-detect-virt --container --quiet; then return 0; fi
  if [[ -d /sys/firmware/efi ]]; then
    secure_boot=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c
    od -An -tu1 -v "$secure_boot" 2>/dev/null | awk 'NR==1 && NF==5 && $5==0 {ok=1} END {exit !(NR==1 && ok)}' || {
      warn "无法确认 Secure Boot 已关闭，继续使用当前内核。"; return 0;
    }
  fi
  [[ $(findmnt -n -o FSTYPE -T /boot/grub) == ext4 ]] || { warn "GRUB 分区类型不支持试启动。"; return 1; }
  [[ $(df -Pk /boot | awk 'END {print $4}') -ge 307200 && $(df -Pk / | awk 'END {print $4}') -ge 1200000 ]] || return 1
  [[ ! -e $TDH_BBR_GUARD && ! -L $TDH_BBR_GUARD && ! -e $TDH_BBR_GUARD.confirming &&
     ! -e /etc/systemd/system/$TDH_BBR_UNIT && ! -L /etc/systemd/system/$TDH_BBR_UNIT ]] || return 1
  if ! tuning_is_active || ! grep -Eq '^[[:space:]]*set default="0"[[:space:]]*$' /boot/grub/grub.cfg; then
    warn "BBR/fq 或 GRUB 默认项不符合试启动要求。"; return 1;
  fi
  env=$(grub-editenv list) || return 1
  if grep -Eq '^(next_entry|saved_entry)=.' <<<"$env"; then warn "已有 GRUB 启动选择，保留当前设置。"; return 0; fi
  boot_entry=$(grub_kernel_entry "$release") || return 1
  info "BBRv3  1/3  正在下载内核（约 100 MB），原内核会保留。"
  tmp=$(mktemp -d) || return 1
  trap 'rm -f -- "$tmp/$TDH_BBR_DEB"; rmdir -- "$tmp"' EXIT
  for source in "https://downloads.sourceforge.net/project/xanmod/releases/lts/6.18.67-xanmod1/$TDH_BBR_KERNEL" \
                "https://deb.xanmod.org/pool/main/l/linux-upstream"; do
    if curl -q -fsSL --max-redirs 6 --connect-timeout 10 --max-time 150 --max-filesize 150000000 \
        --proto '=https' --proto-redir '=https' "$source/$TDH_BBR_DEB" -o "$tmp/$TDH_BBR_DEB"; then
      downloaded=1
      break
    fi
  done
  (( downloaded )) || return 1
  info "BBRv3  2/3  正在校验并安装内核、生成启动镜像 initramfs（单核约需 1-3 分钟，请勿中断）。"
  printf '%s  %s\n' "$TDH_BBR_SHA256" "$tmp/$TDH_BBR_DEB" | sha256sum -c - >/dev/null || return 1
  mkdir -p /etc/default/grub.d || return 1
  trusted_local_directory /etc/default/grub.d || return 1
  printf '%s\n' "$release" >"$TDH_BASE/stock-kernel" || return 1
  printf "GRUB_DEFAULT='%s'\n" "$boot_entry" >"$TDH_BBR_GUARD" || return 1
  if ! apt_get_with_lock_wait install -y --no-install-recommends --no-remove "$tmp/$TDH_BBR_DEB"; then
    if [[ ! -e /boot/vmlinuz-$TDH_BBR_KERNEL ]]; then
      rm -f -- "$TDH_BBR_GUARD" "$TDH_BASE/stock-kernel"
    fi
    return 1
  fi
  [[ -s /boot/initrd.img-$TDH_BBR_KERNEL && -s /boot/vmlinuz-$TDH_BBR_KERNEL ]] || return 1
  grep -Fq "set default=\"$boot_entry\"" /boot/grub/grub.cfg || return 1
  test_entry=$(grub_kernel_entry "$TDH_BBR_KERNEL") || return 1
  cat >"/etc/systemd/system/$TDH_BBR_UNIT" <<EOF || return 1
[Unit]
Description=Confirm Telemt BBRv3 trial boot
ConditionKernelVersion=$TDH_BBR_KERNEL
ConditionPathExists=$TDH_BBR_GUARD
After=$dep_unit
Wants=$dep_unit

[Service]
Type=oneshot
TimeoutStartSec=180
ExecStart=$TDH_MANAGER --confirm-bbr

[Install]
WantedBy=multi-user.target
EOF
  chmod 0644 "/etc/systemd/system/$TDH_BBR_UNIT" || return 1
  info "BBRv3  3/3  正在设置下次试启动。"
  systemctl daemon-reload && systemctl --quiet enable "$TDH_BBR_UNIT" || return 1
  grub-reboot "$test_entry" || return 1
  grub-editenv list | grep -Fxq "next_entry=$test_entry" || return 1
  ok "已安排下次开机试用 BBRv3。通过诊断后设为默认。重启后运行 a bbr-status 核实。"
)

prepare_direct_kernel() {
  prepare_bbr_kernel "$@"
}

install_direct() {
  local public_ip="" stock_kernel=0 opt_domain="" opt_acme=http01 opt_decoy_port=8443
  while (( $# )); do
    case $1 in
      --public-ip)
        if [[ $# -lt 2 || -n $public_ip ]] || ! validate_public_ipv4 "$2"; then
          die "请指定一个有效的公网 IPv4。"
        fi
        public_ip=$2
        shift 2 ;;
      --domain)
        [[ $# -ge 2 ]] || die "--domain 需要指定域名。"
        opt_domain=$(stealth_python sanitize-domain "$2") || die "域名格式无效。"
        shift 2 ;;
      --acme)
        case ${2:-} in http01|cf-dns) opt_acme=$2 ;; *) die "--acme 仅支持 http01 或 cf-dns。" ;; esac
        shift 2 ;;
      --decoy-port)
        if [[ ! ${2:-} =~ ^[0-9]+$ ]] || (( 10#$2 < 1024 || 10#$2 > 65535 )); then die "--decoy-port 需为 1024-65535。"; fi
        opt_decoy_port=$(( 10#$2 ))
        shift 2 ;;
      --stock-kernel) stock_kernel=1; shift ;;
      *) die "用法：a direct [--public-ip IPv4] [--stock-kernel] [--domain FQDN] [--acme http01|cf-dns] [--decoy-port PORT]" ;;
    esac
  done
  if [[ -f $TDH_STATE ]]; then
    load_state || die "本机状态文件异常。"
    [[ $TDH_ROLE == direct ]] || die "本机已初始化为 $TDH_ROLE，请使用现有管理菜单。"
    require_current_state
    [[ $INSTALL_PHASE == ready && -n $LINK_A ]] || die "检测到未完成的操作，请重新打开管理面板继续。"
    [[ -z $public_ip || $public_ip == "$ENTRY_PUBLIC_IP" ]] || die "单机已使用另一个公网 IPv4。"
    install_self
    show_status
    show_links
    return
  fi
  assert_fresh_install_paths
  check_watch_paths fresh
  check_os
  [[ $(uname -m) == x86_64 ]] || \
    die "单机直连目前支持 Debian 13 x86_64。"
  local port
  if command -v ss >/dev/null; then
    for port in "$TDH_PUBLIC_PORT" "$TDH_API_PORT"; do
      port_is_free_tcp "$port" || die "TCP $port 已被占用。"
    done
  fi
  install_packages direct
  for port in "$TDH_PUBLIC_PORT" "$TDH_API_PORT"; do
    port_is_free_tcp "$port" || die "TCP $port 已被占用。"
  done
  ENTRY_PUBLIC_IP=$public_ip
  if [[ -z $ENTRY_PUBLIC_IP ]]; then select_public_ipv4 ENTRY_PUBLIC_IP "单机 VPS 公网 IPv4"; fi
  validate_public_ipv4 "$ENTRY_PUBLIC_IP" || die "单机 VPS 必须有可路由的公网 IPv4。"
  if [[ -z $opt_domain ]]; then
    check_front_domain "$TDH_DOMAIN_A"
  fi
  BACKEND_MAX_CONNECTIONS=$(calculate_connection_limit) || die "本机资源检测失败；至少需要 1 vCPU 和 768 MiB RAM。"
  BACKEND_BUFFER_BUDGET_BYTES=$(calculate_direct_buffer_budget) || die "无法计算 Direct-DC 缓冲预算。"
  TDH_ROLE=direct CONFIG_SCHEMA=$TDH_CONFIG_SCHEMA INSTALLED_VERSION=$TDH_VERSION PORT_A=$TDH_PUBLIC_PORT
  SECRET_A=$(rand_hex 16)
  API_TOKEN=$(rand_hex 32)
  TX_ACTIVE=1 TX_KIND=direct TX_OWNER_PID=$BASHPID INSTALL_PHASE=installing
  save_state
  if [[ -n $opt_domain ]]; then
    local -a decoy_extra_args=()
    if [[ -n $opt_domain_b && $opt_domain_b != "$opt_domain" ]]; then
      decoy_extra_args=(--domain-b "$opt_domain_b")
    fi
    busy_end
    manage_decoy setup "$opt_domain" "${decoy_extra_args[@]}" --acme "$opt_acme" --port "$opt_decoy_port"
    local STEALTH_ACTIVE=1 STEALTH_DOMAIN_A=$opt_domain STEALTH_DOMAIN_B="${opt_domain_b:-$opt_domain}"
    local STEALTH_LINK_HOST=$opt_domain STEALTH_DECOY_MODE=local_nginx STEALTH_DECOY_HOST=127.0.0.1
    local STEALTH_DECOY_PORT=$opt_decoy_port STEALTH_UNKNOWN_SNI_ACTION=auto
    local STEALTH_NON_TLS_FALLBACK=1 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=1
    save_stealth_policy
    busy_begin
  fi
  finish_direct_install "$stock_kernel"
}

finish_direct_install() {
  local stock_kernel=$1 expected_domain=$TDH_DOMAIN_A expected_host=$ENTRY_PUBLIC_IP
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if (( STEALTH_ACTIVE )); then
    expected_domain=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    expected_host=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
  fi
  busy_begin
  ensure_telemt_user
  init_dirs
  if [[ -e $TDH_BIN ]]; then
    telemt_binary_is_expected || die "已有核心无法核实，未覆盖。"
  else
    download_telemt
  fi
  write_telemt_config 0.0.0.0 "$PORT_A" "$TDH_API_PORT" "$PORT_A"
  printf '%s\n' "$API_TOKEN" | write_private_file "${TDH_CONFIG_DIR}/api.token" 0600
  write_telemt_unit
  if check_tuning_support optional; then
    apply_tuning
  else
    warn "当前内核未提供 BBR/fq，单机服务使用现有 TCP 设置。"
  fi
  ensure_low_ram_swap
  ensure_pmtu_probing
  configure_journald_limit
  local clock_rc=0
  check_clock_sync || clock_rc=$?
  if (( clock_rc == 1 )); then
    warn "检测到系统时钟未与 NTP 同步；FakeTLS 时间窗为 ±120 秒，请尽快启用 chrony 或 systemd-timesyncd。"
  fi
  systemctl daemon-reload
  systemctl --quiet enable --now "$TDH_DIRECT_UNIT"
  local link
  link=$(wait_for_direct_ready) || die "单机 Telemt 在 60 秒内未就绪。"
  LINK_A=$(normalize_and_validate_link "$link" "$PORT_A" "$SECRET_A" "$expected_domain" "$expected_host") || \
    die "单机链接校验失败。"
  if ! telemt_listener_is_owned 0.0.0.0 "$PORT_A" || ! telemt_api_is_owned; then
    die "单机服务监听范围或进程归属异常。"
  fi
  if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
    info "执行本地伪装站与 7 向量防封锁自检……"
    if ! stealth_python stealth-check --host 127.0.0.1 --port "$PORT_A" --domain "$expected_domain" \
        --decoy-host "$STEALTH_DECOY_HOST" --decoy-port "$STEALTH_DECOY_PORT"; then
      warn "部分探测向量存在提醒或异常，服务已启动，稍后可在面板「5. 故障检查 / 重启服务」复查。"
    fi
  else
    verify_front_tls 127.0.0.1 "$PORT_A" "$expected_domain" || die "单机普通 TLS 回落验证失败。"
  fi
  open_firewall_direct
  save_state
  install_self
  enable_direct_watch
  INSTALL_PHASE=ready
  save_state
  TX_ACTIVE=0 TX_KIND=""
  ok "单机直连已就绪。请确认 VPS 安全组放行 TCP $PORT_A。"
  if (( ! stock_kernel )); then
    if ! prepare_direct_kernel; then
      warn "BBRv3 内核准备未完成，当前单机服务可用。请检查上面的提示及 a bbr-status。"
    fi
  fi
  busy_end
  info "安装完成。输入 a 打开控制面板，a links 可再次查看链接。请妥善保管以下链接。"
  show_links
}

install_backend() {
  local requested_role=$1 code decoded backend_priv backend_pub label
  case $requested_role in
    backend1) label='后端 A' ;;
    backend2) label='后端 B' ;;
    *) die "请选择后端 A 或 B。" ;;
  esac
  local -a fields
  [[ ! -f $TDH_STATE ]] || die "本机已经初始化；请运行管理菜单。"
  assert_fresh_install_paths
  check_os
  code=$(prompt_secret "请粘贴$label 加入码（输入隐藏）")
  decoded=$(decode_join_code "$code") || die "无法解析 Join Code。"
  mapfile -t fields <<<"$decoded"
  (( ${#fields[@]} == 17 || ${#fields[@]} == 22 )) || die "Join Code 字段数量异常。"
  CLUSTER_ID=${fields[0]} TDH_ROLE=${fields[1]} ENTRY_PUBLIC_IP=${fields[2]}
  CONFIG_SCHEMA=$TDH_CONFIG_SCHEMA INSTALLED_VERSION=$TDH_VERSION PORT_A=${fields[3]} PORT_B=${fields[3]}
  [[ ${fields[4]} == "$TDH_DOMAIN_A" ]] || die "线路 A 伪装域名不是 ${TDH_DOMAIN_A}。"
  [[ ${fields[5]} == "$TDH_DOMAIN_B" ]] || die "线路 B 伪装域名不是 ${TDH_DOMAIN_B}。"
  SECRET_A=${fields[6]} SECRET_B=${fields[7]} ENTRY_WG_PUBLIC_KEY=${fields[8]}
  local wg_psk=${fields[9]}
  LOCAL_WG_IP=${fields[10]} ENTRY_WG_IP=${fields[11]} BACKEND_WG_PORT=${fields[12]}
  ENROLL_TOKEN=${fields[13]}
  join_core_version_is_compatible "${fields[14]}" || die "Join Code 要求的 Telemt 版本与脚本不兼容。"
  [[ ${fields[15]} == "$TDH_PROTOCOL_VERSION" && ${fields[16]} == "$TDH_CONFIG_SCHEMA" ]] || \
    die "Join Code 与当前配置协议不一致，请先更新三台机器的管理脚本。"
  [[ $TDH_ROLE == "$requested_role" ]] || die "加入码与 $label 不匹配。请回入口复制对应的加入码。"
  [[ $CLUSTER_ID =~ ^[0-9a-f]{24}$ ]] || die "集群 ID 格式无效。"
  [[ $ENROLL_TOKEN =~ ^[0-9a-f]{64}$ ]] || die "加入令牌格式无效。"
  validate_public_ipv4 "$ENTRY_PUBLIC_IP" || die "入口必须是可路由的公网 IPv4。"
  validate_wg_key "$ENTRY_WG_PUBLIC_KEY" || die "入口 WireGuard 公钥无效。"
  validate_wg_key "$wg_psk" || die "WireGuard PSK 无效。"
  if ! validate_hex32 "$SECRET_A" || ! validate_hex32 "$SECRET_B"; then
    die "Secret 格式无效。"
  fi
  [[ $SECRET_A != "$SECRET_B" ]] || die "两条线路不能使用相同 Secret。"
  [[ $PORT_A == "$TDH_PUBLIC_PORT" && $PORT_B == "$TDH_PUBLIC_PORT" ]] || \
    die "双 SNI 版本要求两条线路都使用 TCP ${TDH_PUBLIC_PORT}。"
  if [[ $requested_role == backend1 ]]; then
    [[ $LOCAL_WG_IP == 10.77.1.2 && $ENTRY_WG_IP == 10.77.1.1 ]] || die "VPS1 隧道地址异常。"
  else
    [[ $LOCAL_WG_IP == 10.77.2.2 && $ENTRY_WG_IP == 10.77.2.1 ]] || die "VPS2 隧道地址异常。"
  fi
  # Validate the Join Code before a potentially long package installation so
  # a paste/role mistake fails fast without changing the machine.
  if command -v modprobe >/dev/null 2>&1; then check_tuning_support; fi
  install_packages backend
  check_tuning_support
  WG_INTERFACE=$([[ $requested_role == backend1 ]] && echo tdh-b1 || echo tdh-b2)
  tunnel_network_is_available "${LOCAL_WG_IP%.*}.0/30" "$WG_INTERFACE" || \
    die "固定 WireGuard 网段与本机现有网络冲突；为避免破坏路由，安装已停止。"

  select_public_ipv4 BACKEND_PUBLIC_IP "后端 VPS 公网 IPv4"
  validate_public_ipv4 "$BACKEND_PUBLIC_IP" || die "后端必须是可路由的公网 IPv4。"
  [[ $BACKEND_PUBLIC_IP != "$ENTRY_PUBLIC_IP" ]] || die "入口与后端不能使用同一个公网 IPv4。"
  select_wireguard_port BACKEND_WG_PORT "$BACKEND_WG_PORT"
  [[ ! -e /etc/systemd/system/telemt-dual-hop-telemt.service && \
     ! -e /etc/systemd/system/telemt-a.service && ! -e /etc/systemd/system/telemt-b.service ]] || \
    die "检测到同名 Telemt systemd 服务；请先确认其来源。"
  [[ ! -e "/etc/wireguard/tdh-b1.conf" && ! -e "/etc/wireguard/tdh-b2.conf" ]] || \
    die "检测到残留的 tdh-b1/tdh-b2 WireGuard 配置。"

  if [[ -z ${fields[17]:-} ]]; then
    check_front_domain "$TDH_DOMAIN_A"
    check_front_domain "$TDH_DOMAIN_B"
  fi
  TX_ACTIVE=1 TX_KIND=$requested_role TX_OWNER_PID=$BASHPID INSTALL_PHASE=installing PENDING_PSK=$wg_psk
  API_TOKEN=$(rand_hex 32)
  BACKEND_MAX_CONNECTIONS=$(calculate_connection_limit) || die "本机资源检测失败；至少需要 1 vCPU 和 768 MiB RAM。"
  BACKEND_BUFFER_BUDGET_BYTES=$(calculate_direct_buffer_budget) || die "无法计算 Direct-DC 缓冲预算。"
  info "已按本机 CPU/RAM 设置连接上限 ${BACKEND_MAX_CONNECTIONS}，Direct-DC 缓冲预算 $(( BACKEND_BUFFER_BUDGET_BYTES / 1024 / 1024 )) MiB。"
  save_state
  if [[ -n ${fields[17]:-} ]]; then
    local STEALTH_ACTIVE=1 STEALTH_DOMAIN_A="${fields[17]}"
    local STEALTH_DOMAIN_B="${fields[18]:-${fields[17]}}"
    local STEALTH_LINK_HOST="${fields[19]:-}"
    local STEALTH_DECOY_MODE="${fields[20]:-none}"
    local STEALTH_DECOY_PORT="${fields[21]:-8443}"
    local STEALTH_DECOY_HOST="$ENTRY_WG_IP"
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=1
    local STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=1
    if [[ $STEALTH_DECOY_MODE != local_nginx ]]; then STEALTH_DECOY_HOST=127.0.0.1; fi
    info "已从加入码自动同步伪装域名：${STEALTH_DOMAIN_A}（源站模式：${STEALTH_DECOY_MODE}）"
    save_stealth_policy
  fi
  write_backend_wg "$WG_INTERFACE" "$LOCAL_WG_IP" "$ENTRY_WG_IP" "$ENTRY_WG_PUBLIC_KEY" "$wg_psk" "$BACKEND_WG_PORT"
  finish_backend_install "$label"
}

finish_backend_install() {
  local label=$1 backend_priv backend_pub
  busy_begin
  ensure_telemt_user
  save_state
  if [[ -e $TDH_BIN ]]; then
    telemt_binary_is_expected || die "已有核心无法核实，未覆盖。"
  else
    download_telemt
  fi
  write_telemt_config "$LOCAL_WG_IP" "$TDH_TELEMT_PORT" "$TDH_API_PORT" "$PORT_A"
  write_telemt_unit "$WG_INTERFACE"
  write_health_agent "$LOCAL_WG_IP" "$WG_INTERFACE"
  open_firewall_backend
  apply_tuning
  apply_wg_nic_offload || warn "网卡卸载未核实，稍后运行 a wg-offload。"
  install_wg_offload_dropin "$WG_INTERFACE"
  ensure_low_ram_swap
  ensure_pmtu_probing
  configure_journald_limit
  local clock_rc=0
  check_clock_sync || clock_rc=$?
  if (( clock_rc == 1 )); then
    warn "检测到系统时钟未与 NTP 同步；FakeTLS 时间窗为 ±120 秒，请尽快启用 chrony 或 systemd-timesyncd。"
  fi
  systemctl daemon-reload
  systemctl --quiet enable --now "wg-quick@${WG_INTERFACE}.service"
  systemctl --quiet enable --now telemt-dual-hop-telemt.service
  systemctl --quiet enable --now telemt-dual-hop-health-agent.service

  wait_backend_links || die "60 秒内未取得完整双线路链接，请检查服务状态和本地管理接口。"
  local expected_da=$TDH_DOMAIN_A expected_db=$TDH_DOMAIN_B expected_lh=$ENTRY_PUBLIC_IP
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if (( STEALTH_ACTIVE )); then
    expected_da=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    expected_db=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
    expected_lh=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
  fi
  normalize_and_validate_link "$RESPONSE_LINK_A" "$PORT_A" "$SECRET_A" "$expected_da" "$expected_lh" >/dev/null || die "线路 A 链接校验失败。"
  normalize_and_validate_link "$RESPONSE_LINK_B" "$PORT_B" "$SECRET_B" "$expected_db" "$expected_lh" >/dev/null || die "线路 B 链接校验失败。"

  backend_priv="${TDH_KEY_DIR}/backend.key"
  backend_pub=$(wg pubkey <"$backend_priv")
  busy_end
  PENDING_PSK=''
  save_state
  install_self
  INSTALL_PHASE=ready
  save_state
  TX_ACTIVE=0 TX_KIND=""
  ok "$label 安装完成。"
  title "请复制下方回执码，回入口选「继续配对」→「录入后端回执」。"
  generate_response_code "$backend_pub"
}

show_join_codes() {
  local now
  load_state || die "入口尚未初始化。"
  [[ $TDH_ROLE == entry ]] || die "只有入口可以生成 Join Code。"
  require_current_state
  now=$(date +%s)
  if (( now > JOIN_EXPIRES )); then
    JOIN_CREATED=$now JOIN_EXPIRES=$(( now + 604800 ))
    [[ $B1_REGISTERED == 1 ]] || ENROLL_TOKEN_B1=$(rand_hex 32)
    [[ $B2_REGISTERED == 1 ]] || ENROLL_TOKEN_B2=$(rand_hex 32)
    save_state
    warn "旧 Join Code 已过期，已为未注册后端生成新码。"
  fi
  if [[ $B1_REGISTERED != 1 ]]; then
    title "后端 A 加入码（VPS1）"
    generate_join_code backend1
  else
    ok "VPS1 已注册。"
  fi
  if [[ $B2_REGISTERED != 1 ]]; then
    title "后端 B 加入码（VPS2）"
    generate_join_code backend2
  else
    ok "VPS2 已注册。"
  fi
}

init_entry() {
  local opt_domain="" opt_domain_b="" opt_acme=http01 opt_decoy_port=8443 opt_route="" opt_pct=70 opt_splice="" opt_stock_kernel=0
  while (( $# )); do
    case $1 in
      --domain)
        [[ $# -ge 2 ]] || die "--domain 需要指定域名。"
        opt_domain=$(stealth_python sanitize-domain "$2") || die "域名格式无效。"
        shift 2 ;;
      --domain-b)
        [[ $# -ge 2 ]] || die "--domain-b 需要指定域名。"
        opt_domain_b=$(stealth_python sanitize-domain "$2") || die "线路 B 域名格式无效。"
        shift 2 ;;
      --acme)
        case ${2:-} in http01|cf-dns) opt_acme=$2 ;; *) die "--acme 仅支持 http01 或 cf-dns。" ;; esac
        shift 2 ;;
      --decoy-port)
        if [[ ! ${2:-} =~ ^[0-9]+$ ]] || (( 10#$2 < 1024 || 10#$2 > 65535 )); then die "--decoy-port 需为 1024-65535。"; fi
        opt_decoy_port=$(( 10#$2 ))
        shift 2 ;;
      --route)
        case ${2:-} in spillover|failover) opt_route=$2 ;; *) die "--route 仅支持 spillover 或 failover。" ;; esac
        shift 2 ;;
      --spillover-pct)
        if [[ ! ${2:-} =~ ^[0-9]+$ ]] || (( 10#$2 < 30 || 10#$2 > 95 )); then die "--spillover-pct 需为 30-95。"; fi
        opt_pct=$(( 10#$2 ))
        shift 2 ;;
      --splice)
        case ${2:-} in 0|1) opt_splice=$2 ;; *) die "--splice 仅支持 0 或 1。" ;; esac
        shift 2 ;;
      --stock-kernel)
        opt_stock_kernel=1
        shift ;;
      *) die "用法：a entry [--domain FQDN] [--domain-b FQDN] [--acme http01|cf-dns] [--decoy-port PORT] [--route failover|spillover] [--spillover-pct 30-95] [--splice 0|1] [--stock-kernel]" ;;
    esac
  done
  [[ ! -f $TDH_STATE ]] || die "本机已经初始化；请运行管理菜单。"
  assert_fresh_install_paths
  check_os
  if systemctl is-active --quiet haproxy.service 2>/dev/null || \
     systemctl is-enabled --quiet haproxy.service 2>/dev/null; then
    die "检测到已有 haproxy.service 正在运行或配置为开机启用。请先确认用途，再决定是否停用。"
  fi
  if command -v modprobe >/dev/null 2>&1; then check_tuning_support; fi
  install_packages entry
  systemctl disable --now haproxy.service >/dev/null 2>&1 || true
  check_tuning_support
  select_public_ipv4 ENTRY_PUBLIC_IP "入口 VPS 公网 IPv4"
  validate_public_ipv4 "$ENTRY_PUBLIC_IP" || die "入口必须是可路由的公网 IPv4。"
  busy_begin
  PORT_A=$TDH_PUBLIC_PORT PORT_B=$TDH_PUBLIC_PORT
  port_is_free_tcp "$TDH_PUBLIC_PORT" || die "TCP ${TDH_PUBLIC_PORT} 已被占用；双 SNI 模式必须独占该端口。"
  [[ ! -e /etc/systemd/system/telemt-dual-hop-haproxy.service ]] || die "检测到残留入口服务。"
  [[ ! -e /etc/wireguard/tdh1.conf && ! -e /etc/wireguard/tdh2.conf ]] || die "检测到残留入口 WireGuard 配置。"
  if [[ -z $opt_domain ]]; then
    check_front_domain "$TDH_DOMAIN_A"
    check_front_domain "$TDH_DOMAIN_B"
    check_china_dns_apple_owned "$TDH_DOMAIN_A"
    check_china_dns_apple_owned "$TDH_DOMAIN_B"
  fi

  TX_ACTIVE=1 TX_KIND=entry TX_OWNER_PID=$BASHPID INSTALL_PHASE=installing
  TDH_ROLE="entry"
  CONFIG_SCHEMA=$TDH_CONFIG_SCHEMA
  INSTALLED_VERSION=$TDH_VERSION
  CLUSTER_ID=$(rand_hex 12)
  SECRET_A=$(rand_hex 16)
  SECRET_B=$(rand_hex 16)
  while [[ $SECRET_B == "$SECRET_A" ]]; do SECRET_B=$(rand_hex 16); done
  ENTRY_MAX_CONNECTIONS=$(calculate_connection_limit) || die "本机资源检测失败；至少需要 1 vCPU 和 768 MiB RAM。"
  info "已按本机 CPU/RAM 设置入口连接上限：${ENTRY_MAX_CONNECTIONS}；录入后端后还会取三台最小值。"
  JOIN_CREATED=$(date +%s)
  JOIN_EXPIRES=$(( JOIN_CREATED + 604800 ))
  ENROLL_TOKEN_B1=$(rand_hex 32)
  ENROLL_TOKEN_B2=$(rand_hex 32)
  B1_REGISTERED=0 B2_REGISTERED=0
  save_state
  if (( opt_stock_kernel )); then
    touch "${TDH_BASE}/no-auto-bbr"
  fi
  if [[ -n $opt_route || -n $opt_splice ]]; then
    save_entry_policy "${opt_route:-failover}" "$opt_pct" 70 30 "${opt_splice:-0}"
  fi
  if [[ -n $opt_domain ]]; then
    local -a decoy_extra_args=()
    if [[ -n $opt_domain_b && $opt_domain_b != "$opt_domain" ]]; then
      decoy_extra_args=(--domain-b "$opt_domain_b")
    fi
    busy_end
    manage_decoy setup "$opt_domain" "${decoy_extra_args[@]}" --acme "$opt_acme" --port "$opt_decoy_port"
    local STEALTH_ACTIVE=1 STEALTH_DOMAIN_A=$opt_domain STEALTH_DOMAIN_B="${opt_domain_b:-$opt_domain}"
    local STEALTH_LINK_HOST=$opt_domain STEALTH_DECOY_MODE=local_nginx STEALTH_DECOY_HOST=127.0.0.1
    local STEALTH_DECOY_PORT=$opt_decoy_port STEALTH_UNKNOWN_SNI_ACTION=auto
    local STEALTH_NON_TLS_FALLBACK=1 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=1
    save_stealth_policy
    busy_begin
  fi
  finish_entry_identity
}

finish_entry_identity() {
  generate_wg_keypair entry-b1
  generate_wg_keypair entry-b2
  generate_psk entry-b1
  generate_psk entry-b2
  INSTALL_PHASE=pairing
  save_state
  install_self
  TX_ACTIVE=0 TX_KIND=""
  ok "入口初始化完成；两条线路将共享 TCP ${TDH_PUBLIC_PORT}，暂未开放 MTP 端口。"
  busy_end
  show_join_codes
  printf '\n'
  printf '%s\n' '在另两台服务器运行同一安装命令，选「三台」。' \
    '分别选后端 A、后端 B，粘贴对应的加入码。' \
    '拿到回执码后，回这里选「继续配对」。'
}

register_response() {
  local code decoded normalized_a normalized_b role backend_ip wg_pub wg_port response_a response_b
  local -a fields
  load_state || die "入口尚未初始化。"
  [[ $TDH_ROLE == entry ]] || die "只有入口可以录入回执。"
  require_current_state
  code=$(prompt_secret "请粘贴后端返回的 TDHR4 回执码")
  decoded=$(decode_response_code "$code" "$ENROLL_TOKEN_B1" "$ENROLL_TOKEN_B2") || die "无法解析回执码。"
  mapfile -t fields <<<"$decoded"
  (( ${#fields[@]} == 10 )) || die "回执字段数量异常。"
  [[ ${fields[0]} == "$CLUSTER_ID" ]] || die "回执不属于当前集群。"
  role=${fields[1]} backend_ip=${fields[2]} wg_pub=${fields[3]} wg_port=${fields[4]}
  response_a=${fields[5]} response_b=${fields[6]}
  local max_connections=${fields[7]}
  [[ ${fields[8]} == "$TDH_PROTOCOL_VERSION" && ${fields[9]} == "$TDH_CONFIG_SCHEMA" ]] || \
    die "回执与当前配置协议不一致，请先更新三台机器的管理脚本。"
  validate_public_ipv4 "$backend_ip" || die "后端必须返回可路由的公网 IPv4。"
  [[ $backend_ip != "$ENTRY_PUBLIC_IP" ]] || die "后端与入口不能使用同一个公网 IPv4。"
  validate_wg_key "$wg_pub" || die "后端 WireGuard 公钥无效。"
  validate_port "$wg_port" || die "后端 WireGuard 端口无效。"
  validate_connection_limit "$max_connections" || die "后端容量上限无效。"
  local expected_da=$TDH_DOMAIN_A expected_db=$TDH_DOMAIN_B expected_lh=$ENTRY_PUBLIC_IP
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if (( STEALTH_ACTIVE )); then
    expected_da=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    expected_db=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
    expected_lh=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
  fi
  normalized_a=$(normalize_and_validate_link "$response_a" "$PORT_A" "$SECRET_A" "$expected_da" "$expected_lh") || die "线路 A 链接校验失败。"
  normalized_b=$(normalize_and_validate_link "$response_b" "$PORT_B" "$SECRET_B" "$expected_db" "$expected_lh") || die "线路 B 链接校验失败。"

  if [[ -n $LINK_A && $LINK_A != "$normalized_a" ]] || [[ -n $LINK_B && $LINK_B != "$normalized_b" ]]; then
    die "两个后端生成的链接不一致，拒绝启用。"
  fi
  LINK_A=$normalized_a LINK_B=$normalized_b
  if [[ $role == backend1 ]]; then
    if [[ $B2_REGISTERED == 1 && ( $backend_ip == "$B2_PUBLIC_IP" || $wg_pub == "$B2_WG_PUB" ) ]]; then
      die "VPS1 与已注册 VPS2 使用了相同的公网 IP 或 WireGuard 公钥。"
    fi
    B1_PUBLIC_IP=$backend_ip B1_WG_PUB=$wg_pub B1_WG_PORT=$wg_port B1_REGISTERED=1
    B1_MAX_CONNECTIONS=$max_connections
    ENROLL_TOKEN_B1=$(rand_hex 32)
  else
    if [[ $B1_REGISTERED == 1 && ( $backend_ip == "$B1_PUBLIC_IP" || $wg_pub == "$B1_WG_PUB" ) ]]; then
      die "VPS2 与已注册 VPS1 使用了相同的公网 IP 或 WireGuard 公钥。"
    fi
    B2_PUBLIC_IP=$backend_ip B2_WG_PUB=$wg_pub B2_WG_PORT=$wg_port B2_REGISTERED=1
    B2_MAX_CONNECTIONS=$max_connections
    ENROLL_TOKEN_B2=$(rand_hex 32)
  fi
  # Save the continuation point together with the last receipt. SSH may
  # disconnect before complete_entry has a chance to run.
  if [[ $B1_REGISTERED == 1 && $B2_REGISTERED == 1 ]]; then INSTALL_PHASE=activating; fi
  save_state
  if [[ $role == backend1 ]]; then ok "后端 A 已配对。"; else ok "后端 B 已配对。"; fi
  if [[ $B1_REGISTERED == 1 && $B2_REGISTERED == 1 ]]; then
    complete_entry
  else
    if [[ $B1_REGISTERED == 1 ]]; then info "下一步请录入后端 B 的回执。"; else info "下一步请录入后端 A 的回执。"; fi
  fi
}

health_agent_is_up() {
  local ip=$1 port=$2 reply
  reply=$(timeout 2 nc -w1 "$ip" "$port" </dev/null 2>/dev/null | tr -d '\r\n' || true)
  [[ $reply == up ]]
}

wait_all_backend_health() {
  local attempt
  for ((attempt=1; attempt<=20; attempt++)); do
    if health_agent_is_up 10.77.1.2 "$TDH_AGENT_PORT" && \
       health_agent_is_up 10.77.2.2 "$TDH_AGENT_PORT"; then
      return 0
    fi
    sleep 2
  done
  return 1
}

haproxy_all_telemt_up() {
  [[ -S /run/telemt-dual-hop/haproxy.sock ]] || return 1
  printf 'show stat\n' | timeout 3 socat - UNIX-CONNECT:/run/telemt-dual-hop/haproxy.sock 2>/dev/null | \
    awk -F, '
      $1=="telemt_a_spillover" { spill=1 }
      ($1=="telemt_a" || $1=="telemt_a_spillover" || $1=="telemt_b") && ($2=="vps1" || $2=="vps2") {
        if (++seen[$1,$2] == 1 && $18 == "UP") up++
        count++
      }
      END { exit !(count == 4+2*spill && up == count) }
    '
}

wait_haproxy_backends() {
  local attempt
  for ((attempt=1; attempt<=15; attempt++)); do
    haproxy_all_telemt_up && return 0
    sleep 1
  done
  return 1
}

sync_entry_decoy_listeners() {
  local domain port acme_mode domain_b="" webroot=/var/www/telemt-decoy cert_dir="${TDH_BASE}/decoy"
  local site_avail=/etc/nginx/sites-available/telemt-decoy.conf site_en=/etc/nginx/sites-enabled/telemt-decoy.conf
  local -a extra_http=() extra_domain_args=()
  [[ -f ${TDH_BASE}/decoy.managed && -f ${cert_dir}/fullchain.pem && -f ${cert_dir}/privkey.pem ]] || return 0
  read -r domain port acme_mode domain_b <"${TDH_BASE}/decoy.managed" || return 0
  [[ -n $domain && $port =~ ^[0-9]+$ ]] || return 0
  if [[ $acme_mode == http01 ]]; then extra_http=(--http-port 80); fi
  if [[ -n $domain_b && $domain_b != "$domain" ]]; then extra_domain_args=(--extra-domain "$domain_b"); fi
  (umask 022; stealth_python render-decoy-site --domain "$domain" --webroot "$webroot" "${extra_domain_args[@]}" >/dev/null)
  install -d -m 0755 /etc/systemd/system/nginx.service.d
  cat >/etc/systemd/system/nginx.service.d/90-telemt-wg.conf <<'EOF'
[Unit]
After=wg-quick@tdh1.service wg-quick@tdh2.service
Wants=wg-quick@tdh1.service wg-quick@tdh2.service
EOF
  chmod 0644 /etc/systemd/system/nginx.service.d/90-telemt-wg.conf
  systemctl daemon-reload
  stealth_python render-nginx-decoy --domain "$domain" --cert "${cert_dir}/fullchain.pem" \
    --key "${cert_dir}/privkey.pem" --listen "127.0.0.1:${port}" \
    --listen "10.77.1.1:${port}" --listen "10.77.2.1:${port}" \
    --webroot "$webroot" "${extra_http[@]}" "${extra_domain_args[@]}" >"$site_avail"
  chmod 0644 "$site_avail"
  ln -sfT -- "$site_avail" "$site_en"
  nginx -t || die "Nginx 伪装站绑定 WireGuard 地址校验失败。"
  if systemctl is-active --quiet nginx.service 2>/dev/null; then
    systemctl reload nginx.service || die "Nginx 伪装站重载失败。"
  else
    systemctl restart nginx.service || die "Nginx 伪装站启动失败。"
  fi
}

complete_entry() {
  local capacity
  load_state || die "状态缺失。"
  [[ $TDH_ROLE == entry && $B1_REGISTERED == 1 && $B2_REGISTERED == 1 ]] || die "两个后端尚未全部注册。"
  require_current_state
  if [[ $INSTALL_PHASE == pairing ]]; then INSTALL_PHASE=activating; save_state; fi
  for capacity in "$ENTRY_MAX_CONNECTIONS" "$B1_MAX_CONNECTIONS" "$B2_MAX_CONNECTIONS"; do
    validate_connection_limit "$capacity" || die "集群容量参数缺失或无效，请重新录入两个后端回执。"
  done
  tunnel_network_is_available 10.77.1.0/30 tdh1 || \
    die "10.77.1.0/30 与入口现有网络冲突；未修改路由。"
  tunnel_network_is_available 10.77.2.0/30 tdh2 || \
    die "10.77.2.0/30 与入口现有网络冲突；未修改路由。"
  check_tuning_support
  info "配置两条 WireGuard 隧道……"
  install -d -m 0700 /etc/wireguard
  write_entry_wg 1
  write_entry_wg 2
  systemctl daemon-reload
  systemctl enable --now wg-quick@tdh1.service wg-quick@tdh2.service
  sync_entry_decoy_listeners
  info "等待两台后端的 Telemt 与 Telegram Direct-DC 上游全部就绪……"
  wait_all_backend_health || \
    die "至少一个后端实例未就绪。请检查 UDP ${B1_WG_PORT}/${B2_WG_PORT}、后端诊断和 Telegram 出站连通性。"

  write_haproxy_config
  write_haproxy_unit
  open_firewall_entry
  save_state
  apply_tuning
  apply_wg_nic_offload || warn "网卡卸载未核实，稍后运行 a wg-offload。"
  install_wg_offload_dropin tdh1
  install_wg_offload_dropin tdh2
  ensure_low_ram_swap
  ensure_pmtu_probing
  configure_journald_limit
  local clock_rc=0
  check_clock_sync || clock_rc=$?
  if (( clock_rc == 1 )); then
    warn "检测到系统时钟未与 NTP 同步；FakeTLS 时间窗为 ±120 秒，请尽快启用 chrony 或 systemd-timesyncd。"
  fi
  save_state
  systemctl daemon-reload
  systemctl enable --now telemt-dual-hop-haproxy.service
  systemctl is-active --quiet telemt-dual-hop-haproxy.service || die "HAProxy 未成功启动。"
  wait_haproxy_backends || die "HAProxy 未将全部主备路径全部判定为 UP。"
  tcp_port_is_bound_only_to 0.0.0.0 "$PORT_A" || die "入口 TCP $PORT_A 未能仅在 IPv4 地址监听。"
  entry_capacity || die "入口暂时无法接收新连接，请检查 a status。"
  INSTALL_PHASE=ready
  save_state
  ok "三机集群启用成功。"
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  load_stealth_policy
  if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
    info "执行入口本地伪装站与 7 向量防封锁自检……"
    stealth_python stealth-check --host 127.0.0.1 --port "$PORT_A" --domain "${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}" \
      --decoy-host "$STEALTH_DECOY_HOST" --decoy-port "$STEALTH_DECOY_PORT" || \
      warn "线路 A 部分探测向量存在提醒，稍后可在面板「5. 故障检查 / 重启服务」复查。"
    if [[ -n ${STEALTH_DOMAIN_B:-} && $STEALTH_DOMAIN_B != "${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}" ]]; then
      stealth_python stealth-check --host 127.0.0.1 --port "$PORT_B" --domain "$STEALTH_DOMAIN_B" \
        --decoy-host "$STEALTH_DECOY_HOST" --decoy-port "$STEALTH_DECOY_PORT" || \
        warn "线路 B 部分探测向量存在提醒，稍后可在面板「5. 故障检查 / 重启服务」复查。"
    fi
  fi
  if [[ ! -f ${TDH_BASE}/no-auto-bbr && $(uname -m) == x86_64 ]]; then
    if ! prepare_bbr_kernel; then
      warn "BBRv3 内核准备未完成，当前入口服务可用。稍后可用 a bbr-status 核实。"
    fi
  fi
  show_links
}

show_links() {
  local STEALTH_ACTIVE STEALTH_DOMAIN_A STEALTH_DOMAIN_B STEALTH_LINK_HOST
  local STEALTH_DECOY_MODE STEALTH_DECOY_HOST STEALTH_DECOY_PORT
  local STEALTH_UNKNOWN_SNI_ACTION STEALTH_NON_TLS_FALLBACK STEALTH_TLS_TICKETS STEALTH_TIMING_NORM
  local domain_a link_host domain_hex custom_link
  load_state || die "尚未安装。"
  load_stealth_policy
  if [[ $TDH_ROLE == direct ]]; then
    require_current_state
    [[ -n $LINK_A ]] || die "单机链接尚未生成。"
    if (( STEALTH_ACTIVE )) && [[ -n $STEALTH_LINK_HOST || -n $STEALTH_DOMAIN_A ]]; then
      domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
      link_host=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
      domain_hex=$(printf '%s' "$domain_a" | od -An -tx1 | tr -d ' \n')
      custom_link="https://t.me/proxy?server=${link_host}&port=${PORT_A}&secret=ee${SECRET_A}${domain_hex}"
      title "域名固定链接（Cloudflare 仅 DNS 灰云）"
      printf '%s\n' "$custom_link"
      if [[ $link_host != "$ENTRY_PUBLIC_IP" ]]; then
        title "备用直连 IP 链接（TCP $PORT_A，相同伪装域名）"
        printf 'https://t.me/proxy?server=%s&port=%s&secret=ee%s%s\n' "$ENTRY_PUBLIC_IP" "$PORT_A" "$SECRET_A" "$domain_hex"
      fi
      return
    fi
    title "单机直连（TCP $PORT_A）"
    printf '%s\n' "$LINK_A"
    return
  fi
  [[ $TDH_ROLE == entry ]] || die "连接链接只在入口显示。"
  [[ $INSTALL_PHASE == ready && -n $LINK_A && -n $LINK_B ]] || die "入口尚未启用，请先完成配对和安装。"
  if (( STEALTH_ACTIVE )) && [[ -n $STEALTH_LINK_HOST || -n $STEALTH_DOMAIN_A ]]; then
    local domain_b domain_b_hex custom_link_b
    domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
    domain_b=${STEALTH_DOMAIN_B:-$domain_a}
    link_host=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
    domain_hex=$(printf '%s' "$domain_a" | od -An -tx1 | tr -d ' \n')
    if [[ $domain_b != "$domain_a" ]]; then
      domain_b_hex=$(printf '%s' "$domain_b" | od -An -tx1 | tr -d ' \n')
      custom_link="https://t.me/proxy?server=${domain_a}&port=${PORT_A}&secret=ee${SECRET_A}${domain_hex}"
      custom_link_b="https://t.me/proxy?server=${domain_b}&port=${PORT_B}&secret=ee${SECRET_B}${domain_b_hex}"
      title "线路 A（${domain_a}，入口 TCP ${PORT_A}，主后端 A / 备后端 B）"
      printf '%s\n' "$custom_link"
      title "线路 B（${domain_b}，入口 TCP ${PORT_B}，主后端 B / 备后端 A）"
      printf '%s\n' "$custom_link_b"
      if [[ $domain_a != "$ENTRY_PUBLIC_IP" ]]; then
        title "备用入口 IP 链接（TCP ${PORT_A}，线路 A / 线路 B）"
        printf 'https://t.me/proxy?server=%s&port=%s&secret=ee%s%s\n' "$ENTRY_PUBLIC_IP" "$PORT_A" "$SECRET_A" "$domain_hex"
        printf 'https://t.me/proxy?server=%s&port=%s&secret=ee%s%s\n' "$ENTRY_PUBLIC_IP" "$PORT_B" "$SECRET_B" "$domain_b_hex"
      fi
      return
    fi
    custom_link="https://t.me/proxy?server=${link_host}&port=${PORT_A}&secret=ee${SECRET_A}${domain_hex}"
    title "域名固定链接（Cloudflare 仅 DNS 灰云）"
    printf '%s\n' "$custom_link"
    if [[ $link_host != "$ENTRY_PUBLIC_IP" ]]; then
      title "备用入口 IP 链接（TCP $PORT_A，相同伪装域名）"
      printf 'https://t.me/proxy?server=%s&port=%s&secret=ee%s%s\n' "$ENTRY_PUBLIC_IP" "$PORT_A" "$SECRET_A" "$domain_hex"
    fi
    return
  fi
  if state_is_current; then
    title "线路 A（${TDH_DOMAIN_A}，入口 $PORT_A，主 VPS1 / 备 VPS2）"
  else
    title "旧版线路 A（apple.com，入口 $PORT_A，主 VPS1 / 备 VPS2）"
  fi
  printf '%s\n' "$LINK_A"
  if state_is_current; then
    title "线路 B（${TDH_DOMAIN_B}，入口 $PORT_B，主 VPS2 / 备 VPS1）"
  else
    title "旧版线路 B（apple.com，入口 $PORT_B，主 VPS2 / 备 VPS1）"
  fi
  printf '%s\n' "$LINK_B"
}

entry_capacity() {
  local failed=0
  printf 'show stat\n' | timeout 3 socat - UNIX-CONNECT:/run/telemt-dual-hop/haproxy.sock 2>/dev/null |
    awk -F, '
      $1=="mtp_tls" && $2=="FRONTEND" {
        seen++
        used=$5
        limit=$7
        state=$18
      }
      $1=="tls_fallback_unknown" && $2=="apple_unknown" {
        fallback=$5
        cap=$7
      }
      $1=="tdh_hello" && $2=="BACKEND" { parser++ }
      $1=="telemt_a_spillover" { spill=1 }
      $2=="BACKEND" && ($1=="telemt_a" || $1=="telemt_a_spillover" || $1=="telemt_b" || $1=="tls_fallback_unknown") {
        if (++rows[$1]==1 && $5 ~ /^[0-9]+$/) { routed+=$5; valid++ }
        else invalid=1
      }
      END {
        if (seen!=1 || used !~ /^[0-9]+$/ || limit !~ /^[1-9][0-9]*$/ || state!="OPEN") {
          print "  入口连接    监听状态异常或未核实"
          exit 1
        }
        full=(used+0 >= limit+0)
        printf "  入口连接    %d/%d%s\n",used,limit,full ? " 已满" : (used*10>=limit*9 ? " 接近上限" : "")
        if (fallback ~ /^[0-9]+$/) {
          printf "  默认回落    %d/%s\n",fallback,cap ~ /^[1-9][0-9]*$/ ? cap : "未设上限"
          printf "  连接保护    %s\n",parser==1 && cap ~ /^[1-9][0-9]*$/ ? "已启用" : "未核实"
        }
        if (!invalid && valid==3+spill && used+0>routed)
          printf "  未分流估计  %d\n",used-routed
        exit full
      }' || failed=1
  timeout 2 ss -H -lnt "sport = :$PORT_A" 2>/dev/null |
    awk '
      END {
        if (NR!=1 || $1!="LISTEN" || $2 !~ /^[0-9]+$/ || $3 !~ /^[1-9][0-9]*$/) {
          print "  监听队列    无法核实"
          exit 1
        }
        full=($2+0 >= $3+0)
        printf "  监听队列    %d/%d%s\n",$2,$3,full ? " 已满" : ""
        exit full
      }' || failed=1
  return "$failed"
}

status_entry() {
  local unit maxconn
  if maxconn=$(configured_cluster_connection_limit 2>/dev/null); then
    printf '连接容量：入口 %s / VPS1 %s / VPS2 %s；全局上限 %s\n' \
      "$ENTRY_MAX_CONNECTIONS" "$B1_MAX_CONNECTIONS" "$B2_MAX_CONNECTIONS" "$maxconn"
  fi
  for unit in wg-quick@tdh1.service wg-quick@tdh2.service telemt-dual-hop-haproxy.service; do
    if systemctl is-active --quiet "$unit"; then ok "$unit 正常"; else warn "$unit 异常"; fi
  done
  entry_capacity || warn "入口可能无法接收新连接。"
  printf '\nHAProxy 后端：\n'
  if [[ -S /run/telemt-dual-hop/haproxy.sock ]] && command -v socat >/dev/null; then
    if printf 'show stat\n' | timeout 3 socat - UNIX-CONNECT:/run/telemt-dual-hop/haproxy.sock 2>/dev/null | \
       awk -F, '$1=="telemt_a" || $1=="telemt_a_spillover" || $1=="telemt_b" || $1=="telemt_health" || $1=="tls_fallback_unknown" {
         print $1, $2, $18, "当前连接", $5, "排队", $3
         seen++
       } END {exit !seen}'; then
      return
    fi
  fi
  warn "暂时无法读取 HAProxy 后端状态。"
}

status_backend() {
  local unit
  if validate_connection_limit "${BACKEND_MAX_CONNECTIONS:-}"; then
    printf '本机连接容量上限：%s\n' "$BACKEND_MAX_CONNECTIONS"
  fi
  if validate_direct_buffer_budget "${BACKEND_BUFFER_BUDGET_BYTES:-}"; then
    printf 'Direct-DC 缓冲预算：%s MiB\n' "$(( BACKEND_BUFFER_BUDGET_BYTES / 1024 / 1024 ))"
  fi
  local -a units=("$TDH_DIRECT_UNIT")
  if [[ $TDH_ROLE == direct && -f /etc/systemd/system/$TDH_WATCH.timer ]]; then units+=("$TDH_WATCH.timer"); fi
  if [[ $TDH_ROLE != direct ]]; then
    units=("wg-quick@${WG_INTERFACE}.service" telemt-dual-hop-telemt.service telemt-dual-hop-health-agent.service)
  fi
  for unit in "${units[@]}"; do
    if systemctl is-active --quiet "$unit"; then ok "$unit 正常"; else warn "$unit 异常"; fi
  done
}

show_status() {
  local phase
  load_state || die "尚未安装。"
  require_current_state
  title "节点角色：$TDH_ROLE"
  case $INSTALL_PHASE in
    installing) phase='安装未完成，输入 a 继续' ;;
    pairing) phase='等待后端配对，输入 a 继续' ;;
    activating) phase='启用未完成，输入 a 继续' ;;
    keeping) phase='停用未完成，输入 a 继续' ;;
    kept) phase='已停用，配置已保留' ;;
    restoring) phase='恢复未完成，输入 a 继续' ;;
    ready) phase='已完成安装' ;;
  esac
  printf '  配置        %s\n' "$phase"
  quality_last_check
  maintenance_notices
  if [[ $TDH_ROLE == entry ]]; then status_entry; else status_backend; fi
}

diagnose() {
  local failures=0 maxconn config
  load_state || die "尚未安装。"
  require_current_state
  title "Telemt Dual-Hop 诊断"
  maintenance_notices
  if [[ $TDH_ROLE == entry ]]; then
    for unit in wg-quick@tdh1.service wg-quick@tdh2.service telemt-dual-hop-haproxy.service; do
      if systemctl is-active --quiet "$unit"; then ok "$unit"; else warn "$unit"; ((failures+=1)); fi
    done
    if wireguard_handshake_is_fresh tdh1 && wireguard_handshake_is_fresh tdh2; then
      ok "两条 WireGuard 隧道握手新鲜"
    else
      warn "至少一条 WireGuard 隧道超过 180 秒没有握手"; ((failures+=1))
    fi
    if tuning_is_active; then ok "BBR / 默认队列 fq 已设置；a perf 可查看实际连接和接口"; else warn "BBR/fq 默认值异常"; ((failures+=1)); fi
    if haproxy -c -f "$TDH_HAPROXY_CFG" >/dev/null; then ok "HAProxy 配置"; else warn "HAProxy 配置"; ((failures+=1)); fi
    if maxconn=$(configured_cluster_connection_limit 2>/dev/null) && \
       grep -q "^    maxconn ${maxconn}$" "$TDH_HAPROXY_CFG"; then
      ok "三节点容量/HAProxy 上限 ${maxconn}"
    else
      warn "三节点容量或 HAProxy 上限不一致"; ((failures+=1))
    fi
    if health_agent_is_up 10.77.1.2 "$TDH_AGENT_PORT"; then ok "VPS1 双线路 Telemt 就绪"; else warn "VPS1 Telemt 未就绪"; ((failures+=1)); fi
    if health_agent_is_up 10.77.2.2 "$TDH_AGENT_PORT"; then ok "VPS2 双线路 Telemt 就绪"; else warn "VPS2 Telemt 未就绪"; ((failures+=1)); fi
    if haproxy_all_telemt_up; then ok "HAProxy 全部主备路径"; else warn "HAProxy 主备路径状态"; ((failures+=1)); fi
    if ! entry_capacity; then warn "入口无法确认有可用连接名额"; ((failures+=1)); fi
    if tcp_port_is_bound_only_to 0.0.0.0 "$PORT_A"; then ok "双 SNI 公网端口 $PORT_A 只监听 IPv4"; else warn "入口端口 $PORT_A 的监听范围异常"; ((failures+=1)); fi
    local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
    local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
    if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
    if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
      if systemctl is-active --quiet nginx.service 2>/dev/null; then
        ok "nginx.service（本地伪装站）"
      else
        warn "nginx.service 未运行"; ((failures+=1))
      fi
      if [[ -f ${TDH_BASE}/decoy/fullchain.pem ]]; then
        local cert_days
        cert_days=$(stealth_python cert-days "${TDH_BASE}/decoy/fullchain.pem" 2>/dev/null || echo -1)
        if [[ $cert_days =~ ^[0-9]+$ ]] && (( cert_days >= 7 )); then
          ok "伪装站证书有效（剩余 ${cert_days} 天）"
        else
          warn "伪装站证书即将过期或异常（剩余 ${cert_days} 天）"; ((failures+=1))
        fi
      else
        warn "缺少伪装站证书文件 ${TDH_BASE}/decoy/fullchain.pem"; ((failures+=1))
      fi
    fi
  elif [[ $TDH_ROLE == direct ]]; then
    local link="" readiness_budget=5 expected_domain=$TDH_DOMAIN_A expected_host=$ENTRY_PUBLIC_IP
    local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
    local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
    if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
    if (( STEALTH_ACTIVE )); then
      expected_domain=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
      expected_host=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
    fi
    if [[ ${1:-} == --wait-direct ]]; then readiness_budget=60; fi
    # Use a single successful readiness/link sample, including during recovery.
    # A second immediate read can race the new process's startup transition.
    if ! link=$(wait_for_direct_ready "$readiness_budget"); then link=""; fi
    if systemctl is-active --quiet "$TDH_DIRECT_UNIT"; then ok "$TDH_DIRECT_UNIT"; else warn "$TDH_DIRECT_UNIT"; ((failures+=1)); fi
    if [[ -n $PREV_SOMAX ]] && ! tuning_is_active; then warn "BBR/fq 默认值异常"; ((failures+=1)); fi
    if telemt_binary_is_expected; then ok "Telemt 二进制身份通过"; else warn "Telemt 二进制身份异常"; ((failures+=1)); fi
    if telemt_listener_is_owned 0.0.0.0 "$PORT_A"; then
      ok "公网 TCP $PORT_A 由当前 Telemt 进程监听（IPv4）"
    else
      warn "公网 TCP $PORT_A 的监听范围或进程归属异常"; ((failures+=1))
    fi
    if tcp_port_is_bound_only_to 127.0.0.1 "$TDH_API_PORT"; then ok "Telemt API 只监听回环地址"; else warn "Telemt API 监听范围异常"; ((failures+=1)); fi
    if [[ -n $link ]] && \
       normalize_and_validate_link "$link" "$PORT_A" "$SECRET_A" "$expected_domain" "$expected_host" >/dev/null; then
      ok "单机 Telemt API 和 MTP 链接通过"
    else
      warn "单机 Telemt API 或链接异常"; ((failures+=1))
    fi
    if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
      if systemctl is-active --quiet nginx.service 2>/dev/null; then
        ok "nginx.service（本地伪装站）"
      else
        warn "nginx.service 未运行"; ((failures+=1))
      fi
      if [[ -f ${TDH_BASE}/decoy/fullchain.pem ]]; then
        local cert_days
        cert_days=$(stealth_python cert-days "${TDH_BASE}/decoy/fullchain.pem" 2>/dev/null || echo -1)
        if [[ $cert_days =~ ^[0-9]+$ ]] && (( cert_days >= 7 )); then
          ok "伪装站证书有效（剩余 ${cert_days} 天）"
        else
          warn "伪装站证书即将过期或异常（剩余 ${cert_days} 天）"; ((failures+=1))
        fi
      else
        warn "缺少伪装站证书文件 ${TDH_BASE}/decoy/fullchain.pem"; ((failures+=1))
      fi
    fi
  else
    local expected_da=$TDH_DOMAIN_A expected_db=$TDH_DOMAIN_B expected_lh=$ENTRY_PUBLIC_IP
    local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
    local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
    if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
    if (( STEALTH_ACTIVE )); then
      expected_da=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
      expected_db=${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}
      expected_lh=${STEALTH_LINK_HOST:-$ENTRY_PUBLIC_IP}
    fi
    for unit in "wg-quick@${WG_INTERFACE}.service" telemt-dual-hop-telemt.service telemt-dual-hop-health-agent.service; do
      if systemctl is-active --quiet "$unit"; then ok "$unit"; else warn "$unit"; ((failures+=1)); fi
    done
    if wireguard_handshake_is_fresh "$WG_INTERFACE"; then ok "WireGuard 握手新鲜"; else warn "WireGuard 超过 180 秒没有握手"; ((failures+=1)); fi
    if tuning_is_active; then ok "BBR / 默认队列 fq 已设置；a perf 可查看实际连接和接口"; else warn "BBR/fq 默认值异常"; ((failures+=1)); fi
    if telemt_binary_is_expected; then ok "Telemt 二进制身份通过（a perf 可查看构建标识）"; else warn "Telemt 二进制身份异常"; ((failures+=1)); fi
    if health_agent_is_up "$LOCAL_WG_IP" "$TDH_AGENT_PORT"; then ok "Telemt API 就绪且 DC 多数可达（非协议级保证）"; else warn "Telemt API 或 DC 多数连通性异常"; ((failures+=1)); fi
    wait_backend_links 5 once || :
    config="${TDH_CONFIG_DIR}/telemt.toml"
    local expected_upstream='^use_middle_proxy = false$' upstream_label="Direct-DC"
    if [[ $(load_upstream_mode 2>/dev/null || echo direct) == me ]]; then
      expected_upstream='^use_middle_proxy = true$'
      upstream_label="Middle-End"
    fi
    if validate_connection_limit "${BACKEND_MAX_CONNECTIONS:-}" && \
       validate_direct_buffer_budget "${BACKEND_BUFFER_BUDGET_BYTES:-}" && \
       grep -q "^max_connections = ${BACKEND_MAX_CONNECTIONS}$" "$config" && \
       grep -q "^direct_relay_buffer_budget_max_bytes = ${BACKEND_BUFFER_BUDGET_BYTES}$" "$config" && \
       grep -q "$expected_upstream" "$config" && \
       grep -Fq "tls_domains = [\"${expected_db}\"]" "$config" && \
       grep -q '^type = "direct"$' "$config"; then
      ok "单实例双 SNI / ${upstream_label} / 连接 ${BACKEND_MAX_CONNECTIONS} / 缓冲 $(( BACKEND_BUFFER_BUDGET_BYTES / 1024 / 1024 )) MiB"
    else
      warn "Telemt 架构或容量配置不一致"; ((failures+=1))
    fi
    if [[ -n $RESPONSE_LINK_A ]] && normalize_and_validate_link "$RESPONSE_LINK_A" "$PORT_A" "$SECRET_A" "$expected_da" "$expected_lh" >/dev/null; then ok "线路 A API/链接"; else warn "线路 A API/链接"; ((failures+=1)); fi
    if [[ -n $RESPONSE_LINK_B ]] && normalize_and_validate_link "$RESPONSE_LINK_B" "$PORT_B" "$SECRET_B" "$expected_db" "$expected_lh" >/dev/null; then ok "线路 B API/链接"; else warn "线路 B API/链接"; ((failures+=1)); fi
    if tcp_port_is_bound_only_to "$LOCAL_WG_IP" "$TDH_TELEMT_PORT"; then ok "Telemt 只监听 WireGuard 地址"; else warn "Telemt 监听范围异常"; ((failures+=1)); fi
    if tcp_port_is_bound_only_to "$LOCAL_WG_IP" "$TDH_AGENT_PORT"; then ok "健康代理只监听 WireGuard 地址"; else warn "健康代理监听范围异常"; ((failures+=1)); fi
    if tcp_port_is_bound_only_to 127.0.0.1 "$TDH_API_PORT"; then ok "Telemt API 只监听回环地址"; else warn "Telemt API 监听范围异常"; ((failures+=1)); fi
  fi
  local clock_rc=0
  check_clock_sync || clock_rc=$?
  case $clock_rc in
    0) ok "系统时钟已与 NTP 同步" ;;
    1) warn "系统时钟未同步或偏移超过 30 秒，FakeTLS 握手可能失败"; ((failures+=1)) ;;
  esac
  if (( failures == 0 )); then
    ok "全部本机检查通过。"
  elif [[ ${1:-} == --panel ]]; then
    warn "本机检查发现 $failures 项异常。"
    return 1
  else
    die "发现 $failures 项异常。"
  fi
}

check_entry_tls() {
  local domain failed=0
  local -a domains=("$TDH_DOMAIN_A")
  local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
  local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
  local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
  load_state || die "尚未安装。"
  require_current_state
  if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
  if (( STEALTH_ACTIVE )); then
    domains=("${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}")
    if [[ $TDH_ROLE == entry && ${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B} != "${domains[0]}" ]]; then
      domains+=("${STEALTH_DOMAIN_B:-$TDH_DOMAIN_B}")
    fi
  else
    case $TDH_ROLE in
      entry) domains+=("$TDH_DOMAIN_B") ;;
      direct) ;;
      *) die "此检查适用于入口或单机直连。" ;;
    esac
  fi
  case $TDH_ROLE in
    entry|direct) ;;
    *) die "此检查适用于入口或单机直连。" ;;
  esac
  for domain in "${domains[@]}"; do
    if verify_front_tls 127.0.0.1 "$PORT_A" "$domain"; then
      ok "${domain} 普通 TLS 1.3 握手及证书通过。"
    else
      warn "${domain} 普通 TLS 1.3 握手或证书验证失败。"
      failed=1
    fi
  done
  return "$failed"
}

# This path deliberately bypasses bootstrap installation, state sourcing and the
# manager lock. Only fixed read commands and allow-listed numeric fields escape.
speed_summary() {
  python3 -I - 3<&0 <<'TDH_SPEED_PY'
"""Render only allowlisted metrics. Never include connection identifiers."""
import json
import os
import sys


def summary(report):
    rates = report['egress_MBps']
    print('  当前流量 · 默认出口')
    if 'rx_bytes' in rates and 'tx_bytes' in rates:
        print(f"  接收        {rates['rx_bytes']:>7.2f} MB/s")
        print(f"  发送        {rates['tx_bytes']:>7.2f} MB/s")
    else:
        print('  暂时无法读取出口速度。')
    print('\n  代理各段 · 往返延迟和本机收发')
    tcp = report['tcp']
    speeds = report.get('tcp_MBps', {})
    labels = {'user-direct':'用户到单机', 'direct-upstream':'单机到上游',
              'user-entry':'用户到入口', 'entry-backend':'入口到后端',
              'entry-backend-1':'入口到后端 1', 'entry-backend-2':'入口到后端 2',
              'backend-entry':'后端到入口', 'backend-upstream':'后端到上游'}
    shown = False
    backlog = 0
    for key, label in labels.items():
        if key not in tcp:
            continue
        group = tcp[key]
        median = group['rtt_ms_median']
        if median is not None:
            print(f"  {label}  {median:>7.1f} ms    {group['count']} 条连接")
            shown = True
        if sample := speeds.get(key):
            print(f"    收 {sample.get('rx_bytes',0):.2f} MB/s"
                  f"    发 {sample.get('tx_bytes',0):.2f} MB/s"
                  f"    重传 {sample.get('retrans',0)}")
        backlog += group['send_q_bytes']
    if not shown:
        print('  暂无连接延迟数据，传输文件时再查看。')
    if speeds:
        print('  分段速率仅统计采样前后都存在的连接。')
    if backlog >= 1048576:
        print(f'  当前待发送 {backlog/1048576:.1f} MiB')
    cpu = report.get('cpu', {})
    if (cpu.get('steal_percent') or 0) >= 5:
        print(f"  虚拟机 CPU 等待占比 {cpu['steal_percent']:.1f}%，主机负载可能影响速度。")
    elif (cpu.get('busy_percent') or 0) >= 90:
        print(f"  整机 CPU 使用率 {cpu['busy_percent']:.1f}%，请查看高负载进程。")
    elif (report.get('hottest_cpu_percent') or 0) >= 90:
        print(f"  最忙的 CPU 核心使用率 {report['hottest_cpu_percent']:.1f}%")
    stats = report['system_counters_delta']
    out, retries = stats.get('Tcp.OutSegs'), stats.get('Tcp.RetransSegs')
    if out and retries is not None:
        print(f'  全机 TCP 发出 {out} 段，重传 {retries} 段')
    syn = stats.get('TcpExt.TCPSynRetrans')
    overflows = stats.get('TcpExt.ListenOverflows')
    drops = stats.get('TcpExt.ListenDrops')
    if syn:
        print(f'  全机 TCP 建连重传 {syn} 次')
    if overflows:
        print(f'  全机 TCP 监听等待队列溢出 {overflows} 次')
    if drops:
        print(f'  全机 TCP 监听丢包 {drops} 次')
    if stats.get('TcpExt.TCPMemoryPressures') or stats.get('Vm.oom_kill'):
        print('  检测到内存压力，请先检查可用内存。')
    if hints := attribute_bottlenecks(report):
        print('\n  瓶颈归因与建议')
        for hint in hints:
            print(f'  - {hint}')


def attribute_bottlenecks(report):
    hints = []
    role = report.get('role', '')
    cpu = report.get('cpu') or {}
    steal = cpu.get('steal_percent') or 0
    busy = cpu.get('busy_percent') or 0
    hottest = report.get('hottest_cpu_percent') or 0
    stats = report.get('system_counters_delta') or {}
    speeds = report.get('tcp_MBps') or {}
    tcp = report.get('tcp') or {}
    health = report.get('host_health') or {}
    if steal >= 5:
        hints.append(f'虚拟机等待 CPU 的比例偏高（Steal {steal:.1f}%），请跨时段复测宿主机负载。')
    if busy >= 85 or hottest >= 85:
        detail = '整机' if busy >= 85 else '单核'
        hints.append(f'{detail} CPU 使用率偏高，请用 a perf 核实繁忙进程。')
    out, retries = stats.get('Tcp.OutSegs') or 0, stats.get('Tcp.RetransSegs') or 0
    segments = {
        'direct': {'user-direct':'用户到单机', 'direct-upstream':'单机到上游'},
        'entry': {'user-entry':'用户到入口', 'entry-backend-1':'入口到后端 1',
                  'entry-backend-2':'入口到后端 2', 'entry-backend':'入口到后端'},
        'backend1': {'backend-entry':'后端到入口', 'backend-upstream':'后端到上游'},
        'backend2': {'backend-entry':'后端到入口', 'backend-upstream':'后端到上游'},
    }.get(role, {})
    if 'entry-backend-1' in tcp or 'entry-backend-2' in tcp:
        segments.pop('entry-backend', None)
    for key, label in segments.items():
        count = (speeds.get(key) or {}).get('retrans') or 0
        queued = (tcp.get(key) or {}).get('send_q_bytes') or 0
        if count >= 5:
            hints.append(f'{label}持续连接新增 {count} 次重传，请对照该段延迟和传输量复测。')
        if queued >= 4 * 1024 * 1024:
            hints.append(f'{label}待发送 {queued/1048576:.1f} MiB，请检查对端接收和队列是否持续增长。')
    if out >= 100 and retries / out >= 0.02:
        hints.append('全机 TCP 重传占比较高，含其他进程流量，无法据此定位代理线路。')
    ct_pct = health.get('conntrack_pct')
    mem_avail = health.get('mem_avail_mb')
    if ((ct_pct is not None and ct_pct >= 80)
            or stats.get('TcpExt.TCPMemoryPressures')
            or stats.get('Vm.oom_kill')
            or (mem_avail is not None and mem_avail < 128)):
        hints.append('连接跟踪或内存承压，请用 a status 核对连接占用并检查可用内存。')
    if health.get('aes_ni') is False:
        hints.append('CPU 未检测到 AES-NI 硬件加速指令，高并发吞吐上限可能低于支持 AES-NI 的宿主机。')
    return hints[:4]


if __name__ == '__main__':
    try:
        with os.fdopen(3) as stream:
            summary(json.load(stream))
    except (OSError, ValueError, KeyError, TypeError):
        sys.exit('采样失败，请检查服务状态。')
TDH_SPEED_PY
}

speed_report() {
  local report
  report=$(performance_report 3 brief) || return 1
  speed_summary <<<"$report" || return 1
  if [[ ! -e $TDH_BASE/manager-update/journal && -f $TDH_STATE ]] &&
     grep -Fxq 'INSTALL_PHASE=ready' "$TDH_STATE"; then
    quality_runtime speed <<<"$report" || warn "本次测速完成，近期记录无法读写。"
  fi
}

quality_runtime() {
  python3 -I - "$1" "$TDH_BASE/quality" "$TDH_ROLE" 3<&0 <<'TDH_QUALITY_PY'
"""Local, role-specific 30-minute quality window. Store numeric aggregates only."""
import fcntl
import json
import math
import os
from pathlib import Path
import stat
from statistics import median
import sys
import tempfile
import time

LABELS = {'user-direct':'用户到单机', 'direct-upstream':'单机到上游',
          'user-entry':'用户到入口','entry-backend-1':'入口到后端 1',
          'entry-backend-2':'入口到后端 2','backend-entry':'后端到入口',
          'backend-upstream':'后端到上游'}
PATHS = {'direct':('user-direct','direct-upstream'),
         'entry':('user-entry','entry-backend-1','entry-backend-2'),
         'backend1':('backend-entry','backend-upstream'),
         'backend2':('backend-entry','backend-upstream')}
STAGES = {'connect':'本机连接失败','handshake':'握手认证失败','reply':'应答无效或断开',
          'connect_timeout':'本机连接超时','handshake_timeout':'握手超时',
          'reply_timeout':'应答超时','local':'本机加密组件不可用','ok':'通过'}
WINDOW = 1800
LIMIT = 120


def number(value,maximum=2**53):
    if type(value) in (int,float) and 0<=value<=maximum and math.isfinite(value):
        return value
    return None


def sample(report,role):
    if report.get('role')!=role:
        raise ValueError()
    cpu = report.get('cpu') or {}
    health = report.get('host_health') or {}
    result = dict(busy=number(cpu.get('busy_percent'),100),steal=number(cpu.get('steal_percent'),100),
                  core=number(report.get('hottest_cpu_percent'),100),mem=number(health.get('mem_avail_mb')),
                  ct=number(health.get('conntrack_pct')),paths={})
    for path in PATHS[role]:
        group = report['tcp'].get(path,{})
        count = number(group.get('count'))
        if not count:
            continue
        rates = report.get('tcp_MBps',{}).get(path,{})
        result['paths'][path] = dict(n=count,rtt=number(group.get('rtt_ms_median')),
            queue=number(group.get('send_q_bytes')),retry=number(rates.get('retrans')),
            rx=number(rates.get('rx_bytes')),tx=number(rates.get('tx_bytes')))
    return result


def probes(values,role):
    if role not in ('direct','entry') or not isinstance(values,list) or len(values) not in (3,6):
        raise ValueError()
    if role=='direct' and len(values)!=3:
        raise ValueError()
    result = []
    for row,(line,dc) in zip(values,[('A',1),('A',2),('A',5),('B',1),('B',2),('B',5)]):
        if (row['line']!=line or type(row['dc']) is not int or row['dc']!=dc or row['stage'] not in STAGES
                or number(row['ms'],60000) is None):
            raise ValueError()
        result.append(dict(line=line,dc=dc,stage=row['stage'],ms=row['ms'],
                           hello_ms=number(row.get('hello_ms'),60000)))
        if 'retried' in row:
            if row['retried'] is not True:
                raise ValueError()
            result[-1]['retried'] = True
    return result


def check_summary(rows):
    failed = [r for r in rows if r['stage']!='ok']
    if not failed:
        if any(r.get('retried') for r in rows):
            return '首次检查有波动，复查已全部通过。若频繁出现，请对照测速记录检查延迟和重传。'
        return '全部应答通过。仅覆盖本机代理至受测 DC，公网接入和其他 DC 仍需客户端验证。'
    if any(r['stage']=='local' for r in failed):
        return '本机无法完成检查，请核对 OpenSSL。'
    lines = {r['line'] for r in failed}
    dcs = {r['dc'] for r in failed}
    if len(rows)==6 and len(lines)==1:
        line = next(iter(lines))
        other = 'B' if line=='A' else 'A'
        scope = '三个 DC 均' if len(failed)==3 else ','.join(f'DC{r["dc"]}' for r in failed)+' '
        return f'线路 {line} {scope}失败。线路 {other} 三项通过，可优先使用。请检查线路 {line} 的配置和路由。'
    if any(r['stage'].startswith('connect') for r in failed):
        return '本机连接未成功，请先核对代理监听。'
    if len(rows)==6 and len(failed)==2 and len(dcs)==1 and len(lines)==2:
        return f'两条线路到 DC{next(iter(dcs))} 均失败，其余 DC 通过。请复查该 DC 的上游连接。'
    if any(r['stage'].startswith('handshake') for r in failed):
        return '握手未通过，请检查域名、节点时间和各后端 a status 中的 TLS 维护提醒。'
    return '握手已通过，未收到完整有效应答。请复测对应 DC 并检查上游连接。'


def show_check(rows):
    print('  MTProxy 业务检查 · 本机入口')
    for r in rows:
        detail = f"握手 {r['hello_ms']} ms  " if r['hello_ms'] is not None else ''
        retry = ('（复查恢复）' if r['stage']=='ok' else '（复查仍失败）') if r.get('retried') else ''
        print(f"  {r['line']}  DC{r['dc']}    {STAGES[r['stage']]}    {detail}耗时 {r['ms']} ms{retry}")
    print('  '+check_summary(rows))


def validate_event(row,role):
    """Do not copy arbitrary fields forward or display untrusted data as metrics."""
    if type(row['at']) is not int:
        raise ValueError()
    if 'checks' in row:
        if set(row)!={'at','checks'} or probes(row['checks'],role)!=row['checks']:
            raise ValueError()
        return
    if set(row)!={'at','paths','busy','core','steal','mem','ct'}:
        raise ValueError()
    for key in ('busy','core','steal','mem','ct'):
        if row[key] is not None and number(row[key]) is None:
            raise ValueError()
    for path,group in row['paths'].items():
        if path not in PATHS[role] or set(group)!={'n','queue','retry','rtt','rx','tx'}:
            raise ValueError()
        if not group['n'] or any(v is not None and number(v) is None for v in group.values()):
            raise ValueError()


def history(directory,role,now,event=None):
    if role not in PATHS:
        raise ValueError()
    if event is None and not directory.exists() and not directory.is_symlink():
        return []
    if event is not None:
        directory.mkdir(mode=0o700,exist_ok=True)
    if directory.resolve()!=directory:
        raise ValueError()
    fd = os.open(directory,os.O_DIRECTORY|os.O_NOFOLLOW|os.O_RDONLY)
    try:
        info = os.fstat(fd)
        if info.st_uid!=os.geteuid() or info.st_mode & 0o077:
            raise ValueError()
        fcntl.flock(fd,(fcntl.LOCK_EX if event else fcntl.LOCK_SH)|fcntl.LOCK_NB)
        target = directory/'window.json'
        rows = []
        if target.exists() or target.is_symlink():
            info = target.lstat()
            if (not stat.S_ISREG(info.st_mode) or info.st_uid!=os.geteuid() or info.st_nlink!=1
                    or info.st_mode & 0o077 or info.st_size>256*1024):
                raise ValueError()
            stored = json.loads(target.read_bytes())
            if (stored['schema']!=1 or stored['role'] not in PATHS
                    or not isinstance(stored['rows'],list) or len(stored['rows'])>LIMIT+31):
                raise ValueError()
            if stored['role']==role:
                for row in stored['rows']:
                    validate_event(row,role)
                    if 0<=now-row['at']<WINDOW:
                        rows.append(row)
        if event is not None:
            # One passive observation per minute, separate quota for manual business checks.
            if 'paths' in event:
                rows = [r for r in rows if 'paths' not in r or r['at']//60!=now//60]
            item = dict(event,at=now)
            validate_event(item,role)
            rows.append(item)
            rows = sorted([r for r in rows if 'paths' in r][-31:]+
                          [r for r in rows if 'checks' in r][-LIMIT:],key=lambda r:r['at'])
            raw = json.dumps(dict(schema=1,role=role,rows=rows),separators=(',',':'),allow_nan=False).encode()
            if len(raw)>256*1024:
                raise ValueError()
            with tempfile.NamedTemporaryFile(dir=directory,delete=False) as temp:
                try:
                    temp.write(raw)
                    temp.flush()
                    os.fsync(temp.fileno())
                    os.replace(temp.name,target)
                    os.fsync(fd)
                finally:
                    Path(temp.name).unlink(missing_ok=True)
        return rows
    finally:
        os.close(fd)


def percentile(values):
    return sorted(values)[math.ceil(len(values)*.95)-1]


def last_check(rows,now):
    latest = next((r for r in reversed(rows) if 'checks' in r),None)
    if not latest:
        return
    checks = latest['checks']
    passed = sum(r['stage']=='ok' for r in checks)
    age = (now-latest['at'])//60
    hint = '，用 a probe 或面板 5 → 4 复查' if passed<len(checks) else (
        '，复查后恢复' if any(c.get('retried') for c in checks) else '')
    print(f'  业务检查    {age} 分钟前，应答通过 {passed}/{len(checks)}'+hint)


def summarize(rows,role,now,brief=False):
    samples = [r for r in rows if 'paths' in r]
    checks = [r for r in rows if 'checks' in r]
    if brief and len(samples)<2 and not checks:
        return
    print(f'  最近 30 分钟 · {len(samples)} 个采样分钟 · {len(checks)} 次手动业务检查')
    if not rows:
        menu = 4 if role.startswith('backend') else 5
        print(f'  暂无记录。运行 a quality sample 或测速时会自动采样，可用 a quality on 或面板 {menu} → 3 开启定时采样。')
        return
    if checks:
        latest = checks[-1]
        age = (now-latest['at'])//60
        bad = sum(any(r['stage']!='ok' for r in item['checks']) for item in checks)
        recovered = sum(all(r['stage']=='ok' for r in item['checks']) and
                        any(r.get('retried') for r in item['checks']) for item in checks)
        print(f'  业务异常 {bad}/{len(checks)} 次，复查恢复 {recovered} 次，最近检查在 {age} 分钟前')
        if brief and any(r['stage']!='ok' for r in latest['checks']):
            print('  '+check_summary(latest['checks']))
        if not brief:
            for line in 'AB':
                group = [r for event in checks for r in event['checks'] if r['line']==line]
                times = [r['ms'] for r in group if r['stage']=='ok']
                if group:
                    tail = f'，成功耗时 P95 {percentile(times):.0f} ms' if len(times)>=5 else ''
                    print(f'  线路 {line}    应答通过 {len(times)}/{len(group)}{tail}')
    if not samples:
        return
    if not brief:
        print(f"  最近采样 {(now-samples[-1]['at'])//60} 分钟前，缺失的分钟不计入统计。")
    hints = []
    for path in PATHS[role]:
        group = [(r['at'],r['paths'][path]) for r in samples if path in r['paths']]
        rtts = [(t,p['rtt']) for t,p in group if p['rtt'] is not None]
        values = [v for _,v in rtts]
        recent = [v for t,v in rtts if now-t<300]
        past = [v for t,v in rtts if now-t>=300]
        label = LABELS[path]
        if brief and len(values)>=2 and rtts[-1][0]==now:
            print(f'  {label}    本次 RTT {values[-1]:.1f} ms    此前 {len(values)-1} 次中位 {median(values[:-1]):.1f} ms')
        if not brief and group:
            detail = f'RTT 中位 {median(values):.1f} ms' if values else '无 RTT 样本'
            if len(values)>=5:
                detail += f'，P95 {percentile(values):.1f} ms'
            retries = [p['retry'] for _,p in group if p['retry'] is not None]
            if retries:
                detail += f'，{len(retries)} 个窗口共重传 {sum(retries):.0f} 次'
            queued = [p['queue'] for _,p in group if p['queue'] is not None]
            if queued:
                detail += f'，峰值排队 {max(queued)/1048576:.2f} MiB'
            print(f'  {label}（{len(group)} 次）  {detail}')
            peaks = []
            for field,direction in [('rx','收'),('tx','发')]:
                rates = [p[field] for _,p in group if p[field] is not None]
                if rates:
                    peaks.append(f'{direction} {max(rates):.2f} MB/s')
            if peaks:
                print('    持续连接采样峰值  '+'  '.join(peaks))
        issues = []
        if len(past)>=5 and len(recent)>=3 and median(recent)>=max(1.5*median(past),median(past)+20):
            issues.append(f'近 5 分钟 RTT 中位数由 {median(past):.0f} 升至 {median(recent):.0f} ms')
        latest = [p for t,p in group if now-t<300]
        if sum((p['retry'] or 0)>=5 for p in latest)>=3:
            issues.append('至少 3 个窗口有多次重传')
        if sum((p['queue'] or 0)>=4194304 for p in latest)>=3:
            issues.append('至少 3 个窗口排队达到 4 MiB')
        if issues:
            hints.append(label+'，'+'，'.join(issues)+'。')
    if not any(r['paths'] for r in samples):
        print('  未采到活跃代理连接，无法评估链路延迟。')
    recent = [r for r in samples if now-r['at']<300]
    if sum(r['mem'] is not None and r['mem']<128 for r in recent)>=3:
        hints.append('近 5 分钟至少 3 次可用内存低于 128 MiB，请检查内存占用和系统日志。')
    for key,limit,label in [('steal',5,'虚拟机 CPU 等待'),('busy',85,'整机 CPU 使用率'),
                            ('core',90,'最忙单核使用率'),('ct',80,'连接跟踪占用')]:
        values = [r[key] for r in samples if r[key] is not None]
        if not brief and values:
            print(f'  {label}    中位 {median(values):.1f}%    峰值 {max(values):.1f}%')
        if sum((r[key] or 0)>=limit for r in recent)>=3:
            hints.append(f'{label}近 5 分钟至少 3 次达到 {limit}%，请对照 a perf 检查本机资源。')
    for hint in hints:
        print('  关注  '+hint)
    if not brief:
        print('  RTT 按每次连接中位数统计。重传仅覆盖采样窗口中的持续连接，不能外推整段时间。')


def main(action,directory,role):
    now = int(time.time())
    event = None
    if action in ('tick','sample','speed','probe'):
        with os.fdopen(3) as stream:
            data = json.load(stream)
        if action=='probe':
            event = dict(checks=probes(data,role))
            show_check(event['checks'])
        else:
            if action=='speed':
                role = data['role']
            event = sample(data,role)
    elif action not in ('show','last'):
        raise ValueError()
    try:
        rows = history(directory,role,now,event)
    except (OSError,KeyError,TypeError,ValueError,AttributeError,RecursionError):
        if action!='probe':
            raise
        print('  本次结果未保存，请检查本机质量记录。',file=sys.stderr)
    if action=='probe':
        return int(any(r['stage']!='ok' for r in event['checks']))
    if action=='last':
        last_check(rows,now)
        return 0
    if action!='tick':
        summarize(rows,role,now,action=='speed')
    return 0


if __name__=='__main__':
    try:
        sys.exit(main(sys.argv[1],Path(sys.argv[2]),sys.argv[3]))
    except (OSError,ValueError,KeyError,TypeError,AttributeError,IndexError,RecursionError):
        sys.exit('本机质量样本或记录无法核实，已保留原文件。')
TDH_QUALITY_PY
}

entry_probe_listener() {
  local master listeners pid
  master=$(timeout 2 systemctl show telemt-dual-hop-haproxy.service -p MainPID --value) || return 1
  [[ $master =~ ^[1-9][0-9]*$ && /proc/$master/exe -ef /usr/sbin/haproxy ]] || return 1
  listeners=$(timeout 2 ss -H -ltnp 'sport = :443') || return 1
  [[ $listeners != *$'\n'* && $(awk '{print $4}' <<<"$listeners") == 0.0.0.0:443 ]] || return 1
  [[ $listeners =~ pid=([0-9]+), ]] || return 1
  pid=${BASH_REMATCH[1]}
  [[ /proc/$pid/exe -ef /usr/sbin/haproxy ]] || return 1
  [[ $pid == "$master" || $(awk '/^PPid:/{print $2}' "/proc/$pid/status") == "$master" ]]
}

probe_routes() {
  local domain_a domain_b
  load_stealth_policy
  domain_a=${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}
  domain_b=$TDH_DOMAIN_B
  if (( STEALTH_ACTIVE )) && [[ -n $STEALTH_LINK_HOST || -n $STEALTH_DOMAIN_A ]]; then
    domain_b=${STEALTH_DOMAIN_B:-$domain_a}
  fi
  printf '%s %s\n' "$domain_a" "$SECRET_A"
  if [[ $TDH_ROLE == entry && $domain_b != "$domain_a" ]]; then
    printf '%s %s\n' "$domain_b" "$SECRET_B"
  fi
}

business_check() {
  local result
  case $TDH_ROLE in
    direct) telemt_listener_is_owned 0.0.0.0 443 || die "无法确认单机代理监听，请先运行 a diagnose。" ;;
    entry) entry_probe_listener || die "无法确认入口监听归属，请先运行 a diagnose。" ;;
    *) die "后端只接受入口转发。请在入口运行 a probe 或在入口面板 5 → 4 检查。" ;;
  esac
  # Secrets pass over a private pipe, never argv, environment or the history file.
  result=$(probe_routes | timeout -k 1 12 python3 -I - 3<&0 <<'TDH_PROBE_PY'
"""One bounded MTProxy interoperability check, through the managed local listener only."""
from concurrent.futures import ThreadPoolExecutor
import ctypes as c
import hashlib
import hmac
import json
import os
import re
import socket
import ssl
import struct
import sys
import time


class TransportError(Exception):
    pass


def ctr(material, secret, data):
    """One AES-256-CTR stream using Debian's OpenSSL 3 EVP. Never pass keys to a CLI."""
    if len(material) != 48 or len(secret) != 16 or not 0 < len(data) <= 32768:
        raise TransportError()
    key = hashlib.sha256(material[:32] + secret).digest()
    try:
        lib = c.CDLL('libcrypto.so.3')
        ptr = c.c_void_p
        for name, result, args in (
            ('EVP_CIPHER_CTX_new', ptr, []), ('EVP_CIPHER_CTX_free', None, [ptr]),
            ('EVP_aes_256_ctr', ptr, []),
            ('EVP_EncryptInit_ex2', c.c_int, [ptr, ptr, ptr, ptr, ptr]),
            ('EVP_EncryptUpdate', c.c_int, [ptr, ptr, c.POINTER(c.c_int), ptr, c.c_int]),
            ('EVP_EncryptFinal_ex', c.c_int, [ptr, ptr, c.POINTER(c.c_int)]),
        ):
            fn = getattr(lib,name)
            fn.restype,fn.argtypes = result,args
        ctx = lib.EVP_CIPHER_CTX_new()
        if not ctx:
            raise TransportError()
        try:
            out = c.create_string_buffer(len(data)+32)
            n,tail = c.c_int(),c.c_int()
            cipher = lib.EVP_aes_256_ctr()
            if (not cipher or lib.EVP_EncryptInit_ex2(ctx,cipher,key,material[32:],None) != 1
                    or lib.EVP_EncryptUpdate(ctx,out,c.byref(n),data,len(data)) != 1
                    or n.value != len(data)
                    or lib.EVP_EncryptFinal_ex(ctx,c.byref(out,n.value),c.byref(tail)) != 1
                    or tail.value):
                raise TransportError()
            return out.raw[:n.value]
        finally:
            lib.EVP_CIPHER_CTX_free(ctx)
    except (OSError,AttributeError,c.ArgumentError):
        raise TransportError() from None


class Connection:
    def __init__(self,sock,deadline):
        self.sock,self.deadline = sock,deadline

    def budget(self):
        remaining = self.deadline-time.monotonic()
        if remaining <= 0:
            raise TimeoutError()
        self.sock.settimeout(remaining)

    def read(self,size):
        data = bytearray()
        while len(data)<size:
            self.budget()
            chunk = self.sock.recv(size-len(data))
            if not chunk:
                raise EOFError()
            data.extend(chunk)
        return bytes(data)

    def send(self,data):
        self.budget()
        self.sock.sendall(data)

    def record(self,kind):
        header = self.read(5)
        size, = struct.unpack('!H',header[3:])
        if header[:3] != bytes([kind,3,3]) or not 0 < size <= 16640:
            raise ValueError()
        return header+self.read(size)


def handshake(conn,domain,secret):
    out = ssl.MemoryBIO()
    client = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT).wrap_bio(ssl.MemoryBIO(),out,server_hostname=domain)
    try:
        client.do_handshake()
    except ssl.SSLWantReadError:
        pass
    hello = bytearray(out.read())
    if len(hello)<43 or hello[0]!=22 or hello[5]!=1:
        raise TransportError()
    hello[11:43] = bytes(32)
    digest = bytearray(hmac.digest(secret,hello,'sha256'))
    digest[28:] = bytes(a^b for a,b in zip(digest[28:],struct.pack('<I',int(time.time()))))
    hello[11:43] = digest
    conn.send(hello)
    # Match the desktop client's three-record boundary, independent of recv fragmentation.
    first = conn.record(22)
    if len(first)<43 or first[5]!=2 or conn.record(20)!=b'\x14\x03\x03\x00\x01\x01':
        raise ValueError()
    flight = first[:11]+bytes(32)+first[43:]+b'\x14\x03\x03\x00\x01\x01'+conn.record(23)
    if not hmac.compare_digest(first[11:43],hmac.digest(secret,digest+flight,'sha256')):
        raise ValueError()


def record(data):
    return struct.pack('!BBBH',23,3,3,len(data))+data


def check_reply(frame,nonce):
    if len(frame)<72 or frame[:8] != bytes(8):
        raise ValueError()
    size, = struct.unpack_from('<I',frame,16)
    body = frame[20:20+size]
    if (size%4 or len(body)!=size or len(frame)-20-size>15
            or body[:4]!=struct.pack('<I',0x05162463)
            or not hmac.compare_digest(body[4:20],nonce)):
        raise ValueError()
    # Validate the TL envelope without inspecting pq or constructing an authorization key.
    if len(body)<37 or not 1<=body[36]<=16:
        raise ValueError()
    pos = (37+body[36]+3)&~3
    if pos+8>size:
        raise ValueError()
    vector,count = struct.unpack_from('<II',body,pos)
    if vector!=0x1cb5c415 or not 1<=count<=64 or pos+8+8*count!=size:
        raise ValueError()


def round_trip(conn,secret,dc):
    raw = bytearray(os.urandom(64))
    raw[0],raw[4:8],raw[56:62] = 0xaa,b'\x01\x02\x03\x04',b'\xdd'*4+struct.pack('<h',dc)
    material = bytes(raw[8:56])
    nonce = os.urandom(16)
    msg_id = int(time.time()*2**32)&~3
    body = struct.pack('<QQII',0,msg_id,20,0xbe7e8ef1)+nonce
    wire = ctr(material,secret,bytes(raw)+struct.pack('<I',len(body))+body)
    conn.send(b'\x14\x03\x03\x00\x01\x01'+record(raw[:56]+wire[56:64])+record(wire[64:]))
    # The first reply is small. Bound records, total ciphertext and wall time independently.
    encrypted = b''
    for _ in range(16):
        encrypted += conn.record(23)[5:]
        if len(encrypted)>32768:
            raise ValueError()
        if len(encrypted)<4:
            continue
        clear = ctr(material[::-1],secret,encrypted)
        length, = struct.unpack_from('<I',clear)
        if not 72<=length<=4096:
            raise ValueError()
        if len(clear)>=length+4:
            check_reply(clear[4:4+length],nonce)
            return
    raise ValueError()


def probe(task,deadline=None):
    line,domain,secret,dc = task
    start = time.monotonic()
    phase = 'connect'
    row = dict(line=line,dc=dc)
    try:
        with socket.socket(socket.AF_INET,socket.SOCK_STREAM) as sock:
            sock.setsockopt(socket.IPPROTO_TCP,socket.TCP_NODELAY,1)
            conn = Connection(sock,min(start+8,deadline) if deadline is not None else start+8)
            conn.budget()
            sock.connect(('127.0.0.1',443))
            phase = 'handshake'
            handshake(conn,domain,secret)
            row['hello_ms'] = round((time.monotonic()-start)*1000)
            phase = 'reply'
            round_trip(conn,secret,dc)
            phase = 'ok'
    except TimeoutError:
        phase += '_timeout'
    except TransportError:
        phase = 'local'
    except (ValueError,EOFError,OSError,struct.error):
        pass
    return dict(row,stage=phase,ms=round((time.monotonic()-start)*1000))


def run(source):
    tasks = []
    lines = source.read(1024).splitlines()
    if len(lines) not in (1,2):
        raise ValueError()
    for line,pair in zip('AB',lines):
        domain,secret = pair.split()
        if not re.fullmatch('[a-z0-9.-]{1,253}',domain) or not re.fullmatch('[0-9a-f]{32}',secret):
            raise ValueError()
        tasks.extend((line,domain,bytes.fromhex(secret),dc) for dc in (1,2,5))
    deadline = time.monotonic()+10
    with ThreadPoolExecutor(max_workers=6) as pool:
        rows = list(pool.map(probe,tasks))
        retry = [i for i,r in enumerate(rows) if r['stage'] not in ('ok','local')]
        if retry and deadline-time.monotonic()>1:
            time.sleep(.2)
            second = pool.map(lambda i:probe(tasks[i],deadline),retry)
            for i,row in zip(retry,second):
                rows[i] = dict(row,retried=True)
        return rows


if __name__=='__main__':
    try:
        with os.fdopen(3,encoding='ascii') as source:
            print(json.dumps(run(source)))
    except Exception:
        sys.exit('无法执行本机业务检查，请核对配置和 OpenSSL。')
TDH_PROBE_PY
  ) || die "业务检查未完成，请确认本机配置和 OpenSSL。"
  quality_runtime probe <<<"$result"
}

quality_unit() {
  if [[ $1 == service ]]; then
    cat <<EOF
# Telemt Dual-Hop local quality v1
[Unit]
Description=Telemt local aggregate sample
ConditionPathExists=$TDH_STATE
[Service]
Type=oneshot
ExecCondition=/usr/bin/grep -Fxq INSTALL_PHASE=ready $TDH_STATE
ExecCondition=/usr/bin/grep -Fxq "# TDH_QUALITY=1" $TDH_MANAGER
ExecStart=$TDH_MANAGER --quality-tick
TimeoutStartSec=20s
Nice=10
UMask=0077
NoNewPrivileges=yes
PrivateTmp=yes
ProtectSystem=strict
ProtectHome=yes
ReadWritePaths=$TDH_BASE/quality
MemoryMax=96M
TasksMax=16
EOF
  else
    cat <<'EOF'
# Telemt Dual-Hop local quality v1
[Unit]
Description=Telemt local quality timer
[Timer]
OnCalendar=*-*-* *:*:00
AccuracySec=3s
[Install]
WantedBy=timers.target
EOF
  fi
}

quality_installed() {
  [[ -e /etc/systemd/system/telemt-quality.timer || -e /etc/systemd/system/telemt-quality.service ]]
}

quality_last_check() {
  if [[ -f $TDH_BASE/quality/window.json && ( $TDH_ROLE == entry || $TDH_ROLE == direct ) ]]; then
    quality_runtime last || warn "上次业务检查记录无法核实。"
  fi
}

quality_timer() {
  local action=$1 suffix path dir=/etc/systemd/system
  for suffix in service timer; do
    path="$dir/telemt-quality.$suffix"
    if [[ -e $path || -L $path ]]; then
      if ! trusted_local_file "$path" || ! cmp -s "$path" <(quality_unit "$suffix"); then
        die "同名质量采样单元不属于当前模板，已保留，请人工核对。"
      fi
    fi
    if [[ -e /run/systemd/system/telemt-quality.$suffix || -e /usr/lib/systemd/system/telemt-quality.$suffix ||
          -e $path.d || -e /run/systemd/system/telemt-quality.$suffix.d ]]; then
      die "检测到同名服务或外部覆盖配置，已保留。"
    fi
  done
  if [[ $action == off ]]; then
    if ! quality_installed; then
      info "未开启定时采样。"
      return 0
    fi
    if [[ -f $dir/telemt-quality.timer ]]; then systemctl disable --now telemt-quality.timer; fi
    if [[ -f $dir/telemt-quality.service ]]; then systemctl stop telemt-quality.service; fi
    rm -f -- "$dir/telemt-quality."{timer,service}
    systemctl daemon-reload
    ok "已停止定时采样，保留本机近期记录。"
    return 0
  fi
  if [[ ! -e $TDH_BASE/quality ]]; then mkdir -m 0700 -- "$TDH_BASE/quality"; fi
  trusted_local_directory "$TDH_BASE/quality" && [[ $(stat -c %a "$TDH_BASE/quality") == 700 ]] ||
    die "质量记录目录权限异常。"
  for suffix in service timer; do
    quality_unit "$suffix" | write_private_file "$dir/telemt-quality.$suffix" 0644
  done
  systemctl daemon-reload
  if ! systemctl enable --now telemt-quality.timer || ! systemctl is-active --quiet telemt-quality.timer; then
    die "定时器未启动，请检查 telemt-quality.timer，修复后重试 a quality on 或用 a quality off 撤销。"
  fi
  ok "已开启每分钟 3 秒本机采样。不主动连接 Telegram，不发送通知。"
}

quality_command() {
  local action=${1:-show}
  case $action in
    show)
      if quality_installed; then
        if systemctl is-active --quiet telemt-quality.timer; then
          printf '  本机定时采样    已开启\n'
        else
          printf '  本机定时采样    未运行，请检查 telemt-quality.timer\n'
        fi
      else
        printf '  本机定时采样    未开启（a quality on）\n'
      fi
      quality_runtime show ;;
    sample|tick) performance_report 3 brief | quality_runtime "$action" ;;
    on|off) quality_timer "$action" ;;
    *) die "用法：a quality [sample|on|off]" ;;
  esac
}

panel_quality_view() {
  quality_command show
  printf '\n'
  if quality_installed && systemctl is-active --quiet telemt-quality.timer 2>/dev/null; then
    if confirm_yn '是否关闭每分钟定时采样（保留现有记录）？' n; then
      quality_timer off
    fi
  else
    if confirm_yn '是否开启每分钟 3 秒本机定时采样（不连 Telegram）？' n; then
      quality_timer on
    fi
  fi
}

speed_panel() {
  if [[ $TDH_ROLE == direct || $TDH_ROLE == entry ]]; then panel_bbr_status; fi
  printf '\n'
  printf '正在采样，请稍候…\n'
  speed_report
}

performance_report() {
  local seconds=${1:-5}
  [[ $seconds =~ ^([2-9]|[12][0-9]|30)$ ]] || die "采样时长必须为 2-30 秒。"
  command -v python3 >/dev/null || die "缺少 python3；只读诊断不会自动安装软件。"
  command -v timeout >/dev/null || die "缺少 timeout。"
  local -x TDH_VERIFIED_CORE_VERSION="" TDH_SAMPLE_MODE=${2:-full}
  if [[ $TDH_SAMPLE_MODE != brief ]]; then
    TDH_VERIFIED_CORE_VERSION=$(telemt_binary_is_expected --print-version 2>/dev/null) || TDH_VERIFIED_CORE_VERSION=""
  fi
  timeout 55 python3 -I - "$seconds" "$TDH_STATE" <<'PY'
import csv
import datetime
import http.client
import io
import json
import os
import pathlib
import re
import signal
import socket
import statistics
import subprocess
import sys
import time

DEADLINE = time.monotonic() + 50

def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read(1048576)
    except OSError:
        return ""

def command(*args):
    # Bound time AND output, and never emit command errors or raw output.
    try:
        remaining = DEADLINE - time.monotonic()
        if remaining < .05:
            return ""
        with subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, start_new_session=True) as p:
            import threading
            def stop():
                try:
                    os.killpg(p.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
            timer = threading.Timer(min(2, remaining), stop)
            timer.start()
            try:
                data = p.stdout.read(1048576)
                if len(data) == 1048576:
                    stop()
                p.wait(timeout=1)
                return data.decode("utf-8", "replace") if p.returncode == 0 else ""
            finally:
                timer.cancel()
                if p.poll() is None:
                    stop()
                    p.wait()
    except (OSError, subprocess.SubprocessError):
        return ""

def integer(value):
    return int(value) if re.fullmatch(r"\d+", str(value)) else None

def telemt_version(value):
    value = value.strip()
    match = re.fullmatch(r"telemt ([0-9]+\.[0-9]+\.[0-9]+(?:[-+][a-zA-Z0-9.+-]{1,48})?)", value)
    return match[1] if match else None

def numeric_fields(text, names):
    return {k: int(v) for k, v in re.findall(r"^([A-Za-z_]+):?\s+(\d+)", text, re.M) if k in names}

def counters():
    result = {}
    allowed = {"RetransSegs", "OutSegs", "InSegs", "ListenOverflows", "ListenDrops",
               "TCPSynRetrans", "TCPTimeouts", "TCPLostRetransmit", "TCPMemoryPressures", "TCPBacklogDrop",
               "TCPRcvQDrop", "IpFragFails", "FragFails", "FragCreates", "ReasmFails",
               "InErrors", "RcvbufErrors", "SndbufErrors"}
    for path in ("/proc/net/snmp", "/proc/net/netstat"):
        lines = read(path).splitlines()
        for header, values in zip(lines[::2], lines[1::2]):
            prefix = header.split()[0].rstrip(":")
            for name, value in zip(header.split()[1:], values.split()[1:]):
                if name in allowed and integer(value) is not None:
                    result[prefix + "." + name] = int(value)
    result.update({"Vm." + k: v for k, v in numeric_fields(read("/proc/vmstat"),
                   {"oom_kill", "pgmajfault", "pswpin", "pswpout"}).items()})
    return result

def cpu():
    return {row[0]: list(map(int, row[1:9])) for line in read("/proc/stat").splitlines()
            if (row := line.split()) and re.fullmatch(r"cpu\d*", row[0])}

def cpu_usage(before, after):
    delta = [b - a for a, b in zip(before, after)]
    total = sum(delta)
    if len(delta) < 8 or total <= 0 or any(v < 0 for v in delta):
        return {"busy_percent": None, "steal_percent": None}
    return {"busy_percent": round(100 * (total - delta[3] - delta[4] - delta[7]) / total, 2),
            "steal_percent": round(100 * delta[7] / total, 2)}

def cpu_control(path):
    if not path or not re.fullmatch(r"/[A-Za-z0-9_.@/-]+", path) or ".." in path.split("/"):
        return None
    root = pathlib.Path("/sys/fs/cgroup" + path)
    quota = read(root / "cpu.max").split()
    usage = numeric_fields(read(root / "cpu.stat"), {"nr_periods", "nr_throttled", "throttled_usec"})
    if len(quota) != 2 or not integer(quota[1]) or (quota[0] != "max" and not integer(quota[0])):
        return None
    return {"quota_usec": integer(quota[0]), "period_usec": int(quota[1]),
            "unlimited": quota[0] == "max", **usage}

def pressure_totals():
    result = {}
    for resource in ("cpu", "memory", "io"):
        for kind, total in re.findall(r"^(some|full) [^\r\n]*\btotal=(\d+)$",
                                      read("/proc/pressure/" + resource), re.M):
            result[f"{resource}.{kind}"] = int(total)
    return result

def processes():
    result = {}
    for name in ("haproxy", "telemt", "health-agent"):
        unit_name = "direct" if name == "telemt" and role == "direct" else name
        unit = f"telemt-dual-hop-{unit_name}.service"
        props = dict(line.split("=", 1) for line in command("systemctl", "show", unit,
                     "--property=MainPID,ControlGroup,LimitNOFILE,MemoryCurrent,TasksCurrent").splitlines() if "=" in line)
        pid = integer(props.get("MainPID", ""))
        pids = {pid} if pid else set()
        group = props.get("ControlGroup", "")
        if group.startswith("/") and ".." not in group:
            pids.update(int(x) for x in read("/sys/fs/cgroup" + group + "/cgroup.procs").split() if x.isdigit())
        # Include HAProxy workers on cgroup v1 as well as v2.
        for parent in list(pids):
            pids.update(int(x) for x in read(f"/proc/{parent}/task/{parent}/children").split() if x.isdigit())
        ticks = rss = fds = 0
        for member in pids:
            fields = read(f"/proc/{member}/stat").rsplit(")", 1)[-1].split()
            if len(fields) >= 22:
                ticks += int(fields[11]) + int(fields[12])
                rss += int(fields[21]) * os.sysconf("SC_PAGE_SIZE")
            try:
                fds += len(os.listdir(f"/proc/{member}/fd"))
            except OSError:
                pass
        result[name] = {"running": bool(pid), "ticks": ticks, "rss_bytes": rss, "fds": fds,
                        "fd_limit": integer(props.get("LimitNOFILE", "")),
                        "tasks": integer(props.get("TasksCurrent", "")), "identity": sorted(pids),
                        "cpu_control": cpu_control(group), "at": time.monotonic()}
    return result

def qdisc_snapshot():
    try:
        queues = json.loads(command("tc", "-j", "-s", "qdisc", "show"))
    except ValueError:
        return None
    if not isinstance(queues, list):
        return None
    devices = {}
    for queue in queues:
        if not isinstance(queue, dict):
            continue
        device, kind = queue.get("dev"), queue.get("kind")
        if (not isinstance(device, str) or not isinstance(kind, str)
                or not re.fullmatch(r"[a-z0-9_]+", kind)):
            continue
        identity = (kind, str(queue.get("handle", "")), str(queue.get("parent", "")), queue.get("root") is True)
        metrics = {key: queue[key] for key in ("bytes", "packets", "drops", "overlimits", "requeues", "backlog", "qlen")
                   if type(queue.get(key)) is int and queue[key] >= 0}
        devices.setdefault(device, []).append((identity, metrics))
    return devices

def qdisc_report(before, after):
    if after is None:
        return None
    previous = dict(before or ())
    comparable = (before is not None and len(previous) == len(before) == len(after)
                  and previous.keys() == {identity for identity, _ in after})
    result = []
    for identity, metrics in after:
        counters = {key: value for key, value in metrics.items() if key not in ("backlog", "qlen")}
        delta = counter_deltas(previous[identity] if comparable else {}, counters)
        result.append({"kind": identity[0], **metrics, **{key + "_delta": value for key, value in delta.items()}})
    return result

def interfaces(details=False, only=None):
    result = {}
    queues = qdisc_snapshot() if only is None else None
    for path in sorted(pathlib.Path("/sys/class/net").glob("*")):
        if path.name == "lo":
            continue
        name = path.name
        if only is not None and name != only:
            continue
        if not re.fullmatch(r"[A-Za-z0-9_.:-]{1,15}", name):
            continue
        alias = name if name in ("tdh1", "tdh2", "tdh-b1", "tdh-b2") else f"nic{len(result)}"
        row = {"mtu": integer(read(path / "mtu").strip()),
               "_device": (name, integer(read(path / "ifindex").strip())),
               "qdisc": queues.get(name, []) if queues is not None else None}
        for field in ("rx_bytes", "tx_bytes", "rx_dropped", "tx_dropped", "rx_errors", "tx_errors"):
            row[field] = integer(read(path / "statistics" / field).strip())
        row["_at"] = time.monotonic()
        if details:
            features = command("ethtool", "-k", name)
            row["offload"] = {k: v == "on" for k, v in re.findall(
                r"^(generic-receive-offload|generic-segmentation-offload|tcp-segmentation-offload|tx-udp-segmentation|rx-udp-gro-forwarding): (on|off)", features, re.M)} or None
        result[alias] = row
    return result

def sockets(sample=None):
    groups = {}
    numeric = {
        "rtt_ms": r"\brtt:([\d.]+)", "cwnd_segments": r"\bcwnd:(\d+)",
        "recv_buffer_limit_bytes": r"\brb(\d+)", "send_buffer_limit_bytes": r"\btb(\d+)",
        "snd_wnd_bytes": r"\bsnd_wnd:(\d+)", "rcv_space_bytes": r"\brcv_space:(\d+)",
        "rwnd_limited_ms": r"\brwnd_limited:(\d+)ms", "sndbuf_limited_ms": r"\bsndbuf_limited:(\d+)ms",
    }
    # Address and process information stay in memory; only aggregates leave.
    options = "-Htinmpe" if sample is not None else "-Htinmp"
    text = command("ss", options, "state", "established",
                   "( sport = :443 or dport = :443 or sport = :24431 or dport = :24431 )")
    current = key = None
    for line in text.splitlines():
        if line and not line[0].isspace():
            fields = line.split()
            current = key = None
            if len(fields) < 4:
                continue
            local, remote = fields[2:4]
            if role == "direct":
                if '"telemt"' in line and local.endswith(":443"):
                    current = "user-direct"
                elif '"telemt"' in line and remote.endswith(":443"):
                    current = "direct-upstream"
            elif remote in ("10.77.1.2:24431", "10.77.2.2:24431"):
                if role == "entry" and sample is not None:
                    if '"haproxy"' in line:
                        current = "entry-backend-1" if remote == "10.77.1.2:24431" else "entry-backend-2"
                else:
                    current = "entry-backend"
            elif local.startswith(("10.77.1.2:24431", "10.77.2.2:24431")):
                current = "backend-entry"
            elif local.endswith(":443") and '"haproxy"' in line:
                current = "user-entry"
            elif '"telemt"' in line and remote.endswith(":443"):
                current = "backend-upstream"
            if current:
                row = groups.setdefault(current, {"count": 0, "recv_q_bytes": 0, "send_q_bytes": 0,
                                                   "bbr": 0, "bbr_v3_observed": 0,
                                                   **{field: [] for field in numeric}})
                row["count"] += 1
                row["recv_q_bytes"] += integer(fields[0]) or 0
                row["send_q_bytes"] += integer(fields[1]) or 0
                if sample is not None:
                    cookie = re.search(r"\bsk:([0-9a-fA-F]{1,16})(?=\s|$)", line)
                    if cookie and int(cookie[1], 16):
                        key = (current, cookie[1].lower())
        elif current:
            row = groups[current]
            if key is not None:
                values = {field: int(value) for field, value in re.findall(
                    r"\b(bytes_acked|bytes_received):(\d{1,20})(?=\s|$)", line)}
                retrans = re.search(r"\bretrans:\d{1,20}/(\d{1,20})(?=\s|$)", line)
                if retrans:
                    values["retrans"] = int(retrans[1])
                if values:
                    sample[key] = values
            row["bbr"] += int(bool(re.search(r"\bbbr\b", line)))
            # Stock ss shows basic BBR fields for both v1 and v3.
            # Only the version field from the BBR diagnostic struct proves v3.
            row["bbr_v3_observed"] += int(bool(re.search(r"\bbbr:\([^)]*\bversion:3(?=,|\))", line)))
            for field, pattern in numeric.items():
                match = re.search(pattern, line)
                if match:
                    try:
                        value = float(match[1])
                    except ValueError:
                        continue
                    if 0 <= value < float("inf"):
                        row[field].append(value)
    for row in groups.values():
        for field in numeric:
            values = sorted(row.pop(field))
            row[field + "_median"] = statistics.median(values) if values else None
            row[field + "_p95"] = values[max(0, (95 * len(values) + 99) // 100 - 1)] if values else None
            row[field + "_min"] = values[0] if values else None
            row[field + "_max"] = values[-1] if values else None
    return groups

def socket_rates(before, after, elapsed):
    if elapsed <= 0:
        return {}
    result = {}
    for key, latest in after.items():
        if key not in before:
            continue
        previous = before[key]
        group = result.setdefault(key[0], {})
        for source, target in (("bytes_acked","tx_bytes"),("bytes_received","rx_bytes"),("retrans","retrans")):
            # ss omits zero counters. A missing end counter after a positive
            # start is treated as unavailable. Closed or new sockets are excluded.
            first = previous.get(source,0)
            if (last := latest.get(source,0)) >= first:
                group[target] = group.get(target,0) + last-first
    return {label: {field:(value if field=="retrans" else round(value / elapsed / 1e6,3))
                    for field,value in group.items()}
            for label,group in result.items() if any(group.values())}

def counter_deltas(before, after):
    return {key: value - before[key] if key in before and value >= before[key] else None
            for key, value in after.items()}

def haproxy():
    try:
        with socket.socket(socket.AF_UNIX) as s:
            s.settimeout(2)
            s.connect("/run/telemt-dual-hop/haproxy.sock")
            s.sendall(b"show stat\n")
            data = bytearray()
            while len(data) < 262144:
                block = s.recv(8192)
                if not block:
                    break
                data.extend(block)
        rows = csv.DictReader(io.StringIO(data.decode().lstrip("# ")))
        return [{k: r[k] for k in ("pxname", "svname", "status") if k in r} |
                {k: integer(r.get(k, "")) for k in ("qcur", "qmax", "scur", "smax", "slim", "bin", "bout",
                 "econ", "eresp", "wretr", "wredis", "chkfail", "chkdown", "downtime", "qtime", "ctime", "rtime", "ttime")}
                for r in rows if r.get("pxname") in ("mtp_tls", "telemt_a", "telemt_a_spillover", "telemt_b", "telemt_health", "tls_fallback_unknown")
                and r.get("svname") in ("FRONTEND", "BACKEND", "vps1", "vps2", "apple_unknown", "apple_a", "apple_b")
                and re.fullmatch(r"[A-Z0-9 /()+_-]{1,40}|DOWN \(agent\)", r.get("status", ""))]
    except (OSError, ValueError, UnicodeError):
        return None

def telemt():
    # Use the protected token file, never argv/environment or user/config APIs.
    token = read(pathlib.Path(sys.argv[2]).parent / "telemt/api.token").strip()
    if not re.fullmatch(r"[0-9a-f]{64}", token) or DEADLINE - time.monotonic() < 3:
        return None
    connection = http.client.HTTPConnection("127.0.0.1", 19091, timeout=2)
    try:
        connection.request("GET", "/v1/stats/zero/all", headers={"Authorization": "Bearer " + token})
        response = connection.getresponse()
        if response.status != 200:
            return None
        data = json.loads(response.read(262144)).get("data", {})
        allowed = {"core": ("connections_total", "connections_bad_total", "handshake_timeouts_total",
                            "accept_permit_timeout_total", "conntrack_pressure_active"),
                   "upstream": ("connect_attempt_total", "connect_success_total", "connect_fail_total",
                                "connect_failfast_hard_error_total", "connect_duration_success_bucket_le_100ms",
                                "connect_duration_success_bucket_101_500ms", "connect_duration_success_bucket_501_1000ms",
                                "connect_duration_success_bucket_gt_1000ms")}
        return {group: {key: data[group][key] for key in keys
                        if key in data.get(group, {}) and isinstance(data[group][key], (int, bool))}
                for group, keys in allowed.items()}
    except (OSError, ValueError, TypeError, AttributeError, http.client.HTTPException):
        return None
    finally:
        connection.close()

seconds = int(sys.argv[1])
role_match = re.search(r"^TDH_ROLE=(entry|backend1|backend2|direct)$", read(sys.argv[2]), re.M)
role = role_match[1] if role_match else "unknown"
def route_device():
    # A kernel route lookup sends no probe packets.
    match = re.search(r"\bdev\s+([A-Za-z0-9_.:-]{1,15})(?=\s|$)", command("ip","-4","route","get","1.1.1.1"))
    return match[1] if match else None

brief = os.environ.get('TDH_SAMPLE_MODE') == 'brief'
if brief:
    os.nice(8)
route0 = route_device()
only = (route0 or '') if brief else None
start = time.monotonic()
c0, p0, i0, n0, pressure0 = cpu(), {} if brief else processes(), interfaces(only=only), counters(), pressure_totals()
tcp0, tcp1 = {}, {}
if brief:
    sockets(tcp0)
    socket_start = time.monotonic()
time.sleep(seconds)
if brief:
    links = sockets(tcp1)
    socket_elapsed = time.monotonic() - socket_start
c1, p1, i1, n1, pressure1 = cpu(), {} if brief else processes(), interfaces(not brief, only), counters(), pressure_totals()
elapsed = time.monotonic() - start
for name, row in p1.items():
    previous = p0.get(name, {})
    ticks = row.pop("ticks")
    same_process = row.pop("identity") == previous.get("identity")
    duration = row.pop("at") - previous.get("at", start)
    row["sample_seconds"] = round(duration, 3)
    row["cpu_percent_one_core"] = round(100 * (ticks - previous["ticks"]) / os.sysconf("SC_CLK_TCK") / duration, 2) if same_process else None
    if control := row["cpu_control"]:
        prior = (previous.get("cpu_control") or {}) if same_process else {}
        values = {key: control.pop(key) for key in ("nr_periods", "nr_throttled", "throttled_usec") if key in control}
        control.update({key + "_delta": value for key, value in counter_deltas(prior, values).items()})
prior_interfaces = {row["_device"]: row for row in i0.values() if row["_device"][1] is not None}
route1 = route_device()
rates = {}
for row in i1.values():
    device = row.pop("_device")
    prior = prior_interfaces.get(device, {})
    stamp = row.pop("_at")
    period = stamp - prior.get("_at",stamp)
    row["qdisc"] = qdisc_report(prior.get("qdisc"), row["qdisc"])
    for field in ("rx_bytes", "tx_bytes", "rx_dropped", "tx_dropped", "rx_errors", "tx_errors"):
        old, new = prior.get(field), row[field]
        row[field + "_delta"] = new - old if old is not None and new is not None and new >= old else None
        if device[0] == route0 == route1 and period > 0 and field in ("rx_bytes","tx_bytes"):
            delta = row[field + "_delta"]
            if delta is not None:
                rates[field] = round(delta / period / 1e6, 3)
def host_health():
    cpuinfo = read("/proc/cpuinfo")
    aes_ni = bool(re.search(r"(?m)^(?:flags|Features)\s*:.*\baes\b", cpuinfo)) if cpuinfo else None
    ct_count = integer(read("/proc/sys/net/netfilter/nf_conntrack_count").strip())
    ct_max = integer(read("/proc/sys/net/netfilter/nf_conntrack_max").strip())
    ct_pct = round(100 * ct_count / ct_max, 1) if (ct_count is not None and ct_max) else None
    pmtu = integer(read("/proc/sys/net/ipv4/tcp_mtu_probing").strip())
    cc_raw = read("/proc/sys/net/ipv4/tcp_congestion_control").strip()
    cc = cc_raw if re.fullmatch(r"[a-z0-9_]+", cc_raw) else None
    mem = numeric_fields(read("/proc/meminfo"), {"MemAvailable"})
    mem_avail = mem["MemAvailable"] // 1024 if "MemAvailable" in mem else None
    return {"aes_ni": aes_ni, "conntrack_pct": ct_pct, "pmtu_probing": pmtu, "tcp_cc": cc, "mem_avail_mb": mem_avail}

cpu_load = {name: cpu_usage(c0.get(name, values), values) for name, values in c1.items()}
health = host_health()
if brief:
    peak_core = max((stats["busy_percent"] for name,stats in cpu_load.items()
                     if name!="cpu" and stats["busy_percent"] is not None),default=None)
    print(json.dumps(dict(role=role, egress_MBps=rates, tcp=links, cpu=cpu_load.get('cpu',{}),
                          hottest_cpu_percent=peak_core, host_health=health,
                          tcp_MBps=socket_rates(tcp0,tcp1,socket_elapsed),
                          system_counters_delta=counter_deltas(n0,n1))))
    sys.exit(0)
sysctls = {}
for key in ("net.core.default_qdisc", "net.ipv4.tcp_congestion_control", "net.ipv4.tcp_available_congestion_control",
            "net.ipv4.tcp_rmem", "net.ipv4.tcp_wmem", "net.core.rmem_max", "net.core.wmem_max",
            "net.ipv4.tcp_mtu_probing", "net.core.somaxconn", "net.ipv4.tcp_max_syn_backlog"):
    value = read("/proc/sys/" + key.replace(".", "/")).strip()
    sysctls[key] = value if re.fullmatch(r"[a-z0-9_ \t]+", value) else None
wg = {}
for name in ("tdh1", "tdh2", "tdh-b1", "tdh-b2"):
    if pathlib.Path("/sys/class/net", name).exists():
        timestamps = [int(v) for v in re.findall(r"\t(\d+)\n", command("wg", "show", name, "latest-handshakes"))]
        wg[name] = {"handshake_age_seconds": int(time.time()) - max(timestamps) if timestamps and max(timestamps) else None}
versions = {"telemt": telemt_version(os.environ.get("TDH_VERIFIED_CORE_VERSION", ""))}
stats = None
if versions["telemt"] and role in ("backend1", "backend2", "direct"):
    unit = "direct" if role == "direct" else "telemt"
    pid = integer(command("systemctl", "show", f"telemt-dual-hop-{unit}.service", "--property=MainPID", "--value").strip())
    listeners = command("ss", "-H", "-ltnp", "sport = :19091").splitlines()
    try:
        expected = pid and os.path.samefile(f"/proc/{pid}/exe","/usr/local/lib/telemt-dual-hop/telemt")
    except OSError:
        expected = False
    if expected and len(listeners) == 1 and listeners[0].split()[3:4] == ["127.0.0.1:19091"] and f"pid={pid}," in listeners[0]:
        stats = telemt()
haproxy_version = re.search(r"HAProxy version ([0-9][a-zA-Z0-9.+_-]*)", command("haproxy", "-v"))
versions["haproxy"] = haproxy_version[1] if haproxy_version else None
report = {"说明": "只读本机采样；null 表示不可用。TCP RTT 为当前连接分布。bbr_v3_observed 为明确报告 v3 的连接数，0 不能判定版本。",
          "schema": 1, "role": role, "kernel": os.uname().release, "sample_seconds": round(elapsed, 3),
          "egress_MBps": rates,
          "timestamp_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(), "versions": versions,
          "memory_kib": numeric_fields(read("/proc/meminfo"), {"MemTotal", "MemAvailable", "SwapFree", "SwapTotal"}),
          "cpu": cpu_load, "services": p1, "interfaces": i1, "tcp": sockets(), "wireguard": wg,
          "system_counters_delta": counter_deltas(n0, n1), "pressure_stall_usec_delta": counter_deltas(pressure0, pressure1),
          "vm_counters_total": {k: v for k, v in n1.items() if k.startswith("Vm.")},
          "sysctl": sysctls, "haproxy": haproxy(), "telemt": stats, "direct_buffer_pressure": None,
          "host_health": health}
print(json.dumps(report, ensure_ascii=False, indent=2))
PY
}

remove_ufw_rules() {
  # UFW retains its rule files while disabled. Match comments on current rules.
  command -v ufw >/dev/null 2>&1 || return 0
  if [[ $TDH_ROLE == direct ]]; then
    [[ $UFW_ADDED_A == 1 ]] || return 0
    local rules comment
    rules=$(LC_ALL=C LANGUAGE=C ufw show added) || return 1
    for comment in 'telemt-dual-hop direct' 'telemt-dual-hop A'; do
      if grep -Fxq "ufw allow $PORT_A/tcp comment '$comment'" <<<"$rules"; then
        ufw --force delete allow from 0.0.0.0/0 to any port "$PORT_A" proto tcp comment "$comment" >/dev/null || return 1
      fi
    done
  elif [[ $TDH_ROLE == entry ]]; then
    if [[ $UFW_ADDED_A == 1 ]]; then
      local existing
      existing=$(LC_ALL=C LANGUAGE=C ufw show added) || return 1
      if grep -Fxq "ufw allow $PORT_A/tcp comment 'telemt-dual-hop A'" <<<"$existing"; then
        ufw --force delete allow from 0.0.0.0/0 to any port "$PORT_A" proto tcp comment 'telemt-dual-hop A' >/dev/null || return 1
      fi
    fi
    local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
    local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
    if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
    if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
      local dp=${STEALTH_DECOY_PORT:-8443}
      ufw --force delete allow in on tdh1 from 10.77.1.2 to 10.77.1.1 port "$dp" proto tcp comment 'telemt-dual-hop decoy' >/dev/null 2>&1 || true
      ufw --force delete allow in on tdh2 from 10.77.2.2 to 10.77.2.1 port "$dp" proto tcp comment 'telemt-dual-hop decoy' >/dev/null 2>&1 || true
    fi
  else
    if [[ $UFW_ADDED_WG == 1 ]]; then
      ufw --force delete allow from "$ENTRY_PUBLIC_IP" to any port "$BACKEND_WG_PORT" proto udp comment 'telemt-dual-hop WG' >/dev/null 2>&1 || true
    fi
    if [[ $UFW_ADDED_P24431 == 1 ]]; then ufw --force delete allow in on "$WG_INTERFACE" from "$ENTRY_WG_IP" to "$LOCAL_WG_IP" port "$TDH_TELEMT_PORT" proto tcp comment 'telemt-dual-hop private' >/dev/null 2>&1 || true; fi
    if [[ $UFW_ADDED_P24432 == 1 ]]; then ufw --force delete allow in on "$WG_INTERFACE" from "$ENTRY_WG_IP" to "$LOCAL_WG_IP" port 24432 proto tcp >/dev/null 2>&1 || true; fi
    if [[ $UFW_ADDED_P19101 == 1 ]]; then ufw --force delete allow in on "$WG_INTERFACE" from "$ENTRY_WG_IP" to "$LOCAL_WG_IP" port "$TDH_AGENT_PORT" proto tcp comment 'telemt-dual-hop private' >/dev/null 2>&1 || true; fi
    if [[ $UFW_ADDED_P19102 == 1 ]]; then ufw --force delete allow in on "$WG_INTERFACE" from "$ENTRY_WG_IP" to "$LOCAL_WG_IP" port 19102 proto tcp >/dev/null 2>&1 || true; fi
  fi
}

remove_direct_service() {
  local unit="/etc/systemd/system/${TDH_DIRECT_UNIT}" active_state
  disable_direct_watch || return 1
  if [[ -e $unit ]]; then
    if ! systemctl disable --now "$TDH_DIRECT_UNIT" >/dev/null 2>&1; then
      # An installation may roll back before its unit has ever started.
      active_state=$(systemctl show --property=ActiveState --value "$TDH_DIRECT_UNIT" 2>/dev/null || true)
      if [[ $active_state != inactive && $active_state != failed ]] || \
         ! systemctl disable "$TDH_DIRECT_UNIT" >/dev/null 2>&1; then
        warn "无法停用单机 Telemt，已保留该节点的文件；请检查 systemd 后重新卸载。"
        return 1
      fi
    fi
    rm -f -- "$unit" || return 1
  fi
  safe_remove_tree "$(dirname "$TDH_BIN")" || return 1
  safe_remove_tree "$TDH_WORK_ROOT" || return 1
  remove_telemt_account
}

continue_install() {
  load_state || die "缺少已保存的安装记录。"
  require_current_state
  if ! validate_hex32 "$SECRET_A" || ! validate_public_ipv4 "$ENTRY_PUBLIC_IP"; then
    die "原身份不完整，已停止。"
  fi
  case $TDH_ROLE:$INSTALL_PHASE in
    direct:installing)
      [[ $API_TOKEN =~ ^[0-9a-f]{64}$ ]] || die "缺少原管理凭据。"
      finish_direct_install 1 ;;
    entry:installing) finish_entry_identity ;;
    entry:activating|entry:pairing) complete_entry ;;
    backend?:installing)
      if [[ -n $PENDING_PSK ]]; then
        validate_wg_key "$PENDING_PSK" || die "隧道记录不完整。"
        write_backend_wg "$WG_INTERFACE" "$LOCAL_WG_IP" "$ENTRY_WG_IP" "$ENTRY_WG_PUBLIC_KEY" "$PENDING_PSK" "$BACKEND_WG_PORT"
      fi
      [[ -s $TDH_KEY_DIR/backend.key && -s /etc/wireguard/$WG_INTERFACE.conf ]] || die "隧道文件不完整，已保留配置。"
      if [[ $TDH_ROLE == backend1 ]]; then finish_backend_install '后端 A'; else finish_backend_install '后端 B'; fi ;;
    *) die "当前安装不需要续装。" ;;
  esac
}

# Remove activation files, but keep the same executable, identity, statistics,
# tuning and credentials for an offline restore. Never move arbitrary paths.
retain_services() {
  local action=$1 unit path saved archive="$TDH_BASE/retained" item source destination index
  local -a units=() files=() tunnels=() sources=() destinations=()
  load_state || die "缺少状态。"
  require_current_state
  case $TDH_ROLE in
    direct)
      [[ ! -e /etc/systemd/system/$TDH_BBR_UNIT ]] || die "请先完成内核试启动。"
      units=("$TDH_DIRECT_UNIT") ;;
    entry)
      units=(telemt-dual-hop-haproxy.service)
      tunnels=(wg-quick@tdh1.service wg-quick@tdh2.service) ;;
    backend*)
      units=(telemt-dual-hop-health-agent.service telemt-dual-hop-telemt.service)
      tunnels=("wg-quick@$WG_INTERFACE.service") ;;
  esac
  for unit in "${units[@]}"; do files+=("/etc/systemd/system/$unit"); done
  if [[ $TDH_ROLE != entry ]]; then files+=("$TDH_BIN"); fi
  case $action:$INSTALL_PHASE in
    keep:ready|keep:keeping|restore:kept|restore:restoring) ;;
    *) die "请先完成正在进行的安装或恢复。" ;;
  esac
  if [[ -e $archive || -L $archive ]]; then
    if ! trusted_local_directory "$archive" || [[ $(stat -c '%a' -- "$archive") != 700 ]]; then
      die "保留目录权限或类型异常。"
    fi
  fi
  # Check the complete file set before changing the phase, moving any file or
  # starting a service. A valid split set can be left by an interrupted move.
  for path in "${files[@]}"; do
    saved=$archive/${path##*/}
    [[ ! -L $saved && ! -L $path ]] || die "维护路径含有符号链接。"
    trusted_local_directory "$(dirname "$path")" || die "程序目录权限或类型异常。"
    if [[ -e $saved && -e $path ]]; then die "维护位置有同名文件，已保留两份。"; fi
    source=$path
    if [[ -e $saved ]]; then source=$saved; fi
    trusted_local_file "$source" || die "无法确认 ${path##*/} 的归属或文件已缺失。"
    if [[ $action == restore && $path == "$TDH_BIN" ]]; then
      telemt_binary_is_expected --check "$source" || die "核心校验失败，未移动文件或启动服务。"
    fi
    destination=$path
    if [[ $action == keep ]]; then destination=$saved; fi
    if [[ $source != "$destination" ]]; then
      sources+=("$source")
      destinations+=("$destination")
    fi
  done
  install -d -m 0700 -o root -g root "$archive"
  case $action:$INSTALL_PHASE in
    keep:ready)
      if queue_is_configured; then die "请先停用实验队列。"; fi
      KEEP_WATCH=0 KEEP_MONITOR=0
      if systemctl is-enabled --quiet "$TDH_WATCH.timer" 2>/dev/null; then KEEP_WATCH=1; fi
      if systemctl is-enabled --quiet telemt-monitor.timer 2>/dev/null; then KEEP_MONITOR=1; fi
      INSTALL_PHASE=keeping
      save_state ;;
    keep:keeping) ;;
    restore:kept|restore:restoring) INSTALL_PHASE=restoring; save_state ;;
  esac
  if [[ $action == keep ]]; then
    if quality_installed; then systemctl stop telemt-quality.timer telemt-quality.service; fi
    if [[ $KEEP_MONITOR == 1 ]]; then monitor_command stop; fi
    if [[ $KEEP_WATCH == 1 ]]; then systemctl disable --now "$TDH_WATCH.timer"; fi
    for item in "${units[@]}" "${tunnels[@]}"; do
      [[ ! -f $archive/$item ]] || continue
      systemctl disable --now "$item" || die "未能停用 $item，保留文件，重试即可。"
    done
  fi
  for index in "${!sources[@]}"; do
    source=${sources[index]}
    destination=${destinations[index]}
    mv -nT -- "$source" "$destination" || die "无法移动 ${destination##*/}，请检查后重试。"
    [[ ! -e $source && ! -L $source ]] || die "维护位置发生变化，已保留 ${destination##*/}。"
  done
  systemctl daemon-reload
  if [[ $action == keep ]]; then
    INSTALL_PHASE=kept
    save_state
    ok "代理服务已卸下。管理员入口、原配置、程序备份和监控记录已保留。输入 a 恢复。"
    return
  fi
  systemctl enable --now "${tunnels[@]}" "${units[@]}"
  case $TDH_ROLE in
    direct) diagnose --wait-direct ;;
    backend*) recover_backend ;;
    entry)
      wait_haproxy_backends || die "入口尚未就绪。请先恢复两台后端，再重试。"
      diagnose ;;
  esac
  if [[ $KEEP_WATCH == 1 ]]; then systemctl enable --now "$TDH_WATCH.timer"; fi
  if [[ $KEEP_MONITOR == 1 ]]; then monitor_command start; fi
  if quality_installed && systemctl is-enabled --quiet telemt-quality.timer; then systemctl start telemt-quality.timer; fi
  KEEP_WATCH=0 KEEP_MONITOR=0
  INSTALL_PHASE=ready
  save_state
  ok "已恢复原配置。"
}

uninstall_all() {
  local confirm
  load_state || die "尚未安装。"
  read -r -p "输入 UNINSTALL 确认卸载本脚本创建的服务：" confirm </dev/tty || true
  [[ $confirm == UNINSTALL ]] || { warn "已取消。"; return 0; }
  panel_relock_if_interactive
  if quality_installed; then quality_timer off; fi
  if [[ -e /var/lib/telemt-monitor/settings.json ]]; then monitor_command purge; fi
  if queue_is_configured; then manage_queue disable --maintenance; fi
  if [[ $TDH_ROLE == direct || $TDH_ROLE == entry ]]; then
    if [[ -e $TDH_BBR_GUARD || -L $TDH_BBR_GUARD ||
          -e $TDH_BBR_GUARD.confirming || -L $TDH_BBR_GUARD.confirming ||
          -e /etc/systemd/system/$TDH_BBR_UNIT || -L /etc/systemd/system/$TDH_BBR_UNIT ]]; then
      if command -v grub-editenv >/dev/null 2>&1; then
        grub-editenv - unset next_entry >/dev/null 2>&1 || true
      fi
      systemctl disable "$TDH_BBR_UNIT" >/dev/null 2>&1 || true
      rm -f -- "$TDH_BBR_GUARD" "$TDH_BBR_GUARD.confirming" "/etc/systemd/system/$TDH_BBR_UNIT"
      warn "已清理待完成的 BBRv3 试启动并保留原生内核启动项。"
    fi
  fi
  if [[ $TDH_ROLE == direct ]]; then
    remove_direct_service || die "单机卸载未完成。"
    remove_ufw_rules || die "单机防火墙规则尚未确认清理，已保留状态以便重试。"
  elif [[ $TDH_ROLE == entry ]]; then
    remove_ufw_rules
    systemctl disable --now telemt-dual-hop-haproxy.service wg-quick@tdh1.service wg-quick@tdh2.service >/dev/null 2>&1 || true
    rm -f /etc/systemd/system/telemt-dual-hop-haproxy.service /etc/wireguard/tdh1.conf /etc/wireguard/tdh2.conf
    remove_wg_offload_dropin tdh1
    remove_wg_offload_dropin tdh2
  else
    remove_ufw_rules
    systemctl disable --now telemt-dual-hop-telemt.service telemt-a.service telemt-b.service \
      telemt-dual-hop-health-agent.service "wg-quick@${WG_INTERFACE}.service" >/dev/null 2>&1 || true
    rm -f /etc/systemd/system/telemt-dual-hop-telemt.service \
      /etc/systemd/system/telemt-a.service /etc/systemd/system/telemt-b.service
    rm -f /etc/systemd/system/telemt-dual-hop-health-agent.service "/etc/wireguard/${WG_INTERFACE}.conf"
    remove_wg_offload_dropin "$WG_INTERFACE"
    safe_remove_tree /usr/local/lib/telemt-dual-hop
    safe_remove_tree "$TDH_WORK_ROOT"
    rm -f "$TDH_BIN"
    remove_telemt_account
  fi
  rm -f /etc/sysctl.d/90-telemt-dual-hop.conf /etc/sysctl.d/91-telemt-dual-hop-pmtu.conf /etc/modules-load.d/90-telemt-dual-hop.conf
  if [[ -f /etc/systemd/journald.conf.d/90-telemt-dual-hop.conf && ! -L /etc/systemd/journald.conf.d/90-telemt-dual-hop.conf ]] && \
     grep -Fqx '# Managed by Telemt Dual-Hop' /etc/systemd/journald.conf.d/90-telemt-dual-hop.conf 2>/dev/null; then
    rm -f -- /etc/systemd/journald.conf.d/90-telemt-dual-hop.conf
    systemctl restart systemd-journald >/dev/null 2>&1 || true
  fi
  if [[ -f ${TDH_BASE}/swapfile.managed && -f /swapfile && ! -L /swapfile ]]; then
    swapoff /swapfile >/dev/null 2>&1 || true
    if [[ -f /etc/fstab ]]; then
      local fstab_tmp
      fstab_tmp=$(mktemp /etc/fstab.XXXXXX)
      grep -Fvx '/swapfile none swap sw 0 0 # telemt-dual-hop' /etc/fstab >"$fstab_tmp" || true
      chmod 0644 "$fstab_tmp"
      mv -fT -- "$fstab_tmp" /etc/fstab
    fi
    rm -f -- /swapfile
  fi
  if [[ -f ${TDH_BASE}/decoy.managed || -f ${TDH_BASE}/decoy.disabled-default || -d /var/www/telemt-decoy ]]; then
    rm -f -- /etc/nginx/sites-enabled/telemt-decoy.conf /etc/nginx/sites-available/telemt-decoy.conf \
      /etc/systemd/system/nginx.service.d/90-telemt-wg.conf
    rmdir --ignore-fail-on-non-empty /etc/systemd/system/nginx.service.d 2>/dev/null || true
    if [[ -f ${TDH_BASE}/decoy.disabled-default && ! -e /etc/nginx/sites-enabled/default && -f /etc/nginx/sites-available/default ]]; then
      ln -sfT -- /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default || true
    fi
    safe_remove_tree /var/www/telemt-decoy
    if command -v ufw >/dev/null 2>&1; then
      ufw --force delete allow from 0.0.0.0/0 to any port 80 proto tcp comment 'telemt-dual-hop acme' >/dev/null 2>&1 || true
    fi
    if command -v nginx >/dev/null 2>&1 && nginx -t >/dev/null 2>&1; then
      systemctl reload nginx >/dev/null 2>&1 || true
    fi
  fi
  restore_tuning
  safe_remove_tree "$TDH_BASE"
  remove_shortcut
  assert_manager_paths
  rm -f "$TDH_MANAGER" "$TDH_MANAGER.previous"
  systemctl daemon-reload
  ok "卸载完成；未删除系统软件包和用户原有防火墙规则。"
}

backend_response_again() {
  local backend_pub
  load_state || die "尚未安装。"
  [[ $TDH_ROLE == backend1 || $TDH_ROLE == backend2 ]] || die "仅后端可生成回执。"
  require_current_state
  wait_backend_links 5 once || die "暂时无法读取两条线路的回执，请查看网络状态后重试。"
  backend_pub=$(wg pubkey <"${TDH_KEY_DIR}/backend.key")
  generate_response_code "$backend_pub"
}

monitor_command() {
  python3 -I - "$1" "${TDH_ROLE:-}" <<'TDH_MONITOR_PY'
"""Built-in Telemt monitoring. All remote delivery is opt-in."""
from contextlib import contextmanager
import csv
import http.client
import datetime as dt
import fcntl
import getpass
import ipaddress
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import socket
import stat
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.error
import urllib.request
import warnings

BASE = Path('/var/lib/telemt-monitor')
CFG = BASE / 'settings.json'
DB = BASE / 'statistics.json'
STATE_FILE = Path('/etc/telemt-dual-hop/state.env')
CONNTRACK_DIR = Path('/proc/sys/net/netfilter')
UNITS = Path('/etc/systemd/system')
PAM = Path('/etc/pam.d/sshd')
HOOK = Path('/usr/local/sbin/telemt-monitor-login')
PAM_LINE = f'session optional pam_exec.so quiet type=open_session {HOOK}'
ZONE = dt.timezone(dt.timedelta(hours=8))
FLAGS = {'daily':'日报','weekly':'周报','monthly':'月报','health':'服务异常和恢复',
         'boot':'开机提醒'}
SERVICE = """# Telemt monitor v2
[Unit]
Description=Telemt aggregate monitor
After=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/telemt-dual-hop --monitor-tick
TimeoutStartSec=55
UMask=0077
NoNewPrivileges=yes
PrivateTmp=yes
ProtectSystem=strict
ProtectHome=yes
ReadWritePaths=/var/lib/telemt-monitor
MemoryMax=96M
TasksMax=16
"""
TIMER = """# Telemt monitor v2
[Unit]
Description=Telemt local sample and notifications
[Timer]
OnBootSec=60s
OnCalendar=*-*-* *:*:00
AccuracySec=5s
[Install]
WantedBy=timers.target
"""
LOGIN = """#!/usr/bin/python3 -I
# Telemt monitor v2
import ipaddress, json, os, re, subprocess, tempfile, time
from pathlib import Path
root = Path('/var/lib/telemt-monitor')
if os.environ.get('PAM_SERVICE') == 'sshd' and os.environ.get('PAM_TYPE') == 'open_session':
    try:
        user, host = (os.environ.get(k,'') for k in ('PAM_USER','PAM_RHOST'))
        if not re.fullmatch(r'[A-Za-z0-9_.-]{1,64}',user) or not 1 <= len(host) <= 64 or '%' in host:
            raise ValueError()
        host = str(ipaddress.ip_address(host))
        if not (root/'active').is_file() or len(list(root.glob('login.*'))) >= 32:
            raise ValueError()
        os.umask(0o077)
        fd, name = tempfile.mkstemp(prefix='.ssh-',dir=root)
        try:
            with os.fdopen(fd,'w') as event:
                json.dump([user,host],event)
            os.replace(name,root/f'login.{time.time_ns()}.{os.getpid()}')
            subprocess.Popen(['/usr/bin/systemctl','--quiet','--no-block','start','telemt-monitor.service'],
                             stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,env={})
        finally:
            Path(name).unlink(missing_ok=True)
    except (OSError,ValueError):
        pass
"""
PREVIOUS_LOGIN = """#!/usr/bin/python3 -I
# Telemt monitor v2
import json, os, time
from pathlib import Path
if os.environ.get('PAM_TYPE') == 'open_session':
    root = Path('/var/lib/telemt-monitor')
    if (root/'active').is_file() and len(list(root.glob('login.*'))) < 32:
        os.umask(0o077)
        with (root/('login.' + str(time.time_ns()))).open('x') as f:
            json.dump([os.environ.get(k, '')[:100] for k in ('PAM_USER', 'PAM_RHOST')], f)
"""


def require(ok, message):
    if not ok:
        raise ValueError(message)


def checked(path, private=True):
    s = path.lstat()
    require(stat.S_ISREG(s.st_mode) and s.st_uid == 0 and s.st_nlink == 1 and
            not s.st_mode & (0o077 if private else 0o022), '监控文件权限或类型异常。')


def atomic(path, text, mode=0o600):
    if os.path.lexists(path):
        checked(path, private=False)
    fd, tmp = tempfile.mkstemp(dir=path.parent)
    try:
        with os.fdopen(fd, 'w') as out:
            out.write(text)
            out.flush()
            os.fchmod(fd, mode)
            os.fsync(fd)
        os.replace(tmp, path)
        directory = os.open(path.parent, os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    finally:
        Path(tmp).unlink(missing_ok=True)


def load(path):
    if not os.path.lexists(path):
        return {}
    checked(path)
    return json.loads(path.read_text())


def save(path, data):
    atomic(path, json.dumps(data, ensure_ascii=False))


def ask(label, default=''):
    with open('/dev/tty', 'r') as tty:
        print(label + (f' [{default}]' if default else '') + '：', end='', flush=True)
        line = tty.readline()
        require(line, '已取消。')
        return line.strip() or default


def confirm_yn(label, default):
    return (ask(f'{label} [y/n]（默认 {default}）') or default).lower() == 'y'


def panel_header(title):
    term = os.environ.get('TERM','dumb')
    if sys.stdout.isatty() and term != 'dumb':
        sys.stdout.flush()
        try:
            subprocess.run(['clear','-x'],stderr=subprocess.DEVNULL,check=True,timeout=2)
        except (OSError,subprocess.SubprocessError):
            if re.fullmatch(r'(?:xterm|screen|tmux|rxvt|foot).*|vt100|vt220|linux|ansi',term):
                print('\033[H\033[2J',end='')
    width = min(shutil.get_terminal_size(fallback=(40,24)).columns-1,51)
    print(f'\n  Telemt / {title}\n'+'─'*width+'\n')


def valid_name(name):
    require(0 < len(name) <= 80 and name.isprintable() and name.strip(), '名称须为 1–80 个可见字符。')
    return name


def run(*args):
    return subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                          timeout=12, check=True, text=True).stdout


def system(*args):
    return run('systemctl', *args)


def active(unit):
    try:
        system('is-active', '--quiet', unit)
        return True
    except subprocess.CalledProcessError:
        return False


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


class BotAPIError(Exception):
    pass


def bot_api(token, method, data, timeout=7):
    # The token is never passed to another process, printed or forwarded.
    url = f'https://api.telegram.org/bot{token}/{method}'
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect)
    try:
        with opener.open(url, urllib.parse.urlencode(data).encode(), timeout=timeout) as response:
            raw = response.read(524289)
            if len(raw) > 524288:
                raise BotAPIError(0)
            packet = json.loads(raw)
    except urllib.error.HTTPError as error:
        error.close()
        raise BotAPIError(error.code) from None
    except (ValueError, OSError, http.client.HTTPException):
        raise BotAPIError(0) from None
    if not isinstance(packet,dict) or packet.get('ok') is not True or 'result' not in packet:
        raise BotAPIError(0)
    return packet['result']


def send(cfg, text):
    try:
        bot_api(cfg['token'],'sendMessage',dict(chat_id=cfg['chat'],text=text,
                                                 disable_web_page_preview='true'))
        return True
    except BotAPIError:
        return False


def paired_chat(token, wait=180):
    try:
        bot = bot_api(token,'getMe',{})
        webhook = bot_api(token,'getWebhookInfo',{})
    except BotAPIError:
        raise ValueError('无法验证机器人，请检查 Token 和服务器网络。') from None
    username = bot.get('username','') if isinstance(bot,dict) else ''
    require(isinstance(username,str) and re.fullmatch(r'[A-Za-z0-9_]{5,32}',username),
            '无法读取机器人用户名。')
    require(isinstance(webhook,dict) and webhook.get('url')=='',
            '该机器人已配置 Webhook 或状态未知，请使用专用机器人。')
    nonce = 'tdh_' + secrets.token_urlsafe(24)
    expected = '/start ' + nonce
    print('\n  打开链接，在 Telegram 点「开始」\n'
          f'  https://t.me/{username}?start={nonce}\n'
          f'\n  等待确认 · {wait//60} 分钟 · Ctrl+C 取消\n',flush=True)
    deadline = time.monotonic() + wait
    cursor = 0
    while (remaining := deadline-time.monotonic()) >= 1:
        try:
            updates = bot_api(token,'getUpdates',
                              dict(offset=cursor,limit=20,timeout=min(8,max(0,int(remaining)-2))),
                              timeout=min(10,remaining))
        except BotAPIError as error:
            code = error.args[0]
            if code == 409:
                raise ValueError('机器人正被其他程序读取。请稍后绑定或使用专用机器人。') from None
            if code in (401,403,404):
                raise ValueError('机器人验证失效，请检查 Bot Token。') from None
            time.sleep(min(1,max(0,deadline-time.monotonic())))
            continue
        if time.monotonic() >= deadline:
            break
        require(isinstance(updates,list),'Telegram 返回的消息格式异常。')
        # Do not use a negative offset, which immediately deletes older updates.
        for update in updates:
            if not isinstance(update,dict) or type(update.get('update_id')) is not int:
                continue
            cursor = max(cursor,update['update_id']+1)
            message = update.get('message')
            if not isinstance(message,dict) or message.get('text') != expected:
                continue
            sender, chat = message.get('from'),message.get('chat')
            if not isinstance(sender,dict) or not isinstance(chat,dict):
                continue
            uid = sender.get('id')
            if (type(uid) is int and 0 < uid < 2**52 and sender.get('is_bot') is False
                    and chat.get('type') == 'private' and chat.get('id') == uid):
                return str(uid)
    raise ValueError('绑定链接已过期，请重新开启监控。')


def bind(cfg):
    name = cfg.get('name') or ''.join(c for c in socket.gethostname() if c.isprintable())[:80].strip() or 'Telemt'
    try:
        with warnings.catch_warnings():
            warnings.simplefilter('error',getpass.GetPassWarning)
            token = getpass.getpass('Bot Token（隐藏输入）  ').strip()
    except getpass.GetPassWarning:
        raise ValueError('请在交互式 SSH 终端输入 Bot Token。') from None
    require(re.fullmatch(r'\d{5,16}:[A-Za-z0-9_-]{30,100}', token), 'Bot Token 格式不正确。')
    return dict(cfg,name=valid_name(name),token=token,chat=paired_chat(token))


def periods(now):
    day = now.date()
    start = day - dt.timedelta(days=day.weekday())
    return {'daily': str(day), 'weekly': f'{start} 至 {start + dt.timedelta(days=6)}',
            'monthly': str(day)[:7]}


def measure():
    # The default egress interface only, never add tunnel and public counters.
    routes = json.loads(run('ip','-j','-4','route','get','1.1.1.1'))
    dev = routes[0]['dev']
    require(re.fullmatch(r'[\w.-]+', dev) and not dev.startswith(('tdh', 'wg', 'lo', 'veth')),
            '无法确认公网网卡。')
    fields = Path('/proc/stat').read_text().splitlines()[0].split()
    counters = list(map(int, fields[1:9]))
    stats = Path('/sys/class/net') / dev / 'statistics'
    return dict(ts=int(time.time()), dev=dev, boot=Path('/proc/sys/kernel/random/boot_id').read_text().strip(),
                rx=int((stats/'rx_bytes').read_text()), tx=int((stats/'tx_bytes').read_text()),
                cpu=sum(counters), idle=sum(counters[3:5]))


def aggregate(db, sample):
    prev = db.get('sample')
    db['sample'] = sample
    now = dt.datetime.fromtimestamp(sample['ts'], ZONE)
    grouped = db.setdefault('periods', {})
    for kind in periods(now):
        grouped.setdefault(kind, {})
    if not prev:
        return
    seconds = sample['ts'] - prev['ts']
    rx, tx, total, idle = [sample[k] - prev[k] for k in ('rx','tx','cpu','idle')]
    valid = (sample['dev'] == prev['dev'] and sample['boot'] == prev['boot'] and
             0 < seconds <= 450 and min(rx, tx, idle) >= 0 and total >= idle and total > 0)
    # Split a boundary interval in proportion to its duration.
    start = dt.datetime.fromtimestamp(prev['ts'], ZONE)
    day_end = dt.datetime.combine(start.date()+dt.timedelta(days=1), dt.time(), ZONE)
    split = int(day_end.timestamp()) - prev['ts']
    portions = [(start, seconds)] if seconds <= split else [(start, split), (day_end, seconds - split)]
    for when, span in portions:
        for kind, key in periods(when).items():
            value = grouped[kind].setdefault(key, dict(rx=0,tx=0,seconds=0,busy=0,gap=False))
            if not valid:
                value['gap'] = True
                continue
            value['seconds'] += span
            value['rx'] += rx * span / seconds
            value['tx'] += tx * span / seconds
            value['busy'] += span * (total-idle) / total


def report(name, key, kind, item):
    secs = item['seconds']
    rx, tx = item['rx'], item['tx']
    start = dt.date.fromisoformat(key[:10] if kind != 'monthly' else key+'-01')
    end = (start + dt.timedelta(days=32)).replace(day=1)
    expected = {'daily':1,'weekly':7,'monthly':(end-start).days}[kind] * 86400
    partial = '（数据不全）' if item['gap'] or secs < expected - 60 else ''
    def field(n, scale, unit):
        return f'{n/scale:.2f} {unit}' if secs else '暂无数据'
    cpu = f"{100*item['busy']/secs:.0f}%" if secs else '暂无数据'
    return '\n'.join([f'{name} {key} {FLAGS[kind]}{partial}',
                      '进站流量: '+field(rx, 1e12, 'TB'), '出站流量: '+field(tx, 1e12, 'TB'),
                      '总流量: '+field(rx+tx, 1e12, 'TB'),
                      '平均进站速度: '+field(rx, secs*1e6, 'MB/s'),
                      '平均出站速度: '+field(tx, secs*1e6, 'MB/s'), '平均CPU利用率: '+cpu])


def enqueue(db, key, text):
    queue = db.setdefault('pending', {})
    if key not in queue:
        if len(queue) >= 32:
            # Login bursts must not evict an outstanding service alert.
            oldest = next((name for name in queue if not name.startswith('state')), next(iter(queue)))
            queue.pop(oldest)
            db['dropped'] = db.get('dropped', 0) + 1
        queue[key] = dict(text=text, tries=0, retry=0)


def scheduled(cfg, db, now):
    for kind, current in periods(now).items():
        values = db.get('periods',{}).get(kind,{})
        for key in sorted(values):
            v = values[key]
            if key >= current or v.get('closed') or now.strftime('%H:%M') < cfg['at']:
                continue
            if cfg[kind]:
                enqueue(db, kind + key, report(cfg['name'],key,kind,v))
            v['closed'] = True
        for old in sorted(values)[:-40]:
            del values[old]


ENTRY_HIGH = '入口连接已使用至少 90%'
ENTRY_FULL = '入口连接已满，新连接可能超时'


def entry_health(rows):
    active = {'telemt_a', 'telemt_b'}
    routes = {}
    totals = {}
    frontend = None
    for row in csv.DictReader(rows):
        name, server = row.get('pxname'), row.get('svname')
        if name == 'telemt_a_spillover':
            active.add(name)
        if server == 'BACKEND' and (name in active or name == 'tls_fallback_unknown'):
            value = row.get('scur') or ''
            totals[name] = int(value) if name not in totals and re.fullmatch('[0-9]{1,9}', value) else None
        if (name, server) == ('mtp_tls', 'FRONTEND'):
            if frontend is not None:
                return '入口状态未核实'
            frontend = row
        if name in active and server in ('vps1', 'vps2'):
            if (name, server) in routes:
                return '后端状态未核实'
            routes[name,server] = row.get('status') == 'UP'
    if not frontend or not all((frontend.get(k) or '').isdigit() for k in ('scur','slim')):
        return '入口状态未核实'
    used, limit = int(frontend['scur']), int(frontend['slim'])
    if limit <= 0 or frontend.get('status') != 'OPEN':
        return '入口监听异常'
    missing = [name for key,name in [('vps1','A'),('vps2','B')]
               if not all(routes.get((route,key)) for route in active)]
    issue = ''
    if len(routes) != 2 * len(active):
        issue = '后端状态未核实'
    elif missing:
        issue = '后端 '+ '、'.join(missing) + ' 异常或维护中' + ('，另一台仍可接流' if len(missing)==1 else '')
    if issue and used < limit:
        return issue
    if used * 10 >= limit * 9:
        level = ENTRY_FULL if used >= limit else ENTRY_HIGH
        detail = f'入口 {used}/{limit}'
        if len(totals) == len(active)+1 and None not in totals.values():
            line_a = totals['telemt_a'] + totals.get('telemt_a_spillover', 0)
            detail += (f"  A {line_a}  B {totals['telemt_b']}"
                       f"  默认回落 {totals['tls_fallback_unknown']}")
            # HAProxy samples the rows sequentially. Avoid a negative estimate.
            if used >= sum(totals.values()):
                detail += f'  未分流约 {used - sum(totals.values())}'
        return level + '\n' + detail + ('\n' + issue if issue else '')
    return ''


def listener_health(port):
    rows = run('ss', '-H', '-lnt', f'sport = :{port}').splitlines()
    if len(rows) != 1:
        return '代理监听异常'
    fields = rows[0].split()
    if len(fields) < 4 or fields[0] != 'LISTEN' or not all(v.isdigit() for v in fields[1:3]):
        return '代理监听未核实'
    if int(fields[1]) >= int(fields[2]):
        return '代理监听队列已满，新连接可能超时'
    return ''


def direct_capacity_health():
    try:
        if not STATE_FILE.is_file() or STATE_FILE.is_symlink():
            return ''
        checked(STATE_FILE)
        match = re.search(r'^BACKEND_MAX_CONNECTIONS=([0-9]+)$', STATE_FILE.read_text(), re.M)
        if not match:
            return ''
        limit = int(match[1])
        if limit <= 0:
            return ''
        used = len(run('ss', '-H', '-nt', 'state', 'established', 'sport = :443').splitlines())
        if used * 10 >= limit * 9:
            level = '单机连接已满，新连接可能超时' if used >= limit else '单机连接已使用至少 90%'
            return f'{level}\n单机 {used}/{limit}'
    except (OSError, ValueError, subprocess.SubprocessError):
        pass
    return ''


def host_resource_health():
    try:
        ct_count_file = CONNTRACK_DIR / 'nf_conntrack_count'
        ct_max_file = CONNTRACK_DIR / 'nf_conntrack_max'
        if ct_count_file.is_file() and ct_max_file.is_file():
            ct_count = int(ct_count_file.read_text().strip())
            ct_max = int(ct_max_file.read_text().strip())
            if ct_max > 0 and ct_count * 100 >= ct_max * 85:
                return '连接跟踪表接近上限，可能出现丢包或断连'
    except (OSError, ValueError):
        pass
    try:
        usage = shutil.disk_usage('/')
        if usage.total > 0 and usage.used * 100 >= usage.total * 92:
            return '系统盘可用空间不足，请及时清理'
    except OSError:
        pass
    try:
        ntp = subprocess.run(['timedatectl', 'show', '-p', 'NTPSynchronized', '--value'],
                             stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=2, text=True)
        if ntp.returncode == 0 and ntp.stdout.strip() == 'no':
            return '系统时钟未同步（NTP），FakeTLS 握手可能失效'
    except (OSError, subprocess.SubprocessError):
        pass
    return ''


def health(role):
    if role == 'entry':
        if not active('telemt-dual-hop-haproxy.service'):
            return '入口服务未运行'
        with socket.socket(socket.AF_UNIX) as sock:
            sock.settimeout(2)
            sock.connect('/run/telemt-dual-hop/haproxy.sock')
            sock.sendall(b'show stat\n')
            sock.shutdown(socket.SHUT_WR)
            deadline = time.monotonic() + 2
            data = bytearray()
            while len(data) < 262144:
                remaining = deadline - time.monotonic()
                if remaining <= 0:
                    return '入口状态未核实'
                sock.settimeout(remaining)
                block = sock.recv(8192)
                if not block:
                    return (entry_health(data.decode().lstrip('# ').splitlines())
                            or listener_health(443)
                            or host_resource_health())
                data.extend(block)
            return '入口状态未核实'
    unit = 'telemt-dual-hop-direct' if role=='direct' else 'telemt-dual-hop-telemt'
    if not active(unit+'.service'):
        return '代理服务未运行'
    if role != 'direct' and not active('telemt-dual-hop-health-agent.service'):
        return '后端健康检查未运行'
    if role == 'direct':
        return listener_health(443) or direct_capacity_health() or host_resource_health()
    return listener_health(24431) or host_resource_health()


def observe(cfg, db, verdict, now):
    # Varying counts and alternating high/full samples are one pressure event.
    level = verdict.partition('\n')[0]
    group = ENTRY_HIGH if level == ENTRY_FULL else level
    if db.get('last') != group:
        db.update(last=group, count=1)
    else:
        db['count'] += 1
    prior = db.get('reported','')
    if db['count'] < 2 or prior == level or (prior == ENTRY_FULL and level == ENTRY_HIGH):
        return
    db['reported'] = level
    # Once a new verdict is confirmed, delayed retries of the old verdict
    # would report an outage after recovery, or vice versa.
    for key in list(db.get('pending', {})):
        if key.startswith('state'):
            del db['pending'][key]
    if cfg['health']:
        enqueue(db,'state'+str(now),cfg['name'] + '\n' + (verdict or '服务检查已恢复正常') + '。')


def tick(cfg, db):
    now = int(time.time())
    if not cfg.get('enabled'):
        return
    if not 0 <= now - db.get('sample',{}).get('ts',0) < 295:
        try:
            sample = measure()
            if cfg['boot'] and db.get('sample',{}).get('boot',sample['boot']) != sample['boot']:
                enqueue(db,'boot'+sample['boot'],cfg['name']+'\n服务器已启动。')
            aggregate(db,sample)
            db.pop('sample_error',None)
        except Exception:
            db['sample_error'] = True
    scheduled(cfg,db,dt.datetime.fromtimestamp(now,ZONE))
    try:
        result = health(cfg['role'])
    except Exception:
        result = '服务状态未核实'
    observe(cfg,db,result,now)
    login_paths = []
    for path in sorted(BASE.glob('login.*'))[:8]:
        if cfg.get('login'):
            try:
                checked(path)
                require(path.stat().st_size <= 1024,'登录记录过长。')
                user,host = json.loads(path.read_text())
                require(re.fullmatch(r'[A-Za-z0-9_.-]{1,64}',user) and len(host)<=64 and '%' not in host,
                        '登录记录格式异常。')
                host = str(ipaddress.ip_address(host))
                when = dt.datetime.fromtimestamp(path.stat().st_mtime,ZONE).strftime('%F %T')
            except (OSError,TypeError,ValueError):
                pass
            else:
                enqueue(db,path.name,f"{cfg['name']} · SSH 登录\n用户  {user}\n来源 IP  {host}\n时间  {when}")
        login_paths.append(path)
    queue = db.get('pending',{})
    for key in list(queue):
        if re.fullmatch(r'limit\d{4}-\d{2}',key) or (key.startswith('login.') and not cfg.get('login')):
            del queue[key]
    save(DB,db)
    for path in login_paths:
        path.unlink(missing_ok=True)
    ready = [key for key, job in queue.items() if job['retry'] <= now]
    # A delayed report must not hold up an alert or a recovery message.
    ready.sort(key=lambda key: (not key.startswith('state'), not key.startswith('login.')))
    for key in ready[:3]:
        job = queue[key]
        if job.get('sending'):
            db['uncertain'] = now
            del db['pending'][key]
        else:
            job['sending'] = True
            save(DB,db)
            if send(cfg,job['text']):
                del db['pending'][key]
                db['delivered'] = now
            else:
                job.update(tries=job['tries']+1,sending=False)
                job['retry'] = now + min(3600,60*2**job['tries'])
                if job['tries'] >= 5:
                    db['failed'] = now
                    del db['pending'][key]
        save(DB,db)


def login_hook(enabled):
    if not enabled and not os.path.lexists(PAM) and not os.path.lexists(HOOK):
        return
    checked(PAM,False)
    original = PAM.read_text()
    if os.path.lexists(HOOK):
        checked(HOOK,False)
        contents = HOOK.read_bytes()
        require(contents in (LOGIN.encode(),PREVIOUS_LOGIN.encode()),'已有其他登录钩子，未覆盖。')
    if enabled:
        require('vps-monitor' not in original, '检测到原监控登录提醒，请先在原程序中关闭。')
        atomic(HOOK,LOGIN,0o755)
        if PAM_LINE not in original.splitlines():
            separator = '\n' if original and not original.endswith('\n') else ''
            atomic(PAM, original+separator+PAM_LINE+'\n',stat.S_IMODE(PAM.stat().st_mode))
    else:
        if PAM_LINE in original.splitlines():
            atomic(PAM,''.join(x for x in original.splitlines(True) if x.rstrip('\n') != PAM_LINE),
                   stat.S_IMODE(PAM.stat().st_mode))
        HOOK.unlink(missing_ok=True)


def units(enable, purge=False):
    files = [(UNITS/'telemt-monitor.service', SERVICE),(UNITS/'telemt-monitor.timer', TIMER)]
    for path,content in files:
        if os.path.lexists(path):
            checked(path,False)
            require(path.read_text().startswith('# Telemt monitor v2\n'), '同名监控服务不属于本程序。')
    if enable:
        for path,content in files:
            atomic(path,content,0o644)
        system('daemon-reload')
        system('enable','--now','telemt-monitor.timer')
    else:
        if files[1][0].is_file():
            system('disable','--now','telemt-monitor.timer')
        if purge:
            for path,_ in files:
                path.unlink(missing_ok=True)
            system('daemon-reload')


@contextmanager
def monitor_lock(skip_busy=False):
    with (BASE/'lock').open('a') as lock:
        until = time.monotonic()+3
        while True:
            try:
                fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if skip_busy:
                    yield False
                    return
                if time.monotonic()>=until:
                    raise ValueError('监控正在处理其他任务，请稍后重试。')
                time.sleep(.1)
        yield True


def settings(cfg):
    require(cfg,'尚未开启监控。')
    choices = {str(i):key for i,key in enumerate(FLAGS,1)}
    at_choice = str(len(choices)+1)
    while True:
        panel_header('报表和运行提醒')
        for i,key in choices.items():
            print(f"  {i}. {FLAGS[key]}    " + ('开启' if cfg[key] else '关闭'))
        print(f"  {at_choice}. 报告时间    {cfg['at']} 北京时间\n\n  0. 返回")
        while True:
            choice = ask('请选择','0')
            if choice in ('0','q','Q'):
                return
            if choice in choices:
                key = choices[choice]
                value = not cfg[key]
                break
            if choice == at_choice:
                key = 'at'
                value = ask('报告时间 HH:MM',cfg['at'])
                if re.fullmatch(r'(?:[01]\d|2[0-3]):[0-5]\d',value):
                    break
                print('  时间格式不正确，请输入 HH:MM。')
            else:
                print('  请输入菜单中的数字。')
        with monitor_lock():
            require(load(CFG)==cfg,'监控配置已变更，请重新打开菜单。')
            cfg = dict(cfg, **{key:value})
            save(CFG,cfg)


def status(cfg, db):
    print('  服务器名称    '+cfg['name'])
    print('  定时采集      '+('已开启' if cfg['enabled'] and active('telemt-monitor.timer') else '未运行'))
    print('  日报时间      '+(cfg['at']+' 北京时间' if cfg['daily'] else '关闭'))
    print('  周报时间      '+('每周一 '+cfg['at']+' 北京时间' if cfg['weekly'] else '关闭'))
    login = '待启用' if cfg['enabled'] else '暂停'
    if cfg.get('login'):
        login = '暂停'
        if cfg['enabled']:
            try:
                checked(HOOK,False)
                checked(PAM,False)
                login = '开启' if PAM_LINE in PAM.read_text().splitlines() else '未生效'
            except (OSError,ValueError):
                login = '未生效'
    print('  SSH 登录提醒  '+login)
    key = periods(dt.datetime.now(ZONE))['monthly']
    month = db.get('periods',{}).get('monthly',{}).get(key)
    if month and month['seconds']:
        print(f"  本月整机流量  {(month['rx']+month['tx'])/1e12:.2f} TB")
    else:
        print('  本月整机流量  暂无数据')
    print('  待发消息      '+str(len(db.get('pending',{}))))
    if 'delivered' in db:
        print('  最近发送      '+dt.datetime.fromtimestamp(db['delivered'],ZONE).strftime('%m-%d %H:%M'))
    if db.get('sample_error'):
        print('  未能采集，请检查公网网卡。')
    if max(db.get('failed',0),db.get('uncertain',0)) > db.get('delivered',0) or db.get('dropped'):
        print('  存在发送失败或结果未确认的消息。请检查绑定和网络。')


def monitor_menu(role):
    while True:
        panel_header('TG Bot 监控')
        cfg = load(CFG)
        if cfg:
            status(cfg,load(DB))
            print('\n  1. 发送测试消息\n  2. 报表和运行提醒\n  3. 修改服务器名称\n  4. 更换机器人')
            print('  5. '+('关闭监控' if cfg['enabled'] else '开启监控')+'\n\n  0. 返回')
            choices = {'1':'test','2':'settings','3':'rename','4':'bind',
                       '5':'stop' if cfg['enabled'] else 'start'}
        else:
            print('  状态          未绑定\n\n  1. 绑定机器人\n     默认开启日报、周报和 SSH 登录提醒。\n\n  0. 返回')
            choices = {'1':'install'}
        while True:
            choice = ask('请选择','0')
            if choice in ('0','q','Q'):
                return 3
            if choice in choices:
                action = choices[choice]
                break
            print('  请输入菜单中的数字。')
        print()
        main(action,role,snapshot=cfg,interactive=True)
        if action != 'settings':
            ask('按 Enter 返回监控……')


def main(action, role, *, snapshot=None, interactive=False):
    os.umask(0o077)
    require(os.geteuid()==0,'需要管理员身份。')
    if action=='tick':
        os.nice(8)
    if not BASE.exists() and action not in ('install','menu'):
        require(action in ('tick','purge','legacy-hook'),'尚未开启监控。')
        return
    BASE.mkdir(mode=0o700,exist_ok=True)
    s = BASE.lstat()
    require(stat.S_ISDIR(s.st_mode) and s.st_uid==0 and not s.st_mode & 0o077,'监控目录权限异常。')
    if action=='name':
        print(valid_name(load(CFG).get('name','')))
        return
    # Waiting at a menu must not suppress timer ticks. Files are atomically replaced.
    if action=='menu':
        return monitor_menu(role)
    if action=='settings':
        return settings(load(CFG) if snapshot is None else snapshot)
    candidate = None
    if action in ('install','bind'):
        # Pairing waits on Telegram, so leave the sampler's lock free.
        if snapshot is None:
            snapshot = load(CFG)
        if action == 'install' and not snapshot:
            require(not Path('/etc/vps-monitor').exists(), '检测到原独立监控。请先停用并保留其备份，避免重复发送。')
            require(role in ('direct','entry','backend1','backend2'),'请先安装代理。')
            initial = dict(role=role, at='12:00', enabled=False, daily=True, weekly=True,
                           monthly=False, health=True, boot=False, login=True)
            candidate = bind(initial)
        elif action == 'bind':
            require(snapshot,'尚未开启监控。')
            candidate = bind(snapshot)
    with monitor_lock(skip_busy=action=='tick') as acquired:
        if not acquired:
            return
        cfg = load(CFG)
        if snapshot is not None:
            require(cfg==snapshot,'监控配置已变更，请重新打开菜单。')
        db = load(DB)
        if action == 'tick':
            tick(cfg,db)
            return
        if action=='legacy-hook':
            if os.path.lexists(HOOK):
                checked(HOOK,False)
                if HOOK.read_bytes()==LOGIN.encode():
                    atomic(HOOK,PREVIOUS_LOGIN,0o755)
            return
        if candidate is not None:
            require(send(candidate,candidate['name']+'\n监控绑定成功。'),
                    '未能发送确认消息，原有绑定已保留。')
        if action=='install' and candidate is not None:
            cfg = candidate
            save(CFG,cfg)
            action='start'
        require(cfg,'尚未开启监控。')
        if action in ('start','install','doctor'):
            if action=='doctor' and not cfg['enabled']:
                print('监控已关闭，配置已保留。')
                return
            units(True)
            cfg['login'] = True
            try:
                login_hook(True)
            except (OSError,ValueError):
                print('SSH 登录提醒未能启用，请检查 SSH 配置和原独立监控。',file=sys.stderr)
            cfg['enabled'] = True
            save(CFG,cfg)
            atomic(BASE/'active','1')
            print('监控已开启。输入 a monitor 可查看状态。')
        elif action in ('stop','purge','uninstall'):
            if action=='uninstall':
                require(ask('删除监控配置与统计请输入 UNINSTALL')=='UNINSTALL','已取消。')
            if action=='stop' and interactive:
                require(confirm_yn('停止采集和通知，保留历史？','y'),'已取消。')
            (BASE/'active').unlink(missing_ok=True)
            if cfg.get('login') or os.path.lexists(HOOK):
                login_hook(False)
            cfg['enabled'] = False
            db['pending'] = {key:job for key,job in db.get('pending',{}).items() if not key.startswith('login.')}
            save(DB,db)
            save(CFG,cfg)
            units(False,action!='stop')
            for path in BASE.glob('login.*'):
                path.unlink()
            if action!='stop':
                DB.unlink(missing_ok=True)
                CFG.unlink()
            print('监控已关闭。')
        elif action=='test':
            require(send(cfg,cfg['name']+'\n监控测试成功。'),'发送失败。请检查绑定和网络。')
            print('测试通知已发送。')
        elif action=='bind':
            db['pending'] = {}
            for path in BASE.glob('login.*'):
                path.unlink()
            save(DB,db)
            save(CFG,candidate)
            print('已更新绑定。原接收人的待发通知已清空。')
        elif action=='rename':
            cfg['name']=valid_name(ask('服务器名称',cfg['name']))
            save(CFG,cfg)
            print('服务器名称已更新。')
        elif action in ('report','weekly','monthly'):
            kind = 'daily' if action=='report' else action
            current = periods(dt.datetime.now(ZONE))[kind]
            values = db.get('periods',{}).get(kind,{})
            keys = sorted(k for k in values if k < current)
            require(keys,'暂无已完成的统计周期。')
            key=keys[-1]
            require(send(cfg,report(cfg['name'],key,kind,values[key])), '发送失败。')
            print('报告已发送。')
        elif action=='status':
            status(cfg,db)
        else:
            raise ValueError('未知监控操作。')


if __name__ == '__main__':
    try:
        sys.exit(main(sys.argv[1],sys.argv[2]))
    except ValueError as exc:
        print(str(exc) if type(exc) is ValueError and str(exc).endswith('。') else '监控配置异常，未覆盖原文件。',file=sys.stderr)
        sys.exit(1)
    except (KeyboardInterrupt,EOFError):
        sys.exit(130)
    except Exception:
        print('监控操作未完成，请检查网络、磁盘和定时任务。',file=sys.stderr)
        sys.exit(1)
TDH_MONITOR_PY
}

run_vps_monitor() {
  (( $# == 1 )) || die "用法：a monitor [操作]"
  case "$1" in
    install|menu|start|stop|settings|bind|status|test|doctor|rename|report|weekly|monthly|uninstall) monitor_command "$1" ;;
    *) die "未知操作。输入 a monitor 查看选项。" ;;
  esac
}

pause_panel() {
  [[ -t 1 ]] || return 0
  printf '\n'
  IFS= read -rs -p '按 Enter 返回控制面板……' </dev/tty || PANEL_EXIT_REQUESTED=1
  printf '\n'
}

read_panel_token() {
  local prompt=$1 max_echo=${2:-8} ch="" esc="" answer="" saw_esc=0 echoed=0
  PANEL_TOKEN=""
  printf '%s' "$prompt"
  while true; do
    if ! IFS= read -rsn1 ch </dev/tty; then
      printf '\n' >&2
      return 1
    fi
    case $ch in
      ""|$'\r')
        printf '\n'
        if [[ -z $answer && $saw_esc == 1 ]]; then
          PANEL_TOKEN="__ESC__"
        else
          PANEL_TOKEN=$answer
        fi
        return 0 ;;
      $'\x04')
        if [[ -z $answer ]]; then
          printf '\n' >&2
          return 1
        fi ;;
      $'\x1b')
        saw_esc=1
        while IFS= read -rsn1 -t 0.05 esc </dev/tty; do
          case $esc in [A-Za-z~]) break ;; esac
        done ;;
      $'\x7f'|$'\b')
        if [[ -n $answer ]]; then
          if (( ${#answer} <= echoed )); then
            printf '\b \b'
            echoed=$((echoed - 1))
          fi
          answer=${answer%?}
        fi ;;
      *)
        if [[ $ch =~ ^[[:print:]]$ ]] && (( ${#answer} < 64 )); then
          answer+=$ch
          if (( echoed < max_echo )); then
            printf '%s' "$ch"
            echoed=$((echoed + 1))
          fi
        fi ;;
    esac
  done
}

read_panel_choice() {
  local prompt=$1 default=$2 PANEL_TOKEN=""
  if ! read_panel_token "${prompt} [${default}]: " 8; then
    PANEL_EXIT_REQUESTED=1
    return 1
  fi
  if [[ -z $PANEL_TOKEN ]]; then
    PANEL_CHOICE=$default
  elif [[ $PANEL_TOKEN =~ ^[0-9yYnNqQ]$ ]]; then
    PANEL_CHOICE=$PANEL_TOKEN
  else
    PANEL_CHOICE=invalid
  fi
}

confirm_yn() {
  local prompt=$1 default=$2 PANEL_TOKEN=""
  if ! read_panel_token "${prompt} [y/n]（默认 ${default}） " 4; then
    return 1
  fi
  [[ ${PANEL_TOKEN:-$default} == [yY] ]]
}

run_panel_action() {
  local rc
  # Give actions normal strict error handling, but keep the panel alive so the
  # user can retry without running the manager command again.
  trap - ERR
  set +e
  PANEL_ACTION_PID=""
  (
    set -Eeuo pipefail
    trap 'on_error $? $LINENO' ERR
    trap 'on_exit $?' EXIT
    trap 'on_signal 130' INT
    trap 'on_signal 143' TERM
    trap 'on_signal 129' HUP
    # Confirmation dialogs take the lock only after the operator accepts.
    case $1 in
      uninstall_all|reinstall_panel) ;;
      run_vps_monitor|speed_panel) panel_relock_if_interactive; exec 9>&- ;;
      *) panel_relock_if_interactive ;;
    esac
    if [[ $1 == run_vps_monitor && ${2:-} == menu ]]; then
      code=0
      "$@" || code=$?
      exit "$code"
    fi
    "$@"
  ) <&0 &
  PANEL_ACTION_PID=$!
  wait "$PANEL_ACTION_PID"
  rc=$?
  PANEL_ACTION_PID=""
  set -e
  trap 'on_error $? $LINENO' ERR
  if [[ $1 == run_vps_monitor && ${2:-} == menu && $rc == 3 ]]; then return 0; fi
  if (( rc != 0 )); then
    warn "操作未完成（退出码 ${rc}）。请查看上方提示。"
  fi
  pause_panel
}

panel_clear() {
  [[ -t 1 && ${TERM:-dumb} != dumb ]] || return 0
  # Preserve scrollback and avoid altering terminal modes.
  if ! clear -x 2>/dev/null; then
    case $TERM in
      xterm*|screen*|tmux*|rxvt*|foot*|vt100|vt220|linux|ansi) printf '\033[H\033[2J' ;;
    esac
  fi
}

read_panel_line() {
  local prompt=$1 default=${2:-} answer=""
  local suffix=""
  restore_panel_tty
  if [[ -n $default ]]; then suffix=" [$default]"; fi
  if ! IFS= read -r -p "${prompt}${suffix}: " answer </dev/tty; then
    printf '\n' >&2
    PANEL_EXIT_REQUESTED=1
    return 1
  fi
  answer=${answer//$'\r'/}
  PANEL_LINE=${answer:-$default}
}

panel_host_brief() {
  local cpus mem_mb swap_mb mem_g swap_txt
  cpus=$(nproc 2>/dev/null || echo '?')
  mem_mb=$(awk '/MemTotal/{print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 0)
  swap_mb=$(awk '/SwapTotal/{print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 0)
  if [[ $mem_mb =~ ^[0-9]+$ ]] && (( 10#$mem_mb > 0 )); then
    mem_g=$(awk -v m="$mem_mb" 'BEGIN{printf "%.1fG", m/1024}')
  else
    mem_g='?'
  fi
  if [[ $swap_mb =~ ^[0-9]+$ ]] && (( 10#$swap_mb > 0 )); then
    swap_txt=$(awk -v s="$swap_mb" 'BEGIN{if (s>=1024) printf "%.1fG", s/1024; else printf "%dM", s}')
  else
    swap_txt='0'
  fi
  printf '%sC/%s (Swap %s)' "$cpus" "$mem_g" "$swap_txt"
}

wizard_detect_ipv4() {
  local ip=""
  ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' || true)
  if [[ -n $ip ]] && validate_public_ipv4 "$ip" 2>/dev/null; then
    printf '%s' "$ip"
    return 0
  fi
  return 1
}

# Shared 4-step beginner-friendly Domain + Local Nginx Decoy wizard.
# Sets: WIZ_STEALTH_MODE (custom|default|cancel), WIZ_DOMAIN, WIZ_ACME (http01|cf-dns), WIZ_DECOY_PORT
wizard_collect_stealth() {
  local role_label=$1 expect_ip=${2:-} allow_skip=${3:-1} dual_domains=${4:-0}
  local PANEL_CHOICE PANEL_LINE raw_domain clean_domain clean_domain_b="" dns_json dns_status dns_ips retry_choice
  local domain_prompt_label='伪装域名' domain_step_title='2. 填写伪装域名'
  WIZ_STEALTH_MODE=cancel WIZ_DOMAIN="" WIZ_DOMAIN_B="" WIZ_ACME=http01 WIZ_DECOY_PORT=8443

  if (( allow_skip )); then
    panel_header "${role_label} / 1. 选择伪装方式"
    printf '  %s推荐使用自有域名 + 本地 Nginx 真实伪装站：%s\n' "$C_CYAN" "$C_RESET"
    printf '  - 告别公共 apple.com 特征，抗主动探测能力大幅提升\n'
    if (( dual_domains )); then
      printf '  - 双子域名同走 TCP 443：线路 A 主走后端 A、线路 B 主走后端 B，互为自动容灾\n\n'
    else
      printf '  - 对外只提供一条固定域名链接，后续维护或更换 IP 无需重新添加\n\n'
    fi
    printf '  1. %s自有域名 + 本地 Nginx 伪装站%s（强烈推荐）\n' "$C_GREEN" "$C_RESET"
    printf '  2. 先用默认 apple.com 快速安装（以后随时可在面板一键切换）\n\n'
    printf '  0. 返回\n'
    while read_panel_choice '请选择' 0; do
      case $PANEL_CHOICE in
        1) break ;;
        2) WIZ_STEALTH_MODE=default; return 0 ;;
        0|q|Q) WIZ_STEALTH_MODE=cancel; return 0 ;;
        *) panel_invalid; continue ;;
      esac
    done
    (( PANEL_EXIT_REQUESTED == 0 )) || return 0
  fi

  if (( dual_domains )); then
    domain_step_title='2. 填写线路 A 伪装域名（主走后端 A）'
    domain_prompt_label='线路 A 域名'
  fi

  # Step 2: Domain A input + auto sanitization + live DNS / Cloudflare grey-cloud check
  while true; do
    panel_header "${role_label} / ${domain_step_title}"
    if (( dual_domains )); then
      printf '  请输入指向入口 IPv4 的域名（支持多级子域名，例：a.example.com 或 a.sub.example.com）。\n'
    else
      printf '  请输入指向本机 IPv4 的域名（例：proxy.example.com）。\n'
    fi
    printf '  %s直接粘贴带 https:// 或多余空格也可以，脚本会自动清理。%s\n\n' "$C_DIM" "$C_RESET"
    if [[ -n $expect_ip ]]; then
      printf '  Cloudflare DNS 请填写：类型 %sA%s | 目标 %s%s%s | %s仅 DNS（灰云）%s | TTL %s自动%s\n\n' \
        "$C_BOLD" "$C_RESET" "$C_CYAN" "$expect_ip" "$C_RESET" "$C_BOLD" "$C_RESET" "$C_BOLD" "$C_RESET"
    fi
    printf '  （输入 0 返回）\n'
    read_panel_line "$domain_prompt_label" '' || return 0
    raw_domain=$PANEL_LINE
    if [[ $raw_domain == 0 || $raw_domain == q || $raw_domain == Q ]]; then
      WIZ_STEALTH_MODE=cancel
      return 0
    fi
    if ! clean_domain=$(stealth_python sanitize-domain "$raw_domain" 2>/dev/null); then
      warn "域名格式无效，请输入像 proxy.example.com 这样的完整域名。"
      pause_panel
      continue
    fi
    # Step 2b: DNS & Cloudflare proxy check loop
    while true; do
      printf '\n'
      info "正在检测 ${clean_domain} 的 DNS 解析与 Cloudflare 代理状态……"
      if [[ -n $expect_ip ]]; then
        dns_json=$(stealth_python dns-check "$clean_domain" --expect-ip "$expect_ip" --json 2>/dev/null || true)
      else
        dns_json=$(stealth_python dns-check "$clean_domain" --json 2>/dev/null || true)
      fi
      IFS=$'\t' read -r dns_status dns_ips < <(
        printf '%s' "$dns_json" | python3 -I -c '
import json, sys
try:
    d = json.load(sys.stdin)
    st = str(d.get("status") or "unresolved")
    ips = ", ".join(str(x) for x in (d.get("ips") or []))
except Exception:
    st, ips = "unresolved", ""
print(f"{st}\t{ips}")
' 2>/dev/null || printf 'unresolved\t\n'
      )
      if [[ $dns_status == ok ]]; then
        ok "DNS 检测通过：${clean_domain} → ${dns_ips:-已解析}（非橙云代理）"
        break 2
      elif [[ $dns_status == cf_proxied ]]; then
        printf '\n  %s[拦截] 检测到 Cloudflare 小黄云（橙云代理）已开启！%s\n' "$C_RED" "$C_RESET"
        printf '  当前解析 IP：%s\n' "$dns_ips"
        printf '  Telegram MTProto 无法通过 Cloudflare 橙云，且 60 TB 流量会触发风控。\n'
        printf '  请到 Cloudflare → DNS → 将代理状态改为 %s灰色「仅 DNS」%s，TTL 自动即可。\n\n' "$C_BOLD" "$C_RESET"
      elif [[ $dns_status == ip_mismatch ]]; then
        printf '\n  %s[注意] 域名当前解析到：%s%s\n' "$C_YELLOW" "${dns_ips:-未知}" "$C_RESET"
        printf '  本机检测到的公网 IPv4 为：%s%s%s\n' "$C_CYAN" "$expect_ip" "$C_RESET"
        printf '  请先在 DNS 里将 A 记录指向本机 IP（灰色仅 DNS，TTL 自动即可）。\n\n'
      else
        printf '\n  %s[注意] 暂未解析到 %s 的 IPv4 A 记录。%s\n' "$C_YELLOW" "$clean_domain" "$C_RESET"
        if [[ -n $expect_ip ]]; then
          printf '  请添加记录：类型 A | 名称 %s | 内容 %s | 仅 DNS（灰云） | TTL 自动\n\n' "$clean_domain" "$expect_ip"
        fi
      fi
      printf '  1. 改好了，重新检测（默认）\n'
      printf '  2. 重新输入其他域名\n'
      printf '  3. 跳过检测，强制继续\n'
      printf '  0. 取消返回\n'
      read_panel_choice '请选择' 1 || return 0
      retry_choice=$PANEL_CHOICE
      case $retry_choice in
        1) continue ;;
        2) break ;;
        3) break 2 ;;
        0|q|Q) WIZ_STEALTH_MODE=cancel; return 0 ;;
        *) panel_invalid; continue ;;
      esac
    done
  done

  # Step 2.5: Domain B for dual-link entry cluster
  if (( dual_domains )); then
    local suggest_b="b.${clean_domain}" base_parent=""
    if [[ $clean_domain == *.*.* ]]; then
      base_parent=${clean_domain#*.}
      suggest_b="b.${base_parent}"
      if [[ $suggest_b == "$clean_domain" ]]; then suggest_b="c.${base_parent}"; fi
    fi
    while true; do
      panel_header "${role_label} / 2b. 填写线路 B 伪装域名（主走后端 B）"
      printf '  请输入第二个指向同一入口 IPv4 的域名（推荐例：%s）。\n' "$suggest_b"
      printf '  %s必须与线路 A 域名（%s）不同，同走 TCP 443 按 SNI 分流。%s\n\n' "$C_DIM" "$clean_domain" "$C_RESET"
      if [[ -n $expect_ip ]]; then
        printf '  Cloudflare DNS 请填写：类型 %sA%s | 目标 %s%s%s | %s仅 DNS（灰云）%s | TTL 自动\n\n' \
          "$C_BOLD" "$C_RESET" "$C_CYAN" "$expect_ip" "$C_RESET" "$C_BOLD" "$C_RESET"
      fi
      printf '  （输入 0 返回）\n'
      read_panel_line '线路 B 域名' '' || return 0
      raw_domain=$PANEL_LINE
      if [[ $raw_domain == 0 || $raw_domain == q || $raw_domain == Q ]]; then
        WIZ_STEALTH_MODE=cancel
        return 0
      fi
      if ! clean_domain_b=$(stealth_python sanitize-domain "$raw_domain" 2>/dev/null); then
        warn "域名格式无效，请输入像 ${suggest_b} 这样的完整域名。"
        pause_panel
        continue
      fi
      if [[ $clean_domain_b == "$clean_domain" ]]; then
        warn "线路 B 域名必须与线路 A 域名（${clean_domain}）不同，才能区分两条代理链接。"
        pause_panel
        continue
      fi
      while true; do
        printf '\n'
        info "正在检测 ${clean_domain_b} 的 DNS 解析与 Cloudflare 代理状态……"
        if [[ -n $expect_ip ]]; then
          dns_json=$(stealth_python dns-check "$clean_domain_b" --expect-ip "$expect_ip" --json 2>/dev/null || true)
        else
          dns_json=$(stealth_python dns-check "$clean_domain_b" --json 2>/dev/null || true)
        fi
        IFS=$'\t' read -r dns_status dns_ips < <(
          printf '%s' "$dns_json" | python3 -I -c '
import json, sys
try:
    d = json.load(sys.stdin)
    st = str(d.get("status") or "unresolved")
    ips = ", ".join(str(x) for x in (d.get("ips") or []))
except Exception:
    st, ips = "unresolved", ""
print(f"{st}\t{ips}")
' 2>/dev/null || printf 'unresolved\t\n'
        )
        if [[ $dns_status == ok ]]; then
          ok "DNS 检测通过：${clean_domain_b} → ${dns_ips:-已解析}（非橙云代理）"
          break 2
        elif [[ $dns_status == cf_proxied ]]; then
          printf '\n  %s[拦截] 检测到 Cloudflare 小黄云（橙云代理）已开启！%s\n' "$C_RED" "$C_RESET"
          printf '  当前解析 IP：%s\n' "$dns_ips"
          printf '  请到 Cloudflare → DNS → 将代理状态改为 %s灰色「仅 DNS」%s。\n\n' "$C_BOLD" "$C_RESET"
        elif [[ $dns_status == ip_mismatch ]]; then
          printf '\n  %s[注意] 域名当前解析到：%s%s\n' "$C_YELLOW" "${dns_ips:-未知}" "$C_RESET"
          printf '  本机检测到的公网 IPv4 为：%s%s%s\n\n' "$C_CYAN" "$expect_ip" "$C_RESET"
        else
          printf '\n  %s[注意] 暂未解析到 %s 的 IPv4 A 记录。%s\n' "$C_YELLOW" "$clean_domain_b" "$C_RESET"
          if [[ -n $expect_ip ]]; then
            printf '  请添加记录：类型 A | 名称 %s | 内容 %s | 仅 DNS（灰云）\n\n' "$clean_domain_b" "$expect_ip"
          fi
        fi
        printf '  1. 改好了，重新检测（默认）\n'
        printf '  2. 重新输入其他域名\n'
        printf '  3. 跳过检测，强制继续\n'
        printf '  0. 取消返回\n'
        read_panel_choice '请选择' 1 || return 0
        retry_choice=$PANEL_CHOICE
        case $retry_choice in
          1) continue ;;
          2) break ;;
          3) break 2 ;;
          0|q|Q) WIZ_STEALTH_MODE=cancel; return 0 ;;
          *) panel_invalid; continue ;;
        esac
      done
    done
  fi

  # Step 3: SSL certificate issuance method
  panel_header "${role_label} / 3. 选择 SSL 证书申请方式"
  if [[ -n $clean_domain_b ]]; then
    printf '  线路 A  %s%s%s  |  线路 B  %s%s%s\n' "$C_CYAN" "$clean_domain" "$C_RESET" "$C_CYAN" "$clean_domain_b" "$C_RESET"
    printf '  伪装端口  127.0.0.1:8443（仅本机/内网可见 · 单张 SAN 证书覆盖双域名）\n\n'
  else
    printf '  域名  %s%s%s    伪装端口  127.0.0.1:8443（仅本机/内网可见）\n\n' "$C_CYAN" "$clean_domain" "$C_RESET"
  fi
  printf '  1. %sLet'\''s Encrypt HTTP-01 自动申请%s（推荐 · 免填 API Token，需 80 端口可达）\n' "$C_GREEN" "$C_RESET"
  printf '  2. Cloudflare DNS API 申请（无需 80 端口，需粘贴一次 API Token）\n\n'
  printf '  0. 返回\n'
  while read_panel_choice '请选择' 1; do
    case $PANEL_CHOICE in
      1) WIZ_ACME=http01; break ;;
      2) WIZ_ACME=cf-dns; break ;;
      0|q|Q) WIZ_STEALTH_MODE=cancel; return 0 ;;
      *) panel_invalid; continue ;;
    esac
  done
  (( PANEL_EXIT_REQUESTED == 0 )) || return 0
  WIZ_STEALTH_MODE=custom
  WIZ_DOMAIN=$clean_domain
  WIZ_DOMAIN_B=$clean_domain_b
  WIZ_DECOY_PORT=8443
}

apply_stealth_wizard_existing() {
  local domain=$1 acme=$2 port=${3:-8443} domain_b=${4:-}
  local link_host=$domain decoy_host=127.0.0.1
  local -a domain_b_args=()
  if [[ -n $domain_b && $domain_b != "$domain" ]]; then
    domain_b_args=(--domain-b "$domain_b")
  fi
  if [[ $TDH_ROLE == backend1 || $TDH_ROLE == backend2 ]]; then
    decoy_host=$ENTRY_WG_IP
    manage_stealth enable "$domain" "${domain_b_args[@]}" --link-host "$link_host" --decoy local --decoy-host "$decoy_host" --decoy-port "$port" --maintenance
  else
    manage_decoy setup "$domain" "${domain_b_args[@]}" --acme "$acme" --port "$port"
    manage_stealth enable "$domain" "${domain_b_args[@]}" --link-host "$link_host" --decoy local --decoy-host 127.0.0.1 --decoy-port "$port" --maintenance
  fi
  if [[ $TDH_ROLE == direct || $TDH_ROLE == entry ]]; then
    if [[ $INSTALL_PHASE == ready ]]; then
      printf '\n'
      run_stealth_check --host 127.0.0.1 --port "$PORT_A" --domain "$domain" || \
        warn "线路 A 部分探测项有提醒，请查看上方说明。"
      if [[ $TDH_ROLE == entry && -n $domain_b && $domain_b != "$domain" ]]; then
        run_stealth_check --host 127.0.0.1 --port "$PORT_B" --domain "$domain_b" || \
          warn "线路 B 部分探测项有提醒，请查看上方说明。"
      fi
      show_links
      if [[ $TDH_ROLE == entry ]]; then
        local sync_b=""
        if [[ -n $domain_b && $domain_b != "$domain" ]]; then sync_b=" --domain-b ${domain_b}"; fi
        printf '\n'
        info "请分别在两台后端执行以下命令同步新伪装域名（会短暂重启后端 Telemt）："
        printf '  后端 A：sudo a stealth enable %s%s --link-host %s --decoy local --decoy-host 10.77.1.1 --decoy-port %s --maintenance\n' "$domain" "$sync_b" "$link_host" "$port"
        printf '  后端 B：sudo a stealth enable %s%s --link-host %s --decoy local --decoy-host 10.77.2.1 --decoy-port %s --maintenance\n' "$domain" "$sync_b" "$link_host" "$port"
      fi
    elif [[ $TDH_ROLE == entry ]]; then
      info "入口当前处于配对阶段，继续配对时生成的加入码将自动包含新伪装域名。"
    fi
  fi
}

wizard_install_direct() {
  local PANEL_CHOICE detected_ip="" kernel_args=() extra_args=() summary_stealth='默认 apple.com'
  detected_ip=$(wizard_detect_ipv4 2>/dev/null || true)
  wizard_collect_stealth '单机直连' "$detected_ip" 1
  (( PANEL_EXIT_REQUESTED == 0 )) || return 0
  [[ $WIZ_STEALTH_MODE != cancel ]] || return 0
  if [[ $WIZ_STEALTH_MODE == custom ]]; then
    summary_stealth="${WIZ_DOMAIN} + 本地 Nginx (${WIZ_ACME})"
    extra_args=(--domain "$WIZ_DOMAIN" --acme "$WIZ_ACME" --decoy-port "$WIZ_DECOY_PORT")
  fi
  panel_header '单机直连 / 确认安装'
  printf '  公网端口    TCP 443    自动恢复    开启\n'
  printf '  伪装方案    %s\n' "$summary_stealth"
  printf '  自动优化    低内存(≤1.5G)自动 Swap · PMTU · 兼容时自动安排 BBRv3\n\n'
  printf '  1. %s开始安装（推荐）%s\n' "$C_GREEN" "$C_RESET"
  printf '  2. 保留当前内核安装\n\n'
  printf '  0. 返回\n'
  while read_panel_choice '请选择' 0; do
    case $PANEL_CHOICE in
      1) kernel_args=(); break ;;
      2) kernel_args=(--stock-kernel); break ;;
      0|q|Q) return 0 ;;
      *) panel_invalid; continue ;;
    esac
  done
  (( PANEL_EXIT_REQUESTED == 0 )) || return 0
  run_panel_action install_direct "${kernel_args[@]}" "${extra_args[@]}"
}

wizard_install_entry() {
  local PANEL_CHOICE detected_ip="" summary_stealth='默认 apple.com / gs.apple.com'
  detected_ip=$(wizard_detect_ipv4 2>/dev/null || true)
  wizard_collect_stealth '中转入口' "$detected_ip" 1 1
  (( PANEL_EXIT_REQUESTED == 0 )) || return 0
  [[ $WIZ_STEALTH_MODE != cancel ]] || return 0
  local -a extra_args=()
  if [[ $WIZ_STEALTH_MODE == custom ]]; then
    summary_stealth="${WIZ_DOMAIN}${WIZ_DOMAIN_B:+ / $WIZ_DOMAIN_B} + 本地 Nginx (${WIZ_ACME})"
    extra_args=(--domain "$WIZ_DOMAIN")
    if [[ -n $WIZ_DOMAIN_B && $WIZ_DOMAIN_B != "$WIZ_DOMAIN" ]]; then
      extra_args+=(--domain-b "$WIZ_DOMAIN_B")
    fi
    extra_args+=(--acme "$WIZ_ACME" --decoy-port "$WIZ_DECOY_PORT")
  fi
  panel_header '中转入口 / 确认安装'
  printf '  伪装方案    %s\n' "$summary_stealth"
  printf '  后端同步    生成的加入码将自动同步域名伪装配置\n'
  printf '  自动优化    双线路互备(failover) + splice · 低内存 Swap · PMTU · UDP GRO · 兼容时 BBRv3\n\n'
  printf '  1. %s开始安装（按推荐最优配置）%s\n\n' "$C_GREEN" "$C_RESET"
  printf '  0. 返回\n'
  while read_panel_choice '请选择' 0; do
    case $PANEL_CHOICE in
      1) break ;;
      0|q|Q) return 0 ;;
      *) panel_invalid; continue ;;
    esac
  done
  (( PANEL_EXIT_REQUESTED == 0 )) || return 0
  run_panel_action init_entry --route failover --splice 1 "${extra_args[@]}"
}

panel_header() {
  local width bar
  panel_clear
  width=$(stty size </dev/tty 2>/dev/null) || width=""
  width=${width##* }
  [[ $width =~ ^[1-9][0-9]{0,3}$ ]] || width=40
  (( width <= 56 )) || width=56
  printf -v bar '%*s' "$((width-1))" ''
  printf '\n  %s%sTelemt%s  %sv%s%s%s\n' "$C_BOLD" "$C_CYAN" "$C_RESET" "$C_BOLD" "$TDH_VERSION" "$C_RESET" "${1:+ / $1}"
  printf '%s%s%s\n' "$C_DIM" "${bar// /─}" "$C_RESET"
}

panel_file_id() {
  if [[ ! -e $1 && ! -L $1 ]]; then
    printf 'absent'
    return
  fi
  [[ -f $1 && ! -L $1 ]] || return 1
  local digest
  digest=$(sha256sum <"$1") || return 1
  printf '%s' "${digest%% *}"
}

# The snapshot belongs to the prompt, not the lifetime of the SSH session.
panel_snapshot() {
  acquire_lock
  local manager
  manager=$(panel_file_id "$TDH_MANAGER") || die "管理器路径异常。"
  if [[ -n $PANEL_MANAGER && $manager != "$PANEL_MANAGER" ]]; then
    exec 9>&-
    info "管理器已变更，请退出后重新打开。"
    PANEL_EXIT_REQUESTED=1
    return 0
  fi
  PANEL_MANAGER=$manager
  PANEL_STATE=$(panel_file_id "$TDH_STATE") || die "状态文件类型异常。"
  if [[ $PANEL_STATE != absent ]]; then
    load_state || die "无法读取节点状态。"
  fi
  exec 9>&-
}

panel_relock_if_interactive() {
  [[ -n ${PANEL_STATE:-} ]] || return 0
  acquire_lock
  local state manager
  state=$(panel_file_id "$TDH_STATE") || die "无法核实节点状态。"
  manager=$(panel_file_id "$TDH_MANAGER") || die "无法核实管理器。"
  [[ $state == "$PANEL_STATE" && $manager == "$PANEL_MANAGER" ]] ||
    die "等待期间配置或管理器已变更，操作已取消。请重新选择。"
  if [[ $state != absent ]]; then
    load_state || die "无法重新读取节点状态。"
  fi
}

panel_invalid() {
  warn "请输入菜单中的数字。"
}

monitor_panel() {
  run_panel_action run_vps_monitor menu
}

fetch_reinstaller() {
  local ref=52b2feb001a36b028baab2eee35a3cb92b309e37
  local sha=0ff015ea6484c54b32d5054aee847e7a50af87a4c518464f0833567884077eb7
  curl -q -fsSL --proto '=https' --proto-redir '=https' --max-redirs 3 \
    --connect-timeout 10 --max-time 45 --max-filesize 1048576 --retry 1 \
    "https://raw.githubusercontent.com/bin456789/reinstall/$ref/reinstall.sh" -o reinstall.sh &&
    printf '%s  reinstall.sh\n' "$sha" | sha256sum --check --status &&
    bash -n reinstall.sh
}

generate_strong_reinstall_password() {
  local pw attempt=0
  while (( attempt < 64 )); do
    attempt=$((attempt + 1))
    pw=$(dd if=/dev/urandom bs=256 count=1 2>/dev/null | LC_ALL=C tr -dc 'A-Za-z0-9@#%+=_-' | cut -c1-16)
    if [[ ${#pw} -eq 16 && $pw =~ [A-Z] && $pw =~ [a-z] && $pw =~ [0-9] && $pw =~ [@#%+=_-] ]]; then
      printf '%s' "$pw"
      return 0
    fi
  done
  return 1
}

prepare_reinstallation() (
  local dir reinstall_pass unit_file reinstall_root
  unit_file="${TDH_SYSTEMD_DIR:-/etc/systemd/system}/$TDH_BBR_UNIT"
  reinstall_root="${TDH_REINSTALL_ROOT:-/root}"
  if [[ -e $TDH_BBR_GUARD || -L $TDH_BBR_GUARD ||
        -e $TDH_BBR_GUARD.confirming || -L $TDH_BBR_GUARD.confirming ||
        -e $unit_file || -L $unit_file ]]; then
    info "检测到待完成的内核试启动，正在自动清理以免阻塞重装…"
    if command -v systemctl >/dev/null 2>&1; then
      systemctl disable "$TDH_BBR_UNIT" >/dev/null 2>&1 || true
    fi
    rm -f -- "$TDH_BBR_GUARD" "$TDH_BBR_GUARD.confirming" "$unit_file"
    if command -v systemctl >/dev/null 2>&1; then
      systemctl daemon-reload >/dev/null 2>&1 || true
    fi
  fi
  if command -v grub-editenv >/dev/null 2>&1; then
    grub-editenv - unset next_entry >/dev/null 2>&1 || true
  fi
  trusted_local_directory "$reinstall_root" || die "请先检查 ${reinstall_root} 的权限。"
  if ! command -v curl >/dev/null || [[ ! -s /etc/ssl/certs/ca-certificates.crt ]]; then
    apt_get_with_lock_wait update -qq
    apt_get_with_lock_wait install -y --no-install-recommends ca-certificates curl
  fi
  dir=$(mktemp -d "$reinstall_root/telemt-reinstall.XXXXXXXX") || die "无法建立私有工作目录。"
  cd "$dir" || exit 1
  info "正在下载并校验重装工具…"
  if ! fetch_reinstaller; then
    rm -f -- reinstall.sh
    rmdir -- "$dir" || :
    die "下载或校验失败，未运行重装工具。"
  fi
  reinstall_pass=$(generate_strong_reinstall_password) || {
    rm -f -- reinstall.sh
    rmdir -- "$dir" || :
    die "无法生成随机强密码，未运行重装工具。"
  }
  warn "重启前取消重装可用：bash $dir/reinstall.sh reset"
  if ! bash ./reinstall.sh debian 13 --username root --password "$reinstall_pass" </dev/tty; then
    warn "准备未完成。请勿重启，先核对启动项。取消命令：bash $dir/reinstall.sh reset"
    exit 1
  fi
  ok "工具已返回成功。请先复制上方显示的 Username: root 与 Password，再手动执行 reboot 开始重装。"
  printf '重启前取消：bash %s/reinstall.sh reset\n' "$dir"
)

reinstall_panel() {
  local machine
  panel_header '危险操作 / 重装 Debian 13'
  machine=$(uname -n | LC_ALL=C tr -cd 'A-Za-z0-9._-' | cut -c1-64)
  printf '  本机        %s\n\n' "${machine:-未知}"
  warn "重装会清空系统盘所有分区和密钥，请先备份。"
  printf '  使用 bin456789/reinstall，手动重启后生效。请勿分享登录信息。\n'
  printf '  自动清理待完成的内核试启动与启动项，默认生成 root + 16 位随机强密码（无需再按回车）。\n'
  confirm_yn '确认重装？' n || { info "已取消，未执行重装。"; return 0; }
  panel_relock_if_interactive
  prepare_reinstallation
}

menu_fresh() {
  local PANEL_CHOICE arch host_brief relay_choice=2 reinstall_choice=3 default=1
  arch=$(uname -m)
  host_brief=$(panel_host_brief)
  panel_header '安装向导'
  printf '  系统        Debian 13 · %s    配置  %s\n\n' "$arch" "$host_brief"
  printf '  请选择要部署的模式：\n\n'
  if [[ $arch == x86_64 ]]; then
    printf '  1. 一台服务器       %s单机直连%s（推荐自有域名伪装）\n' "$C_GREEN" "$C_RESET"
    printf '  2. 三台服务器       %s中转集群%s（入口 + 双后端，双线路独立链接 + 自动容灾）\n\n' "$C_CYAN" "$C_RESET"
    printf '  3. 重装 Debian 13   清空系统盘\n  0. 退出\n\n'
  else
    relay_choice=1 reinstall_choice=2 default=0
    printf '  （单机直连仅支持 x86_64）\n\n'
    printf '  1. 三台服务器       %s中转集群%s（入口 + 双后端，双线路独立链接 + 自动容灾）\n\n' "$C_CYAN" "$C_RESET"
    printf '  2. 重装 Debian 13   清空系统盘\n  0. 退出\n\n'
  fi
  while read_panel_choice '请选择' "$default"; do
    if [[ $arch == x86_64 && $PANEL_CHOICE == 1 ]]; then
      wizard_install_direct
      return 0
    elif [[ $PANEL_CHOICE == "$relay_choice" ]]; then
      panel_header '三机中转'
      printf '%s\n' '  顺序        入口 → 后端 A、B → 回入口录入回执' '' \
        '  1. 安装入口       域名伪装向导 + 生成加入码' '  2. 安装后端 A     粘贴 A 加入码（自动同步伪装）' \
        '  3. 安装后端 B     粘贴 B 加入码（自动同步伪装）' '' '  0. 返回'
      while read_panel_choice '请选择' 0; do
        case $PANEL_CHOICE in
          1) wizard_install_entry ;;
          2) run_panel_action install_backend backend1 ;;
          3) run_panel_action install_backend backend2 ;;
          0|q|Q) return 0 ;;
          *) panel_invalid; continue ;;
        esac
        return 0
      done
      return 0
    elif [[ $PANEL_CHOICE == "$reinstall_choice" ]]; then
      run_panel_action reinstall_panel
      return 0
    elif [[ $PANEL_CHOICE == 0 || $PANEL_CHOICE == q || $PANEL_CHOICE == Q ]]; then
      PANEL_EXIT_REQUESTED=1
      return 0
    else
      panel_invalid
      continue
    fi
  done
}

panel_entry_health() {
  local summary
  entry_capacity || :
  if [[ -S /run/telemt-dual-hop/haproxy.sock ]] &&
      summary=$(printf 'show stat\n' | timeout 2 socat - UNIX-CONNECT:/run/telemt-dual-hop/haproxy.sock 2>/dev/null |
        awk -F, '
          $1=="telemt_a_spillover" { spill=1 }
          ($1=="telemt_a" || $1=="telemt_a_spillover" || $1=="telemt_b") && ($2=="vps1" || $2=="vps2") {
            if (++rows[$1,$2]>1) invalid[$2]=1
            seen[$2]++
            if ($18 ~ /^UP( |$)/) up[$2]++
          }
          function health(name) {
            if (invalid[name] || seen[name]!=2+spill) return "未核实"
            return up[name]==2+spill ? "正常" : "请检查"
          }
          END {print health("vps1"), health("vps2")}'); then
    printf '  后端 A      %s\n  后端 B      %s\n' "${summary% *}" "${summary#* }"
  else
    printf '  后端状态    未核实\n'
  fi
}

panel_summary() {
  local unit role active monitor=未绑定 server='' host_brief decoy_desc="" domain_desc=""
  local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
  local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
  local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
  case $TDH_ROLE in
    entry) unit=telemt-dual-hop-haproxy.service role=中转入口 ;;
    direct) unit=$TDH_DIRECT_UNIT role=单机直连 ;;
    backend1|backend2)
      unit=telemt-dual-hop-telemt.service role='后端 A'
      if [[ $TDH_ROLE == backend2 ]]; then role='后端 B'; fi ;;
  esac
  if [[ -f /var/lib/telemt-monitor/settings.json ]]; then
    monitor=已停止
    if timeout 2 systemctl is-active --quiet telemt-monitor.timer 2>/dev/null; then monitor=采集中; fi
    server=$(monitor_command name 2>/dev/null) || server=''
  fi
  if [[ -f ${TDH_BASE}/stealth.conf ]]; then
    load_stealth_policy 2>/dev/null || true
  fi
  host_brief=$(panel_host_brief)
  printf '  节点        %s%s    %s%s%s\n' "$role" "${server:+ · $server}" "$C_DIM" "$host_brief" "$C_RESET"
  active=$(timeout 2 systemctl show -p ActiveState --value "$unit" 2>/dev/null) || active=unknown
  case $active in
    active) printf '  代理        %s● 运行中%s\n' "$C_GREEN" "$C_RESET" ;;
    activating|deactivating) printf '  代理        %s● 状态切换中%s\n' "$C_YELLOW" "$C_RESET" ;;
    failed|inactive) printf '  代理        %s● 未运行%s\n' "$C_RED" "$C_RESET" ;;
    *) printf '  代理        %s● 状态未核实%s\n' "$C_YELLOW" "$C_RESET" ;;
  esac
  if (( STEALTH_ACTIVE )) && [[ -n $STEALTH_DOMAIN_A ]]; then
    domain_desc="${STEALTH_DOMAIN_A}"
    if [[ $TDH_ROLE != direct && -n ${STEALTH_DOMAIN_B:-} && $STEALTH_DOMAIN_B != "$STEALTH_DOMAIN_A" ]]; then
      domain_desc="${STEALTH_DOMAIN_A} / ${STEALTH_DOMAIN_B}"
    fi
    if [[ $STEALTH_DECOY_MODE == local_nginx ]]; then
      local days=""
      if [[ -f ${TDH_BASE}/decoy/fullchain.pem ]]; then
        days=$(stealth_python cert-days "${TDH_BASE}/decoy/fullchain.pem" 2>/dev/null || echo -1)
        if [[ $days =~ ^[0-9]+$ ]]; then decoy_desc=" · 本地 Nginx（证书剩 ${days} 天）"; else decoy_desc=" · 本地 Nginx"; fi
      else
        decoy_desc=" · 内网 Nginx (${STEALTH_DECOY_HOST}:${STEALTH_DECOY_PORT})"
      fi
    fi
  else
    domain_desc="${TDH_DOMAIN_A}（默认模板）"
  fi
  quality_last_check
  maintenance_notices
  printf '  伪装        %s%s\n' "$domain_desc" "$decoy_desc"
  if [[ $TDH_ROLE == entry ]]; then
    panel_entry_health
    panel_bbr_status
  elif [[ $TDH_ROLE == direct ]]; then
    panel_bbr_status
  elif [[ $TDH_ROLE == backend* ]]; then
    if wireguard_handshake_is_fresh "$WG_INTERFACE"; then
      printf '  中转隧道    %s最近已握手%s\n' "$C_GREEN" "$C_RESET"
    else
      printf '  中转隧道    %s请检查%s\n' "$C_YELLOW" "$C_RESET"
    fi
  fi
  printf '  监控        %s\n\n' "$monitor"
}

panel_run_health_check() {
  diagnose --panel || true
  if [[ $TDH_ROLE == direct || $TDH_ROLE == entry ]]; then
    local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
    local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
    if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
    if (( STEALTH_ACTIVE )); then
      printf '\n'
      run_stealth_check || warn "线路 A 部分伪装探测项有提醒，请查看上方说明。"
      if [[ $TDH_ROLE == entry && -n ${STEALTH_DOMAIN_B:-} && $STEALTH_DOMAIN_B != "${STEALTH_DOMAIN_A:-$TDH_DOMAIN_A}" ]]; then
        run_stealth_check --domain "$STEALTH_DOMAIN_B" --port "$PORT_B" || warn "线路 B 部分伪装探测项有提醒，请查看上方说明。"
      fi
    fi
  fi
}

panel_restart_service() {
  load_state || die "尚未安装。"
  require_current_state
  if [[ $TDH_ROLE == entry ]]; then
    local STEALTH_ACTIVE=0 STEALTH_DOMAIN_A="" STEALTH_DOMAIN_B="" STEALTH_LINK_HOST=""
    local STEALTH_DECOY_MODE=none STEALTH_DECOY_HOST=127.0.0.1 STEALTH_DECOY_PORT=8443
    local STEALTH_UNKNOWN_SNI_ACTION=auto STEALTH_NON_TLS_FALLBACK=0 STEALTH_TLS_TICKETS=0 STEALTH_TIMING_NORM=0
    if [[ -f ${TDH_BASE}/stealth.conf ]]; then load_stealth_policy 2>/dev/null || true; fi
    haproxy -c -f "$TDH_HAPROXY_CFG" >/dev/null || die "HAProxy 配置校验失败，未重启服务。"
    warn "正在重启入口 HAProxy 服务，现有连接会短暂断开。"
    systemctl start wg-quick@tdh1.service wg-quick@tdh2.service || die "WireGuard 隧道启动失败，请检查日志。"
    systemctl restart telemt-dual-hop-haproxy.service || die "HAProxy 重启失败。"
    if [[ $STEALTH_DECOY_MODE == local_nginx ]] && systemctl list-unit-files nginx.service >/dev/null 2>&1; then
      systemctl restart nginx.service || warn "Nginx 伪装站重启失败，请检查 nginx 状态。"
    fi
    wait_haproxy_backends || die "HAProxy 重启后后端未全部就绪。"
    ok "入口服务已重启并就绪。"
  else
    recover_backend --restart
  fi
}

panel_health_menu() {
  local PANEL_CHOICE tls_need='' tls_choice=5
  if [[ $TDH_ROLE == backend* ]]; then tls_choice=4; fi
  tls_need=$(tls_maintenance_needed || true)
  panel_header '故障检查与服务恢复'
  printf '  1. 一键健康检查\n'
  printf '  2. 重启代理服务（会短暂断开现有连接）\n'
  printf '  3. 查看最近 30 分钟的线路质量\n'
  if [[ $TDH_ROLE == entry || $TDH_ROLE == direct ]]; then
    printf '  4. 经本机代理检查 Telegram 应答\n'
  fi
  case $tls_need in
    refresh-tls) printf '  %s. 修复旧版 TLS 票据（维护窗口）\n' "$tls_choice" ;;
    rollback-tls) printf '  %s. 恢复中断的 TLS 维护\n' "$tls_choice" ;;
  esac
  printf '\n'
  printf '  0. 返回\n'
  while read_panel_choice '请选择' 0; do
    case $PANEL_CHOICE in
      1) panel_header '一键健康检查'; run_panel_action panel_run_health_check; return 0 ;;
      3) panel_header '线路质量'; run_panel_action panel_quality_view; return 0 ;;
      4)
        if [[ $TDH_ROLE == entry || $TDH_ROLE == direct ]]; then
          panel_header 'Telegram 应答检查'; run_panel_action business_check; return 0
        elif [[ -n $tls_need ]]; then
          if confirm_yn '确认执行 TLS 维护（必要时会重启本机核心，中转后端需先排空）？' n; then
            panel_header 'TLS 兼容性维护'
            run_panel_action manage_core "$tls_need" --maintenance
          fi
          return 0
        else
          panel_invalid; continue
        fi ;;
      5)
        if [[ $TDH_ROLE == backend* || -z $tls_need ]]; then panel_invalid; continue; fi
        if confirm_yn '确认执行 TLS 维护（必要时会重启本机核心，中转后端需先排空）？' n; then
          panel_header 'TLS 兼容性维护'
          run_panel_action manage_core "$tls_need" --maintenance
        fi
        return 0 ;;
      2)
        if confirm_yn '确认重启代理服务（会短暂断开现有连接）？' n; then
          panel_header '重启代理服务'
          run_panel_action panel_restart_service
        fi
        return 0 ;;
      0|q|Q) return 0 ;;
      *) panel_invalid; continue ;;
    esac
  done
}

panel_pairing() {
  local PANEL_CHOICE a=待接入 b=待接入
  panel_header '中转配对'
  if [[ $B1_REGISTERED == 1 ]]; then a=已配对; fi
  if [[ $B2_REGISTERED == 1 ]]; then b=已配对; fi
  printf '  后端 A  %s    后端 B  %s\n\n' "$a" "$b"
  if [[ $B1_REGISTERED != 1 || $B2_REGISTERED != 1 ]]; then
    printf '%s\n' '  在后端运行同一安装命令，选三台。' \
      '  用对应加入码安装后，回这里录入回执。' '' \
      '  1. 查看未用加入码（过期会更新）' '  2. 录入后端回执'
  else
    printf '  1. 重试启用入口\n'
  fi
  printf '  0. 返回\n'
  while read_panel_choice '请选择' 0; do
    case $PANEL_CHOICE:$B1_REGISTERED:$B2_REGISTERED in
      0:*|q:*|Q:*) return 0 ;;
      1:1:1) run_panel_action complete_entry ;;
      *:1:1) panel_invalid; continue ;;
      1:*) run_panel_action show_join_codes ;;
      2:*) run_panel_action register_response ;;
      *) panel_invalid; continue ;;
    esac
    return 0
  done
}

menu_existing() {
  local PANEL_CHOICE first='查看代理链接'
  panel_header '控制面板'
  if ! state_is_current; then
    warn '检测到不兼容的旧配置。请使用兼容版本，现有服务和配置已保留。'
    PANEL_EXIT_REQUESTED=1
    return 0
  fi
  if [[ $INSTALL_PHASE == installing || $INSTALL_PHASE == activating ||
        $INSTALL_PHASE == keeping || $INSTALL_PHASE == kept || $INSTALL_PHASE == restoring ]]; then
    local -a next
    case $INSTALL_PHASE in
      keeping) next=(retain_services keep); printf '  1. 继续停用，保留原配置\n' ;;
      kept|restoring) next=(retain_services restore); printf '  1. 使用保留的配置恢复服务\n' ;;
      *) next=(continue_install); printf '  1. 继续未完成的安装，沿用原密钥\n' ;;
    esac
    printf '  2. 完全卸载（删除配置与密钥）\n  3. 重装 Debian 13\n  0. 退出\n'
    while read_panel_choice '请选择' 0; do
      case $PANEL_CHOICE in
        1) run_panel_action "${next[@]}" ;;
        2) run_panel_action uninstall_all ;;
        3) run_panel_action reinstall_panel ;;
        0|q|Q) PANEL_EXIT_REQUESTED=1 ;;
        *) panel_invalid; continue ;;
      esac
      return 0
    done
    return 0
  fi
  if [[ $TDH_ROLE == entry && ( $B1_REGISTERED != 1 || $B2_REGISTERED != 1 ) ]]; then
    first='继续配对'
    printf '  节点        中转入口\n  代理        等待后端配对\n\n'
  else
    panel_summary
    if [[ $TDH_ROLE == backend* ]]; then first='查看配对回执'; fi
  fi
  if [[ $TDH_ROLE == backend* ]]; then
    printf '  1. %s\n' "$first"
    printf '  2. 实时测速\n'
    printf '  3. TG Bot 监控\n'
    printf '  4. 故障检查 / 重启服务\n'
    printf '  5. 检查更新\n'
    printf '  6. 卸载代理\n'
    printf '  7. 重装 Debian 13\n\n'
    printf '  0. 退出\n'
    while read_panel_choice '请选择' 0; do
      case $PANEL_CHOICE in
        1)
          panel_header '后端回执'
          printf '  复制下方回执，回入口录入。\n\n'
          run_panel_action backend_response_again ;;
        2) panel_header '网络状态'; run_panel_action speed_panel ;;
        3) monitor_panel ;;
        4) panel_health_menu ;;
        5)
          panel_header '检查更新'
          printf '  正在核对签名版本…\n\n'
          run_panel_action update_manager ;;
        6) run_panel_action uninstall_all ;;
        7) run_panel_action reinstall_panel ;;
        0|q|Q) PANEL_EXIT_REQUESTED=1 ;;
        *) panel_invalid; continue ;;
      esac
      return 0
    done
    return 0
  fi
  printf '  1. %s\n' "$first"
  printf '  2. 实时测速\n'
  printf '  3. 配置 / 更换伪装域名\n'
  printf '  4. TG Bot 监控\n'
  printf '  5. 故障检查 / 重启服务\n'
  printf '  6. 检查更新\n'
  printf '  7. 卸载代理\n'
  printf '  8. 重装 Debian 13\n\n'
  printf '  0. 退出\n'
  while read_panel_choice '请选择' 0; do
    case $PANEL_CHOICE in
      1)
        case $TDH_ROLE in
          entry)
            if [[ $B1_REGISTERED == 1 && $B2_REGISTERED == 1 ]]; then
              panel_header '代理链接'
              printf '  复制代理链接到 Telegram。请妥善保管。\n\n'
              run_panel_action show_links
            else
              panel_pairing
            fi ;;
          direct)
            panel_header '代理链接'
            printf '  复制下方链接到 Telegram。请妥善保管。\n\n'
            run_panel_action show_links ;;
        esac ;;
      2) panel_header '网络状态'; run_panel_action speed_panel ;;
      3)
        local role_name='单机伪装' dual_flag=0
        if [[ $TDH_ROLE == entry ]]; then role_name='入口伪装' dual_flag=1; fi
        wizard_collect_stealth "$role_name" "$ENTRY_PUBLIC_IP" 0 "$dual_flag"
        (( PANEL_EXIT_REQUESTED == 0 )) || return 0
        [[ $WIZ_STEALTH_MODE != custom ]] || run_panel_action apply_stealth_wizard_existing "$WIZ_DOMAIN" "$WIZ_ACME" "$WIZ_DECOY_PORT" "$WIZ_DOMAIN_B" ;;
      4) monitor_panel ;;
      5) panel_health_menu ;;
      6)
        panel_header '检查更新'
        printf '  正在核对签名版本…\n\n'
        run_panel_action update_manager ;;
      7) run_panel_action uninstall_all ;;
      8) run_panel_action reinstall_panel ;;
      0|q|Q) PANEL_EXIT_REQUESTED=1 ;;
      *) panel_invalid; continue ;;
    esac
    return 0
  done
}

control_panel() {
  local PANEL_EXIT_REQUESTED=0 PANEL_MANAGER='' PANEL_STATE=''
  PANEL_TTY_ACTIVE=1
  restore_panel_tty
  while (( PANEL_EXIT_REQUESTED == 0 )); do
    restore_panel_tty
    panel_snapshot
    (( PANEL_EXIT_REQUESTED == 0 )) || return 0
    if [[ $PANEL_STATE == absent ]]; then
      menu_fresh
      # A successful fresh install also creates the manager.
      if [[ -f $TDH_STATE ]]; then PANEL_MANAGER=''; fi
    else
      menu_existing
    fi
  done
}

self_test() {
  local tmp release_fixture selected_port expected_a expected_b full_a full_b normalized
  tmp=$(mktemp -d)
  release_fixture="${tmp}/release.sh"
  printf 'readonly TDH_VERSION="9.8.7"\nreadonly TDH_CONFIG_SCHEMA="5"\nreadonly TDH_PROTOCOL_VERSION="1.2.1"\n' >"$release_fixture"
  [[ $(extract_release_value "$release_fixture" TDH_VERSION) == 9.8.7 ]] || die "更新版本解析测试失败。"
  [[ $(extract_release_value "$release_fixture" TDH_CONFIG_SCHEMA) == 5 ]] || die "更新架构解析测试失败。"
  CONFIG_SCHEMA=$TDH_CONFIG_SCHEMA INSTALLED_VERSION=1.2.1
  PORT_A=$TDH_PUBLIC_PORT PORT_B=$TDH_PUBLIC_PORT
  [[ $INSTALLED_VERSION != "$TDH_VERSION" ]] || die "版本兼容性测试样本无效。"
  state_is_current || die "旧管理器版本的配置兼容性测试失败。"
  TDH_ROLE=direct PORT_B='' state_is_current || die "单机配置兼容性测试失败。"
  CONFIG_SCHEMA=4
  if state_is_current; then die "不兼容配置架构被错误接受。"; fi
  port_is_free_udp() { [[ $1 == 51823 ]]; }
  select_wireguard_port selected_port 51821 >/dev/null 2>&1
  [[ $selected_port == 51823 ]] || die "WireGuard 自动端口顺延测试失败。"
  CONFIG_SCHEMA=$TDH_CONFIG_SCHEMA CLUSTER_ID="00112233445566778899aabb" ENTRY_PUBLIC_IP="203.0.113.10"
  PORT_A=443 PORT_B=443 SECRET_A="00112233445566778899aabbccddeeff"
  SECRET_B="ffeeddccbbaa99887766554433221100" JOIN_CREATED=1700000000 JOIN_EXPIRES=4102444800
  ENROLL_TOKEN_B1="$(printf 'ab%.0s' {1..32})" ENROLL_TOKEN_B2="$(printf 'cd%.0s' {1..32})"
  expected_a="ee${SECRET_A}$(printf '%s' "$TDH_DOMAIN_A" | od -An -tx1 | tr -d ' \n')"
  expected_b="ee${SECRET_B}$(printf '%s' "$TDH_DOMAIN_B" | od -An -tx1 | tr -d ' \n')"
  full_a="tg://proxy?server=${ENTRY_PUBLIC_IP}&port=443&secret=${expected_a}"
  full_b="tg://proxy?server=${ENTRY_PUBLIC_IP}&port=443&secret=${expected_b}"
  normalized=$(normalize_and_validate_link "$full_a" 443 "$SECRET_A" "$TDH_DOMAIN_A")
  [[ $normalized == https://t.me/proxy\?* ]] || die "链接单元测试失败。"
  normalize_and_validate_link "$full_b" 443 "$SECRET_B" "$TDH_DOMAIN_B" >/dev/null || \
    die "线路 B 域名单元测试失败。"
  if normalize_and_validate_link "$full_b" 443 "$SECRET_B" "$TDH_DOMAIN_A" >/dev/null 2>&1; then
    die "错误 SNI 被链接校验接受。"
  fi
  validate_ipv4 203.0.113.10
  validate_public_ipv4 8.8.8.8
  if validate_public_ipv4 10.0.0.1 || validate_public_ipv4 203.0.113.10; then
    die "公网 IPv4 单元测试失败。"
  fi
  validate_port 443
  validate_hex32 "$SECRET_A"
  all_apple_owned_ipv4 17.0.0.1 17.255.255.254
  if all_apple_owned_ipv4 17.0.0.1 101.72.204.55; then die "非 Apple 地址被错误接受。"; fi
  if validate_port 70000; then die "端口单元测试失败。"; fi
  rm -rf "$tmp"
  ok "内置单元测试通过。"
}

main() {
  case ${1:-} in
    -h|--help) usage; return ;;
    --self-test) self_test; return ;;
    --apply-wg-offload) validate_runtime_paths; require_root; load_state || return 0; apply_wg_nic_offload; return 0 ;;
    --post-update-migrate) return 0 ;; # Pre-2.6.1 interactive updater calls again after commit.
    version|--version|-v) printf 'Telemt Dual-Hop %s\n' "$TDH_VERSION"; return ;;
  esac
  validate_runtime_paths
  require_root
  check_os
  if [[ ${1:-} == --check-local-state ]]; then
    load_state || die "找不到本机配置。"
    require_current_state
    [[ $INSTALL_PHASE == ready ]] || die "本机安装未完成。"
    # Signed v2.2.4/v2.2.5 managers call this again after replacing the file.
    # The staging path is read-only; only the installed update can migrate.
    if [[ ${BASH_SOURCE[0]} == "$TDH_MANAGER" &&
          -f $TDH_BASE/manager-update/journal ]]; then
      local direction
      direction=$(manager_transaction direction) || die "无法核实更新事务。"
      if [[ $direction == forward ]]; then
        if [[ $TDH_ROLE == entry ]]; then backend_maintenance upgrade-protection ''; fi
        post_update_migrate
        maintenance_notices
      fi
    fi
    return
  fi
  if [[ ${1:-} == --monitor-tick ]]; then monitor_command tick; return; fi
  if [[ ${1:-} == --quality-tick ]]; then
    [[ ! -e $TDH_BASE/manager-update/journal && -f $TDH_STATE ]] || return 0
    load_state || return 0
    require_current_state
    [[ $INSTALL_PHASE == ready ]] || return 0
    quality_command tick
    return
  fi
  if [[ ${1:-} == probe || ${1:-} == quality ]]; then
    [[ ! -e $TDH_BASE/manager-update/journal ]] || die "管理器更新未完成，请先输入 a 恢复。"
    acquire_lock
    load_state || die "尚未安装。"
    require_current_state
    [[ $INSTALL_PHASE == ready ]] || die "请先完成安装。"
    if [[ $1 == probe ]]; then
      (( $# == 1 )) || die "用法：a probe"
      if ! business_check; then exit 1; fi
    else
      (( $# <= 2 )) && [[ ${2:-show} != tick ]] || die "用法：a quality [sample|on|off]"
      quality_command "${2:-show}"
    fi
    return
  fi
  if [[ ${1:-} == --monitor-legacy-hook ]]; then monitor_command legacy-hook; return; fi
  if [[ ${1:-} == --direct-watch ]]; then
    direct_watch
    return
  fi
  if [[ ${1:-} == speed && $# == 1 ]]; then
    speed_report
    return
  fi
  if [[ ${1:-} == perf ]]; then
    (( $# <= 2 )) || die "用法：a perf [2-30]"
    performance_report "${2:-5}"
    return
  fi
  # Ordinary status reads avoid the manager lock. An interrupted update retains
  # the existing journal recovery path before any installed command continues.
  if [[ ${1:-} == status && ! -e $TDH_BASE/manager-update/journal && ! -L $TDH_BASE/manager-update/journal ]]; then
    show_status
    return
  fi
  if [[ ${1:-} == --queue-service ]]; then
    if (( $# != 2 )) || [[ $2 != apply && $2 != remove ]]; then
      die "内部队列钩子参数无效。"
    fi
    # This is called by wg-quick while an operator may hold the manager lock.
    # The Python controller has its own flock. A hook failure is ignored by
    # systemd's '-' prefix so optional tuning cannot fail the tunnel itself.
    manage_queue "$2"
    return
  fi
  case ${1:-} in
    ""|menu|panel|monitor)
      if [[ ${1:-} != monitor || $# == 1 ]]; then
        if [[ ! -t 1 || ! -t 2 ]] || ! { : </dev/tty; } 2>/dev/null; then
          die "请使用交互式 SSH 终端打开面板。"
        fi
      fi ;;
  esac
  ensure_bootstrap_tools
  acquire_lock
  if [[ -e $TDH_BASE/manager-update/journal ]]; then manager_transaction recover; fi
  if [[ -f $TDH_STATE ]]; then
    load_state || die "无法验证已有配置。"
    require_current_state
    case ${1:-} in
      ""|menu|panel|uninstall|restore|status|diagnose|links|--confirm-bbr) ;;
      *)
        case $INSTALL_PHASE in
          kept|keeping|restoring|installing) die "上次操作未完成。请打开面板继续。" ;;
        esac ;;
    esac
    if [[ -z ${1:-} && ! -e $TDH_MANAGER ]]; then install_self; fi
  fi
  case ${1:-} in
    entry) init_entry "${@:2}" ;;
    direct) install_direct "${@:2}" ;;
    bbr-status) show_bbr_status ;;
    bbr-enable)
      load_state || die "尚未安装。"
      require_current_state
      [[ $TDH_ROLE == direct || $TDH_ROLE == entry ]] || die "BBRv3 试启动仅适用于入口或单机直连；后端保留原生内核。"
      [[ $(uname -m) == x86_64 ]] || die "BBRv3 试启动目前仅支持 x86_64。"
      prepare_bbr_kernel ;;
    bbr-stock-once) boot_stock_once ;;
    --confirm-bbr) confirm_bbr_kernel ;;
    backend1) install_backend backend1 ;;
    backend2) install_backend backend2 ;;
    register) register_response ;;
    complete) complete_entry ;;
    status) show_status ;;
    links) show_links ;;
    diagnose) diagnose ;;
    tls-check)
      if (( $# == 1 )); then
        check_entry_tls
      elif (( $# == 2 )) && [[ $2 == --maintenance ]]; then
        manage_core refresh-tls "$2"
      elif (( $# == 3 )) && [[ $2 == --rollback && $3 == --maintenance ]]; then
        manage_core rollback-tls "$3"
      else
        die "用法：a tls-check。需要修复旧票据时请参考 a status 的维护提醒。"
      fi ;;
    update|upgrade|u) update_manager "${@:2}" ;;
    update-rollback) rollback_manager ;;
    core-upgrade|core-rollback)
      (( $# == 2 )) || die "用法：a $1 --maintenance"
      manage_core "${1#core-}" "$2" ;;
    core-baseline)
      (( $# == 2 )) || die "用法：a core-baseline --maintenance"
      manage_core upgrade "$2" balanced2 ;;
    core-security2)
      (( $# == 2 )) || die "用法：a core-security2 --maintenance"
      manage_core upgrade "$2" security2.2 ;;
    core-replay1)
      (( $# == 2 )) || die "用法：a core-replay1 --maintenance"
      manage_core upgrade "$2" replay1 ;;
    backend-drain|backend-resume)
      (( $# == 2 )) || die "用法：a $1 1|2"
      backend_maintenance "${1#backend-}" "$2" ;;
    entry-health-refresh|entry-health-rollback)
      (( $# == 1 )) || die "用法：a $1"
      backend_maintenance "${1#entry-}" "" ;;
    health-refresh|health-rollback)
      (( $# == 2 )) || die "用法：a $1 --maintenance"
      if [[ $1 == health-refresh ]]; then manage_core refresh-health "$2"; else manage_core rollback-health "$2"; fi ;;
    tls-refresh|tls-rollback)
      (( $# == 2 )) && [[ $2 == --maintenance ]] || die "用法：a $1 --maintenance"
      if [[ $1 == tls-refresh ]]; then manage_core refresh-tls "$2"; else manage_core rollback-tls "$2"; fi ;;
    connect-refresh|connect-rollback)
      (( $# == 2 )) || die "用法：a $1 --maintenance"
      if [[ $1 == connect-refresh ]]; then manage_core refresh-connect "$2"; else manage_core rollback-connect "$2"; fi ;;
    recover) recover_backend "${@:2}" ;;
    swap-setup) ensure_low_ram_swap ;;
    pmtu) manage_pmtu "${@:2}" ;;
    route) manage_entry_route "${@:2}" ;;
    splice) manage_entry_splice "${@:2}" ;;
    wg-offload)
      load_state || die "尚未安装。"
      require_current_state
      post_update_migrate manual
      maintenance_notices ;;
    upstream) manage_upstream "${@:2}" ;;
    stealth) manage_stealth "${@:2}" ;;
    decoy) manage_decoy "${@:2}" ;;
    stealth-check) run_stealth_check "${@:2}" ;;
    watchdog)
      (( $# == 2 )) || die "用法：a watchdog on|off"
      if ! load_state || [[ $TDH_ROLE != direct ]]; then die "仅适用于单机直连。"; fi
      require_current_state
      case $2 in
        on) enable_direct_watch; ok "已启用单机无响应自动恢复。" ;;
        off) disable_direct_watch || die "无法停用单机自动恢复。"; ok "已关闭单机无响应自动恢复。" ;;
        *) die "用法：a watchdog on|off" ;;
      esac ;;
    monitor)
      if (( $# == 1 )); then
        local PANEL_MANAGER='' PANEL_STATE='' PANEL_EXIT_REQUESTED=0
        exec 9>&-
        panel_snapshot
        monitor_panel
      else
        exec 9>&-
        run_vps_monitor "${@:2}"
      fi ;;
    queue)
      shift
      case ${1:-} in
        enable|disable|status) manage_queue "$@" ;;
        *) die "用法：a queue status | enable <发送Mbps> <路径Mbps> --experimental --maintenance | disable --maintenance" ;;
      esac ;;
    uninstall)
      if [[ $# == 2 && $2 == --keep ]]; then
        local confirm
        read -r -p "停用代理和监控，保留本机配置。请输入 KEEP 确认：" confirm </dev/tty || return 1
        [[ $confirm == KEEP ]] || return 1
        retain_services keep
      elif [[ $# == 1 ]]; then uninstall_all
      else die "用法：a uninstall [--keep]"; fi ;;
    restore) retain_services restore ;;
    ""|menu|panel) exec 9>&-; control_panel ;;
    *) usage; die "未知命令：$1" ;;
  esac
}

if [[ ${TDH_SOURCE_ONLY:-0} != 1 ]]; then
  main "$@"
fi

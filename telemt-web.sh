#!/usr/bin/env bash
# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)
# Architecture: HTTP-01 (default, zero token, ephemeral TCP 80) or CF DNS-01 wildcard
#               -> Nginx (X25519/P-256, 2h rolling tickets, H2 GOAWAY, zero 502 race)
#               -> Loopback Telemt 3.5.18+tdh.web4 (zero caps, core.env patch controls)
#               -> Hardened MiddleProxy/Direct DC -> 3-tier unique/mirror decoy site
set -Eeuo pipefail

readonly TDH_WEB_VERSION='3.2.2'
readonly TDH_WEB_CORE_VERSION='3.5.18+tdh.web4'
# Pinned Telemt 3.5.18 commit for CI build verification (tools/build_v3_web_core.py)
# shellcheck disable=SC2034
readonly TDH_WEB_CORE_COMMIT='70e3eccf4f67c69ff7c43c59b5d8000c1a14c046'
# Pinned M3 GitHub Actions CI build (run 53325359108) for 3.5.18+tdh.web4
# shellcheck disable=SC2034
readonly TDH_WEB_CORE_SHA256='614e5a57fc6170fba50c7dcebbde772eb82f96243f3c5304f4286e4ff31ea7b0'
# shellcheck disable=SC2034
readonly TDH_WEB_CORE_ARCHIVE_SHA256='0f186085db699341b0539a3b6154839a670b7d015bee10b38901321f2a460c5b'

TDH_WEB_DIR="${TDH_WEB_DIR:-/etc/telemt-web}"
TDH_WEB_STATE="${TDH_WEB_STATE:-${TDH_WEB_DIR}/state.env}"
TDH_WEB_USERS="${TDH_WEB_USERS:-${TDH_WEB_DIR}/users.json}"
TDH_WEB_CONFIG="${TDH_WEB_CONFIG:-${TDH_WEB_DIR}/telemt.toml}"
TDH_WEB_CORE_ENV="${TDH_WEB_CORE_ENV:-${TDH_WEB_DIR}/core.env}"
TDH_WEB_TICKETS_DIR="${TDH_WEB_TICKETS_DIR:-${TDH_WEB_DIR}/tickets}"
TDH_WEB_API_TOKEN="${TDH_WEB_API_TOKEN:-${TDH_WEB_DIR}/api.token}"
TDH_WEB_CF_TOKEN="${TDH_WEB_CF_TOKEN:-${TDH_WEB_DIR}/cf.token}"
TDH_WEB_CF_INI="${TDH_WEB_CF_INI:-${TDH_WEB_DIR}/cloudflare.ini}"
TDH_WEB_HOOKS_DIR="${TDH_WEB_HOOKS_DIR:-${TDH_WEB_DIR}/hooks}"
TDH_WEB_CORE_URL="${TDH_WEB_CORE_URL:-https://github.com/bababoyi6/ba/releases/download/telemt-core-3.5.18-tdh.web4/telemt-3.5.18-tdh.web4-x86_64-linux-gnu-install.tar.gz}"
TDH_WEB_SCRIPT_URL="${TDH_WEB_SCRIPT_URL:-https://raw.githubusercontent.com/bababoyi6/ba/main/telemt-web.sh}"
TDH_WEB_QUALITY_DIR="${TDH_WEB_QUALITY_DIR:-${TDH_WEB_DIR}/quality}"
TDH_WEB_BACKUP_DIR="${TDH_WEB_BACKUP_DIR:-${TDH_WEB_DIR}/backups}"
TDH_WEB_AUTO_STATE="${TDH_WEB_AUTO_STATE:-${TDH_WEB_DIR}/auto-maintain.state}"
TDH_WEB_WORK_DIR="${TDH_WEB_WORK_DIR:-/var/lib/telemt-web}"
TDH_WEB_BIN="${TDH_WEB_BIN:-/usr/local/bin/telemt-web-core}"
TDH_WEB_SELF="${TDH_WEB_SELF:-/usr/local/bin/telemt-web}"
TDH_WEB_SHORTCUT="${TDH_WEB_SHORTCUT:-/usr/local/bin/a}"
TDH_WEB_UNIT="${TDH_WEB_UNIT:-/etc/systemd/system/telemt-web.service}"
TDH_WEB_UNIT_NAME='telemt-web.service'
TDH_WEB_NGINX_MAP="${TDH_WEB_NGINX_MAP:-/etc/nginx/conf.d/00-telemt-web-map.conf}"
TDH_WEB_NGINX_SITE="${TDH_WEB_NGINX_SITE:-/etc/nginx/sites-available/telemt-web.conf}"
TDH_WEB_NGINX_ENABLED="${TDH_WEB_NGINX_ENABLED:-/etc/nginx/sites-enabled/telemt-web.conf}"
TDH_WEB_NGINX_DEFAULT="${TDH_WEB_NGINX_DEFAULT:-/etc/nginx/sites-enabled/default}"
TDH_WEB_DEPLOY_HOOK="${TDH_WEB_DEPLOY_HOOK:-/etc/letsencrypt/renewal-hooks/deploy/telemt-web-reload.sh}"
TDH_WEB_DECOY_DIR="${TDH_WEB_DECOY_DIR:-/var/www/telemt-web-decoy}"
TDH_WEB_SYSCTL_FILE="${TDH_WEB_SYSCTL_FILE:-/etc/sysctl.d/90-telemt-web.conf}"
TDH_WEB_MODULES_FILE="${TDH_WEB_MODULES_FILE:-/etc/modules-load.d/telemt-web.conf}"
TDH_WEB_NFT_FILE="${TDH_WEB_NFT_FILE:-/etc/nftables.d/telemt-web.nft}"
TDH_WEB_MONITOR_DIR="${TDH_WEB_MONITOR_DIR:-${TDH_WEB_DIR}/monitor}"
TDH_WEB_WATCH_SERVICE="${TDH_WEB_WATCH_SERVICE:-/etc/systemd/system/telemt-web-watch.service}"
TDH_WEB_WATCH_TIMER="${TDH_WEB_WATCH_TIMER:-/etc/systemd/system/telemt-web-watch.timer}"
TDH_WEB_WATCH_TIMER_NAME='telemt-web-watch.timer'
TDH_WEB_FQ_SERVICE="${TDH_WEB_FQ_SERVICE:-/etc/systemd/system/telemt-web-fq.service}"
TDH_WEB_TICKET_SCRIPT="${TDH_WEB_TICKET_SCRIPT:-/usr/local/bin/telemt-web-rotate-tickets}"
TDH_WEB_TICKET_SERVICE="${TDH_WEB_TICKET_SERVICE:-/etc/systemd/system/telemt-web-ticket-rotate.service}"
TDH_WEB_TICKET_TIMER="${TDH_WEB_TICKET_TIMER:-/etc/systemd/system/telemt-web-ticket-rotate.timer}"
TDH_WEB_BBR_KERNEL='6.18.67-x64v1-xanmod1'
TDH_WEB_BBR_DEB="linux-image-${TDH_WEB_BBR_KERNEL}_${TDH_WEB_BBR_KERNEL}-0~20261206.g3eb5ab7_amd64.deb"
TDH_WEB_BBR_SHA256='972093d0c6f3149adbbed500dc052e59d624acb114c1fcd7296b4e9f235fcbc7'
TDH_WEB_BBR_GUARD="${TDH_WEB_BBR_GUARD:-/etc/default/grub.d/99-telemt-web-kernel.cfg}"
TDH_WEB_BBR_UNIT_NAME='telemt-web-bbr-confirm.service'
TDH_WEB_BBR_UNIT="${TDH_WEB_BBR_UNIT:-/etc/systemd/system/${TDH_WEB_BBR_UNIT_NAME}}"
TDH_WEB_BBR_STOCK_FILE="${TDH_WEB_BBR_STOCK_FILE:-${TDH_WEB_DIR}/stock-kernel}"

# Runtime state defaults
WEB_PUBLIC_IP=''
WEB_ROOT_DOMAIN=''
WEB_DOMAIN=''
WEB_ZONE_ID=''
WEB_BASE_PATH=''
WEB_CERT_PATH=''
WEB_KEY_PATH=''
WEB_CERT_MODE='http01'
WEB_PORT=18080
WEB_DECOY_PORT=18081
WEB_API_PORT=9091
WEB_DECOY_MODE='generated'
WEB_DECOY_ARCHETYPE='auto'
WEB_DECOY_PATH=''
WEB_DECOY_MIRROR_URL=''
WEB_USE_ME=1
WEB_HTTP3=0
WEB_PQ_TLS=0
WEB_PADDING=1
WEB_WINDOW_COALESCE=262144
WEB_DOWNLINK_COALESCE_MS=3
WEB_CARRIER='https'
WEB_RAM_MB=1024
WEB_LEAK_THRESHOLD=4
WEB_PHASE='new'
CORE_BINARY_UPDATED=0

# ---------------------------------------------------------------------------
# Logging & Terminal Helpers
# ---------------------------------------------------------------------------
info() { printf '[Telemt WEB] %s\n' "$*"; }
ok()   { printf '[OK] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

confirm_yn() {
  local prompt=$1 default=${2:-n} reply=''
  if [[ ! -t 0 ]]; then
    [[ $default == y ]]
    return
  fi
  if [[ $default == y ]]; then
    printf '%s [Y/n]: ' "$prompt"
  else
    printf '%s [y/N]: ' "$prompt"
  fi
  IFS= read -r reply || reply=''
  reply=${reply,,}
  if [[ -z $reply ]]; then
    [[ $default == y ]]
    return
  fi
  [[ $reply == y || $reply == yes ]]
}

prompt_line() {
  local prompt=$1 default=${2:-} val=''
  if [[ -n $default ]]; then
    printf '%s [%s]: ' "$prompt" "$default" >&2
  else
    printf '%s: ' "$prompt" >&2
  fi
  IFS= read -r val || val=''
  val=${val//$'\r'/}
  val=${val#"${val%%[![:space:]]*}"}
  val=${val%"${val##*[![:space:]]}"}
  if [[ -z $val ]]; then val=$default; fi
  printf '%s' "$val"
}

prompt_secret() {
  local prompt=$1 val=''
  printf '%s: ' "$prompt" >&2
  IFS= read -rs val || val=''
  printf '\n' >&2
  val=${val//$'\r'/}
  printf '%s' "$val"
}

write_private_file() {
  local dest=$1 mode=${2:-0600} parent tmp
  parent=$(dirname -- "$dest")
  if [[ ! -d $parent ]]; then
    mkdir -p -- "$parent"
    chmod 0700 -- "$parent"
  fi
  tmp=$(mktemp "${parent}/.tmp.XXXXXX")
  cat >"$tmp"
  chmod "$mode" "$tmp"
  mv -f -- "$tmp" "$dest"
}

rand_hex() {
  local nbytes=${1:-16}
  python3 -c "import secrets; print(secrets.token_hex(${nbytes}))"
}

# ---------------------------------------------------------------------------
# Embedded Pure-Python 3 Stdlib Modules (managed by tools/embed_web_runtime.py)
# ---------------------------------------------------------------------------
py_web_config() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_CONFIG_PY'
"""Telemt WEB v3.0 configuration, limits accounting, capability derivation,
link builder, and zero-capability systemd unit generator. Stdlib only; no secrets in argv."""
import argparse
import base64
import hashlib
import hmac
import ipaddress
import json
import os
import re
import sys
import urllib.parse

FQDN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
USERNAME_RE = re.compile(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$')
HEX32_RE = re.compile(r'^[0-9a-f]{32}$')
BASE_PATH_SEG_RE = re.compile(r'^[A-Za-z0-9][A-Za-z0-9._-]*$')
SAFE_PATH_RE = re.compile(r'^/[A-Za-z0-9._/-]+$')

WEB_CAPABILITY_CONTEXT_V1 = b'tdesktop-web-proxy-bridge-v1\n'
WEB_CAPABILITY_CONTEXT_V2 = b'tdesktop-web-proxy-bridge-v2\n'

# Constants matching Telemt 3.5.18 src/config/load/validate_web/memory.rs
WEB_DEBUG_RENDERERS = 2
WEB_DEBUG_STATUS_PAGE_BYTES = 8 * 1024 * 1024
WEB_DEBUG_GROUP_SCRATCH_BYTES = 4 * 1024 * 1024
WEB_CARRIER_LEARNING_ENTRY_BYTES = 512
WEB_LANE_STATE_BYTES = 1024
WEB_OVERLOAD_CONNECTION_BYTES = 4 * 1024
WEB_CAPABILITY_INDEX_ENTRY_BYTES = 64
MAX_WEB_MEMORY_ENVELOPE_BYTES = 4 * 1024 * 1024 * 1024
USIZE_BYTES = 8

ALLOWED_CARRIERS = ('https', 'https-lanes', 'websocket', 'websocket-lanes')
ALLOWED_AGGRESSIVENESS = ('conservative', 'balanced', 'aggressive')
ALLOWED_JITTER_DISTS = ('uniform', 'triangular')


def validate_fqdn(value):
    if not isinstance(value, str):
        raise ValueError('域名必须是字符串')
    host = value.strip().rstrip('.').lower()
    if len(host) > 253 or not FQDN_RE.fullmatch(host):
        raise ValueError(f'域名格式无效：{value}')
    return host


def validate_ipv4(value):
    if not isinstance(value, str):
        raise ValueError('IPv4 地址必须是字符串')
    addr = ipaddress.IPv4Address(value.strip())
    return str(addr)


def validate_port(port, internal=False):
    if isinstance(port, bool) or not isinstance(port, int):
        raise ValueError(f'端口必须是整数：{port}')
    lo = 1024 if internal else 1
    if not lo <= port <= 65535:
        raise ValueError(f'端口超出范围 ({lo}-65535)：{port}')
    return port


def validate_secret_hex(secret):
    if not isinstance(secret, str):
        raise ValueError('密钥必须是字符串')
    value = secret.strip().lower()
    if not HEX32_RE.fullmatch(value):
        raise ValueError('密钥必须是 32 位十六进制字符')
    return value


def validate_secret_mode(mode):
    if mode not in ('dd', 'plain'):
        raise ValueError(f'WEB 模式仅支持 dd 或 plain，不支持 {mode!r}')
    return mode


def validate_username(name):
    if not isinstance(name, str) or not USERNAME_RE.fullmatch(name):
        raise ValueError(f'用户名无效（1-64 位字母数字及 ._-）：{name!r}')
    return name


def validate_base_path(path):
    if path is None or path == '':
        return ''
    if not isinstance(path, str):
        raise ValueError('base_path 必须是字符串')
    if path.startswith('/') or path.endswith('/') or '//' in path:
        raise ValueError('base_path 不能以 / 开头或结尾，也不能包含 //')
    if len(path.encode('ascii', 'replace')) > 128 or not path.isascii():
        raise ValueError('base_path 必须是不超过 128 字节的 ASCII 字符串')
    for seg in path.split('/'):
        if seg in ('.', '..') or not BASE_PATH_SEG_RE.fullmatch(seg):
            raise ValueError(f'base_path 路径段非法：{seg!r}')
    return path


def validate_safe_abs_path(path, label='路径'):
    if not isinstance(path, str) or not SAFE_PATH_RE.fullmatch(path) or '..' in path.split('/'):
        raise ValueError(f'{label}非法：{path!r}')
    return path


def validate_web_limits_memory(limits, wildcard=False):
    """Exact mirror of Telemt 3.5.18 src/config/load/validate_web/memory.rs."""
    if limits['max_carrier_learning_entries'] <= 0:
        return False, 0, 'max_carrier_learning_entries must be > 0'
    body_reservation = limits['max_body_readers'] * limits['max_body_bytes']
    if body_reservation > limits['max_body_bytes_global'] or limits['max_body_bytes_global'] > 0xFFFFFFFF:
        return False, 0, 'max_body_readers * max_body_bytes must fit max_body_bytes_global and u32'
    if not (8192 <= limits['max_header_bytes'] <= 65536):
        return False, 0, 'max_header_bytes must be within [8192, 65536]'
    if not (8 <= limits['max_body_bytes'] <= 16777216):
        return False, 0, 'max_body_bytes must be within [8, 16777216]'
    if not (1 <= limits['max_frame_payload_bytes'] <= 1048576):
        return False, 0, 'max_frame_payload_bytes must be within [1, 1048576]'
    if not (1 <= limits['max_frames_per_body'] <= 4096):
        return False, 0, 'max_frames_per_body must be within [1, 4096]'
    if not (1 <= limits['max_tombstones_per_session'] <= 4096):
        return False, 0, 'max_tombstones_per_session must be within [1, 4096]'
    if limits['max_http_handlers'] < 4:
        return False, 0, 'https-lanes requires max_http_handlers >= 4'
    if limits['websocket_http_connection_reserve'] >= limits['max_http_connections']:
        return False, 0, 'websocket_http_connection_reserve must be < max_http_connections'
    if limits['pending_bytes_per_lane'] > limits['pending_bytes_per_session']:
        return False, 0, 'pending_bytes_per_lane must fit pending_bytes_per_session'
    if limits['pending_bytes_per_session'] > limits['pending_bytes_global']:
        return False, 0, 'pending_bytes_per_session must fit pending_bytes_global'
    if limits['websocket_bytes_global'] > limits['pending_bytes_global']:
        return False, 0, 'websocket_bytes_global must fit pending_bytes_global'
    if limits['control_bytes_per_session'] >= limits['pending_bytes_per_session']:
        return False, 0, 'control_bytes_per_session must be < pending_bytes_per_session'
    if limits['control_bytes_global'] >= limits['pending_bytes_global']:
        return False, 0, 'control_bytes_global must be < pending_bytes_global'
    if limits['max_sessions_per_ip'] > limits['max_sessions_global']:
        return False, 0, 'max_sessions_per_ip must fit max_sessions_global'
    if limits['max_streams_per_session'] > limits['max_streams_global']:
        return False, 0, 'max_streams_per_session must fit max_streams_global'
    if limits['max_bootstraps_per_ip'] > limits['max_bootstraps_global']:
        return False, 0, 'max_bootstraps_per_ip must fit max_bootstraps_global'
    if limits['pending_items_per_lane'] > limits['pending_items_per_session']:
        return False, 0, 'pending_items_per_lane must fit pending_items_per_session'
    if limits['pending_items_per_session'] > limits['pending_items_global']:
        return False, 0, 'pending_items_per_session must fit pending_items_global'

    http_header_reservation = limits['max_http_connections'] * limits['max_header_bytes']
    overload_connection_reservation = limits['max_http_overload_connections'] * WEB_OVERLOAD_CONNECTION_BYTES
    debug_ring_index = limits['debug_records_capacity'] * USIZE_BYTES
    status_pages = WEB_DEBUG_RENDERERS * WEB_DEBUG_STATUS_PAGE_BYTES
    debug_reservation = (
        limits['debug_bytes_global']
        + debug_ring_index * WEB_DEBUG_RENDERERS
        + WEB_DEBUG_RENDERERS * WEB_DEBUG_GROUP_SCRATCH_BYTES
    )
    carrier_learning_reservation = limits['max_carrier_learning_entries'] * WEB_CARRIER_LEARNING_ENTRY_BYTES
    capability_index_reservation = limits['max_profiles'] * WEB_CAPABILITY_INDEX_ENTRY_BYTES
    lane_state_reservation = (
        limits['max_streams_per_session'] + limits['max_tombstones_per_session'] + 1
    ) * limits['max_sessions_global'] * WEB_LANE_STATE_BYTES
    wildcard_reservation = 0
    if wildcard:
        wildcard_reservation = (
            (32 * 16 + 1024) * limits['max_http_handlers']
            + 8 * 1024 * 1024
            + (64 * 1024 + limits['max_profiles'] * 1024)
            + (limits['max_bootstraps_global'] + limits['max_sessions_global']) * 1024
        )
    reserved = (
        limits['pending_bytes_global']
        + wildcard_reservation
        + limits['max_body_bytes_global']
        + limits['max_static_bytes']
        + debug_ring_index
        + status_pages
        + debug_reservation
        + carrier_learning_reservation
        + capability_index_reservation
        + lane_state_reservation
        + http_header_reservation
        + overload_connection_reservation
    )
    if reserved > limits['memory_envelope_bytes'] or limits['memory_envelope_bytes'] > MAX_WEB_MEMORY_ENVELOPE_BYTES:
        return False, reserved, 'memory reservations must fit memory_envelope_bytes within 4 GiB'
    return True, reserved, 'ok'


def calculate_web_limits(ram_mb):
    """Compute bounded, memory-tier aware [web.limits] matching Telemt 3.5.18 invariants."""
    if isinstance(ram_mb, bool) or not isinstance(ram_mb, int) or ram_mb < 256:
        raise ValueError(f'内存容量无效：{ram_mb}')
    mb = 1024 * 1024
    if ram_mb <= 768:
        max_http_conn, max_overload, max_handlers, ws_reserve = 256, 32, 128, 24
        max_body_readers, max_body_global = 8, 16 * mb
        max_sessions, max_sessions_ip = 36, 16
        max_streams_sess, max_streams_global, max_handshakes = 48, 512, 64
        pending_lane, pending_sess, pending_global = 4 * mb, 12 * mb, 96 * mb
        ws_bytes_global = 48 * mb
        ctrl_sess, ctrl_global = 256 * 1024, 4 * mb
        boot_global, boot_ip = 128, 24
        static_bytes, debug_records, debug_bytes = 8 * mb, 4096, 8 * mb
        tombstones = 1024
        envelope = 256 * mb
    elif ram_mb <= 1152:
        max_http_conn, max_overload, max_handlers, ws_reserve = 384, 40, 192, 28
        max_body_readers, max_body_global = 12, 24 * mb
        max_sessions, max_sessions_ip = 48, 32
        max_streams_sess, max_streams_global, max_handshakes = 64, 1024, 96
        pending_lane, pending_sess, pending_global = 5 * mb, 14 * mb, 144 * mb
        ws_bytes_global = 72 * mb
        ctrl_sess, ctrl_global = 256 * 1024, 6 * mb
        boot_global, boot_ip = 192, 64
        static_bytes, debug_records, debug_bytes = 12 * mb, 6144, 12 * mb
        tombstones = 1024
        envelope = 384 * mb
    elif ram_mb <= 2304:
        max_http_conn, max_overload, max_handlers, ws_reserve = 512, 48, 256, 32
        max_body_readers, max_body_global = 16, 32 * mb
        max_sessions, max_sessions_ip = 80, 32
        max_streams_sess, max_streams_global, max_handshakes = 96, 2048, 128
        pending_lane, pending_sess, pending_global = 6 * mb, 16 * mb, 192 * mb
        ws_bytes_global = 96 * mb
        ctrl_sess, ctrl_global = 256 * 1024, 8 * mb
        boot_global, boot_ip = 256, 48
        static_bytes, debug_records, debug_bytes = 16 * mb, 8192, 16 * mb
        tombstones = 1024
        envelope = 512 * mb
    elif ram_mb <= 3584:
        max_http_conn, max_overload, max_handlers, ws_reserve = 768, 64, 384, 48
        max_body_readers, max_body_global = 24, 48 * mb
        max_sessions, max_sessions_ip = 128, 40
        max_streams_sess, max_streams_global, max_handshakes = 112, 3072, 192
        pending_lane, pending_sess, pending_global = 8 * mb, 24 * mb, 320 * mb
        ws_bytes_global = 160 * mb
        ctrl_sess, ctrl_global = 256 * 1024, 12 * mb
        boot_global, boot_ip = 384, 64
        static_bytes, debug_records, debug_bytes = 32 * mb, 16384, 32 * mb
        tombstones = 2048
        envelope = 768 * mb
    else:
        max_http_conn, max_overload, max_handlers, ws_reserve = 1024, 64, 512, 64
        max_body_readers, max_body_global = 32, 64 * mb
        max_sessions, max_sessions_ip = 160, 48
        max_streams_sess, max_streams_global, max_handshakes = 128, 4096, 256
        pending_lane, pending_sess, pending_global = 8 * mb, 32 * mb, 512 * mb
        ws_bytes_global = 256 * mb
        ctrl_sess, ctrl_global = 256 * 1024, 16 * mb
        boot_global, boot_ip = 512, 64
        static_bytes, debug_records, debug_bytes = 64 * mb, 32768, 48 * mb
        tombstones = 2048
        envelope = 1024 * mb

    limits = {
        'max_header_bytes': 16384,
        'max_body_bytes': 2 * mb,
        'max_frame_payload_bytes': 1 * mb,
        'carrier_batch_bytes': 2 * mb,
        'max_frames_per_body': 4096,
        'max_http_connections': max_http_conn,
        'max_http_overload_connections': max_overload,
        'max_http_handlers': max_handlers,
        'max_lane_open_waits_per_session': 16,
        'pending_bytes_per_lane': pending_lane,
        'pending_items_per_lane': 1024,
        'websocket_bytes_global': ws_bytes_global,
        'websocket_admission_watermark_pct': 75,
        'websocket_eviction_watermark_pct': 90,
        'websocket_http_connection_reserve': ws_reserve,
        'max_websocket_evictions_in_flight': 8,
        'max_carrier_learning_entries': 2048 if ram_mb <= 1536 else 4096,
        'max_body_readers': max_body_readers,
        'max_body_bytes_global': max_body_global,
        'max_sessions_global': max_sessions,
        'max_sessions_per_ip': max_sessions_ip,
        'max_streams_per_session': max_streams_sess,
        'max_streams_global': max_streams_global,
        'max_stream_handshakes': max_handshakes,
        'max_tombstones_per_session': tombstones,
        'pending_bytes_per_session': pending_sess,
        'pending_bytes_global': pending_global,
        'pending_items_per_session': 8192 if ram_mb <= 1536 else 16384,
        'pending_items_global': 65536 if ram_mb <= 1536 else 196608,
        'control_bytes_per_session': ctrl_sess,
        'control_bytes_global': ctrl_global,
        'max_bootstraps_global': boot_global,
        'max_bootstraps_per_ip': boot_ip,
        'max_vhosts': 8,
        'max_profiles': 64,
        'max_static_files': 2048,
        'max_static_file_bytes': 4 * mb,
        'max_static_bytes': static_bytes,
        'debug_records_capacity': debug_records,
        'debug_bytes_global': debug_bytes,
        'memory_envelope_bytes': envelope,
        'new_bootstraps_per_minute': 600 if ram_mb <= 1536 else 1200,
        'new_bootstraps_burst': 128 if ram_mb <= 1536 else 256,
        'new_sessions_per_minute': 300 if ram_mb <= 1536 else 600,
        'new_sessions_burst': 64 if ram_mb <= 1536 else 128,
        'new_streams_per_minute': 3000 if ram_mb <= 1536 else 6000,
        'new_streams_burst': 256 if ram_mb <= 1536 else 512,
    }
    ok, reserved, msg = validate_web_limits_memory(limits)
    if not ok:
        # Dynamically lift envelope up to 4 GiB rounded to 64 MiB while keeping invariants exact.
        step = 64 * mb
        lifted = ((reserved + step - 1) // step) * step
        limits['memory_envelope_bytes'] = min(lifted, MAX_WEB_MEMORY_ENVELOPE_BYTES)
        ok, reserved, msg = validate_web_limits_memory(limits)
        if not ok:
            raise ValueError(f'无法满足 Telemt 内存包络校验：{msg} (reserved={reserved})')
    return limits


def derive_bridge_capability(host, secret_hex, secret_mode='dd', base_path=''):
    """Exact match with Telemt 3.5.18 src/config/load/runtime_web.rs."""
    host = validate_fqdn(host)
    secret_bytes = bytes.fromhex(validate_secret_hex(secret_hex))
    secret_mode = validate_secret_mode(secret_mode)
    base_path = validate_base_path(base_path)
    key = (b'\xdd' + secret_bytes) if secret_mode == 'dd' else secret_bytes
    if not base_path:
        msg = WEB_CAPABILITY_CONTEXT_V1 + host.encode('ascii')
    else:
        msg = WEB_CAPABILITY_CONTEXT_V2 + host.encode('ascii') + b'\n' + base_path.encode('ascii')
    digest = hmac.new(key, msg, hashlib.sha256).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b'=').decode('ascii')


def build_webproxy_link(host, secret_hex, secret_mode='dd', base_path='', scheme='tg'):
    host = validate_fqdn(host)
    secret_hex = validate_secret_hex(secret_hex)
    secret_mode = validate_secret_mode(secret_mode)
    base_path = validate_base_path(base_path)
    server = f'{host}/{base_path}' if base_path else host
    server_enc = urllib.parse.quote(server, safe='.-')
    wire_secret = f'dd{secret_hex}' if secret_mode == 'dd' else secret_hex
    if scheme == 'tg':
        return f'tg://webproxy?server={server_enc}&secret={wire_secret}'
    if scheme == 'https':
        return f'https://t.me/webproxy?server={server_enc}&secret={wire_secret}'
    raise ValueError(f'未知链接协议：{scheme}')


def render_telemt_web_toml(cfg):
    """Render a strict Telemt 3.5.18+tdh.web1 configuration with zero journald secret leaks."""
    domain = validate_fqdn(cfg['domain'])
    public_ip = validate_ipv4(cfg['public_ip'])
    web_port = validate_port(cfg.get('web_port', 18080), internal=True)
    api_port = validate_port(cfg.get('api_port', 9091), internal=True)
    decoy_port = validate_port(cfg.get('decoy_port', 18081), internal=True)
    base_path = validate_base_path(cfg.get('base_path', ''))
    api_token = str(cfg['api_token']).strip()
    if len(api_token) < 32 or not re.fullmatch(r'[A-Za-z0-9._-]+', api_token):
        raise ValueError('api_token 至少需要 32 位安全字符')
    ram_mb = int(cfg.get('ram_mb', 1024))
    limits = cfg.get('limits') or calculate_web_limits(ram_mb)
    ok, reserved, msg = validate_web_limits_memory(limits)
    if not ok:
        raise ValueError(f'web.limits 校验失败：{msg} (reserved={reserved})')

    users = cfg.get('users') or []
    if not users:
        raise ValueError('至少需要一个启用用户')
    seen_users = set()
    user_lines = []
    profile_blocks = []
    for u in users:
        if not u.get('enabled', True):
            continue
        uname = validate_username(u['name'])
        if uname in seen_users:
            raise ValueError(f'重复用户名：{uname}')
        seen_users.add(uname)
        sec = validate_secret_hex(u['secret'])
        mode = validate_secret_mode(u.get('secret_mode', 'dd'))
        ms = min(int(u.get('max_sessions', 24)), limits['max_sessions_global'])
        mstr = min(int(u.get('max_streams', 512)), limits['max_streams_global'])
        msps = min(int(u.get('max_streams_per_session', 96)), limits['max_streams_per_session'])
        if min(ms, mstr, msps) <= 0:
            raise ValueError(f'用户 {uname} 配额必须为正整数')
        user_lines.append(f'{uname} = "{sec}"')
        profile_blocks.append(
            f'''[[web.vhosts.profiles]]
user = "{uname}"
secret_mode = "{mode}"
max_sessions = {ms}
max_streams = {mstr}
max_streams_per_session = {msps}'''
        )
    if not user_lines:
        raise ValueError('至少需要一个启用用户')

    use_me = bool(cfg.get('use_middle_proxy', True))
    tg_connect = int(cfg.get('tg_connect', 6))
    retry_attempts = int(cfg.get('upstream_connect_retry_attempts', 3))
    retry_backoff_ms = int(cfg.get('upstream_connect_retry_backoff_ms', 150))
    connect_budget_ms = int(cfg.get('upstream_connect_budget_ms', 12000))
    if use_me:
        pool_size = 4 if ram_mb <= 1536 else 6
        warm_standby = 1 if ram_mb <= 1536 else 2
        upstream_block = f'''use_middle_proxy = true
me2dc_fallback = true
me2dc_fast = true
middle_proxy_pool_size = {pool_size}
middle_proxy_warm_standby = {warm_standby}
hardswap = true
me_keepalive_enabled = true
me_keepalive_interval_secs = 20
me_keepalive_jitter_secs = 5
me_route_no_writer_mode = "hybrid_async_persistent"
me_d2c_ack_flush_immediate = true
me_d2c_flush_batch_max_delay_us = 0'''
    else:
        upstream_block = 'use_middle_proxy = false'

    carrier = cfg.get('carrier', 'https')
    if carrier not in ALLOWED_CARRIERS:
        raise ValueError(f'未知载体：{carrier}')
    carriers = cfg.get('carriers', ['websocket', 'https-lanes', 'https'])
    if carriers is False:
        carriers_toml = 'false'
    else:
        if not carriers or len(carriers) != len(set(carriers)):
            raise ValueError('carriers 必须是非空且无重复的数组，或 false')
        for c in carriers:
            if c not in ALLOWED_CARRIERS:
                raise ValueError(f'未知候选载体：{c}')
        carriers_toml = '[' + ', '.join(f'"{c}"' for c in carriers) + ']'

    aggr = cfg.get('carrier_negotiation_aggressiveness', 'aggressive')
    if aggr not in ALLOWED_AGGRESSIVENESS:
        raise ValueError(f'未知协商策略：{aggr}')

    jitter = cfg.get('retry_jitter') or {}
    j_enabled = bool(jitter.get('enabled', True))
    j_min = int(jitter.get('min_ms', 30))
    j_max = int(jitter.get('max_ms', 180))
    j_dist = jitter.get('distribution', 'triangular')
    if not (0 <= j_min <= j_max <= 30000) or j_dist not in ALLOWED_JITTER_DISTS:
        raise ValueError('web.retry_jitter 参数无效')

    conveyor = 'true' if cfg.get('conveyor', True) else 'false'
    learning = 'true' if cfg.get('carrier_learning', True) else 'false'
    base_path_line = f'\nbase_path = "{base_path}"' if base_path else ''
    long_poll_secs = int(cfg.get('long_poll_secs', 35))
    if not (5 <= long_poll_secs <= 120):
        raise ValueError('long_poll_secs 须在 5-120 秒之间')
    probe_coalesce_ms = int(cfg.get('carrier_probe_coalesce_ms', 10))
    if not (0 <= probe_coalesce_ms <= 10):
        raise ValueError('carrier_probe_coalesce_ms 须在 0-10 ms 之间')

    max_conns = int(cfg.get('max_connections', limits['max_streams_global']))
    limits_lines = '\n'.join(f'{k} = {v}' for k, v in limits.items())
    users_section = '\n'.join(user_lines)
    profiles_section = '\n\n'.join(profile_blocks)

    return f'''[general]
config_strict = true
fast_mode = true
tg_connect = {tg_connect}
upstream_connect_retry_attempts = {retry_attempts}
upstream_connect_retry_backoff_ms = {retry_backoff_ms}
upstream_connect_budget_ms = {connect_budget_ms}
{upstream_block}
beobachten = false
log_level = "normal"

[general.modes]
classic = false
secure = false
tls = true

[general.links]
show = []

[server]
port = {web_port}
max_connections = {max_conns}
listen_backlog = 4096

[server.api]
enabled = true
listen = "127.0.0.1:{api_port}"
whitelist = ["127.0.0.1/32"]
auth_header = "Bearer {api_token}"
read_only = false

[[server.listeners]]
ip = "127.0.0.1"
port = {web_port}
transport = "web"
proxy_protocol = false
reuse_allow = false
web_client_ip_source = "x_forwarded_for"
web_trusted_proxy_cidrs = ["127.0.0.1/32"]

[network]
ipv4 = true
ipv6 = false
prefer = 4

[web]
enabled = true
carrier = "{carrier}"
carriers = {carriers_toml}
carrier_learning = {learning}
carrier_negotiation_aggressiveness = "{aggr}"
conveyor = {conveyor}

[web.retry_jitter]
enabled = {'true' if j_enabled else 'false'}
min_ms = {j_min}
max_ms = {j_max}
distribution = "{j_dist}"

[web.timeouts]
header_secs = 10
body_secs = 30
stream_handshake_secs = 15
stream_first_byte_secs = 30
long_poll_secs = {long_poll_secs}
bridge_request_secs = 15
bridge_retry_secs = 90
bridge_recovery_secs = 45
carrier_probe_coalesce_ms = {probe_coalesce_ms}
lane_open_wait_secs = 2
carrier_health_secs = 30
websocket_upgrade_secs = 5
websocket_open_secs = 15
websocket_write_secs = 30
websocket_backpressure_secs = 30
websocket_eviction_secs = 1
carrier_negotiation_deadlines_secs = [8, 14, 20, 28]
carrier_learning_secs = 3600
bootstrap_lifetime_secs = 180
reconnect_grace_secs = 180
http_idle_secs = 120
shutdown_secs = 15
decoy_header_secs = 30

[web.limits]
{limits_lines}

[[web.vhosts]]
host = "{domain}"{base_path_line}
public_addr = "{public_ip}:443"

[web.vhosts.decoy]
mode = "http_upstream"
upstream = "http://127.0.0.1:{decoy_port}"
resolve = "never"

{profiles_section}

[access.users]
{users_section}

[[upstreams]]
type = "direct"
weight = 1
enabled = true
'''


def render_telemt_web_unit(bin_path, config_path, work_dir, ram_mb, user='telemt', env_file='/etc/telemt-web/core.env'):
    """Zero-capability hardened systemd unit (Nginx owns public TCP 443)."""
    bin_path = validate_safe_abs_path(bin_path, '二进制路径')
    config_path = validate_safe_abs_path(config_path, '配置路径')
    work_dir = validate_safe_abs_path(work_dir, '工作目录')
    env_line = ''
    if env_file:
        env_file = validate_safe_abs_path(env_file, '环境配置文件路径')
        env_line = f'EnvironmentFile=-{env_file}\n'
    if not re.fullmatch(r'[a-z_][a-z0-9_-]{0,31}', user):
        raise ValueError(f'系统用户名无效：{user}')
    ram_mb = int(ram_mb)
    if ram_mb < 256:
        raise ValueError('ram_mb 不能小于 256')
    mem_high = max(192, int(ram_mb * 0.55))
    mem_max = max(256, int(ram_mb * 0.72))
    return f'''[Unit]
Description=Telemt WEB v3.2 proxy backend (loopback only)
Wants=network-online.target
After=network-online.target
StartLimitIntervalSec=0

[Service]
Type=simple
User={user}
Group={user}
WorkingDirectory={work_dir}
{env_line}ExecStart={bin_path} {config_path}
Restart=always
RestartSec=1s
RestartSteps=4
RestartMaxDelaySec=15s
UMask=0077
LogRateLimitIntervalSec=30s
LogRateLimitBurst=200
LimitNOFILE=262144
MemoryHigh={mem_high}M
MemoryMax={mem_max}M
NoNewPrivileges=true
CapabilityBoundingSet=
AmbientCapabilities=
PrivateTmp=true
PrivateDevices=true
ProtectSystem=strict
ProtectHome=true
ProtectKernelTunables=true
ProtectKernelModules=true
ProtectControlGroups=true
RestrictSUIDSGID=true
RestrictAddressFamilies=AF_UNIX AF_INET
LockPersonality=true
ReadWritePaths={work_dir}

[Install]
WantedBy=multi-user.target
'''


def _read_stdin_json():
    raw = sys.stdin.read(1024 * 1024)
    if not raw.strip():
        raise ValueError('缺少 stdin JSON 输入')
    return json.loads(raw)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)
    sub.add_parser('render-toml')
    sub.add_parser('render-unit')
    sub.add_parser('derive-capability')
    sub.add_parser('build-link')
    p_lim = sub.add_parser('limits')
    p_lim.add_argument('--ram-mb', type=int, required=True)
    args = parser.parse_args(argv)
    try:
        if args.cmd == 'limits':
            print(json.dumps(calculate_web_limits(args.ram_mb), indent=2))
            return 0
        payload = _read_stdin_json()
        if args.cmd == 'render-toml':
            sys.stdout.write(render_telemt_web_toml(payload))
            return 0
        if args.cmd == 'render-unit':
            sys.stdout.write(render_telemt_web_unit(
                payload['bin_path'], payload['config_path'], payload['work_dir'],
                payload['ram_mb'], payload.get('user', 'telemt'),
                payload.get('env_file', '/etc/telemt-web/core.env'),
            ))
            return 0
        if args.cmd == 'derive-capability':
            print(derive_bridge_capability(
                payload['host'], payload['secret'],
                payload.get('secret_mode', 'dd'), payload.get('base_path', ''),
            ))
            return 0
        if args.cmd == 'build-link':
            print(build_webproxy_link(
                payload['host'], payload['secret'],
                payload.get('secret_mode', 'dd'), payload.get('base_path', ''),
                payload.get('scheme', 'tg'),
            ))
            return 0
    except (KeyError, ValueError, json.JSONDecodeError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_CONFIG_PY
}

py_nginx_web() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_NGINX_WEB_PY'
"""Nginx 7-Iron-Rule renderer for Telemt WEB v3.0, decoy safety auditor,
and unique template-free starter site generator. Stdlib only."""
import argparse
import hashlib
import html
import ipaddress
import json
import os
import random
import re
import sys
import urllib.parse

FQDN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
SAFE_PATH_RE = re.compile(r'^/[A-Za-z0-9._/-]+$')
EXTERNAL_SCRIPT_RE = re.compile(r'<script\b[^>]*\bsrc\s*=\s*["\']https?://', re.IGNORECASE)
SW_REG_RE = re.compile(r'serviceWorker\s*\.\s*register\s*\(', re.IGNORECASE)
COOKIE_WRITE_RE = re.compile(r'document\s*\.\s*cookie\s*=', re.IGNORECASE)
TIMEOUT_RE = re.compile(r'^[1-9][0-9]{0,3}[smh]$')
DECOY_ARCHETYPES = ('journal', 'studio', 'atelier', 'archive')

# Combinatorial word pools for zero-fingerprint procedural starter sites.
# No deployment shares a fixed title, heading, or article template string.
_WORD_POOLS = {
    'journal': (
        ('Cedar', 'Alder', 'Linen', 'Graphite', 'Birch', 'Silt', 'Copper', 'Amber', 'Quartz', 'Slate'),
        ('Folio', 'Notebook', 'Log', 'Pages', 'Dispatch', 'Index', 'Ledger', 'Drafts', 'Almanac', 'Record'),
        ('Paper', 'Daylight', 'Corridor', 'Bench', 'Harbor', 'Hillside', 'Station', 'Courtyard', 'Roofline', 'Orchard'),
        ('Observations', 'Measurements', 'Fieldwork', 'Intervals', 'Sketches', 'Walks', 'Studies', 'Summaries'),
    ),
    'studio': (
        ('Kestrel', 'Basalt', 'Ochre', 'Chalk', 'Meridian', 'Cobalt', 'Umber', 'Loom', 'Prism', 'Vellum'),
        ('Press', 'Plates', 'Works', 'Editions', 'Room', 'Form', 'Monographs', 'Series', 'Catalog', 'Gallery'),
        ('Grain', 'Concrete', 'Timber', 'Glass', 'Canopy', 'Terrace', 'Plaster', 'Horizon', 'Facade', 'Stone'),
        ('Elevation', 'Profile', 'Study', 'Plate', 'Proof', 'Section', 'Sequence', 'Frame'),
    ),
    'atelier': (
        ('Hearth', 'Fennel', 'Rye', 'Clay', 'Briar', 'Clover', 'Pebble', 'Sage', 'Bramble', 'Maple'),
        ('Bench', 'Table', 'Pantry', 'Tablebook', 'Kitchen', 'Workshop', 'Notes', 'Shelf', 'Journal', 'Logbook'),
        ('Sourdough', 'Filter', 'Oolong', 'Spelt', 'Buckwheat', 'Cider', 'Brine', 'Glaze', 'Timber', 'Beeswax'),
        ('Schedule', 'Batch', 'Trial', 'Ratio', 'Roast', 'Proof', 'Ferment', 'Cure'),
    ),
    'archive': (
        ('Beacon', 'Estuary', 'Signal', 'Spruce', 'Breakwater', 'Tide', 'Timber', 'Cairn', 'Ridge', 'Delta'),
        ('Register', 'Archive', 'Tape', 'Directory', 'Index', 'Chronicle', 'Catalog', 'Collection', 'Vault', 'File'),
        ('Rain', 'Harbor', 'Tram', 'Ferry', 'Substation', 'Courtyard', 'Bridge', 'Pier', 'Forest', 'Terminal'),
        ('Capture', 'Session', 'Loop', 'Sample', 'Take', 'Survey', 'Log', 'Track'),
    ),
}


def _validate_fqdn(value):
    host = str(value).strip().rstrip('.').lower()
    if len(host) > 253 or not FQDN_RE.fullmatch(host):
        raise ValueError(f'域名格式无效：{value}')
    return host


def _validate_path(path, label):
    if not isinstance(path, str) or not SAFE_PATH_RE.fullmatch(path) or '..' in path.split('/'):
        raise ValueError(f'{label}路径非法：{path!r}')
    return path


def _validate_port(port, label):
    if isinstance(port, bool) or not isinstance(port, int) or not 1024 <= port <= 65535:
        raise ValueError(f'{label}端口须在 1024-65535 之间：{port}')
    return port


def _validate_mirror_url(url):
    """Validate an HTTPS public origin URL for Tier-2 cached mirror decoy (anti-SSRF)."""
    raw = str(url or '').strip()
    if not raw or any(ch.isspace() for ch in raw):
        raise ValueError(f'镜像源地址无效：{url!r}')
    parsed = urllib.parse.urlparse(raw)
    if parsed.scheme != 'https' or not parsed.hostname or parsed.username or parsed.password:
        raise ValueError('镜像源必须是不含账号密码的 https:// 域名')
    if parsed.query or parsed.fragment:
        raise ValueError('镜像源 URL 不能包含 query 或 fragment')
    host = parsed.hostname.rstrip('.').lower()
    if host in ('localhost',) or host.endswith(('.local', '.internal', '.invalid', '.localhost')):
        raise ValueError(f'拒绝使用内网/保留域名作为镜像源：{host}')
    try:
        ip = ipaddress.ip_address(host)
        if not ip.is_global:
            raise ValueError(f'拒绝使用非公网 IP 作为镜像源：{host}')
    except ValueError as exc:
        if '拒绝' in str(exc):
            raise
        if len(host) > 253 or not FQDN_RE.fullmatch(host):
            raise ValueError(f'镜像源域名格式无效：{host}')
    if parsed.port is not None and parsed.port != 443:
        raise ValueError('镜像源仅允许默认 HTTPS 443 端口')
    return f'https://{host}', host


def render_nginx_http_map(
    telemt_port=18080,
    keepalive=128,
    keepalive_timeout='45s',
    enable_mirror_cache=False,
    cache_dir='/var/cache/nginx/telemt-decoy',
):
    telemt_port = _validate_port(telemt_port, 'Telemt WEB ')
    if isinstance(keepalive, bool) or not isinstance(keepalive, int) or not 8 <= keepalive <= 1024:
        raise ValueError('keepalive 须在 8-1024 之间')
    if not TIMEOUT_RE.fullmatch(str(keepalive_timeout)):
        raise ValueError(f'keepalive_timeout 格式无效：{keepalive_timeout!r}')
    cache_line = ''
    if enable_mirror_cache:
        cache_dir = _validate_path(cache_dir, '镜像缓存目录')
        cache_line = (
            f'\nproxy_cache_path {cache_dir} levels=1:2 keys_zone=telemt_decoy_cache:2m '
            f'max_size=16m inactive=60m use_temp_path=off;\n'
        )
    return f'''# Managed by Telemt WEB v3.2 (http context)
access_log off;
{cache_line}
map $http_upgrade $telemt_connection_upgrade {{
    default upgrade;
    ''      '';
}}

upstream telemt_web {{
    server 127.0.0.1:{telemt_port};
    keepalive {keepalive};
    keepalive_requests 10000;
    keepalive_timeout {keepalive_timeout};
}}
'''


def render_nginx_web_site(
    domain,
    cert_path,
    key_path,
    decoy_port=18081,
    decoy_webroot=None,
    max_body_mb=2,
    proxy_timeout_secs=120,
    ssl_buffer_size='16k',
    enable_default_reject=True,
    enable_brotli=False,
    enable_http3=False,
    enable_pq_tls=False,
    ticket_key_files=None,
    decoy_mirror_url=None,
    ssl_session_cache_mb=10,
    ssl_session_timeout='4h',
    keepalive_time='30m',
    keepalive_requests=2000,
    base_path='',
):
    """Render TLS 443 site enforcing Nginx Iron Rules (NO port 80, NO access_log, zero 502 race)."""
    domain = _validate_fqdn(domain)
    cert_path = _validate_path(cert_path, '证书')
    key_path = _validate_path(key_path, '私钥')
    decoy_port = _validate_port(decoy_port, 'Decoy ')
    if not isinstance(max_body_mb, int) or not 1 <= max_body_mb <= 16:
        raise ValueError('max_body_mb 须在 1-16 之间')
    if not isinstance(proxy_timeout_secs, int) or not 60 <= proxy_timeout_secs <= 300:
        raise ValueError('proxy_timeout_secs 须在 60-300 秒之间')
    if ssl_buffer_size not in ('4k', '8k', '16k'):
        raise ValueError('ssl_buffer_size 仅支持 4k/8k/16k')
    if not isinstance(ssl_session_cache_mb, int) or not 2 <= ssl_session_cache_mb <= 128:
        raise ValueError('ssl_session_cache_mb 须在 2-128 之间')
    if not TIMEOUT_RE.fullmatch(str(ssl_session_timeout)):
        raise ValueError(f'ssl_session_timeout 格式无效：{ssl_session_timeout!r}')
    if not TIMEOUT_RE.fullmatch(str(keepalive_time)):
        raise ValueError(f'keepalive_time 格式无效：{keepalive_time!r}')
    if not isinstance(keepalive_requests, int) or not 100 <= keepalive_requests <= 100000:
        raise ValueError('keepalive_requests 须在 100-100000 之间')
    if decoy_mirror_url and decoy_webroot:
        raise ValueError('decoy_mirror_url 与 decoy_webroot 不能同时指定')
    bp = str(base_path or '').strip('/')
    if bp:
        if not re.fullmatch(r'[A-Za-z0-9._/-]+', bp) or '..' in bp.split('/'):
            raise ValueError(f'base_path 格式无效：{base_path!r}')
        bridge_loc = f'/{bp}/'
    else:
        bridge_loc = '/'

    ecdh_curve = 'auto' if enable_pq_tls else 'X25519:prime256v1:secp384r1'
    default_block = ''
    if enable_default_reject:
        quic_default = '    listen 443 quic reuseport default_server;\n' if enable_http3 else ''
        default_block = f'''server {{
    listen 443 ssl default_server backlog=4096 so_keepalive=30s:10s:4;
{quic_default}    server_name _;
    access_log off;
    server_tokens off;
    ssl_ecdh_curve {ecdh_curve};
    ssl_reject_handshake on;
    return 421;
}}

'''

    decoy_block = ''
    if decoy_mirror_url:
        mirror_origin, mirror_host = _validate_mirror_url(decoy_mirror_url)
        decoy_block = f'''
server {{
    listen 127.0.0.1:{decoy_port};
    server_name _;
    access_log off;
    server_tokens off;

    location / {{
        proxy_pass {mirror_origin};
        proxy_ssl_server_name on;
        proxy_ssl_protocols TLSv1.2 TLSv1.3;
        proxy_set_header Host {mirror_host};
        proxy_set_header Accept-Encoding "";
        proxy_hide_header Set-Cookie;
        proxy_ignore_headers Set-Cookie;
        proxy_redirect off;
        proxy_cache telemt_decoy_cache;
        proxy_cache_valid 200 301 302 10m;
        proxy_cache_valid 404 1m;
        proxy_cache_use_stale error timeout updating http_500 http_502 http_503 http_504;
        proxy_connect_timeout 5s;
        proxy_read_timeout 10s;
    }}
}}
'''
    elif decoy_webroot:
        decoy_webroot = _validate_path(decoy_webroot, '伪装站目录')
        decoy_block = f'''
server {{
    listen 127.0.0.1:{decoy_port};
    server_name _;
    access_log off;
    server_tokens off;

    gzip on;
    gzip_types text/plain text/css application/json image/svg+xml application/javascript;

    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "no-referrer" always;

    root {decoy_webroot};
    index index.html;

    error_page 404 /404.html;
    location = /404.html {{
        internal;
    }}

    location ~* \\.(?:css|svg|ico|txt|xml)$ {{
        expires 1d;
        add_header Cache-Control "public, max-age=86400";
        add_header X-Content-Type-Options "nosniff" always;
        try_files $uri =404;
    }}

    location / {{
        try_files $uri $uri/ =404;
    }}
}}
'''

    brotli_block = ''
    if enable_brotli:
        brotli_block = '''    brotli on;
    brotli_comp_level 9;
    brotli_min_length 256;
    brotli_types text/css application/javascript image/svg+xml text/plain;
'''

    ticket_lines = ''
    if ticket_key_files:
        validated_keys = [_validate_path(p, 'TLS ticket key ') for p in ticket_key_files]
        ticket_lines = ''.join(f'    ssl_session_ticket_key {p};\n' for p in validated_keys)

    ssl_listen_opts = 'listen 443 ssl;' if enable_default_reject else 'listen 443 ssl so_keepalive=30s:10s:4;'
    http3_listen = '    listen 443 quic;\n    http3 on;\n    quic_retry on;\n    quic_gso on;\n' if enable_http3 else ''
    http3_header = '    add_header Alt-Svc \'h3=":443"; ma=86400\' always;\n' if enable_http3 else ''

    return f'''# Managed by Telemt WEB v3.2
# TCP 80 stays closed; ACME certificates renew via ephemeral HTTP-01 hook or DNS-01.
{default_block}server {{
    {ssl_listen_opts}
{http3_listen}    http2 on;
    http2_max_concurrent_streams 256;
    server_name {domain};

    access_log off;
    error_log /var/log/nginx/telemt-web.error.log error;
    server_tokens off;
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 180s;
    keepalive_time {keepalive_time};
    keepalive_requests {keepalive_requests};
    client_header_timeout 15s;
    client_body_timeout 35s;
    send_timeout 60s;
    reset_timedout_connection on;
{http3_header}

    gzip on;
    gzip_proxied any;
    gzip_comp_level 9;
    gzip_min_length 256;
    gzip_types text/plain text/css application/javascript image/svg+xml;
{brotli_block}
    ssl_certificate     {cert_path};
    ssl_certificate_key {key_path};
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ecdh_curve {ecdh_curve};
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305;
    ssl_prefer_server_ciphers off;
    ssl_buffer_size {ssl_buffer_size};
    ssl_session_cache shared:TelemtWebSSL:{ssl_session_cache_mb}m;
    ssl_session_timeout {ssl_session_timeout};
    ssl_session_tickets on;
{ticket_lines}
    client_max_body_size {max_body_mb}m;

    location = {bridge_loc} {{
        proxy_pass http://telemt_web;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $telemt_connection_upgrade;

        proxy_socket_keepalive on;
        proxy_connect_timeout 5s;
        proxy_send_timeout {proxy_timeout_secs}s;
        proxy_read_timeout {proxy_timeout_secs}s;
        proxy_request_buffering off;
        proxy_buffering on;
        proxy_buffer_size 16k;
        proxy_buffers 4 16k;
        proxy_busy_buffers_size 32k;
        proxy_next_upstream off;
    }}

    location / {{
        proxy_pass http://telemt_web;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $telemt_connection_upgrade;

        proxy_socket_keepalive on;
        proxy_connect_timeout 5s;
        proxy_send_timeout {proxy_timeout_secs}s;
        proxy_read_timeout {proxy_timeout_secs}s;
        proxy_request_buffering off;
        proxy_buffering off;
        proxy_next_upstream off;
    }}
}}
{decoy_block}'''


def audit_decoy_directory(webroot):
    """Audit a decoy site directory for index presence, symlink escape, and same-origin hazards."""
    root = os.path.realpath(webroot)
    errors = []
    warnings = []
    if not os.path.isdir(root):
        return {'ok': False, 'webroot': webroot, 'files': 0, 'errors': ['目录不存在'], 'warnings': []}
    if not os.path.isfile(os.path.join(root, 'index.html')):
        errors.append('缺少 index.html')

    file_count = 0
    total_bytes = 0
    for dirpath, dirnames, filenames in os.walk(root, followlinks=False):
        for entry in list(dirnames) + list(filenames):
            full = os.path.join(dirpath, entry)
            if os.path.islink(full):
                target = os.path.realpath(full)
                try:
                    common = os.path.commonpath([root, target])
                except ValueError:
                    common = ''
                if common != root:
                    errors.append(f'发现越界符号链接：{os.path.relpath(full, root)}')
                else:
                    warnings.append(f'包含站内符号链接：{os.path.relpath(full, root)}')
                continue
            if os.path.isfile(full):
                file_count += 1
                size = os.path.getsize(full)
                total_bytes += size
                ext = os.path.splitext(entry)[1].lower()
                if ext in ('.html', '.htm', '.js', '.mjs') and size <= 512 * 1024:
                    try:
                        with open(full, 'r', encoding='utf-8', errors='ignore') as f:
                            text = f.read()
                    except OSError:
                        continue
                    rel = os.path.relpath(full, root)
                    if EXTERNAL_SCRIPT_RE.search(text):
                        warnings.append(f'{rel} 引用了第三方外部脚本，可能影响同源安全边界')
                    if SW_REG_RE.search(text):
                        warnings.append(f'{rel} 包含 Service Worker 注册逻辑，可能劫持 WEB 桥接页')
                    if COOKIE_WRITE_RE.search(text):
                        errors.append(f'{rel} 写入了 document.cookie，会毒化 Telemt Cookie 零携带鉴权契约')
    return {
        'ok': len(errors) == 0,
        'webroot': root,
        'files': file_count,
        'total_bytes': total_bytes,
        'errors': errors,
        'warnings': warnings,
    }


def generate_unique_starter_site(webroot, site_title='', seed_hex=None, archetype='auto', clean=False):
    """Generate one of 4 structurally distinct, template-free static websites.
    Zero external scripts, CDNs, fonts, or Service Workers; distinct DOM/CSS/routes."""
    if seed_hex is None:
        seed_bytes = os.urandom(16)
    else:
        seed_bytes = hashlib.sha256(str(seed_hex).encode('utf-8')).digest()[:16]
    rng = random.Random(int.from_bytes(seed_bytes, 'big'))

    if archetype == 'auto':
        chosen_arch = rng.choice(DECOY_ARCHETYPES)
    elif archetype in DECOY_ARCHETYPES:
        chosen_arch = archetype
    else:
        raise ValueError(f'未知伪装站类型：{archetype}')

    pool_a, pool_b, pool_c, pool_d = _WORD_POOLS[chosen_arch]
    title = str(site_title).strip() or f'{rng.choice(pool_a)} {rng.choice(pool_b)}'
    if len(title) > 64:
        raise ValueError('站点标题须为 1-64 个字符')

    def _entry_title():
        return f'{rng.choice(pool_c)} {rng.choice(pool_d)}'

    def _entry_note():
        verbs = ('recorded', 'compared', 'adjusted', 'cataloged', 'measured', 'mapped', 'reviewed', 'archived', 'observed', 'refined')
        adj = ('quiet', 'seasonal', 'ambient', 'compact', 'direct', 'coastal', 'early', 'warm', 'dry', 'level', 'steady', 'muted')
        nouns = ('lighting', 'timing', 'surface', 'grain', 'balance', 'spacing', 'interval', 'weight', 'draft', 'tone', 'shadow', 'texture')
        places = ('workshop', 'desk', 'corridor', 'courtyard', 'north window', 'shelf', 'notebook', 'veranda', 'table', 'hall')
        sents = [
            f'Brief {rng.choice(adj)} notes {rng.choice(verbs)} around {rng.choice(nouns)} and {rng.choice(nouns)} variance near the {rng.choice(places)}.',
            f'Over several {rng.choice(adj)} mornings, small shifts in {rng.choice(nouns)} altered how each {rng.choice(nouns)} settled under changing skies.',
            f'When {rng.choice(nouns)} was held steady, comparing {rng.choice(adj)} drafts side by side made {rng.choice(nouns)} easier to read without extra contrast.',
            f'These observations remain provisional: every {rng.choice(places)} introduces subtle {rng.choice(nouns)} and {rng.choice(nouns)} habits worth logging before the next cycle.',
        ]
        return ' '.join(sents)

    pfx = ''.join(rng.choices('abcdefghijklmnopqrstuvwxyz', k=rng.randint(3, 5)))
    css_dir = rng.choice(['static', 'assets', 'style', 'ui', 'pub', 'media'])
    css_name = f"{''.join(rng.choices('abcdefghijklmnopqrstuvwxyz0123456789', k=9))}.css"
    css_rel = f'/{css_dir}/{css_name}'
    year = rng.randint(2023, 2027)
    esc_title = html.escape(title)

    # Distinct palette pool per archetype to avoid cross-node visual overlap.
    palette_map = {
        'journal': [('#1f2328', '#fbfaf7', '#8b3e2f', '#e2dcd1', '#655f55'), ('#202429', '#f8f9fa', '#2c5d63', '#dcdfe4', '#5b636c')],
        'studio': [('#141414', '#f4f4f2', '#3a5a40', '#d8d8d2', '#595954'), ('#1c1f24', '#f6f7f9', '#3d5a80', '#d9dde3', '#5c6470')],
        'atelier': [('#2c221b', '#faf5ef', '#9c5221', '#e6d8c9', '#736153'), ('#1d2621', '#f4f7f5', '#40634e', '#d3dfd7', '#55665c')],
        'archive': [('#18202c', '#f3f5f8', '#2a4d7a', '#d2dae4', '#526071'), ('#242426', '#f7f7f9', '#4f4668', '#dcdce3', '#60606b')],
    }
    fg, bg, accent, border, muted = rng.choice(palette_map[chosen_arch])
    favicon_svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
        f'<rect width="32" height="32" rx="{rng.choice([4, 6, 8, 16])}" fill="{accent}"/>'
        f'<circle cx="{rng.randint(12, 20)}" cy="{rng.randint(12, 20)}" r="{rng.randint(5, 7)}" fill="{bg}"/>'
        f'</svg>\n'
    )

    def wrap_doc(page_title, inner_html):
        return f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(page_title)}</title>
<link rel="icon" type="image/svg+xml" href="/favicon.svg">
<link rel="stylesheet" href="{css_rel}">
</head>
<body>
{inner_html}
</body>
</html>
'''

    pages = {}
    if chosen_arch == 'journal':
        mw = rng.choice([650, 680, 710])
        css = f'''*,*::before,*::after{{box-sizing:border-box}}
body{{margin:0;background:{bg};color:{fg};font-family:Georgia,"Iowan Old Style","Times New Roman",serif;line-height:1.78}}
.{pfx}-col{{max-width:{mw}px;margin:0 auto;padding:{rng.randint(36, 52)}px 22px 64px}}
.{pfx}-top{{border-bottom:2px solid {fg};padding-bottom:14px;margin-bottom:28px}}
.{pfx}-title{{font-size:1.55rem;font-weight:700;margin:0;letter-spacing:-0.01em}}
.{pfx}-title a{{color:{fg};text-decoration:none}}
.{pfx}-menu{{margin-top:8px;font-family:-apple-system,sans-serif;font-size:0.86rem}}
.{pfx}-menu a{{color:{muted};text-decoration:none;margin-right:16px}}
.{pfx}-menu a:hover{{color:{accent}}}
.{pfx}-entry{{padding:16px 0;border-bottom:1px solid {border}}}
.{pfx}-entry time{{display:block;font-family:-apple-system,sans-serif;font-size:0.78rem;color:{muted};text-transform:uppercase;letter-spacing:0.06em}}
.{pfx}-entry h2{{margin:4px 0 6px;font-size:1.18rem}}
.{pfx}-entry h2 a{{color:{accent};text-decoration:none}}
.{pfx}-entry p{{margin:0;color:{fg};font-size:0.97rem}}
.{pfx}-foot{{margin-top:40px;font-family:-apple-system,sans-serif;font-size:0.8rem;color:{muted}}}
'''
        articles = [
            (_entry_title(), f'{year}-0{rng.randint(1,9)}-{rng.randint(10,28)}', f'{rng.randint(3,8)} min', _entry_note(), _entry_note())
            for _ in range(28)
        ]
        rng.shuffle(articles)
        shell = lambda body: f'''<div class="{pfx}-col">
<header class="{pfx}-top">
<h1 class="{pfx}-title"><a href="/">{esc_title}</a></h1>
<nav class="{pfx}-menu"><a href="/">Essays</a><a href="/essays.html">Index</a><a href="/reading.html">Reading</a><a href="/colophon.html">Colophon</a></nav>
</header>
<main>{body}</main>
<footer class="{pfx}-foot">{esc_title} &middot; {year} &middot; Plain static HTML</footer>
</div>'''
        list_html = '\n'.join(
            f'<article class="{pfx}-entry"><time>{d} &middot; {rt}</time><h2><a href="/essays.html">{html.escape(t)}</a></h2><p>{html.escape(s)}</p><p>{html.escape(s2)}</p></article>'
            for t, d, rt, s, s2 in articles[:22]
        )
        pages['index.html'] = wrap_doc(title, shell(list_html))
        pages['essays.html'] = wrap_doc(f'Index — {title}', shell('<h2>Published Essays</h2>' + '\n'.join(
            f'<article class="{pfx}-entry"><time>{d}</time><h2>{html.escape(t)}</h2><p>{html.escape(s)}</p></article>'
            for t, d, _, s, _ in articles
        )))
        pages['reading.html'] = wrap_doc(f'Reading — {title}', shell('<h2>Reading Shelf</h2><ul><li>The Elements of Typographic Style</li><li>Invisible Cities</li><li>A Pattern Language</li></ul>'))
        pages['colophon.html'] = wrap_doc(f'Colophon — {title}', shell('<p>Typeset in local serif fonts with zero external requests, cookies, or trackers.</p>'))
        pages['404.html'] = wrap_doc(f'Not Found — {title}', shell('<p>That page is not in this notebook. <a href="/">Return to essays</a>.</p>'))

    elif chosen_arch == 'studio':
        mw = rng.choice([940, 980, 1020])
        css = f'''*,*::before,*::after{{box-sizing:border-box}}
body{{margin:0;background:{bg};color:{fg};font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;line-height:1.55}}
.{pfx}-bar{{display:flex;justify-content:space-between;align-items:center;max-width:{mw}px;margin:0 auto;padding:22px 24px}}
.{pfx}-mark{{font-weight:700;letter-spacing:0.08em;text-transform:uppercase;font-size:0.9rem;color:{fg};text-decoration:none}}
.{pfx}-links a{{margin-left:20px;color:{muted};text-decoration:none;font-size:0.88rem}}
.{pfx}-links a:hover{{color:{accent}}}
.{pfx}-stage{{max-width:{mw}px;margin:0 auto;padding:10px 24px 56px}}
.{pfx}-lead{{font-size:1.4rem;font-weight:400;max-width:600px;margin:8px 0 28px}}
.{pfx}-plates{{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:{rng.randint(18, 26)}px}}
.{pfx}-plate{{background:#fff;border:1px solid {border};padding:12px}}
.{pfx}-plate svg{{display:block;width:100%;height:auto}}
.{pfx}-cap{{display:flex;justify-content:space-between;font-size:0.82rem;color:{muted};margin-top:8px}}
.{pfx}-end{{max-width:{mw}px;margin:0 auto;padding:18px 24px 40px;border-top:1px solid {border};font-size:0.82rem;color:{muted}}}
'''
        shades = ['#d8e2dc', '#cad2c5', '#84a98c', '#52796f', '#e5e5e5', '#b7b7a4', '#a5a58d', '#6b705c']
        rng.shuffle(shades)
        plates_data = [
            (_entry_title(), f'Edition of {rng.choice([10,12,15,20,25])} &middot; {year}', _entry_note())
            for _ in range(24)
        ]
        plates = []
        for idx, (label, meta, desc) in enumerate(plates_data):
            c1, c2 = shades[idx % len(shades)], shades[(idx + 3) % len(shades)]
            plates.append(
                f'<figure class="{pfx}-plate" style="margin:0">'
                f'<svg viewBox="0 0 320 200" xmlns="http://www.w3.org/2000/svg">'
                f'<rect width="320" height="200" fill="{c1}"/>'
                f'<polygon points="{rng.randint(20,120)},200 320,{rng.randint(40,140)} 320,200" fill="{c2}"/>'
                f'<circle cx="{rng.randint(60,240)}" cy="{rng.randint(40,110)}" r="{rng.randint(20,38)}" fill="{bg}" opacity="0.72"/>'
                f'</svg><figcaption class="{pfx}-cap"><span>{html.escape(label)}</span><span>{meta}</span></figcaption>'
                f'<p style="font-size:0.8rem;color:{muted};margin:8px 0 0">{html.escape(desc)}</p></figure>'
            )
        shell = lambda body: f'''<header class="{pfx}-bar">
<a class="{pfx}-mark" href="/">{esc_title}</a>
<nav class="{pfx}-links"><a href="/">Selected</a><a href="/series.html">Series</a><a href="/prints.html">Prints</a><a href="/contact.html">Contact</a></nav>
</header>
<main class="{pfx}-stage">{body}</main>
<footer class="{pfx}-end">&copy; {year} {esc_title}. Small-run archival prints.</footer>'''
        pages['index.html'] = wrap_doc(title, shell(f'<h1 class="{pfx}-lead">Selected geometric studies &amp; daylight prints.</h1><div class="{pfx}-plates">{"".join(plates)}</div>'))
        pages['series.html'] = wrap_doc(f'Series — {title}', shell(f'<h1>Series</h1><p>Ongoing print studies made on cotton rag paper in natural light.</p><div class="{pfx}-plates">{"".join(plates[:2])}</div>'))
        pages['prints.html'] = wrap_doc(f'Prints — {title}', shell('<h1>Print Specifications</h1><p>310 gsm matte cotton rag &middot; signed and numbered on verso &middot; unframed flat packs.</p>'))
        pages['contact.html'] = wrap_doc(f'Contact — {title}', shell('<p>Studio visits by appointment. Inquiries are answered weekly.</p>'))
        pages['404.html'] = wrap_doc(f'404 — {title}', shell('<p>Plate not found. <a href="/">Back to gallery</a>.</p>'))

    elif chosen_arch == 'atelier':
        css = f'''*,*::before,*::after{{box-sizing:border-box}}
body{{margin:0;background:{bg};color:{fg};font-family:ui-sans-serif,system-ui,-apple-system,sans-serif;line-height:1.6}}
.{pfx}-grid{{display:grid;grid-template-columns:220px 1fr;min-height:100vh;max-width:960px;margin:0 auto}}
.{pfx}-side{{border-right:1px solid {border};padding:32px 20px}}
.{pfx}-logo{{font-weight:700;font-size:1.08rem;color:{accent};text-decoration:none;display:block;margin-bottom:22px}}
.{pfx}-side a{{display:block;color:{muted};text-decoration:none;padding:6px 0;font-size:0.92rem}}
.{pfx}-side a:hover{{color:{fg}}}
.{pfx}-body{{padding:32px 28px}}
.{pfx}-tag{{display:inline-block;font-family:ui-monospace,monospace;font-size:0.75rem;border:1px solid {border};padding:2px 8px;border-radius:3px;color:{muted};margin-bottom:10px}}
.{pfx}-tbl{{width:100%;border-collapse:collapse;margin-top:18px;font-size:0.9rem}}
.{pfx}-tbl th,.{pfx}-tbl td{{text-align:left;padding:10px 8px;border-bottom:1px solid {border}}}
.{pfx}-tbl th{{color:{muted};font-weight:600;font-size:0.78rem;text-transform:uppercase}}
@media(max-width:720px){{.{pfx}-grid{{grid-template-columns:1fr}}.{pfx}-side{{border-right:none;border-bottom:1px solid {border};padding:18px 20px}}}}
'''
        batches = [
            (f'B-{rng.randint(100, 999)}', _entry_title(), f'{rng.randint(60, 82)}% ratio', f'{rng.randint(8, 36)}h cycle', _entry_note())
            for _ in range(28)
        ]
        rng.shuffle(batches)
        rows = '\n'.join(f'<tr><td><code>{b}</code></td><td>{n}</td><td>{m}</td><td>{t}</td><td>{d}</td></tr>' for b, n, m, t, d in batches)
        shell = lambda body: f'''<div class="{pfx}-grid">
<aside class="{pfx}-side">
<a class="{pfx}-logo" href="/">{esc_title}</a>
<a href="/">Overview</a><a href="/batches.html">Batch Log</a><a href="/notes.html">Method Notes</a><a href="/about.html">About</a>
</aside>
<main class="{pfx}-body">{body}</main>
</div>'''
        pages['index.html'] = wrap_doc(title, shell(f'<span class="{pfx}-tag">SEASON {year}</span><h1>{esc_title}</h1><p>Small-batch fermentation schedules, hydration ratios, and seasonal roast logs.</p><table class="{pfx}-tbl"><thead><tr><th>Batch</th><th>Item</th><th>Ratio</th><th>Timing</th><th>Notes</th></tr></thead><tbody>{rows}</tbody></table>'))
        pages['batches.html'] = wrap_doc(f'Batches — {title}', shell(f'<h1>Recent Batches</h1><table class="{pfx}-tbl"><thead><tr><th>Batch</th><th>Item</th><th>Ratio</th><th>Timing</th><th>Notes</th></tr></thead><tbody>{rows}</tbody></table>'))
        pages['notes.html'] = wrap_doc(f'Notes — {title}', shell('<h1>Method Notes</h1><p>Ambient kitchen temperature shifts bulk fermentation faster than flour blend changes. Log dough temp at mix.</p>'))
        pages['about.html'] = wrap_doc(f'About — {title}', shell('<p>Maintained offline as a personal kitchen reference. No accounts or analytics.</p>'))
        pages['404.html'] = wrap_doc(f'404 — {title}', shell('<p>Entry missing. <a href="/">Go back</a>.</p>'))

    else:  # archive
        css = f'''*,*::before,*::after{{box-sizing:border-box}}
body{{margin:0;background:{bg};color:{fg};font-family:"Helvetica Neue",Arial,sans-serif;line-height:1.5;font-size:15px}}
.{pfx}-hdr{{background:{fg};color:#fff;padding:16px 24px}}
.{pfx}-hdr-in{{max-width:920px;margin:0 auto;display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap}}
.{pfx}-hdr a{{color:#e6edf5;text-decoration:none;margin-left:16px;font-size:0.86rem}}
.{pfx}-hdr .brand{{font-weight:700;margin-left:0;font-size:0.98rem;color:#fff}}
.{pfx}-wrap{{max-width:920px;margin:28px auto;padding:0 24px 48px}}
.{pfx}-ledger{{width:100%;border-collapse:collapse;background:#fff;border:1px solid {border}}}
.{pfx}-ledger th,.{pfx}-ledger td{{padding:10px 12px;border-bottom:1px solid {border};text-align:left;font-size:0.88rem}}
.{pfx}-ledger th{{background:{bg};color:{muted};font-family:ui-monospace,monospace;font-size:0.78rem}}
.{pfx}-note{{color:{muted};font-size:0.84rem;margin-top:18px}}
'''
        items = [
            (f'REC-{rng.randint(100, 999)}', _entry_title(), f'0{rng.randint(1,9)}:{rng.randint(10,59)}', rng.choice(['Stereo Pair', 'Omni Pair', 'Mid-Side', 'Contact Mic']), _entry_note())
            for _ in range(28)
        ]
        rng.shuffle(items)
        trs = '\n'.join(f'<tr><td><code>{c}</code></td><td>{n}</td><td>{d}</td><td>{m}</td><td>{nt}</td></tr>' for c, n, d, m, nt in items)
        shell = lambda body: f'''<header class="{pfx}-hdr"><div class="{pfx}-hdr-in">
<a class="brand" href="/">{esc_title}</a>
<nav><a href="/">Ledger</a><a href="/catalog.html">Catalog</a><a href="/equipment.html">Gear</a><a href="/info.html">Info</a></nav>
</div></header>
<main class="{pfx}-wrap">{body}<p class="{pfx}-note">{esc_title} &middot; Static catalog snapshot {year}</p></main>'''
        pages['index.html'] = wrap_doc(title, shell(f'<h1>Field Recording Index</h1><table class="{pfx}-ledger"><thead><tr><th>ID</th><th>Title</th><th>Length</th><th>Rig</th><th>Field Note</th></tr></thead><tbody>{trs}</tbody></table>'))
        pages['catalog.html'] = wrap_doc(f'Catalog — {title}', shell(f'<h1>Full Tape &amp; Digital Catalog</h1><table class="{pfx}-ledger"><thead><tr><th>ID</th><th>Title</th><th>Length</th><th>Rig</th><th>Field Note</th></tr></thead><tbody>{trs}</tbody></table>'))
        pages['equipment.html'] = wrap_doc(f'Gear — {title}', shell('<h1>Field Rig</h1><ul><li>Dual cardioid condenser pair</li><li>Compact handheld recorder</li><li>Windscreen blimp and fur cover</li></ul>'))
        pages['info.html'] = wrap_doc(f'Info — {title}', shell('<p>Non-commercial ambient sound log stored as plain HTML tables.</p>'))
        pages['404.html'] = wrap_doc(f'404 — {title}', shell('<p>Catalog item not found. <a href="/">Return to ledger</a>.</p>'))

    css_abs_dir = os.path.join(webroot, css_dir)
    os.makedirs(css_abs_dir, mode=0o755, exist_ok=True)
    os.chmod(webroot, 0o755)
    os.chmod(css_abs_dir, 0o755)
    pages['robots.txt'] = 'User-agent: *\nAllow: /\n'
    html_routes = [k for k in sorted(pages) if k.endswith('.html') and k != '404.html']
    pages['sitemap.xml'] = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        + ''.join(f'  <url><loc>/{"" if r == "index.html" else r}</loc></url>\n' for r in html_routes)
        + '</urlset>\n'
    )
    pages['favicon.svg'] = favicon_svg
    pages[f'{css_dir}/{css_name}'] = css

    written = []
    for rel, content in pages.items():
        dest = os.path.join(webroot, rel)
        with open(dest, 'w', encoding='utf-8', newline='\n') as f:
            f.write(content)
        os.chmod(dest, 0o644)
        written.append(rel)
    if clean:
        real_root = os.path.realpath(webroot)
        parts = [p for p in real_root.split(os.sep) if p]
        if real_root == os.sep or len(parts) < 2:
            raise ValueError(f'拒绝清理过浅的伪装站目录：{real_root}')
        written_set = {rel.replace('\\', '/') for rel in written}
        for dirpath, dirnames, filenames in os.walk(real_root, topdown=False):
            for fname in filenames:
                full = os.path.join(dirpath, fname)
                rel = os.path.relpath(full, real_root).replace('\\', '/')
                if rel not in written_set:
                    os.unlink(full)
            for dname in dirnames:
                full = os.path.join(dirpath, dname)
                if os.path.islink(full):
                    os.unlink(full)
                    continue
                rel = os.path.relpath(full, real_root).replace('\\', '/')
                if rel != css_dir:
                    try:
                        os.rmdir(full)
                    except OSError:
                        pass
    return {
        'ok': True,
        'archetype': chosen_arch,
        'title': title,
        'css': css_rel,
        'files': written,
        'seed': seed_bytes.hex()[:12],
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)

    p_map = sub.add_parser('render-map')
    p_map.add_argument('--telemt-port', type=int, default=18080)
    p_map.add_argument('--keepalive', type=int, default=128)
    p_map.add_argument('--keepalive-timeout', default='45s')
    p_map.add_argument('--mirror-cache', action='store_true')

    p_site = sub.add_parser('render-site')
    p_site.add_argument('--domain', required=True)
    p_site.add_argument('--cert', required=True)
    p_site.add_argument('--key', required=True)
    p_site.add_argument('--decoy-port', type=int, default=18081)
    p_site.add_argument('--decoy-webroot')
    p_site.add_argument('--decoy-mirror')
    p_site.add_argument('--max-body-mb', type=int, default=2)
    p_site.add_argument('--proxy-timeout', type=int, default=120)
    p_site.add_argument('--ssl-buffer-size', default='16k')
    p_site.add_argument('--ssl-cache-mb', type=int, default=10)
    p_site.add_argument('--ticket-key', action='append', default=[])
    p_site.add_argument('--pq-tls', action='store_true')
    p_site.add_argument('--brotli', action='store_true')
    p_site.add_argument('--http3', action='store_true')
    p_site.add_argument('--base-path', default='')

    p_aud = sub.add_parser('audit-decoy')
    p_aud.add_argument('--webroot', required=True)
    p_aud.add_argument('--json', action='store_true')

    p_init = sub.add_parser('init-decoy')
    p_init.add_argument('--webroot', required=True)
    p_init.add_argument('--title', default='')
    p_init.add_argument('--seed')
    p_init.add_argument('--archetype', default='auto', choices=('auto',) + DECOY_ARCHETYPES)
    p_init.add_argument('--clean', action='store_true')

    args = parser.parse_args(argv)
    try:
        if args.cmd == 'render-map':
            sys.stdout.write(render_nginx_http_map(
                args.telemt_port, args.keepalive,
                keepalive_timeout=args.keepalive_timeout,
                enable_mirror_cache=args.mirror_cache,
            ))
            return 0
        if args.cmd == 'render-site':
            sys.stdout.write(render_nginx_web_site(
                args.domain, args.cert, args.key,
                decoy_port=args.decoy_port, decoy_webroot=args.decoy_webroot,
                max_body_mb=args.max_body_mb, proxy_timeout_secs=args.proxy_timeout,
                ssl_buffer_size=args.ssl_buffer_size, enable_brotli=args.brotli,
                enable_http3=args.http3, enable_pq_tls=args.pq_tls,
                ticket_key_files=args.ticket_key or None,
                decoy_mirror_url=args.decoy_mirror,
                ssl_session_cache_mb=args.ssl_cache_mb,
                base_path=args.base_path,
            ))
            return 0
        if args.cmd == 'audit-decoy':
            res = audit_decoy_directory(args.webroot)
            if args.json:
                print(json.dumps(res, ensure_ascii=False, indent=2))
            else:
                print(f"伪装站审计：{'通过' if res['ok'] else '失败'}（{res.get('files', 0)} 个文件）")
                for e in res['errors']:
                    print(f'  [错误] {e}')
                for w in res['warnings']:
                    print(f'  [警告] {w}')
            return 0 if res['ok'] else 1
        if args.cmd == 'init-decoy':
            res = generate_unique_starter_site(
                args.webroot, args.title, args.seed, archetype=args.archetype, clean=args.clean
            )
            print(json.dumps(res, ensure_ascii=False, indent=2))
            return 0
    except ValueError as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_NGINX_WEB_PY
}

py_cf_acme() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_CF_ACME_PY'
"""Cloudflare DNS-01 wildcard cert helper, Grey-Cloud A-record upsert,
and 60-second subdomain rotation planner. Stdlib only; never leaks API tokens."""
import argparse
import ipaddress
import json
import os
import re
import secrets
import socket
import ssl
import stat
import sys
import urllib.error
import urllib.parse
import urllib.request

FQDN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
SUB_PREFIXES = ('assets', 'static', 'cdn', 'edge', 'docs', 'media', 'files', 'img', 'pub', 'web')
CLOUDFLARE_IPV4_NETS = tuple(
    ipaddress.IPv4Network(cidr) for cidr in (
        '173.245.48.0/20',
        '103.21.244.0/22',
        '103.22.200.0/22',
        '103.31.4.0/22',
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


class CloudflareError(RuntimeError):
    """Sanitized Cloudflare API error guaranteed never to contain bearer tokens."""


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise CloudflareError(f'拒绝意外重定向（HTTP {code}）')


def _validate_fqdn(value):
    host = str(value).strip().rstrip('.').lower()
    if len(host) > 253 or not FQDN_RE.fullmatch(host):
        raise ValueError(f'域名格式无效：{value}')
    return host


def _validate_ipv4(value):
    return str(ipaddress.IPv4Address(str(value).strip()))


def load_cf_token(path):
    st = os.stat(path)
    if os.name == 'posix' and (st.st_mode & 0o077) != 0:
        raise PermissionError('Cloudflare Token 文件权限过宽，要求 0600')
    with open(path, 'r', encoding='utf-8') as f:
        token = f.read().strip()
    if not token or any(ch.isspace() for ch in token):
        raise ValueError('Cloudflare Token 为空或包含空白字符')
    return token


def _scrub(text, token):
    if not text:
        return ''
    out = str(text)
    if token:
        out = out.replace(token, '[REDACTED]')
    return out[:300]


def cf_request(token, method, path, payload=None, base_url='https://api.cloudflare.com/client/v4', timeout=15.0):
    if not token or any(ch.isspace() for ch in token):
        raise ValueError('Cloudflare Token 格式无效')
    if not path.startswith('/'):
        raise ValueError('API 路径必须以 / 开头')
    url = base_url.rstrip('/') + path
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme not in ('https', 'http'):
        raise ValueError('仅支持 HTTPS/HTTP API 地址')
    if parsed.scheme == 'http' and parsed.hostname not in ('127.0.0.1', 'localhost'):
        raise ValueError('非回环地址禁止使用明文 HTTP')
    data = json.dumps(payload).encode('utf-8') if payload is not None else None
    req = urllib.request.Request(
        url,
        data=data,
        method=method.upper(),
        headers={
            'Authorization': f'Bearer {token}',
            'Content-Type': 'application/json',
            'User-Agent': 'telemt-web-v3/1.0',
        },
    )
    handlers = [urllib.request.ProxyHandler({}), _NoRedirect()]
    if parsed.scheme == 'https':
        ctx = ssl.create_default_context()
        ctx.minimum_version = ssl.TLSVersion.TLSv1_2
        handlers.append(urllib.request.HTTPSHandler(context=ctx))
    opener = urllib.request.build_opener(*handlers)
    try:
        with opener.open(req, timeout=timeout) as resp:
            raw = resp.read(1024 * 1024).decode('utf-8', 'replace')
    except urllib.error.HTTPError as exc:
        body = ''
        try:
            body = exc.read(4096).decode('utf-8', 'replace')
        except OSError:
            pass
        raise CloudflareError(f'Cloudflare API HTTP {exc.code}: {_scrub(body, token)}') from None
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        raise CloudflareError(f'Cloudflare API 请求失败: {_scrub(exc, token)}') from None
    try:
        obj = json.loads(raw)
    except json.JSONDecodeError:
        raise CloudflareError('Cloudflare API 返回无效 JSON') from None
    if not obj.get('success', False):
        errs = obj.get('errors') or []
        msg = '; '.join(_scrub(e.get('message', 'unknown'), token) for e in errs[:3]) or 'unknown error'
        raise CloudflareError(f'Cloudflare API 拒绝请求: {msg}')
    return obj


def verify_zone_access(token, root_domain, base_url='https://api.cloudflare.com/client/v4', timeout=15.0):
    root = _validate_fqdn(root_domain)
    q = urllib.parse.urlencode({'name': root, 'per_page': 5})
    res = cf_request(token, 'GET', f'/zones?{q}', base_url=base_url, timeout=timeout)
    zones = res.get('result') or []
    match = next((z for z in zones if (z.get('name') or '').lower() == root), None)
    if not match:
        raise CloudflareError(f'Token 无法访问域名区域：{root}')
    return {
        'ok': match.get('status') == 'active',
        'zone_id': match['id'],
        'name': match['name'],
        'status': match.get('status', 'unknown'),
    }


def upsert_grey_a_record(token, zone_id, fqdn, ipv4, ttl=300, base_url='https://api.cloudflare.com/client/v4', timeout=15.0):
    """Create or update a DNS-Only (proxied=False) A record."""
    if not re.fullmatch(r'[0-9a-f]{32}', str(zone_id)):
        raise ValueError('zone_id 格式无效')
    host = _validate_fqdn(fqdn)
    ip = _validate_ipv4(ipv4)
    ttl = int(ttl)
    if ttl != 1 and not 60 <= ttl <= 86400:
        raise ValueError('ttl 须为 1（自动）或 60-86400 秒')
    q = urllib.parse.urlencode({'type': 'A', 'name': host})
    existing = cf_request(token, 'GET', f'/zones/{zone_id}/dns_records?{q}', base_url=base_url, timeout=timeout)
    records = existing.get('result') or []
    body = {'type': 'A', 'name': host, 'content': ip, 'ttl': ttl, 'proxied': False}
    if records:
        rec_id = records[0]['id']
        res = cf_request(token, 'PUT', f'/zones/{zone_id}/dns_records/{rec_id}', payload=body, base_url=base_url, timeout=timeout)
        action = 'updated'
    else:
        res = cf_request(token, 'POST', f'/zones/{zone_id}/dns_records', payload=body, base_url=base_url, timeout=timeout)
        action = 'created'
    rec = res.get('result') or {}
    if rec.get('proxied', False):
        raise CloudflareError('安全校验失败：记录仍处于代理（小黄云）状态')
    return {
        'ok': True,
        'action': action,
        'record_id': rec.get('id', ''),
        'name': host,
        'content': ip,
        'proxied': False,
        'ttl': rec.get('ttl', ttl),
    }


def domain_covered_by_wildcard(fqdn, wildcard_root):
    """RFC 6125 strict single-label wildcard check (*.root matches a.root, NOT root or a.b.root)."""
    host = _validate_fqdn(fqdn)
    root = _validate_fqdn(wildcard_root)
    suffix = '.' + root
    if not host.endswith(suffix):
        return False
    left = host[:-len(suffix)]
    return bool(left) and '.' not in left


def generate_subdomain_candidate(wildcard_root):
    root = _validate_fqdn(wildcard_root)
    prefix = secrets.choice(SUB_PREFIXES)
    tag = secrets.token_hex(2)
    return f'{prefix}-{tag}.{root}'


def write_certbot_cf_ini(token, path):
    if not token or any(ch.isspace() for ch in token):
        raise ValueError('Cloudflare Token 格式无效')
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, mode=0o700, exist_ok=True)
    tmp = os.path.join(parent, f'.cf-ini-{secrets.token_hex(6)}.tmp')
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as f:
            f.write(f'dns_cloudflare_api_token = {token}\n')
        os.replace(tmp, path)
        if os.name == 'posix':
            os.chmod(path, 0o600)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise
    return path


def is_cloudflare_proxy_ipv4(ip_str):
    addr = ipaddress.IPv4Address(str(ip_str).strip())
    return any(addr in net for net in CLOUDFLARE_IPV4_NETS)


def check_domain_dns(fqdn, expected_ipv4, resolver=None):
    """Zero-token DNS pre-flight check: verify grey-cloud A record matches this VPS IPv4."""
    host = _validate_fqdn(fqdn)
    expected = _validate_ipv4(expected_ipv4)
    ipv4_records = []
    ipv6_records = []
    errors = []
    warnings = []
    resolve_fn = resolver or socket.getaddrinfo
    try:
        infos = resolve_fn(host, 443, type=socket.SOCK_STREAM)
        for fam, _, _, _, sockaddr in infos:
            ip = sockaddr[0]
            if fam == socket.AF_INET and ip not in ipv4_records:
                ipv4_records.append(ip)
            elif fam == socket.AF_INET6 and ip not in ipv6_records:
                ipv6_records.append(ip)
    except OSError as exc:
        errors.append(f'无法解析域名 {host}：{exc}（请先在 DNS 面板添加 A 记录并等待生效）')
    cloudflare_proxied = any(is_cloudflare_proxy_ipv4(ip) for ip in ipv4_records)
    matches_ip = expected in ipv4_records
    has_aaaa = len(ipv6_records) > 0
    if cloudflare_proxied:
        errors.append('检测到域名指向 Cloudflare 代理 IP（小黄云已开启）。请切换为「仅 DNS / 灰云」后再重试。')
    if not errors and not matches_ip:
        found = ', '.join(ipv4_records) if ipv4_records else '无 A 记录'
        errors.append(f'域名当前解析 IPv4（{found}）与本机公网 IPv4（{expected}）不一致。')
    if has_aaaa:
        warnings.append('检测到 AAAA（IPv6）记录；当前部署为 IPv4-only，建议在 DNS 中移除 AAAA 记录以避免客户端握手超时。')
    return {
        'ok': matches_ip and not cloudflare_proxied,
        'fqdn': host,
        'expected_ipv4': expected,
        'ipv4': ipv4_records,
        'ipv6': ipv6_records,
        'matches_ip': matches_ip,
        'cloudflare_proxied': cloudflare_proxied,
        'has_aaaa': has_aaaa,
        'errors': errors,
        'warnings': warnings,
    }


def plan_domain_rotation(old_fqdn, new_fqdn, wildcard_root, ipv4):
    old_h = _validate_fqdn(old_fqdn)
    new_h = _validate_fqdn(new_fqdn)
    root = _validate_fqdn(wildcard_root)
    ip = _validate_ipv4(ipv4)
    if new_h == old_h:
        raise ValueError('新子域名不能与当前子域名相同')
    if not domain_covered_by_wildcard(new_h, root):
        raise ValueError(f'新子域名 {new_h} 不在通配符证书 *.{root} 单级覆盖范围内')
    return {
        'ok': True,
        'old_domain': old_h,
        'new_domain': new_h,
        'wildcard_root': root,
        'ipv4': ip,
        'requires_new_cert': False,
        'requires_ct_entry': False,
        'steps': [
            'upsert_grey_a_record',
            'render_and_validate_nginx',
            'reload_nginx_graceful',
            'update_telemt_vhost_and_drain_reload',
            'run_web_audit_and_probe',
        ],
    }


def plan_switch_to_wildcard(current_fqdn, wildcard_root, ipv4):
    """Non-destructive migration plan from HTTP-01 single-domain cert to DNS-01 wildcard.
    Preserves current_fqdn verbatim so 100% of existing tg://webproxy links stay valid."""
    host = _validate_fqdn(current_fqdn)
    root = _validate_fqdn(wildcard_root)
    ip = _validate_ipv4(ipv4)
    if not domain_covered_by_wildcard(host, root):
        raise ValueError(f'当前域名 {host} 不在通配符证书 *.{root} 单级覆盖范围内')
    return {
        'ok': True,
        'domain': host,
        'wildcard_root': root,
        'ipv4': ip,
        'links_unchanged': True,
        'requires_ct_entry': False,
        'steps': [
            'verify_zone_access',
            'write_cf_ini_0600',
            'issue_wildcard_dns01_cert_p256',
            'switch_nginx_cert_paths_and_reload',
            'confirm_port80_closed',
            'enable_60s_domain_rotation',
        ],
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)

    p_vz = sub.add_parser('verify-zone')
    p_vz.add_argument('--token-file', required=True)
    p_vz.add_argument('--root', required=True)

    p_up = sub.add_parser('upsert-dns')
    p_up.add_argument('--token-file', required=True)
    p_up.add_argument('--zone-id', required=True)
    p_up.add_argument('--fqdn', required=True)
    p_up.add_argument('--ipv4', required=True)
    p_up.add_argument('--ttl', type=int, default=300)

    p_ini = sub.add_parser('write-cf-ini')
    p_ini.add_argument('--token-file', required=True)
    p_ini.add_argument('--out', required=True)

    p_wc = sub.add_parser('check-wildcard')
    p_wc.add_argument('--fqdn', required=True)
    p_wc.add_argument('--root', required=True)

    p_gen = sub.add_parser('gen-subdomain')
    p_gen.add_argument('--root', required=True)

    p_rot = sub.add_parser('plan-rotate')
    p_rot.add_argument('--old', required=True)
    p_rot.add_argument('--new', required=True)
    p_rot.add_argument('--root', required=True)
    p_rot.add_argument('--ipv4', required=True)

    p_sw = sub.add_parser('plan-switch-wildcard')
    p_sw.add_argument('--fqdn', required=True)
    p_sw.add_argument('--root', required=True)
    p_sw.add_argument('--ipv4', required=True)

    p_dns = sub.add_parser('check-dns')
    p_dns.add_argument('--fqdn', required=True)
    p_dns.add_argument('--ipv4', required=True)
    p_dns.add_argument('--json', action='store_true')

    args = parser.parse_args(argv)
    try:
        if args.cmd == 'verify-zone':
            token = load_cf_token(args.token_file)
            print(json.dumps(verify_zone_access(token, args.root), ensure_ascii=False))
            return 0
        if args.cmd == 'upsert-dns':
            token = load_cf_token(args.token_file)
            print(json.dumps(upsert_grey_a_record(token, args.zone_id, args.fqdn, args.ipv4, args.ttl), ensure_ascii=False))
            return 0
        if args.cmd == 'write-cf-ini':
            token = load_cf_token(args.token_file)
            write_certbot_cf_ini(token, args.out)
            print('ok')
            return 0
        if args.cmd == 'check-wildcard':
            ok = domain_covered_by_wildcard(args.fqdn, args.root)
            print(json.dumps({'ok': ok, 'fqdn': args.fqdn, 'wildcard': f'*.{args.root}'}))
            return 0 if ok else 1
        if args.cmd == 'gen-subdomain':
            print(generate_subdomain_candidate(args.root))
            return 0
        if args.cmd == 'plan-rotate':
            print(json.dumps(plan_domain_rotation(args.old, args.new, args.root, args.ipv4), ensure_ascii=False))
            return 0
        if args.cmd == 'plan-switch-wildcard':
            print(json.dumps(plan_switch_to_wildcard(args.fqdn, args.root, args.ipv4), ensure_ascii=False))
            return 0
        if args.cmd == 'check-dns':
            res = check_domain_dns(args.fqdn, args.ipv4)
            if args.json:
                print(json.dumps(res, ensure_ascii=False, indent=2))
            else:
                print(f"DNS 预检（{res['fqdn']}）：{'通过' if res['ok'] else '失败'}")
                for e in res['errors']:
                    print(f'  [错误] {e}')
                for w in res['warnings']:
                    print(f'  [提醒] {w}')
            return 0 if res['ok'] else 1
    except (ValueError, PermissionError, OSError, CloudflareError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_CF_ACME_PY
}

py_telemt_api() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_TELEMT_API_PY'
"""Loopback-only Telemt 3.5.18 Control API client, multi-IP link leak detector,
and silent-block blackout analyzer. Stdlib only; never leaks bearer tokens."""
import argparse
import collections
import json
import os
import statistics
import sys
import time
import urllib.error
import urllib.parse
import urllib.request


class TelemtApiError(RuntimeError):
    """Sanitized Control API error."""


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise TelemtApiError(f'Control API 拒绝重定向（HTTP {code}）')


def _read_token_file(path):
    st = os.stat(path)
    if os.name == 'posix' and (st.st_mode & 0o077) != 0:
        raise PermissionError('API Token 文件权限过宽，要求 0600')
    with open(path, 'r', encoding='utf-8') as f:
        tok = f.read().strip()
    if not tok:
        raise ValueError('API Token 为空')
    return tok


class TelemtApiClient:
    def __init__(self, port=9091, token_path=None, token=None, host='127.0.0.1', timeout=10.0):
        if host not in ('127.0.0.1', 'localhost'):
            raise ValueError('Control API 客户端仅允许连接本机回环地址')
        if isinstance(port, bool) or not isinstance(port, int) or not 1024 <= port <= 65535:
            raise ValueError(f'API 端口无效：{port}')
        if token is None:
            if not token_path:
                raise ValueError('必须提供 token 或 token_path')
            token = _read_token_file(token_path)
        self._token = token.strip()
        self.base_url = f'http://{host}:{port}'
        self.timeout = float(timeout)
        self._opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), _NoRedirect())

    def _request(self, method, path, payload=None):
        if not path.startswith('/'):
            raise ValueError('API 路径必须以 / 开头')
        data = json.dumps(payload).encode('utf-8') if payload is not None else None
        headers = {'Authorization': f'Bearer {self._token}'}
        if data is not None:
            headers['Content-Type'] = 'application/json'
        req = urllib.request.Request(self.base_url + path, data=data, method=method.upper(), headers=headers)
        try:
            with self._opener.open(req, timeout=self.timeout) as resp:
                raw = resp.read(2 * 1024 * 1024).decode('utf-8', 'replace')
                return json.loads(raw) if raw.strip() else {}
        except urllib.error.HTTPError as exc:
            body = ''
            try:
                body = exc.read(2048).decode('utf-8', 'replace').replace(self._token, '[REDACTED]')
            except OSError:
                pass
            raise TelemtApiError(f'HTTP {exc.code}: {body[:240]}') from None
        except (urllib.error.URLError, TimeoutError, OSError, json.JSONDecodeError) as exc:
            raise TelemtApiError(f'请求失败: {str(exc).replace(self._token, "[REDACTED]")[:200]}') from None

    def get_health_ready(self):
        return self._request('GET', '/v1/health/ready')

    def get_users_active_ips(self):
        return self._request('GET', '/v1/stats/users/active-ips')

    def get_web_status(self):
        return self._request('GET', '/v1/runtime/web/status')

    def list_web_sessions(self, limit=200, user=None, host=None):
        params = {'limit': max(1, min(int(limit), 200))}
        if user:
            params['user'] = user
        if host:
            params['host'] = host
        return self._request('GET', '/v1/runtime/web/sessions?' + urllib.parse.urlencode(params))

    def close_web_sessions(self, runtime_instance, selector):
        body = {'runtime_instance': str(runtime_instance), 'selector': selector}
        return self._request('POST', '/v1/runtime/web/sessions/close', body)

    def poll_operation(self, op_id, timeout_secs=15.0):
        deadline = time.monotonic() + timeout_secs
        while time.monotonic() < deadline:
            res = self._request('GET', f'/v1/runtime/web/operations/{urllib.parse.quote(str(op_id), safe="")}')
            state = ((res.get('data') or res).get('state') or '').lower()
            if state in ('succeeded', 'completed', 'done', 'failed', 'cancelled'):
                return res
            time.sleep(0.25)
        raise TelemtApiError('等待异步会话关闭操作超时')

    def reload_config(self, mode='drain', timeout_secs=30, failure_policy='rollback'):
        payload = {
            'mode': mode,
            'failure_policy': failure_policy,
        }
        if mode == 'drain':
            payload['timeout_secs'] = int(timeout_secs)
        return self._request('POST', '/v1/system/reload', payload)

    def poll_reload(self, reload_id, timeout_secs=35.0):
        deadline = time.monotonic() + timeout_secs
        while time.monotonic() < deadline:
            res = self._request('GET', f'/v1/system/reload/{urllib.parse.quote(str(reload_id), safe="")}')
            data = res.get('data') or res
            state = (data.get('phase') or data.get('status') or data.get('state') or '').lower()
            if state in ('succeeded', 'failed', 'rolled_back'):
                return res
            time.sleep(0.3)
        raise TelemtApiError('等待配置热重载超时')

    def disable_user(self, username):
        return self._request('POST', f'/v1/users/{urllib.parse.quote(username, safe="")}/disable', {})

    def rotate_user_secret(self, username):
        return self._request('POST', f'/v1/users/{urllib.parse.quote(username, safe="")}/rotate-secret', {})


def analyze_user_ip_spread(sessions, threshold=4, active_ip_stats=None):
    """Aggregate concurrent unique source IPs per user. Returns NO raw client IPs."""
    threshold = max(2, int(threshold))
    ip_sets = collections.defaultdict(set)
    counts = collections.Counter()
    for sess in sessions or ():
        user = sess.get('user') or sess.get('username') or 'unknown'
        counts[user] += 1
        ip = sess.get('client_ip') or sess.get('ip') or sess.get('peer_ip') or ''
        if ip:
            ip_sets[user].add(ip)
    alerts = []
    seen_users = set()
    for user, ips in sorted(ip_sets.items()):
        seen_users.add(user)
        if len(ips) > threshold:
            alerts.append({
                'user': user,
                'unique_ips': len(ips),
                'sessions': counts[user],
                'threshold': threshold,
            })
    if not ip_sets and isinstance(active_ip_stats, dict):
        for user, val in sorted(active_ip_stats.items()):
            if user in seen_users:
                continue
            unique_cnt = 0
            if isinstance(val, int):
                unique_cnt = val
            elif isinstance(val, list):
                unique_cnt = len({str(x) for x in val if x})
            elif isinstance(val, dict):
                raw_cnt = val.get('active_ips') if 'active_ips' in val else val.get('count', 0)
                if isinstance(raw_cnt, int):
                    unique_cnt = raw_cnt
            if unique_cnt > threshold:
                alerts.append({
                    'user': str(user),
                    'unique_ips': unique_cnt,
                    'sessions': counts.get(str(user), 0),
                    'threshold': threshold,
                })
    return alerts


def _extract_users_active_ip_counts(payload):
    inner = payload.get('data') if isinstance(payload, dict) and 'data' in payload else payload
    if isinstance(inner, list):
        out = {}
        for row in inner:
            if not isinstance(row, dict):
                continue
            user = row.get('username') or row.get('user')
            if not user:
                continue
            val = row.get('active_ips')
            if isinstance(val, list):
                out[str(user)] = len({str(x) for x in val if x})
            elif isinstance(val, int) and not isinstance(val, bool):
                out[str(user)] = val
        return out
    if not isinstance(inner, dict):
        return {}
    data = inner['users'] if isinstance(inner.get('users'), dict) else inner
    out = {}
    for user, val in data.items():
        if isinstance(val, int) and not isinstance(val, bool):
            out[str(user)] = val
        elif isinstance(val, list):
            out[str(user)] = len({str(x) for x in val if x})
        elif isinstance(val, dict):
            if isinstance(val.get('active_ips'), int) and not isinstance(val.get('active_ips'), bool):
                out[str(user)] = val['active_ips']
            elif isinstance(val.get('count'), int) and not isinstance(val.get('count'), bool):
                out[str(user)] = val['count']
            elif isinstance(val.get('ips'), list):
                out[str(user)] = len({str(x) for x in val['ips'] if x})
    return out


def _extract_web_session_counts(web_status_payload):
    data = web_status_payload.get('data') if isinstance(web_status_payload, dict) and isinstance(web_status_payload.get('data'), dict) else web_status_payload
    if not isinstance(data, dict):
        return 0, 0
    sessions = data.get('active_sessions')
    streams = data.get('active_streams')
    if sessions is None or streams is None:
        cap = data.get('capacity') or {}
        resources = cap.get('resources') if isinstance(cap, dict) else []
        if isinstance(resources, list):
            for r in resources:
                if not isinstance(r, dict):
                    continue
                name = str(r.get('name') or r.get('resource') or '')
                used = r.get('used')
                if not isinstance(used, int):
                    continue
                if sessions is None and name in ('sessions', 'active_sessions'):
                    sessions = used
                if streams is None and name in ('streams', 'active_streams'):
                    streams = used
    return max(0, int(sessions or 0)), max(0, int(streams or 0))


def detect_silent_blackout(
    baseline_counts,
    current_active,
    local_healthy,
    min_baseline_samples=6,
    min_baseline_median=3,
    cliff_ratio=0.10,
):
    """Detect probable external blocking: local stack healthy, traffic dropped off a cliff."""
    samples = [int(x) for x in (baseline_counts or ()) if isinstance(x, (int, float)) and x >= 0]
    current = max(0, int(current_active))
    if not local_healthy:
        return {'suspected': False, 'reason': 'local_unhealthy', 'median_baseline': None, 'current': current}
    if len(samples) < min_baseline_samples:
        return {'suspected': False, 'reason': 'insufficient_baseline', 'median_baseline': None, 'current': current}
    med = float(statistics.median(samples))
    if med < min_baseline_median:
        return {'suspected': False, 'reason': 'low_baseline', 'median_baseline': med, 'current': current}
    if current <= max(0, int(med * cliff_ratio)):
        return {'suspected': True, 'reason': 'traffic_cliff', 'median_baseline': med, 'current': current}
    return {'suspected': False, 'reason': 'normal', 'median_baseline': med, 'current': current}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=9091)
    parser.add_argument('--token-file', default='/etc/telemt-web/api.token')
    sub = parser.add_subparsers(dest='cmd', required=True)
    sub.add_parser('status')
    p_s = sub.add_parser('sessions')
    p_s.add_argument('--user')
    p_s.add_argument('--limit', type=int, default=200)
    p_r = sub.add_parser('reload')
    p_r.add_argument('--mode', default='drain')
    p_dis = sub.add_parser('disable-user')
    p_dis.add_argument('--user', required=True)
    p_rot = sub.add_parser('rotate-secret')
    p_rot.add_argument('--user', required=True)
    p_lk = sub.add_parser('check-leaks')
    p_lk.add_argument('--threshold', type=int, default=4)
    sub.add_parser('snapshot')
    p_bo = sub.add_parser('check-blackout')
    p_bo.add_argument('--current', type=int, required=True)
    p_bo.add_argument('--local-healthy', action='store_true')

    args = parser.parse_args(argv)
    try:
        if args.cmd == 'check-blackout':
            baseline = json.loads(sys.stdin.read(65536) or '[]')
            print(json.dumps(detect_silent_blackout(baseline, args.current, args.local_healthy), ensure_ascii=False))
            return 0
        cli = TelemtApiClient(port=args.port, token_path=args.token_file)
        if args.cmd == 'status':
            print(json.dumps(cli.get_web_status(), ensure_ascii=False, indent=2))
            return 0
        if args.cmd == 'sessions':
            print(json.dumps(cli.list_web_sessions(limit=args.limit, user=args.user), ensure_ascii=False, indent=2))
            return 0
        if args.cmd == 'reload':
            res = cli.reload_config(mode=args.mode)
            rid = (res.get('data') or res).get('reload_id')
            final = cli.poll_reload(rid) if rid else res
            print(json.dumps(final, ensure_ascii=False))
            return 0
        if args.cmd == 'disable-user':
            print(json.dumps(cli.disable_user(args.user), ensure_ascii=False))
            return 0
        if args.cmd == 'rotate-secret':
            print(json.dumps(cli.rotate_user_secret(args.user), ensure_ascii=False))
            return 0
        if args.cmd == 'check-leaks':
            sessions = []
            try:
                res = cli.list_web_sessions(limit=200)
                data = res.get('data') or res
                sessions = data.get('sessions') or data.get('items') or []
            except TelemtApiError:
                sessions = []
            active_ip_stats = None
            if not sessions:
                try:
                    active_ip_stats = _extract_users_active_ip_counts(cli.get_users_active_ips())
                except TelemtApiError:
                    active_ip_stats = None
            alerts = analyze_user_ip_spread(sessions, threshold=args.threshold, active_ip_stats=active_ip_stats)
            print(json.dumps({'ok': len(alerts) == 0, 'alerts': alerts}, ensure_ascii=False))
            return 0
        if args.cmd == 'snapshot':
            healthy = False
            try:
                cli.get_health_ready()
                healthy = True
            except TelemtApiError:
                healthy = False
            active_sessions = 0
            active_streams = 0
            try:
                active_sessions, active_streams = _extract_web_session_counts(cli.get_web_status())
            except TelemtApiError:
                pass
            users_active_ips = {}
            try:
                users_active_ips = _extract_users_active_ip_counts(cli.get_users_active_ips())
            except TelemtApiError:
                users_active_ips = {}
            print(json.dumps({
                'healthy': healthy,
                'active_sessions': active_sessions,
                'active_streams': active_streams,
                'users_active_ips': users_active_ips,
            }, ensure_ascii=False))
            return 0
    except (ValueError, PermissionError, OSError, TelemtApiError, json.JSONDecodeError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_TELEMT_API_PY
}

py_web_users() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_USERS_PY'
"""Multi-user manager for Telemt WEB v3.0 (0600 atomic JSON store, quotas,
expiry, secret rotation, and tg://webproxy link formatter). Stdlib only."""
import argparse
import datetime
import json
import os
import re
import secrets
import sys
import time
import urllib.parse

USERNAME_RE = re.compile(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$')
HEX32_RE = re.compile(r'^[0-9a-f]{32}$')
FQDN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
STORE_VERSION = 1

CLIENT_GUIDANCE = (
    '支持范围：Telegram Desktop 7.1.1+ / Android 12.10+ / 支持 WEB 代理的官方 iOS 版。\n'
    '提示：已启用 HTTP/2 原生 https-lanes 优先、Brotli/Gzip 单飞行窗桥接页与 TLS 1.3 会话复用；iOS 列表显示"未测速"属正常。\n'
    '提示：官方客户端不会后台自动轮换未启用的 WEB 条目，建议同时导入两台节点的代理链接，按需手动切换。'
)


def _now_ts():
    return int(time.time())


def _validate_name(name):
    if not isinstance(name, str) or not USERNAME_RE.fullmatch(name):
        raise ValueError(f'用户名无效（1-64 位字母数字及 ._-）：{name!r}')
    return name


def _parse_expiry(value):
    if value is None or value == '':
        return None
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        return int(value)
    text = str(value).strip()
    if text.isdecimal():
        return int(text)
    if re.fullmatch(r'\d{4}-\d{2}-\d{2}', text):
        dt = datetime.datetime.strptime(text, '%Y-%m-%d').replace(
            hour=23, minute=59, second=59, tzinfo=datetime.timezone.utc
        )
        return int(dt.timestamp())
    raise ValueError(f'到期时间格式无效（支持 YYYY-MM-DD 或 Unix 时间戳）：{value!r}')


def load_users(path):
    if not os.path.exists(path):
        return {'version': STORE_VERSION, 'users': []}
    st = os.stat(path)
    if os.name == 'posix' and (st.st_mode & 0o077) != 0:
        raise PermissionError('users.json 权限过宽，要求 0600')
    with open(path, 'r', encoding='utf-8') as f:
        data = json.load(f)
    if not isinstance(data, dict) or not isinstance(data.get('users'), list):
        raise ValueError('users.json 格式损坏')
    return data


def save_users(path, store):
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, mode=0o700, exist_ok=True)
    tmp = os.path.join(parent, f'.users-{secrets.token_hex(6)}.tmp')
    payload = json.dumps({'version': STORE_VERSION, 'users': store['users']}, ensure_ascii=False, indent=2) + '\n'
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as f:
            f.write(payload)
        os.replace(tmp, path)
        if os.name == 'posix':
            os.chmod(path, 0o600)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def _find(store, name):
    for u in store['users']:
        if u['name'] == name:
            return u
    return None


def add_user(
    store,
    name,
    secret_mode='dd',
    max_sessions=24,
    max_streams=512,
    max_streams_per_session=96,
    expires_at=None,
    note='',
    secret_hex=None,
    now=None,
):
    name = _validate_name(name)
    if _find(store, name) is not None:
        raise ValueError(f'用户已存在：{name}')
    if secret_mode not in ('dd', 'plain'):
        raise ValueError('secret_mode 仅支持 dd 或 plain')
    sec = secret_hex.lower() if secret_hex else secrets.token_hex(16)
    if not HEX32_RE.fullmatch(sec):
        raise ValueError('secret 必须是 32 位十六进制字符')
    for label, val in (
        ('max_sessions', max_sessions),
        ('max_streams', max_streams),
        ('max_streams_per_session', max_streams_per_session),
    ):
        if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
            raise ValueError(f'{label} 必须是正整数')
    ts = int(now if now is not None else _now_ts())
    entry = {
        'name': name,
        'secret': sec,
        'secret_mode': secret_mode,
        'enabled': True,
        'max_sessions': max_sessions,
        'max_streams': max_streams,
        'max_streams_per_session': max_streams_per_session,
        'expires_at': _parse_expiry(expires_at),
        'note': str(note or '')[:64],
        'created_at': ts,
        'updated_at': ts,
    }
    store['users'].append(entry)
    return entry


def set_user_enabled(store, name, enabled, now=None):
    u = _find(store, _validate_name(name))
    if u is None:
        raise ValueError(f'用户不存在：{name}')
    u['enabled'] = bool(enabled)
    u['updated_at'] = int(now if now is not None else _now_ts())
    return u


def rotate_user(store, name, secret_hex=None, now=None):
    u = _find(store, _validate_name(name))
    if u is None:
        raise ValueError(f'用户不存在：{name}')
    sec = secret_hex.lower() if secret_hex else secrets.token_hex(16)
    if not HEX32_RE.fullmatch(sec):
        raise ValueError('secret 必须是 32 位十六进制字符')
    u['secret'] = sec
    u['updated_at'] = int(now if now is not None else _now_ts())
    return u


def revoke_user(store, name):
    name = _validate_name(name)
    before = len(store['users'])
    store['users'] = [u for u in store['users'] if u['name'] != name]
    if len(store['users']) == before:
        raise ValueError(f'用户不存在：{name}')
    return True


def prune_expired_users(store, now=None):
    ts = int(now if now is not None else _now_ts())
    disabled = []
    for u in store['users']:
        exp = u.get('expires_at')
        if u.get('enabled', True) and exp is not None and exp <= ts:
            u['enabled'] = False
            u['updated_at'] = ts
            disabled.append(u['name'])
    return disabled


def active_users_for_config(store, now=None):
    ts = int(now if now is not None else _now_ts())
    out = []
    for u in store['users']:
        exp = u.get('expires_at')
        if u.get('enabled', True) and (exp is None or exp > ts):
            out.append(u)
    return out


def format_user_links(user, host, base_path=''):
    host = str(host).strip().rstrip('.').lower()
    if not FQDN_RE.fullmatch(host):
        raise ValueError(f'域名无效：{host}')
    bp = (base_path or '').strip('/')
    server = f'{host}/{bp}' if bp else host
    server_enc = urllib.parse.quote(server, safe='.-')
    wire_secret = ('dd' if user.get('secret_mode', 'dd') == 'dd' else '') + user['secret']
    tg_link = f'tg://webproxy?server={server_enc}&secret={wire_secret}'
    web_link = f'https://t.me/webproxy?server={server_enc}&secret={wire_secret}'
    return {
        'user': user['name'],
        'enabled': bool(user.get('enabled', True)),
        'tg_link': tg_link,
        'https_link': web_link,
        'guidance': CLIENT_GUIDANCE,
    }


def upgrade_legacy_quotas(store, target_sessions=24, target_streams=512, target_sps=96, now=None):
    """Idempotently lift legacy v3.0 default user quotas without touching secrets or higher custom limits."""
    ts = int(now if now is not None else _now_ts())
    upgraded = []
    for u in store['users']:
        changed = False
        if int(u.get('max_sessions', 0)) < target_sessions and int(u.get('max_sessions', 0)) <= 8:
            u['max_sessions'] = target_sessions
            changed = True
        if int(u.get('max_streams', 0)) < target_streams and int(u.get('max_streams', 0)) <= 256:
            u['max_streams'] = target_streams
            changed = True
        if int(u.get('max_streams_per_session', 0)) < target_sps and int(u.get('max_streams_per_session', 0)) <= 64:
            u['max_streams_per_session'] = target_sps
            changed = True
        if changed:
            u['updated_at'] = ts
            upgraded.append(u['name'])
    return upgraded


def _masked_row(u):
    exp = u.get('expires_at')
    exp_str = (
        datetime.datetime.fromtimestamp(exp, tz=datetime.timezone.utc).strftime('%Y-%m-%d')
        if exp else '永久'
    )
    return {
        'name': u['name'],
        'enabled': bool(u.get('enabled', True)),
        'secret_mode': u.get('secret_mode', 'dd'),
        'max_sessions': u.get('max_sessions', 8),
        'max_streams': u.get('max_streams', 256),
        'expires': exp_str,
        'note': u.get('note', ''),
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--store', default='/etc/telemt-web/users.json')
    sub = parser.add_subparsers(dest='cmd', required=True)

    p_add = sub.add_parser('add')
    p_add.add_argument('--name', required=True)
    p_add.add_argument('--mode', default='dd', choices=('dd', 'plain'))
    p_add.add_argument('--max-sessions', type=int, default=24)
    p_add.add_argument('--max-streams', type=int, default=512)
    p_add.add_argument('--max-streams-per-session', type=int, default=96)
    p_add.add_argument('--expires')
    p_add.add_argument('--note', default='')

    sub.add_parser('list')
    for cname in ('disable', 'enable', 'rotate', 'revoke'):
        p = sub.add_parser(cname)
        p.add_argument('--name', required=True)
    sub.add_parser('gc-expired')
    sub.add_parser('upgrade-quotas')

    p_lk = sub.add_parser('links')
    p_lk.add_argument('--host', required=True)
    p_lk.add_argument('--base-path', default='')
    p_lk.add_argument('--name')
    p_lk.add_argument('--qr', action='store_true', help=argparse.SUPPRESS)
    p_lk.add_argument('--json', action='store_true')

    sub.add_parser('export-config-users')

    args = parser.parse_args(argv)
    try:
        store = load_users(args.store)
        if args.cmd == 'add':
            u = add_user(
                store, args.name, secret_mode=args.mode,
                max_sessions=args.max_sessions, max_streams=args.max_streams,
                max_streams_per_session=args.max_streams_per_session,
                expires_at=args.expires, note=args.note,
            )
            save_users(args.store, store)
            print(json.dumps(_masked_row(u), ensure_ascii=False))
            return 0
        if args.cmd == 'list':
            print(json.dumps([_masked_row(u) for u in store['users']], ensure_ascii=False, indent=2))
            return 0
        if args.cmd == 'disable':
            u = set_user_enabled(store, args.name, False)
            save_users(args.store, store)
            print(json.dumps(_masked_row(u), ensure_ascii=False))
            return 0
        if args.cmd == 'enable':
            u = set_user_enabled(store, args.name, True)
            save_users(args.store, store)
            print(json.dumps(_masked_row(u), ensure_ascii=False))
            return 0
        if args.cmd == 'rotate':
            u = rotate_user(store, args.name)
            save_users(args.store, store)
            print(json.dumps(_masked_row(u), ensure_ascii=False))
            return 0
        if args.cmd == 'revoke':
            revoke_user(store, args.name)
            save_users(args.store, store)
            print(json.dumps({'ok': True, 'revoked': args.name}, ensure_ascii=False))
            return 0
        if args.cmd == 'gc-expired':
            disabled = prune_expired_users(store)
            if disabled:
                save_users(args.store, store)
            print(json.dumps({'disabled': disabled}, ensure_ascii=False))
            return 0
        if args.cmd == 'upgrade-quotas':
            upgraded = upgrade_legacy_quotas(store)
            if upgraded:
                save_users(args.store, store)
            print(json.dumps({'upgraded': upgraded}, ensure_ascii=False))
            return 0
        if args.cmd == 'export-config-users':
            print(json.dumps(active_users_for_config(store), ensure_ascii=False))
            return 0
        if args.cmd == 'links':
            targets = [u for u in store['users'] if (not args.name or u['name'] == args.name)]
            if args.name and not targets:
                raise ValueError(f'用户不存在：{args.name}')
            items = [format_user_links(u, args.host, args.base_path) for u in targets]
            if args.json:
                print(json.dumps(items, ensure_ascii=False, indent=2))
                return 0
            for item in items:
                state = '启用' if item['enabled'] else '已停用'
                print(f"\n用户：{item['user']}（{state}）")
                print(f"  Telegram 深链：{item['tg_link']}")
                print(f"  HTTPS 备用链 ：{item['https_link']}")
            print(f'\n{CLIENT_GUIDANCE}')
            return 0
    except (ValueError, PermissionError, OSError, json.JSONDecodeError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_USERS_PY
}

py_web_audit() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_AUDIT_PY'
"""9-vector Anti-Oracle, cookie hygiene, TLS/keepalive hygiene, and zero-log-leak auditor
for Telemt WEB v3.2 endpoints. Strictly distinguishes connection failures from valid rejections."""
import argparse
import base64
import datetime
import json
import os
import re
import secrets
import socket
import ssl
import sys

FQDN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
LEAK_HEADER_TAGS = ('telemt', 'tproxy', 'mtproxy')


def _validate_fqdn(value):
    host = str(value).strip().rstrip('.').lower()
    if len(host) > 253 or not FQDN_RE.fullmatch(host):
        raise ValueError(f'域名格式无效：{value}')
    return host


def _normalize_base(base_path):
    bp = (base_path or '').strip('/')
    return f'/{bp}/' if bp else '/'


def _tls_connect(host, port, sni, alpn=('h2', 'http/1.1'), cafile=None, verify=True, timeout=5.0):
    if verify:
        ctx = ssl.create_default_context(cafile=cafile)
    else:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
    ctx.minimum_version = ssl.TLSVersion.TLSv1_2
    if alpn:
        ctx.set_alpn_protocols(list(alpn))
    raw = socket.create_connection((host, port), timeout=timeout)
    raw.settimeout(timeout)
    try:
        return ctx.wrap_socket(raw, server_hostname=sni)
    except Exception:
        raw.close()
        raise


def _https_raw_request(host, port, sni, method, target, headers=None, body=b'', cafile=None, timeout=5.0):
    hdrs = {'Host': sni, 'Connection': 'close', 'User-Agent': 'Mozilla/5.0'}
    if headers:
        hdrs.update(headers)
    if body and 'Content-Length' not in hdrs:
        hdrs['Content-Length'] = str(len(body))
    head = f'{method} {target} HTTP/1.1\r\n' + ''.join(f'{k}: {v}\r\n' for k, v in hdrs.items()) + '\r\n'
    with _tls_connect(host, port, sni, alpn=('http/1.1',), cafile=cafile, verify=True, timeout=timeout) as tls:
        tls.sendall(head.encode('latin-1') + body)
        buf = bytearray()
        while b'\r\n\r\n' not in buf and len(buf) < 65536:
            try:
                chunk = tls.recv(4096)
            except (EOFError, ConnectionResetError):
                break
            if not chunk:
                break
            buf.extend(chunk)
        raw = bytes(buf)
        sep = raw.find(b'\r\n\r\n')
        if sep < 0:
            raise ValueError('HTTP 响应不完整')
        head_lines = raw[:sep].decode('latin-1', 'replace').split('\r\n')
        parts = head_lines[0].split(' ', 2)
        if len(parts) < 2 or not parts[1].isdecimal():
            raise ValueError(f'无效 HTTP 状态行：{head_lines[0][:60]}')
        status = int(parts[1])
        resp_headers = {}
        for line in head_lines[1:]:
            if ':' in line:
                k, v = line.split(':', 1)
                resp_headers[k.strip().lower()] = v.strip()
        resp_body = bytearray(raw[sep + 4:])
        if status in (101, 204, 304) or method.upper() == 'HEAD':
            return status, resp_headers, b''
        cl = resp_headers.get('content-length')
        if cl is not None and cl.isdecimal():
            target_len = min(int(cl), 65536)
            while len(resp_body) < target_len:
                try:
                    chunk = tls.recv(min(4096, target_len - len(resp_body)))
                except (EOFError, ConnectionResetError):
                    break
                if not chunk:
                    break
                resp_body.extend(chunk)
            return status, resp_headers, bytes(resp_body[:target_len])
        if resp_headers.get('transfer-encoding', '').lower() == 'chunked':
            while b'0\r\n\r\n' not in resp_body and len(resp_body) < 65536:
                try:
                    chunk = tls.recv(4096)
                except (EOFError, ConnectionResetError):
                    break
                if not chunk:
                    break
                resp_body.extend(chunk)
            return status, resp_headers, bytes(resp_body[:65536])
        while len(resp_body) < 65536:
            try:
                chunk = tls.recv(4096)
            except (EOFError, ConnectionResetError):
                break
            if not chunk:
                break
            resp_body.extend(chunk)
    return status, resp_headers, bytes(resp_body[:65536])


def _has_oracle_headers(headers):
    hits = []
    for k, v in headers.items():
        kl = k.lower()
        vl = v.lower()
        if any(tag in kl for tag in LEAK_HEADER_TAGS):
            hits.append(f'{k}')
        elif kl in ('server', 'x-powered-by') and any(tag in vl for tag in LEAK_HEADER_TAGS):
            hits.append(f'{k}={v}')
    return hits


def _probe_unknown_sni(host, port, timeout=5.0):
    try:
        with _tls_connect(host, port, 'unmatched-audit.invalid', verify=False, timeout=timeout):
            return 'cert_served'
    except ssl.SSLError as exc:
        return f'tls_alert:{exc.reason or "error"}'
    except (ConnectionResetError, BrokenPipeError, EOFError):
        return 'closed'
    except OSError as exc:
        return f'io_error:{type(exc).__name__}'


def audit_web_endpoint(
    host,
    port,
    domain,
    base_path='',
    cafile=None,
    log_paths=None,
    canary_tokens=None,
    check_port80=False,
    timeout=5.0,
):
    domain = _validate_fqdn(domain)
    base = _normalize_base(base_path)
    vectors = {}

    # 1. TLS profile & dual ALPN (h2 + http/1.1)
    try:
        with _tls_connect(host, port, domain, alpn=('h2', 'http/1.1'), cafile=cafile, verify=True, timeout=timeout) as tls:
            ver = tls.version()
            alpn_h2 = tls.selected_alpn_protocol()
            cert = tls.getpeercert() or {}
            not_after = cert.get('notAfter')
            days_left = None
            if not_after:
                exp = datetime.datetime.strptime(not_after, '%b %d %H:%M:%S %Y %Z').replace(
                    tzinfo=datetime.timezone.utc
                )
                days_left = (exp - datetime.datetime.now(datetime.timezone.utc)).days
        with _tls_connect(host, port, domain, alpn=('http/1.1',), cafile=cafile, verify=True, timeout=timeout) as tls11:
            alpn_h1 = tls11.selected_alpn_protocol()
        if ver not in ('TLSv1.2', 'TLSv1.3'):
            vectors['tls_profile'] = {'status': 'fail', 'detail': f'TLS 版本过低：{ver}'}
        elif days_left is not None and days_left <= 0:
            vectors['tls_profile'] = {'status': 'fail', 'detail': '证书已过期'}
        elif alpn_h2 != 'h2' or alpn_h1 not in ('http/1.1', None):
            vectors['tls_profile'] = {'status': 'warn', 'detail': f'{ver}, ALPN(h2)={alpn_h2}, ALPN(h1)={alpn_h1}'}
        else:
            vectors['tls_profile'] = {
                'status': 'pass',
                'detail': f'{ver}, 双 ALPN 正常（h2 / http/1.1），证书剩余 {days_left} 天',
                'cert_days_left': days_left,
            }
    except (OSError, ssl.SSLError, ValueError) as exc:
        vectors['tls_profile'] = {'status': 'fail', 'detail': f'TLS 握手或证书校验失败：{exc}'}

    # 2. Unknown SNI must reject handshake (never expose certificate)
    unknown = _probe_unknown_sni(host, port, timeout=timeout)
    if unknown == 'cert_served':
        vectors['unknown_sni'] = {'status': 'fail', 'detail': '未知 SNI 泄露了证书（需配置 ssl_reject_handshake on）'}
    elif unknown.startswith('io_error:'):
        vectors['unknown_sni'] = {'status': 'fail', 'detail': f'未知 SNI 连接失败（{unknown}）'}
    else:
        vectors['unknown_sni'] = {'status': 'pass', 'detail': f'未知 SNI 已安全拒绝（{unknown}）'}

    # 2b. Valid SNI with mismatched Host header must not leak default nginx page
    try:
        st_hm, _, body_hm = _https_raw_request(
            host, port, domain, 'GET', '/',
            headers={'Host': 'mismatched-audit.invalid'},
            cafile=cafile, timeout=timeout,
        )
        body_hm_txt = body_hm.decode('utf-8', 'ignore')
        if st_hm == 200 or 'welcome to nginx' in body_hm_txt.lower():
            vectors['host_mismatch'] = {
                'status': 'fail',
                'detail': f'伪造 Host 头暴露默认站点（status={st_hm}）',
            }
        elif st_hm in (400, 403, 404, 421):
            vectors['host_mismatch'] = {
                'status': 'pass',
                'detail': f'伪造 Host 头已安全隔离（HTTP {st_hm}）',
            }
        else:
            vectors['host_mismatch'] = {
                'status': 'warn',
                'detail': f'伪造 Host 头返回非预期状态码（HTTP {st_hm}）',
            }
    except (ConnectionResetError, BrokenPipeError, EOFError, ssl.SSLError):
        vectors['host_mismatch'] = {'status': 'pass', 'detail': '伪造 Host 头连接已安全关闭'}
    except (OSError, ValueError) as exc:
        vectors['host_mismatch'] = {'status': 'fail', 'detail': f'伪造 Host 头探测失败：{exc}'}

    # 3. Decoy parity: GET /, random path, and bogus ?bridge=<43 chars>
    fake_cap = base64.urlsafe_b64encode(secrets.token_bytes(32)).rstrip(b'=').decode('ascii')
    rand_path = f'/probe-{secrets.token_hex(6)}'
    try:
        st_root, h_root, _ = _https_raw_request(host, port, domain, 'GET', '/', cafile=cafile, timeout=timeout)
        st_miss, h_miss, _ = _https_raw_request(host, port, domain, 'GET', rand_path, cafile=cafile, timeout=timeout)
        st_badb, h_badb, _ = _https_raw_request(
            host, port, domain, 'GET', f'{base}?bridge={fake_cap}', cafile=cafile, timeout=timeout
        )
        leaks = _has_oracle_headers(h_root) + _has_oracle_headers(h_miss) + _has_oracle_headers(h_badb)
        cookie_hits = [
            label for label, hdrs in (('首页', h_root), ('不存在路径', h_miss), ('伪造 bridge', h_badb))
            if 'set-cookie' in hdrs
        ]
        if cookie_hits:
            vectors['cookie_zero_poison'] = {
                'status': 'fail',
                'detail': f'检测到 Set-Cookie 响应头（会毒化 Telemt 鉴权）：{cookie_hits}',
            }
        else:
            vectors['cookie_zero_poison'] = {
                'status': 'pass',
                'detail': '首页 / 不存在路径 / 伪造 bridge 均无 Set-Cookie 毒化风险',
            }
        if leaks:
            vectors['decoy_parity'] = {'status': 'fail', 'detail': f'响应头泄露代理标识：{sorted(set(leaks))}'}
        elif st_root in (500, 502, 503, 504) or st_badb in (500, 502, 503, 504):
            vectors['decoy_parity'] = {
                'status': 'fail',
                'detail': f'后端服务异常（/={st_root}, 不存在路径={st_miss}, ?bridge={st_badb}）',
            }
        elif st_badb != st_root:
            vectors['decoy_parity'] = {
                'status': 'fail',
                'detail': f'伪造 bridge 响应码与首页不一致（/={st_root}, ?bridge={st_badb}）',
            }
        else:
            vectors['decoy_parity'] = {
                'status': 'pass',
                'detail': f'首页={st_root} / 不存在路径={st_miss} / 伪造 bridge={st_badb}，零特征头',
            }
    except (OSError, ssl.SSLError, ValueError) as exc:
        vectors['decoy_parity'] = {'status': 'fail', 'detail': f'伪装站一致性探测失败：{exc}'}

    # 4. Unauthenticated carrier endpoints must fall back to decoy (no 101/401/403/426 oracle)
    try:
        st_sess, h_sess, _ = _https_raw_request(
            host, port, domain, 'POST', f'{base}api/v1/session',
            headers={'Content-Type': 'application/octet-stream'}, body=b'\x10\x00\x00\x00\x00\x00\x00\x01\x01',
            cafile=cafile, timeout=timeout,
        )
        ws_key = base64.b64encode(secrets.token_bytes(16)).decode('ascii')
        st_ws, h_ws, _ = _https_raw_request(
            host, port, domain, 'GET', f'{base}api/v1/ws',
            headers={
                'Upgrade': 'websocket',
                'Connection': 'Upgrade',
                'Sec-WebSocket-Version': '13',
                'Sec-WebSocket-Key': ws_key,
                'Sec-WebSocket-Protocol': f'tproxy-v1.{fake_cap}',
            },
            cafile=cafile, timeout=timeout,
        )
        forbidden = {101, 401, 403, 426}
        oracle_hits = _has_oracle_headers(h_sess) + _has_oracle_headers(h_ws)
        if oracle_hits:
            vectors['carrier_unauth_oracle'] = {'status': 'fail', 'detail': f'未认证载体路径泄露头：{sorted(set(oracle_hits))}'}
        elif st_sess in (500, 502, 503, 504) or st_ws in (500, 502, 503, 504):
            vectors['carrier_unauth_oracle'] = {
                'status': 'fail',
                'detail': f'未认证载体路径返回网关/后端错误（session={st_sess}, ws={st_ws}）',
            }
        elif st_sess in forbidden or st_ws in forbidden:
            vectors['carrier_unauth_oracle'] = {
                'status': 'fail',
                'detail': f'未认证载体路径暴露特征状态码（session={st_sess}, ws={st_ws}）',
            }
        else:
            vectors['carrier_unauth_oracle'] = {
                'status': 'pass',
                'detail': f'未认证载体请求平滑回落（session={st_sess}, ws={st_ws}）',
            }
    except (OSError, ssl.SSLError, ValueError) as exc:
        vectors['carrier_unauth_oracle'] = {'status': 'fail', 'detail': f'未认证载体探测失败：{exc}'}

    # 5. Port 80 closed check (optional)
    if check_port80:
        try:
            with socket.create_connection((host, 80), timeout=min(timeout, 2.0)):
                vectors['port80_closed'] = {'status': 'fail', 'detail': 'TCP 80 仍处于开放状态（DNS-01 模式建议关闭）'}
        except (ConnectionRefusedError, TimeoutError, OSError):
            vectors['port80_closed'] = {'status': 'pass', 'detail': 'TCP 80 已关闭或不可达'}

    # 6. Log zero-leak audit (optional)
    if log_paths and canary_tokens:
        found = []
        missing_logs = []
        for lp in log_paths:
            if not os.path.exists(lp):
                missing_logs.append(lp)
                continue
            try:
                with open(lp, 'r', encoding='utf-8', errors='ignore') as f:
                    text = f.read()
            except OSError:
                missing_logs.append(lp)
                continue
            for tok in canary_tokens:
                if tok and tok in text:
                    found.append(os.path.basename(lp))
                    break
        if found:
            vectors['log_zero_leak'] = {'status': 'fail', 'detail': f'在日志中检测到测试凭据泄露：{sorted(set(found))}'}
        else:
            vectors['log_zero_leak'] = {
                'status': 'pass',
                'detail': f'已扫描 {len(log_paths) - len(missing_logs)} 个日志文件，测试凭据零出现',
            }

    # 9. TLS session resumption & HTTP/1.1 keepalive hygiene (zero loopback 502 race)
    try:
        ctx_ka = ssl.create_default_context(cafile=cafile)
        ctx_ka.minimum_version = ssl.TLSVersion.TLSv1_2
        ctx_ka.set_alpn_protocols(['http/1.1'])
        reused = False
        cipher_name = ''
        with socket.create_connection((host, port), timeout=timeout) as raw1:
            raw1.settimeout(timeout)
            with ctx_ka.wrap_socket(raw1, server_hostname=domain) as tls1:
                cipher_name = (tls1.cipher() or ('',))[0]
                ka_req = f'HEAD / HTTP/1.1\r\nHost: {domain}\r\nConnection: keep-alive\r\nUser-Agent: Mozilla/5.0\r\n\r\n'.encode('latin-1')
                tls1.sendall(ka_req)
                buf1 = bytearray()
                while b'\r\n\r\n' not in buf1 and len(buf1) < 16384:
                    c1 = tls1.recv(4096)
                    if not c1:
                        break
                    buf1.extend(c1)
                st1 = 0
                if buf1:
                    p1 = buf1.split(b'\r\n', 1)[0].decode('latin-1', 'replace').split(' ', 2)
                    st1 = int(p1[1]) if len(p1) >= 2 and p1[1].isdecimal() else 0
                # Attempt a second keep-alive request only if connection stayed open
                st2 = st1
                try:
                    tls1.sendall(ka_req)
                    buf2 = bytearray()
                    while b'\r\n\r\n' not in buf2 and len(buf2) < 16384:
                        c2 = tls1.recv(4096)
                        if not c2:
                            break
                        buf2.extend(c2)
                    if buf2:
                        p2 = buf2.split(b'\r\n', 1)[0].decode('latin-1', 'replace').split(' ', 2)
                        if len(p2) >= 2 and p2[1].isdecimal():
                            st2 = int(p2[1])
                except (OSError, ssl.SSLError):
                    pass
                # Capture TLS 1.3 session AFTER reading responses so post-handshake NewSessionTicket is stored
                first_session = getattr(tls1, 'session', None)
        if first_session is not None:
            try:
                with socket.create_connection((host, port), timeout=timeout) as raw2:
                    raw2.settimeout(timeout)
                    with ctx_ka.wrap_socket(raw2, server_hostname=domain, session=first_session) as tls2:
                        reused = bool(getattr(tls2, 'session_reused', False))
            except (OSError, ssl.SSLError, TypeError):
                reused = False
        if st1 in (500, 502, 503, 504) or st2 in (500, 502, 503, 504):
            vectors['tls_and_keepalive_hygiene'] = {
                'status': 'fail',
                'detail': f'Keep-Alive 复用探测返回网关错误（{st1}/{st2}）',
            }
        else:
            vectors['tls_and_keepalive_hygiene'] = {
                'status': 'pass',
                'detail': f'套件 {cipher_name or "unknown"}，会话复用={"是" if reused else "未触发"}，Keep-Alive={st1}/{st2}',
                'session_reused': reused,
            }
    except (OSError, ssl.SSLError, ValueError) as exc:
        vectors['tls_and_keepalive_hygiene'] = {'status': 'fail', 'detail': f'TLS/Keep-Alive 卫生检查失败：{exc}'}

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


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=443)
    parser.add_argument('--domain', required=True)
    parser.add_argument('--base-path', default='')
    parser.add_argument('--cafile')
    parser.add_argument('--check-port80', action='store_true')
    parser.add_argument('--log-path', action='append', default=[])
    parser.add_argument('--canary', action='append', default=[])
    parser.add_argument('--timeout', type=float, default=5.0)
    parser.add_argument('--json', action='store_true')
    args = parser.parse_args(argv)
    try:
        res = audit_web_endpoint(
            args.host, args.port, args.domain,
            base_path=args.base_path, cafile=args.cafile,
            log_paths=args.log_path or None, canary_tokens=args.canary or None,
            check_port80=args.check_port80, timeout=args.timeout,
        )
    except ValueError as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    if args.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
    else:
        labels = {
            'tls_profile': '1. TLS 配置与双 ALPN',
            'unknown_sni': '2. 未知 SNI 拒绝握手',
            'host_mismatch': '2b. 伪造 Host 头隔离',
            'decoy_parity': '3. 伪装站一致性',
            'carrier_unauth_oracle': '4. 未认证载体零 Oracle',
            'port80_closed': '5. TCP 80 关闭检查',
            'log_zero_leak': '6. 日志零泄密审计',
            'cookie_zero_poison': '8. 零 Set-Cookie 毒化',
            'tls_and_keepalive_hygiene': '9. TLS 复用与 Keep-Alive 卫生',
        }
        badge = {'pass': '通过', 'warn': '提醒', 'fail': '失败'}
        print(f"WEB 防探测与安全审计：{res['host']}:{res['port']} ({res['domain']})")
        for k, label in labels.items():
            if k in res['vectors']:
                v = res['vectors'][k]
                print(f"  [{badge[v['status']]}] {label}：{v['detail']}")
        print(f"汇总：通过 {res['passed']} / 提醒 {res['warned']} / 失败 {res['failed']}")
    return 0 if res['ok'] else 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_AUDIT_PY
}

py_web_probe() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_PROBE_PY'
"""End-to-end Telegram WEB proxy interoperability probe (https + websocket carriers,
real bridge capability -> HELLO/WELCOME -> OPEN -> MTProto req_pq_multi -> resPQ).
Stdlib only; reads secrets exclusively via fd 3 or stdin JSON (never argv)."""
import argparse
import base64
import ctypes as c
import gzip
import hashlib
import hmac
import json
import os
import re
import secrets
import socket
import ssl
import struct
import sys
import time

FRAME_OPEN = 0x01
FRAME_DATA = 0x02
FRAME_CLOSE = 0x03
FRAME_WINDOW = 0x04
FRAME_PING = 0x05
FRAME_PONG = 0x06
FRAME_HELLO = 0x10
FRAME_WELCOME = 0x11
FRAME_BYE = 0x1F

BOOTSTRAP_RE = re.compile(r'let\s+bootstrap\s*=\s*"([^"]+)"')
WS_MAGIC = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11'
FQDN_RE = re.compile(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$'
)
HEX32_RE = re.compile(r'^[0-9a-f]{32}$')


class ProbeError(Exception):
    def __init__(self, stage, message):
        super().__init__(message)
        self.stage = stage


def encode_frame(frame_type, stream_id, payload=b''):
    if not 0 <= stream_id <= 0xFFFFFF:
        raise ValueError('stream_id out of 24-bit range')
    return (
        struct.pack('!B', frame_type)
        + stream_id.to_bytes(3, 'big')
        + struct.pack('!I', len(payload))
        + payload
    )


def decode_frames(buf):
    frames = []
    pos = 0
    total = len(buf)
    while pos < total:
        if total - pos < 8:
            raise ProbeError('frame', '帧头不完整')
        ftype = buf[pos]
        stream_id = (buf[pos + 1] << 16) | (buf[pos + 2] << 8) | buf[pos + 3]
        length, = struct.unpack_from('!I', buf, pos + 4)
        pos += 8
        if pos + length > total:
            raise ProbeError('frame', '帧负载不完整')
        frames.append((ftype, stream_id, bytes(buf[pos:pos + length])))
        pos += length
    return frames


def derive_capability(host, secret_hex, secret_mode='dd', base_path=''):
    secret_bytes = bytes.fromhex(secret_hex)
    key = (b'\xdd' + secret_bytes) if secret_mode == 'dd' else secret_bytes
    if not base_path:
        msg = b'tdesktop-web-proxy-bridge-v1\n' + host.encode('ascii')
    else:
        msg = b'tdesktop-web-proxy-bridge-v2\n' + host.encode('ascii') + b'\n' + base_path.encode('ascii')
    return base64.urlsafe_b64encode(hmac.new(key, msg, hashlib.sha256).digest()).rstrip(b'=').decode('ascii')


def _openssl_aes256_ctr(material, secret, data):
    """AES-256-CTR via Debian OpenSSL 3 EVP. Zero secrets passed to CLI."""
    key = hashlib.sha256(material[:32] + secret).digest()
    try:
        lib = c.CDLL('libcrypto.so.3')
        ptr = c.c_void_p
        for name, res, args in (
            ('EVP_CIPHER_CTX_new', ptr, []),
            ('EVP_CIPHER_CTX_free', None, [ptr]),
            ('EVP_aes_256_ctr', ptr, []),
            ('EVP_EncryptInit_ex2', c.c_int, [ptr, ptr, ptr, ptr, ptr]),
            ('EVP_EncryptUpdate', c.c_int, [ptr, ptr, c.POINTER(c.c_int), ptr, c.c_int]),
            ('EVP_EncryptFinal_ex', c.c_int, [ptr, ptr, c.POINTER(c.c_int)]),
        ):
            fn = getattr(lib, name)
            fn.restype, fn.argtypes = res, args
        ctx = lib.EVP_CIPHER_CTX_new()
        if not ctx:
            raise ProbeError('local', 'EVP_CIPHER_CTX_new 失败')
        try:
            out = c.create_string_buffer(len(data) + 32)
            n, tail = c.c_int(), c.c_int()
            cipher = lib.EVP_aes_256_ctr()
            if (
                not cipher
                or lib.EVP_EncryptInit_ex2(ctx, cipher, key, material[32:], None) != 1
                or lib.EVP_EncryptUpdate(ctx, out, c.byref(n), data, len(data)) != 1
                or n.value != len(data)
                or lib.EVP_EncryptFinal_ex(ctx, c.byref(out, n.value), c.byref(tail)) != 1
                or tail.value
            ):
                raise ProbeError('local', 'OpenSSL AES-256-CTR 调用失败')
            return out.raw[:n.value]
        finally:
            lib.EVP_CIPHER_CTX_free(ctx)
    except (OSError, AttributeError, c.ArgumentError):
        raise ProbeError('local', '未找到 libcrypto.so.3') from None


def build_mtproto_req_pq(secret_bytes, dc, ctr_fn=None):
    ctr_fn = ctr_fn or _openssl_aes256_ctr
    raw = bytearray(os.urandom(64))
    raw[0] = 0xAA
    raw[4:8] = b'\x01\x02\x03\x04'
    raw[56:62] = b'\xdd' * 4 + struct.pack('<h', dc)
    material = bytes(raw[8:56])
    nonce = os.urandom(16)
    msg_id = int(time.time() * 2**32) & ~3
    body = struct.pack('<QQII', 0, msg_id, 20, 0xBE7E8EF1) + nonce
    wire = ctr_fn(material, secret_bytes, bytes(raw) + struct.pack('<I', len(body)) + body)
    return bytes(raw[:56]) + wire[56:], material, nonce


def verify_mtproto_res_pq(encrypted, material, secret_bytes, nonce, ctr_fn=None):
    ctr_fn = ctr_fn or _openssl_aes256_ctr
    if len(encrypted) < 76:
        return False
    clear = ctr_fn(material[::-1], secret_bytes, encrypted)
    length, = struct.unpack_from('<I', clear, 0)
    if not 72 <= length <= 4096 or len(clear) < 4 + length:
        return False
    frame = clear[4:4 + length]
    if frame[:8] != bytes(8):
        return False
    size, = struct.unpack_from('<I', frame, 16)
    body = frame[20:20 + size]
    if size % 4 or len(body) != size or len(frame) - 20 - size > 15:
        return False
    if body[:4] != struct.pack('<I', 0x05162463) or not hmac.compare_digest(body[4:20], nonce):
        return False
    if len(body) < 37 or not 1 <= body[36] <= 16:
        return False
    pos = (37 + body[36] + 3) & ~3
    if pos + 8 > size:
        return False
    vector, count = struct.unpack_from('<II', body, pos)
    return vector == 0x1CB5C415 and 1 <= count <= 64 and pos + 8 + 8 * count == size


def _make_tls_socket(host, port, domain, cafile=None, timeout=8.0):
    ctx = ssl.create_default_context(cafile=cafile)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_2
    ctx.set_alpn_protocols(['http/1.1'])
    raw = socket.create_connection((host, port), timeout=timeout)
    raw.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    raw.settimeout(timeout)
    try:
        return ctx.wrap_socket(raw, server_hostname=domain)
    except Exception:
        raw.close()
        raise


def _read_http_response(sock):
    buf = bytearray()
    while b'\r\n\r\n' not in buf:
        chunk = sock.recv(4096)
        if not chunk:
            raise ProbeError('http', '连接在响应头结束前关闭')
        buf.extend(chunk)
        if len(buf) > 65536:
            raise ProbeError('http', 'HTTP 响应头过大')
    sep = buf.index(b'\r\n\r\n')
    head_lines = buf[:sep].decode('latin-1', 'replace').split('\r\n')
    parts = head_lines[0].split(' ', 2)
    if len(parts) < 2 or not parts[1].isdecimal():
        raise ProbeError('http', '无效 HTTP 状态行')
    status = int(parts[1])
    headers = {}
    for line in head_lines[1:]:
        if ':' in line:
            k, v = line.split(':', 1)
            headers[k.strip().lower()] = v.strip()
    rest = bytes(buf[sep + 4:])
    if status in (101, 204, 304):
        return status, headers, rest
    if headers.get('transfer-encoding', '').lower() == 'chunked':
        raw_chunked = bytearray(rest)
        body = bytearray()
        while True:
            while b'\r\n' not in raw_chunked:
                c_data = sock.recv(4096)
                if not c_data:
                    raise ProbeError('http', 'chunked 响应中断')
                raw_chunked.extend(c_data)
            line_end = raw_chunked.index(b'\r\n')
            size_hex = raw_chunked[:line_end].split(b';', 1)[0].strip()
            sz = int(size_hex, 16)
            del raw_chunked[:line_end + 2]
            if sz == 0:
                return status, headers, bytes(body)
            while len(raw_chunked) < sz + 2:
                c_data = sock.recv(4096)
                if not c_data:
                    raise ProbeError('http', 'chunked 负载中断')
                raw_chunked.extend(c_data)
            body.extend(raw_chunked[:sz])
            del raw_chunked[:sz + 2]
    cl = headers.get('content-length')
    if cl is not None and cl.isdecimal():
        need = int(cl)
        body = bytearray(rest)
        while len(body) < need:
            chunk = sock.recv(min(16384, need - len(body)))
            if not chunk:
                raise ProbeError('http', '响应体不完整')
            body.extend(chunk)
        return status, headers, bytes(body[:need])
    body = bytearray(rest)
    while len(body) < 2 * 1024 * 1024:
        chunk = sock.recv(16384)
        if not chunk:
            break
        body.extend(chunk)
    return status, headers, bytes(body)


def _https_call(host, port, domain, method, target, headers=None, body=b'', cafile=None, timeout=8.0):
    hdrs = {'Host': domain, 'Connection': 'close'}
    if headers:
        hdrs.update(headers)
    if body:
        hdrs.setdefault('Content-Length', str(len(body)))
    req = f'{method} {target} HTTP/1.1\r\n' + ''.join(f'{k}: {v}\r\n' for k, v in hdrs.items()) + '\r\n'
    with _make_tls_socket(host, port, domain, cafile=cafile, timeout=timeout) as tls:
        tls.sendall(req.encode('latin-1') + body)
        return _read_http_response(tls)


def _ws_send_binary(sock, payload):
    mask = os.urandom(4)
    length = len(payload)
    header = bytearray([0x82])
    if length < 126:
        header.append(0x80 | length)
    elif length < 65536:
        header.append(0x80 | 126)
        header.extend(struct.pack('!H', length))
    else:
        header.append(0x80 | 127)
        header.extend(struct.pack('!Q', length))
    masked = bytes(b ^ mask[i & 3] for i, b in enumerate(payload))
    sock.sendall(bytes(header) + mask + masked)


def _ws_read_exact(sock, buf, n):
    while len(buf) < n:
        chunk = sock.recv(4096)
        if not chunk:
            raise ProbeError('ws', 'WebSocket 连接意外关闭')
        buf.extend(chunk)
    out = bytes(buf[:n])
    del buf[:n]
    return out


def _ws_recv_binary(sock, buf):
    while True:
        hdr = _ws_read_exact(sock, buf, 2)
        opcode = hdr[0] & 0x0F
        masked = bool(hdr[1] & 0x80)
        length = hdr[1] & 0x7F
        if length == 126:
            length, = struct.unpack('!H', _ws_read_exact(sock, buf, 2))
        elif length == 127:
            length, = struct.unpack('!Q', _ws_read_exact(sock, buf, 8))
        mask = _ws_read_exact(sock, buf, 4) if masked else None
        payload = _ws_read_exact(sock, buf, length)
        if mask:
            payload = bytes(b ^ mask[i & 3] for i, b in enumerate(payload))
        if opcode == 0x09:  # Ping -> Pong
            pmask = os.urandom(4)
            p_out = bytearray([0x8A, 0x80 | len(payload)]) + pmask + bytes(b ^ pmask[i & 3] for i, b in enumerate(payload))
            sock.sendall(bytes(p_out))
            continue
        if opcode == 0x0A:  # Pong
            continue
        if opcode == 0x08:  # Close
            raise ProbeError('ws', '服务端关闭 WebSocket')
        if opcode == 0x02:
            return payload


def _open_session(host, port, domain, base, cap, carrier_hint, cafile, timeout):
    st, _, html_body = _https_call(host, port, domain, 'GET', f'{base}?bridge={cap}', cafile=cafile, timeout=timeout)
    if st != 200:
        raise ProbeError('bridge', f'bridge 返回异常状态码 {st}')
    m = BOOTSTRAP_RE.search(html_body.decode('utf-8', 'replace'))
    if not m:
        raise ProbeError('bridge', '未从 bridge 页面提取到 bootstrap 令牌')
    bootstrap = m.group(1)
    hello = encode_frame(FRAME_HELLO, 0, b'\x01')
    st_s, h_s, welcome = _https_call(
        host, port, domain, 'POST', f'{base}api/v1/session',
        headers={
            'Authorization': f'Bearer {bootstrap}',
            'Content-Type': 'application/octet-stream',
            'X-Carrier-Capabilities': carrier_hint,
            'X-Carrier-Attempt': '1',
        },
        body=hello, cafile=cafile, timeout=timeout,
    )
    if st_s != 200 or welcome != encode_frame(FRAME_WELCOME, 0, b''):
        raise ProbeError('session', f'创建会话失败（status={st_s}）')
    token = h_s.get('x-session-token') or ''
    if not token:
        # Fallback if token is returned in Authorization / custom header variants
        raise ProbeError('session', '会话响应缺少 X-Session-Token')
    carrier_mode = (h_s.get('x-carrier-mode') or '').strip().lower()
    carrier_state = (h_s.get('x-carrier-state') or '').strip().lower()
    return token, carrier_mode, carrier_state


def _close_session(host, port, domain, base, token, cafile, timeout):
    try:
        _https_call(
            host, port, domain, 'DELETE', f'{base}api/v1/session',
            headers={'Authorization': f'Bearer {token}'},
            cafile=cafile, timeout=min(timeout, 3.0),
        )
    except (OSError, ssl.SSLError, ProbeError):
        pass


def _probe_https_dc(host, port, domain, base, cap, secret_bytes, dc, cafile, timeout, ctr_fn):
    started = time.monotonic()
    token = None
    try:
        token, _, _ = _open_session(host, port, domain, base, cap, 'https', cafile, timeout)
        pkt, material, nonce = build_mtproto_req_pq(secret_bytes, dc, ctr_fn=ctr_fn)
        batch = encode_frame(FRAME_OPEN, 1, b'') + encode_frame(FRAME_DATA, 1, pkt)
        st_u, _, _ = _https_call(
            host, port, domain, 'POST', f'{base}api/v1/up',
            headers={
                'Authorization': f'Bearer {token}',
                'Content-Type': 'application/octet-stream',
                'X-Up-Seq': '1',
            },
            body=batch, cafile=cafile, timeout=timeout,
        )
        if st_u != 204:
            raise ProbeError('uplink', f'上行返回 {st_u}')
        cursor = '0'
        encrypted = bytearray()
        for _ in range(8):
            st_d, h_d, dbody = _https_call(
                host, port, domain, 'POST', f'{base}api/v1/down',
                headers={
                    'Authorization': f'Bearer {token}',
                    'X-Down-Cursor': cursor,
                },
                body=b'', cafile=cafile, timeout=timeout,
            )
            if st_d == 204:
                continue
            if st_d != 200:
                raise ProbeError('downlink', f'下行返回 {st_d}')
            cursor = h_d.get('x-down-cursor', cursor)
            for ftype, sid, fpay in decode_frames(dbody):
                if sid == 1 and ftype == FRAME_DATA:
                    encrypted.extend(fpay)
                elif sid == 1 and ftype == FRAME_CLOSE and not encrypted:
                    raise ProbeError('reply', '逻辑流在收到 resPQ 前被关闭')
            if len(encrypted) >= 76 and verify_mtproto_res_pq(bytes(encrypted), material, secret_bytes, nonce, ctr_fn=ctr_fn):
                return {'carrier': 'https', 'dc': dc, 'stage': 'ok', 'ms': round((time.monotonic() - started) * 1000)}
        raise ProbeError('reply', '未收到有效 MTProto resPQ 应答')
    except ProbeError as exc:
        return {'carrier': 'https', 'dc': dc, 'stage': exc.stage, 'error': str(exc), 'ms': round((time.monotonic() - started) * 1000)}
    except (OSError, ssl.SSLError, TimeoutError) as exc:
        return {'carrier': 'https', 'dc': dc, 'stage': 'connect', 'error': str(exc), 'ms': round((time.monotonic() - started) * 1000)}
    finally:
        if token:
            _close_session(host, port, domain, base, token, cafile, timeout)


def _probe_ws_dc(host, port, domain, base, cap, secret_bytes, dc, cafile, timeout, ctr_fn):
    started = time.monotonic()
    token = None
    try:
        token, carrier_mode, carrier_state = _open_session(host, port, domain, base, cap, 'websocket', cafile, timeout)
        if carrier_mode and carrier_mode != 'websocket':
            raise ProbeError('session', f'协商载体不匹配：{carrier_mode}')
        ws_key = base64.b64encode(secrets.token_bytes(16)).decode('ascii')
        expected_accept = base64.b64encode(hashlib.sha1((ws_key + WS_MAGIC).encode('ascii')).digest()).decode('ascii')
        proto = f'tproxy-auto-v1.{token}' if carrier_state == 'provisional' else f'tproxy-v1.{token}'
        req = (
            f'GET {base}api/v1/ws HTTP/1.1\r\n'
            f'Host: {domain}\r\n'
            f'Upgrade: websocket\r\n'
            f'Connection: Upgrade\r\n'
            f'Sec-WebSocket-Version: 13\r\n'
            f'Sec-WebSocket-Key: {ws_key}\r\n'
            f'Sec-WebSocket-Protocol: {proto}\r\n\r\n'
        ).encode('latin-1')
        with _make_tls_socket(host, port, domain, cafile=cafile, timeout=timeout) as tls:
            tls.sendall(req)
            st, headers, leftover = _read_http_response(tls)
            if st != 101:
                raise ProbeError('ws_upgrade', f'WebSocket 升级失败（status={st}）')
            if headers.get('sec-websocket-accept') != expected_accept:
                raise ProbeError('ws_upgrade', 'Sec-WebSocket-Accept 校验失败')
            pkt, material, nonce = build_mtproto_req_pq(secret_bytes, dc, ctr_fn=ctr_fn)
            _ws_send_binary(tls, encode_frame(FRAME_OPEN, 1, b'') + encode_frame(FRAME_DATA, 1, pkt))
            buf = bytearray(leftover)
            encrypted = bytearray()
            for _ in range(16):
                msg = _ws_recv_binary(tls, buf)
                if not msg:
                    continue
                for ftype, sid, fpay in decode_frames(msg):
                    if sid == 1 and ftype == FRAME_DATA:
                        encrypted.extend(fpay)
                    elif sid == 1 and ftype == FRAME_CLOSE and not encrypted:
                        raise ProbeError('reply', 'WS 逻辑流在收到 resPQ 前被关闭')
                if len(encrypted) >= 76 and verify_mtproto_res_pq(bytes(encrypted), material, secret_bytes, nonce, ctr_fn=ctr_fn):
                    return {'carrier': 'websocket', 'dc': dc, 'stage': 'ok', 'ms': round((time.monotonic() - started) * 1000)}
            raise ProbeError('reply', 'WS 未收到有效 resPQ 应答')
    except ProbeError as exc:
        return {'carrier': 'websocket', 'dc': dc, 'stage': exc.stage, 'error': str(exc), 'ms': round((time.monotonic() - started) * 1000)}
    except (OSError, ssl.SSLError, TimeoutError) as exc:
        return {'carrier': 'websocket', 'dc': dc, 'stage': 'connect', 'error': str(exc), 'ms': round((time.monotonic() - started) * 1000)}
    finally:
        if token:
            _close_session(host, port, domain, base, token, cafile, timeout)


def probe_web_endpoint(
    host,
    port,
    domain,
    secret_hex,
    secret_mode='dd',
    base_path='',
    dcs=(1, 2, 5),
    carriers=('https', 'websocket'),
    cafile=None,
    timeout=8.0,
    ctr_fn=None,
):
    domain = str(domain).strip().rstrip('.').lower()
    if not FQDN_RE.fullmatch(domain):
        raise ValueError('域名无效')
    secret_hex = str(secret_hex).strip().lower()
    if not HEX32_RE.fullmatch(secret_hex):
        raise ValueError('密钥须为 32 位十六进制字符')
    if secret_mode not in ('dd', 'plain'):
        raise ValueError('secret_mode 仅支持 dd/plain')
    bp = (base_path or '').strip('/')
    base = f'/{bp}/' if bp else '/'
    cap = derive_capability(domain, secret_hex, secret_mode, bp)
    secret_bytes = bytes.fromhex(secret_hex)
    results = []
    for carrier in carriers:
        for dc in dcs:
            if carrier == 'https':
                row = _probe_https_dc(host, port, domain, base, cap, secret_bytes, dc, cafile, timeout, ctr_fn)
            elif carrier == 'websocket':
                row = _probe_ws_dc(host, port, domain, base, cap, secret_bytes, dc, cafile, timeout, ctr_fn)
            else:
                raise ValueError(f'未知载体：{carrier}')
            results.append(row)
    passed = sum(1 for r in results if r['stage'] == 'ok')
    return {
        'ok': passed == len(results) and len(results) > 0,
        'domain': domain,
        'passed': passed,
        'total': len(results),
        'results': results,
    }


def _open_session_timed(host, port, domain, base, cap, carrier_hint, cafile, timeout):
    t0 = time.monotonic()
    st, h_b, html_body = _https_call(
        host, port, domain, 'GET', f'{base}?bridge={cap}',
        headers={'Accept-Encoding': 'gzip'}, cafile=cafile, timeout=timeout,
    )
    bridge_ms = round((time.monotonic() - t0) * 1000)
    if st != 200:
        raise ProbeError('bridge', f'bridge 返回异常状态码 {st}')
    wire_bytes = len(html_body)
    hdr_bytes = sum(len(k) + len(v) + 4 for k, v in h_b.items())
    if h_b.get('content-encoding', '').lower() == 'gzip':
        raw_html = gzip.decompress(html_body)
        gzip_bytes = wire_bytes
    else:
        raw_html = html_body
        gzip_bytes = len(gzip.compress(raw_html, compresslevel=4))
    m = BOOTSTRAP_RE.search(raw_html.decode('utf-8', 'replace'))
    if not m:
        raise ProbeError('bridge', '未从 bridge 页面提取到 bootstrap 令牌')
    bootstrap = m.group(1)
    hello = encode_frame(FRAME_HELLO, 0, b'\x01')
    t1 = time.monotonic()
    st_s, h_s, welcome = _https_call(
        host, port, domain, 'POST', f'{base}api/v1/session',
        headers={
            'Authorization': f'Bearer {bootstrap}',
            'Content-Type': 'application/octet-stream',
            'X-Carrier-Capabilities': carrier_hint,
            'X-Carrier-Attempt': '1',
        },
        body=hello, cafile=cafile, timeout=timeout,
    )
    session_ms = round((time.monotonic() - t1) * 1000)
    if st_s != 200 or welcome != encode_frame(FRAME_WELCOME, 0, b''):
        raise ProbeError('session', f'创建会话失败（status={st_s}）')
    token = h_s.get('x-session-token') or ''
    if not token:
        raise ProbeError('session', '会话响应缺少 X-Session-Token')
    return {
        'token': token,
        'carrier_mode': (h_s.get('x-carrier-mode') or '').strip().lower(),
        'carrier_state': (h_s.get('x-carrier-state') or '').strip().lower(),
        'bridge_ms': bridge_ms,
        'bridge_raw_bytes': len(raw_html),
        'bridge_gzip_bytes': gzip_bytes,
        'bridge_header_bytes': hdr_bytes,
        'session_ms': session_ms,
    }


def waterfall_probe(
    host,
    port,
    domain,
    secret_hex,
    secret_mode='dd',
    base_path='',
    dcs=(1, 2, 4, 5),
    carriers=('websocket', 'https'),
    cafile=None,
    timeout=8.0,
    ctr_fn=None,
):
    """Privacy-safe millisecond waterfall breakdown (NO secrets/tokens/client IPs)."""
    domain = str(domain).strip().rstrip('.').lower()
    if not FQDN_RE.fullmatch(domain):
        raise ValueError('域名无效')
    secret_hex = str(secret_hex).strip().lower()
    if not HEX32_RE.fullmatch(secret_hex):
        raise ValueError('密钥须为 32 位十六进制字符')
    if secret_mode not in ('dd', 'plain'):
        raise ValueError('secret_mode 仅支持 dd/plain')
    bp = (base_path or '').strip('/')
    base = f'/{bp}/' if bp else '/'
    cap = derive_capability(domain, secret_hex, secret_mode, bp)
    secret_bytes = bytes.fromhex(secret_hex)

    # 1. Measure raw TCP + TLS handshake + session resumption
    t_tcp = time.monotonic()
    ctx = ssl.create_default_context(cafile=cafile)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_2
    ctx.set_alpn_protocols(['http/1.1'])
    tcp_ms, tls_ms, tls_ver, tls_cipher, tls_resumed = -1, -1, '', '', False
    try:
        raw = socket.create_connection((host, port), timeout=timeout)
        tcp_ms = round((time.monotonic() - t_tcp) * 1000)
        raw.settimeout(timeout)
        t_tls = time.monotonic()
        with ctx.wrap_socket(raw, server_hostname=domain) as tls:
            tls_ms = round((time.monotonic() - t_tls) * 1000)
            tls_ver = tls.version() or ''
            tls_cipher = (tls.cipher() or ('',))[0]
            # Read one tiny HEAD response so TLS 1.3 post-handshake NewSessionTicket arrives before capture
            try:
                tls.sendall(f'HEAD / HTTP/1.1\r\nHost: {domain}\r\nConnection: close\r\nUser-Agent: Mozilla/5.0\r\n\r\n'.encode('latin-1'))
                _rb = bytearray()
                while b'\r\n\r\n' not in _rb and len(_rb) < 8192:
                    _c = tls.recv(2048)
                    if not _c:
                        break
                    _rb.extend(_c)
            except (OSError, ssl.SSLError):
                pass
            sess = getattr(tls, 'session', None)
        if sess is not None:
            try:
                with socket.create_connection((host, port), timeout=timeout) as raw2:
                    raw2.settimeout(timeout)
                    with ctx.wrap_socket(raw2, server_hostname=domain, session=sess) as tls2:
                        tls_resumed = bool(getattr(tls2, 'session_reused', False))
            except (OSError, ssl.SSLError, TypeError):
                tls_resumed = False
    except (OSError, ssl.SSLError) as exc:
        return {
            'ok': False, 'domain': domain,
            'transport': {'tcp_ms': tcp_ms, 'tls_ms': tls_ms, 'error': str(exc)},
            'bridge': {}, 'carriers': [],
        }

    # 2. Measure bridge wire budget & per-carrier / per-DC breakdown
    bridge_stats = {}
    rows = []
    for carrier in carriers:
        for dc in dcs:
            t_all = time.monotonic()
            token = None
            try:
                info = _open_session_timed(host, port, domain, base, cap, carrier, cafile, timeout)
                token = info['token']
                if not bridge_stats:
                    total_wire = info['bridge_gzip_bytes'] + info['bridge_header_bytes']
                    br_wire = -1
                    br_enc = ''
                    try:
                        _, br_hdrs, br_raw = _https_call(
                            host, port, domain, 'GET', f'{base}?bridge={cap}',
                            headers={'Accept-Encoding': 'br'},
                            cafile=cafile, timeout=timeout,
                        )
                        br_enc = (br_hdrs.get('content-encoding') or '').lower()
                        if br_enc == 'br':
                            br_wire = len(br_raw)
                    except (ProbeError, OSError, ssl.SSLError):
                        pass
                    total_br = (br_wire + info['bridge_header_bytes']) if br_wire > 0 else -1
                    bridge_stats = {
                        'bridge_ms': info['bridge_ms'],
                        'raw_bytes': info['bridge_raw_bytes'],
                        'gzip_bytes': info['bridge_gzip_bytes'],
                        'br_bytes': br_wire,
                        'header_bytes': info['bridge_header_bytes'],
                        'total_wire_bytes': total_wire,
                        'total_wire_br_bytes': total_br,
                        'fits_iw10_1360': total_wire <= 13080,
                        'fits_iw10_1440': total_wire <= 13880,
                        'fits_iw10_1500': total_wire <= 14480,
                        'fits_iw10_1360_br': (0 < total_br <= 13080),
                        'fits_iw10_1440_br': (0 < total_br <= 13880),
                        'fits_iw10_1500_br': (0 < total_br <= 14480),
                    }
                pkt, material, nonce = build_mtproto_req_pq(secret_bytes, dc, ctr_fn=ctr_fn)
                if carrier == 'https':
                    t_up = time.monotonic()
                    st_u, _, _ = _https_call(
                        host, port, domain, 'POST', f'{base}api/v1/up',
                        headers={'Authorization': f'Bearer {token}', 'Content-Type': 'application/octet-stream', 'X-Up-Seq': '1'},
                        body=encode_frame(FRAME_OPEN, 1, b'') + encode_frame(FRAME_DATA, 1, pkt),
                        cafile=cafile, timeout=timeout,
                    )
                    up_ms = round((time.monotonic() - t_up) * 1000)
                    if st_u != 204:
                        raise ProbeError('uplink', f'上行返回 {st_u}')
                    t_dn = time.monotonic()
                    cursor, encrypted = '0', bytearray()
                    ok_reply = False
                    for _ in range(8):
                        st_d, h_d, dbody = _https_call(
                            host, port, domain, 'POST', f'{base}api/v1/down',
                            headers={'Authorization': f'Bearer {token}', 'X-Down-Cursor': cursor},
                            body=b'', cafile=cafile, timeout=timeout,
                        )
                        if st_d == 204:
                            continue
                        if st_d != 200:
                            raise ProbeError('downlink', f'下行返回 {st_d}')
                        cursor = h_d.get('x-down-cursor', cursor)
                        for ftype, sid, fpay in decode_frames(dbody):
                            if sid == 1 and ftype == FRAME_DATA:
                                encrypted.extend(fpay)
                        if len(encrypted) >= 76 and verify_mtproto_res_pq(bytes(encrypted), material, secret_bytes, nonce, ctr_fn=ctr_fn):
                            ok_reply = True
                            break
                    if not ok_reply:
                        raise ProbeError('reply', '未收到有效 resPQ')
                    dn_ms = round((time.monotonic() - t_dn) * 1000)
                else:
                    ws_key = base64.b64encode(secrets.token_bytes(16)).decode('ascii')
                    proto = f'tproxy-auto-v1.{token}' if info['carrier_state'] == 'provisional' else f'tproxy-v1.{token}'
                    t_up = time.monotonic()
                    req = (
                        f'GET {base}api/v1/ws HTTP/1.1\r\nHost: {domain}\r\nUpgrade: websocket\r\n'
                        f'Connection: Upgrade\r\nSec-WebSocket-Version: 13\r\n'
                        f'Sec-WebSocket-Key: {ws_key}\r\nSec-WebSocket-Protocol: {proto}\r\n\r\n'
                    ).encode('latin-1')
                    with _make_tls_socket(host, port, domain, cafile=cafile, timeout=timeout) as tls:
                        tls.sendall(req)
                        st, _, leftover = _read_http_response(tls)
                        if st != 101:
                            raise ProbeError('ws_upgrade', f'WS 升级失败 ({st})')
                        up_ms = round((time.monotonic() - t_up) * 1000)
                        t_dn = time.monotonic()
                        _ws_send_binary(tls, encode_frame(FRAME_OPEN, 1, b'') + encode_frame(FRAME_DATA, 1, pkt))
                        buf, encrypted, ok_reply = bytearray(leftover), bytearray(), False
                        for _ in range(16):
                            msg = _ws_recv_binary(tls, buf)
                            for ftype, sid, fpay in decode_frames(msg):
                                if sid == 1 and ftype == FRAME_DATA:
                                    encrypted.extend(fpay)
                            if len(encrypted) >= 76 and verify_mtproto_res_pq(bytes(encrypted), material, secret_bytes, nonce, ctr_fn=ctr_fn):
                                ok_reply = True
                                break
                        if not ok_reply:
                            raise ProbeError('reply', 'WS 未收到有效 resPQ')
                        dn_ms = round((time.monotonic() - t_dn) * 1000)
                rows.append({
                    'carrier': carrier, 'selected': info['carrier_mode'] or carrier, 'dc': dc,
                    'stage': 'ok', 'bridge_ms': info['bridge_ms'], 'session_ms': info['session_ms'],
                    'up_open_ms': up_ms, 'first_res_pq_ms': dn_ms,
                    'total_ms': round((time.monotonic() - t_all) * 1000),
                })
            except (ProbeError, OSError, ssl.SSLError, TimeoutError) as exc:
                rows.append({
                    'carrier': carrier, 'dc': dc,
                    'stage': getattr(exc, 'stage', 'connect'), 'error': str(exc),
                    'total_ms': round((time.monotonic() - t_all) * 1000),
                })
            finally:
                if token:
                    _close_session(host, port, domain, base, token, cafile, timeout)
    passed = sum(1 for r in rows if r['stage'] == 'ok')
    return {
        'ok': passed == len(rows) and len(rows) > 0,
        'domain': domain,
        'transport': {
            'tcp_ms': tcp_ms, 'tls_ms': tls_ms,
            'tls_version': tls_ver, 'tls_cipher': tls_cipher, 'tls_resumed': tls_resumed,
        },
        'bridge': bridge_stats,
        'passed': passed, 'total': len(rows), 'carriers': rows,
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=443)
    parser.add_argument('--domain', required=True)
    parser.add_argument('--base-path', default='')
    parser.add_argument('--mode', default='dd', choices=('dd', 'plain'))
    parser.add_argument('--carriers', default='https,websocket')
    parser.add_argument('--dcs', default='1,2,5')
    parser.add_argument('--cafile')
    parser.add_argument('--timeout', type=float, default=8.0)
    parser.add_argument('--waterfall', action='store_true')
    parser.add_argument('--json', action='store_true')
    args = parser.parse_args(argv)
    try:
        payload = json.loads(sys.stdin.read(4096) or '{}')
        secret_hex = payload['secret']
        carriers = tuple(c.strip() for c in args.carriers.split(',') if c.strip())
        dcs = tuple(int(d.strip()) for d in args.dcs.split(',') if d.strip())
        if args.waterfall:
            res = waterfall_probe(
                args.host, args.port, args.domain, secret_hex,
                secret_mode=args.mode, base_path=args.base_path,
                dcs=dcs, carriers=carriers, cafile=args.cafile, timeout=args.timeout,
            )
        else:
            res = probe_web_endpoint(
                args.host, args.port, args.domain, secret_hex,
                secret_mode=args.mode, base_path=args.base_path,
                dcs=dcs, carriers=carriers, cafile=args.cafile, timeout=args.timeout,
            )
    except (KeyError, ValueError, json.JSONDecodeError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    if args.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
    elif args.waterfall:
        tr = res.get('transport') or {}
        br = res.get('bridge') or {}
        print(f"WEB 全链路瀑布诊断（{res['domain']}）")
        print(f"  传输层：TCP={tr.get('tcp_ms')}ms  TLS={tr.get('tls_ms')}ms ({tr.get('tls_version')} / {tr.get('tls_cipher')} / 复用={tr.get('tls_resumed')})")
        if br:
            br_txt = f"{br.get('br_bytes')}B" if (br.get('br_bytes') or -1) > 0 else 'N/A'
            print(
                f"  桥接页：raw={br.get('raw_bytes')}B  gzip={br.get('gzip_bytes')}B  br={br_txt}  "
                f"headers={br.get('header_bytes')}B  "
                f"IW10(1360/1440/1500 gz={br.get('fits_iw10_1360')}/{br.get('fits_iw10_1440')}/{br.get('fits_iw10_1500')} "
                f"br={br.get('fits_iw10_1360_br')}/{br.get('fits_iw10_1440_br')}/{br.get('fits_iw10_1500_br')})"
            )
        for r in res.get('carriers') or []:
            if r['stage'] == 'ok':
                print(f"  [通过] {r['carrier']} DC{r['dc']}: bridge={r['bridge_ms']}ms session={r['session_ms']}ms up/ws={r['up_open_ms']}ms resPQ={r['first_res_pq_ms']}ms total={r['total_ms']}ms")
            else:
                print(f"  [失败({r['stage']})] {r['carrier']} DC{r['dc']}: {r.get('error', '')} ({r['total_ms']}ms)")
    else:
        print(f"WEB 业务探针（{res['domain']}）：通过 {res['passed']}/{res['total']}")
        for r in res['results']:
            tag = '通过' if r['stage'] == 'ok' else f"失败({r['stage']})"
            err = f" - {r.get('error', '')}" if r['stage'] != 'ok' else ''
            print(f"  [{tag}] {r['carrier']} DC{r['dc']} ({r['ms']} ms){err}")
    return 0 if res['ok'] else 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_PROBE_PY
}

py_web_quality() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_QUALITY_PY'
"""4-window privacy-safe observability store for Telemt WEB v3.0
(30m / 24h / 7d / 30d; stores ZERO IPs, domains, or credentials). Stdlib only."""
import argparse
import json
import os
import secrets
import statistics
import sys
import time

MAX_FILE_BYTES = 256 * 1024
WINDOWS = (
    ('30m', 1800),
    ('24h', 86400),
    ('7d', 7 * 86400),
    ('30d', 30 * 86400),
)
STALE_SECS = 1800


def _store_path(base_dir):
    return os.path.join(base_dir, 'quality-v3.json')


def load_store(base_dir):
    path = _store_path(base_dir)
    if not os.path.exists(path):
        return {'version': 1, 'probes': [], 'samples': []}
    try:
        with open(path, 'r', encoding='utf-8') as f:
            data = json.load(f)
        if not isinstance(data, dict):
            return {'version': 1, 'probes': [], 'samples': []}
        return {
            'version': 1,
            'probes': list(data.get('probes') or []),
            'samples': list(data.get('samples') or []),
        }
    except (OSError, json.JSONDecodeError):
        return {'version': 1, 'probes': [], 'samples': []}


def _prune_and_save(base_dir, store, now):
    cutoff = now - 30 * 86400
    store['probes'] = [r for r in store['probes'] if r.get('at', 0) >= cutoff][-1200:]
    store['samples'] = [r for r in store['samples'] if r.get('at', 0) >= cutoff][-2000:]
    os.makedirs(base_dir, mode=0o700, exist_ok=True)
    if os.name == 'posix':
        os.chmod(base_dir, 0o700)
    raw = json.dumps(store, separators=(',', ':'))
    while len(raw.encode('utf-8')) > MAX_FILE_BYTES and (store['samples'] or store['probes']):
        if len(store['samples']) >= len(store['probes']) and store['samples']:
            store['samples'] = store['samples'][len(store['samples']) // 4:]
        elif store['probes']:
            store['probes'] = store['probes'][len(store['probes']) // 4:]
        raw = json.dumps(store, separators=(',', ':'))
    path = _store_path(base_dir)
    tmp = os.path.join(base_dir, f'.quality-{secrets.token_hex(4)}.tmp')
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as f:
            f.write(raw + '\n')
        os.replace(tmp, path)
        if os.name == 'posix':
            os.chmod(path, 0o600)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def record_probe(base_dir, probe_result, retried_passed=None, now=None):
    ts = int(now if now is not None else time.time())
    store = load_store(base_dir)
    rows = probe_result.get('results') or []
    latencies = [int(r['ms']) for r in rows if r.get('stage') == 'ok' and isinstance(r.get('ms'), (int, float))]
    ok_count = sum(1 for r in rows if r.get('stage') == 'ok')
    total = len(rows)
    entry = {
        'at': ts,
        'ok': ok_count,
        'total': total,
        'retried_ok': int(ok_count if retried_passed is None else retried_passed),
        'med_ms': int(statistics.median(latencies)) if latencies else None,
        'max_ms': max(latencies) if latencies else None,
    }
    store['probes'].append(entry)
    _prune_and_save(base_dir, store, ts)
    return entry


def record_sample(base_dir, active_sessions, active_streams, local_healthy, external_ok=None, now=None):
    ts = int(now if now is not None else time.time())
    store = load_store(base_dir)
    entry = {
        'at': ts,
        'sessions': max(0, int(active_sessions)),
        'streams': max(0, int(active_streams)),
        'local_ok': bool(local_healthy),
        'ext_ok': None if external_ok is None else bool(external_ok),
    }
    store['samples'].append(entry)
    _prune_and_save(base_dir, store, ts)
    return entry


def _p95(values):
    if len(values) < 5:
        return None
    ordered = sorted(values)
    idx = min(len(ordered) - 1, max(0, int(round(0.95 * (len(ordered) - 1)))))
    return ordered[idx]


def _classify_status(probes, samples, now):
    if not probes and not samples:
        return 'unverified'
    latest_probe = probes[-1] if probes else None
    latest_sample = samples[-1] if samples else None
    last_at = max(latest_probe['at'] if latest_probe else 0, latest_sample['at'] if latest_sample else 0)
    if now - last_at > STALE_SECS:
        return 'stale'
    if latest_sample and not latest_sample.get('local_ok', True):
        return 'local_fault'
    if latest_sample and latest_sample.get('local_ok', True) and latest_sample.get('ext_ok') is False:
        return 'suspected_external_block'
    if latest_probe:
        if latest_probe.get('total', 0) > 0 and latest_probe.get('ok', 0) == 0:
            return 'local_fault'
        if latest_probe.get('ok', 0) < latest_probe.get('total', 0):
            return 'degraded'
    return 'healthy'


def summarize(base_dir, now=None):
    ts = int(now if now is not None else time.time())
    store = load_store(base_dir)
    windows = {}
    for label, span in WINDOWS:
        cutoff = ts - span
        pr = [r for r in store['probes'] if r.get('at', 0) >= cutoff]
        sp = [r for r in store['samples'] if r.get('at', 0) >= cutoff]
        total_attempts = sum(r.get('total', 0) for r in pr)
        first_ok = sum(r.get('ok', 0) for r in pr)
        retry_ok = sum(r.get('retried_ok', r.get('ok', 0)) for r in pr)
        lats = [r['med_ms'] for r in pr if isinstance(r.get('med_ms'), int)]
        local_total = len(sp)
        local_ok = sum(1 for r in sp if r.get('local_ok', True))
        jitter = round(statistics.pstdev(lats), 1) if len(lats) >= 2 else None
        windows[label] = {
            'probe_runs': len(pr),
            'sample_count': local_total,
            'first_pass_rate': round(first_ok / total_attempts, 4) if total_attempts else None,
            'after_retry_rate': round(retry_ok / total_attempts, 4) if total_attempts else None,
            'local_availability': round(local_ok / local_total, 4) if local_total else None,
            'median_ms': int(statistics.median(lats)) if lats else None,
            'p95_ms': _p95(lats),
            'jitter_ms': jitter,
            'avg_sessions': round(sum(r.get('sessions', 0) for r in sp) / local_total, 1) if local_total else None,
        }
    return {
        'status': _classify_status(store['probes'], store['samples'], ts),
        'updated_at': ts,
        'windows': windows,
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dir', default='/etc/telemt-web/quality')
    sub = parser.add_subparsers(dest='cmd', required=True)
    sub.add_parser('record-probe')
    p_s = sub.add_parser('record-sample')
    p_s.add_argument('--sessions', type=int, required=True)
    p_s.add_argument('--streams', type=int, required=True)
    p_s.add_argument('--local-ok', type=int, choices=(0, 1), required=True)
    p_s.add_argument('--ext-ok', choices=('0', '1', 'none'), default='none')
    p_sum = sub.add_parser('summary')
    p_sum.add_argument('--json', action='store_true')

    args = parser.parse_args(argv)
    if args.cmd == 'record-probe':
        data = json.loads(sys.stdin.read(65536) or '{}')
        print(json.dumps(record_probe(args.dir, data)))
        return 0
    if args.cmd == 'record-sample':
        ext = None if args.ext_ok == 'none' else (args.ext_ok == '1')
        print(json.dumps(record_sample(args.dir, args.sessions, args.streams, bool(args.local_ok), ext)))
        return 0
    if args.cmd == 'summary':
        res = summarize(args.dir)
        if args.json:
            print(json.dumps(res, ensure_ascii=False, indent=2))
        else:
            status_map = {
                'healthy': '正常',
                'degraded': '降级',
                'local_fault': '本机异常',
                'suspected_external_block': '疑似外部受阻',
                'unverified': '未验证',
                'stale': '数据过期',
            }
            print(f"WEB 线路质量总览：{status_map.get(res['status'], res['status'])}")
            for label, w in res['windows'].items():
                fp = f"{w['first_pass_rate'] * 100:.1f}%" if w['first_pass_rate'] is not None else '—'
                av = f"{w['local_availability'] * 100:.1f}%" if w['local_availability'] is not None else '—'
                med = f"{w['median_ms']} ms" if w['median_ms'] is not None else '—'
                p95 = f"{w['p95_ms']} ms" if w['p95_ms'] is not None else '—'
                print(f"  {label:>3}  探针={w['probe_runs']:>3}  首次通过={fp:>6}  本机可用={av:>6}  中位={med:>7}  P95={p95:>7}  采样={w['sample_count']}")
        return 0
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_QUALITY_PY
}

py_web_monitor() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_MONITOR_PY'
"""Standalone Telegram Bot monitor and 5-minute watchdog for Telemt WEB v3.0.
Monitors Nginx/Telemt health, multi-IP link leaks (NO raw client IPs), silent-block
traffic cliffs, wildcard cert expiry, disk/NTP, and Beijing-time digests. Stdlib only."""
import argparse
import datetime as dt
import getpass
import json
import os
import re
import secrets
import shutil
import ssl
import statistics
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ZONE = dt.timezone(dt.timedelta(hours=8))
DEFAULT_MONITOR_DIR = '/etc/telemt-web/monitor'
DEFAULT_STATE_ENV = '/etc/telemt-web/state.env'
DEFAULT_API_TOKEN = '/etc/telemt-web/api.token'
DEFAULT_QUALITY_DIR = '/etc/telemt-web/quality'

TOKEN_RE = re.compile(r'^[0-9]{6,12}:[A-Za-z0-9_-]{30,80}$')
CHAT_ID_RE = re.compile(r'^-?[0-9]{5,20}$')
TIME_RE = re.compile(r'^(?:[01]\d|2[0-3]):[0-5]\d$')
MAX_QUEUE_ITEMS = 24
QUALITY_MAX_BYTES = 256 * 1024

LEAK_COOLDOWN_SECS = 6 * 3600
BLACKOUT_COOLDOWN_SECS = 2 * 3600
CERT_COOLDOWN_SECS = 24 * 3600
RESOURCE_COOLDOWN_SECS = 6 * 3600


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise RuntimeError(f'拒绝重定向（HTTP {code}）')


def _atomic_write_json(path, data, mode=0o600):
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, mode=0o700, exist_ok=True)
    if os.name == 'posix':
        os.chmod(parent, 0o700)
    tmp = os.path.join(parent, f'.tmp-{secrets.token_hex(6)}')
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, mode)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
            f.write('\n')
        os.replace(tmp, path)
        if os.name == 'posix':
            os.chmod(path, mode)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def _load_json(path, default):
    if not os.path.exists(path):
        return default
    try:
        with open(path, 'r', encoding='utf-8') as f:
            data = json.load(f)
        return data if isinstance(data, dict) else default
    except (OSError, json.JSONDecodeError):
        return default


def _load_state_env(path):
    cfg = {
        'WEB_DOMAIN': '',
        'WEB_ROOT_DOMAIN': '',
        'WEB_CERT_PATH': '',
        'WEB_API_PORT': 9091,
        'WEB_LEAK_THRESHOLD': 4,
    }
    if not os.path.isfile(path):
        return cfg
    try:
        with open(path, 'r', encoding='utf-8', errors='ignore') as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith('#') or '=' not in line:
                    continue
                k, v = line.split('=', 1)
                if k in ('WEB_DOMAIN', 'WEB_ROOT_DOMAIN', 'WEB_CERT_PATH'):
                    cfg[k] = v.strip()
                elif k in ('WEB_API_PORT', 'WEB_LEAK_THRESHOLD') and v.strip().isdigit():
                    cfg[k] = int(v.strip())
    except OSError:
        pass
    return cfg


def _validate_name(value):
    name = str(value).strip()
    if not name or len(name) > 48 or any(ord(c) < 32 for c in name):
        raise ValueError('节点名称须为 1-48 个可见字符')
    return name


def _scrub(text, secret):
    s = str(text or '')
    if secret:
        s = s.replace(secret, '[REDACTED]')
    return s[:240]


def tg_api_call(bot_token, method, payload=None, timeout=12.0, base_url='https://api.telegram.org'):
    if not TOKEN_RE.fullmatch(str(bot_token).strip()):
        raise ValueError('Bot Token 格式无效')
    url = f'{base_url.rstrip("/")}/bot{bot_token}/{method}'
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme == 'http' and parsed.hostname not in ('127.0.0.1', 'localhost'):
        raise ValueError('Telegram API 非回环地址必须使用 HTTPS')
    data = json.dumps(payload).encode('utf-8') if payload is not None else None
    headers = {'Content-Type': 'application/json'} if data is not None else {}
    req = urllib.request.Request(url, data=data, method='POST' if data is not None else 'GET', headers=headers)
    handlers = [urllib.request.ProxyHandler({}), _NoRedirect()]
    if parsed.scheme == 'https':
        ctx = ssl.create_default_context()
        ctx.minimum_version = ssl.TLSVersion.TLSv1_2
        handlers.append(urllib.request.HTTPSHandler(context=ctx))
    opener = urllib.request.build_opener(*handlers)
    try:
        with opener.open(req, timeout=timeout) as resp:
            raw = resp.read(256 * 1024).decode('utf-8', 'replace')
            obj = json.loads(raw)
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f'Telegram API HTTP {exc.code}') from None
    except (urllib.error.URLError, TimeoutError, OSError, json.JSONDecodeError) as exc:
        raise RuntimeError(f'Telegram API 请求失败：{_scrub(exc, bot_token)}') from None
    if not obj.get('ok'):
        raise RuntimeError(f'Telegram API 拒绝请求：{_scrub(obj.get("description", "error"), bot_token)}')
    return obj.get('result')


def send_tg_message(cfg, text, tg_call=None):
    call = tg_call or tg_api_call
    try:
        call(cfg['bot_token'], 'sendMessage', {
            'chat_id': str(cfg['chat_id']),
            'text': str(text)[:3800],
            'disable_web_page_preview': True,
        })
        return True
    except (RuntimeError, ValueError, OSError):
        return False


def _loopback_get(port, path, token, timeout=5.0):
    url = f'http://127.0.0.1:{int(port)}{path}'
    req = urllib.request.Request(url, method='GET', headers={'Authorization': f'Bearer {token}'})
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), _NoRedirect())
    with opener.open(req, timeout=timeout) as resp:
        raw = resp.read(512 * 1024).decode('utf-8', 'replace')
        return resp.status, (json.loads(raw) if raw.strip() else {})


def _read_api_token(path):
    try:
        if os.name == 'posix' and (os.stat(path).st_mode & 0o077) != 0:
            return ''
        with open(path, 'r', encoding='utf-8') as f:
            return f.read().strip()
    except OSError:
        return ''


def _is_service_active(unit):
    try:
        r = subprocess.run(
            ['systemctl', 'is-active', unit],
            capture_output=True, text=True, timeout=4,
        )
        return r.returncode == 0 and r.stdout.strip() == 'active'
    except (OSError, subprocess.SubprocessError):
        return False


def check_cert_days_left(cert_path, now=None):
    if not cert_path or not os.path.isfile(cert_path):
        return None
    try:
        r = subprocess.run(
            ['openssl', 'x509', '-in', cert_path, '-noout', '-enddate'],
            capture_output=True, text=True, timeout=5,
        )
        if r.returncode != 0:
            return None
        line = r.stdout.strip()
        if not line.startswith('notAfter='):
            return None
        exp = dt.datetime.strptime(line.split('=', 1)[1].strip(), '%b %d %H:%M:%S %Y %Z').replace(
            tzinfo=dt.timezone.utc
        )
        ref = dt.datetime.fromtimestamp(now, dt.timezone.utc) if now is not None else dt.datetime.now(dt.timezone.utc)
        return (exp - ref).days
    except (OSError, ValueError, subprocess.SubprocessError):
        return None


def _check_disk_usage_pct():
    try:
        u = shutil.disk_usage('/')
        return round(u.used * 100.0 / u.total, 1) if u.total > 0 else 0.0
    except OSError:
        return 0.0


def _check_mem_and_swap_pct():
    mem_pct, swap_pct = 0.0, 0.0
    try:
        vals = {}
        with open('/proc/meminfo', 'r', encoding='utf-8') as f:
            for line in f:
                parts = line.split()
                if len(parts) >= 2 and parts[1].isdigit():
                    vals[parts[0].rstrip(':')] = int(parts[1])
        mt = vals.get('MemTotal', 0)
        ma = vals.get('MemAvailable', mt)
        if mt > 0:
            mem_pct = round((mt - ma) * 100.0 / mt, 1)
        st = vals.get('SwapTotal', 0)
        sf = vals.get('SwapFree', st)
        if st > 0:
            swap_pct = round((st - sf) * 100.0 / st, 1)
    except OSError:
        pass
    return mem_pct, swap_pct


def _extract_error_counters(web_status_obj):
    data = web_status_obj.get('data') if isinstance(web_status_obj, dict) and isinstance(web_status_obj.get('data'), dict) else (web_status_obj or {})
    rej = data.get('rejections') or {}
    out = {'http_502': 0, 'http_409': 0, 'route_switched': 0}
    if isinstance(data.get('errors'), dict):
        for k in out:
            v = data['errors'].get(k)
            if isinstance(v, int) and not isinstance(v, bool):
                out[k] = max(0, v)
    if isinstance(rej, dict):
        for rk, target in (('negotiation_conflict', 'http_409'), ('route_switched', 'route_switched'), ('upstream_502', 'http_502')):
            v = rej.get(rk)
            if isinstance(v, int) and not isinstance(v, bool) and v > out[target]:
                out[target] = v
    return out


def _count_nginx_502(err_log_path='/var/log/nginx/telemt-web.error.log'):
    count = 0
    try:
        with open(err_log_path, 'r', encoding='utf-8', errors='ignore') as f:
            for line in f:
                if ' 502 ' in line or 'upstream prematurely closed' in line:
                    count += 1
    except OSError:
        pass
    return count


def _check_ntp_synced():
    try:
        r = subprocess.run(
            ['timedatectl', 'show', '-p', 'NTPSynchronized', '--value'],
            capture_output=True, text=True, timeout=4,
        )
        if r.returncode == 0 and r.stdout.strip() in ('yes', 'no'):
            return r.stdout.strip() == 'yes'
    except (OSError, subprocess.SubprocessError):
        pass
    return True


def _extract_counts_and_leaks(web_status_obj, sessions_obj, active_ips_obj, leak_threshold):
    data = web_status_obj.get('data') if isinstance(web_status_obj, dict) and isinstance(web_status_obj.get('data'), dict) else (web_status_obj or {})
    sessions = data.get('active_sessions')
    streams = data.get('active_streams')
    if sessions is None or streams is None:
        cap = data.get('capacity') or {}
        for r in (cap.get('resources') or []) if isinstance(cap, dict) else ():
            if not isinstance(r, dict):
                continue
            name = str(r.get('name') or r.get('resource') or '')
            used = r.get('used')
            if isinstance(used, int):
                if sessions is None and name in ('sessions', 'active_sessions'):
                    sessions = used
                if streams is None and name in ('streams', 'active_streams'):
                    streams = used
    sessions = max(0, int(sessions or 0))
    streams = max(0, int(streams or 0))

    ip_sets = {}
    s_data = sessions_obj.get('data') if isinstance(sessions_obj, dict) and isinstance(sessions_obj.get('data'), dict) else (sessions_obj or {})
    rows = s_data.get('sessions') or s_data.get('items') or []
    for row in rows:
        if not isinstance(row, dict):
            continue
        user = str(row.get('user') or row.get('username') or 'unknown')
        ip = str(row.get('client_ip') or row.get('ip') or row.get('peer_ip') or '')
        if ip:
            ip_sets.setdefault(user, set()).add(ip)

    leaks = []
    if ip_sets:
        for user, ips in sorted(ip_sets.items()):
            if len(ips) > leak_threshold:
                leaks.append({'user': user, 'unique_ips': len(ips)})
    else:
        a_inner = active_ips_obj.get('data') if isinstance(active_ips_obj, dict) and 'data' in active_ips_obj else active_ips_obj
        if isinstance(a_inner, list):
            for row in a_inner:
                if not isinstance(row, dict):
                    continue
                user = row.get('username') or row.get('user')
                if not user:
                    continue
                val = row.get('active_ips')
                cnt = 0
                if isinstance(val, list):
                    cnt = len({str(x) for x in val if x})
                elif isinstance(val, int) and not isinstance(val, bool):
                    cnt = val
                if cnt > leak_threshold:
                    leaks.append({'user': str(user), 'unique_ips': cnt})
        elif isinstance(a_inner, dict):
            a_data = a_inner['users'] if isinstance(a_inner.get('users'), dict) else a_inner
            for user, val in sorted(a_data.items()):
                cnt = 0
                if isinstance(val, int) and not isinstance(val, bool):
                    cnt = val
                elif isinstance(val, list):
                    cnt = len({str(x) for x in val if x})
                elif isinstance(val, dict):
                    if isinstance(val.get('active_ips'), int) and not isinstance(val.get('active_ips'), bool):
                        cnt = val['active_ips']
                    elif isinstance(val.get('count'), int) and not isinstance(val.get('count'), bool):
                        cnt = val['count']
                if cnt > leak_threshold:
                    leaks.append({'user': str(user), 'unique_ips': cnt})
    return sessions, streams, leaks


def _record_quality_sample(quality_dir, sessions, streams, local_ok, now):
    os.makedirs(quality_dir, mode=0o700, exist_ok=True)
    path = os.path.join(quality_dir, 'quality-v3.json')
    store = _load_json(path, {'version': 1, 'probes': [], 'samples': []})
    samples = list(store.get('samples') or [])
    cutoff = now - 30 * 86400
    samples = [s for s in samples if s.get('at', 0) >= cutoff][-1999:]
    samples.append({
        'at': int(now),
        'sessions': max(0, int(sessions)),
        'streams': max(0, int(streams)),
        'local_ok': bool(local_ok),
        'ext_ok': None,
    })
    store['version'] = 1
    store['samples'] = samples
    raw = json.dumps(store, separators=(',', ':'))
    while len(raw.encode('utf-8')) > QUALITY_MAX_BYTES and store['samples']:
        store['samples'] = store['samples'][max(1, len(store['samples']) // 4):]
        raw = json.dumps(store, separators=(',', ':'))
    _atomic_write_json(path, store, 0o600)
    return samples


def _detect_blackout_from_samples(samples, current_sessions, local_ok, now, min_samples=6, min_median=3, ratio=0.10):
    if not local_ok:
        return None
    cutoff = now - 86400
    # Exclude the latest sample just appended.
    hist = [int(s.get('sessions', 0)) for s in samples[:-1] if s.get('at', 0) >= cutoff and s.get('local_ok', True)]
    if len(hist) < min_samples:
        return None
    med = float(statistics.median(hist))
    if med < min_median:
        return None
    if current_sessions <= max(0, int(med * ratio)):
        return {'median': med, 'current': current_sessions}
    return None


def _enqueue(state, key, text, now, priority=1):
    queue = state.setdefault('pending', [])
    if any(item.get('key') == key for item in queue):
        return
    queue.append({
        'key': key,
        'text': str(text)[:3800],
        'priority': int(priority),
        'tries': 0,
        'retry_at': int(now),
    })
    queue.sort(key=lambda x: (x.get('priority', 9), x.get('retry_at', 0)))
    if len(queue) > MAX_QUEUE_ITEMS:
        del queue[MAX_QUEUE_ITEMS:]


def _cooldown_ok(state, key, now, cooldown_secs):
    last = int(state.setdefault('cooldowns', {}).get(key, 0))
    if now - last < cooldown_secs:
        return False
    state['cooldowns'][key] = int(now)
    return True


def _format_digest(cfg, samples, cert_days, disk_pct, kind, now):
    span = 86400 if kind == 'daily' else 7 * 86400
    cutoff = now - span
    recent = [s for s in samples if s.get('at', 0) >= cutoff]
    total = len(recent)
    ok_cnt = sum(1 for s in recent if s.get('local_ok', True))
    avail = f'{ok_cnt * 100.0 / total:.1f}%' if total else '暂无'
    avg_sess = f'{sum(s.get("sessions", 0) for s in recent) / total:.1f}' if total else '暂无'
    cert_s = f'{cert_days} 天' if cert_days is not None else '未知'
    title = '日报' if kind == 'daily' else '周报'
    return (
        f"{cfg['name']} · Telemt WEB {title}\n"
        f"本机可用率：{avail}（采样 {total} 次）\n"
        f"平均活跃会话：{avg_sess}\n"
        f"TLS 证书剩余：{cert_s}\n"
        f"系统盘占用：{disk_pct:.1f}%"
    )


def _flush_queue(cfg, state, now, tg_call=None):
    queue = state.get('pending') or []
    ready = [item for item in queue if item.get('retry_at', 0) <= now]
    ready.sort(key=lambda x: (x.get('priority', 9), x.get('retry_at', 0)))
    sent = 0
    for item in ready[:3]:
        if send_tg_message(cfg, item['text'], tg_call=tg_call):
            queue.remove(item)
            state['last_delivered'] = int(now)
            sent += 1
        else:
            item['tries'] = int(item.get('tries', 0)) + 1
            if item['tries'] >= 5:
                queue.remove(item)
                state['last_failed'] = int(now)
            else:
                item['retry_at'] = int(now + min(3600, 60 * (2 ** item['tries'])))
    return sent


def run_tick(
    monitor_dir=DEFAULT_MONITOR_DIR,
    state_env_path=DEFAULT_STATE_ENV,
    api_token_path=DEFAULT_API_TOKEN,
    quality_dir=DEFAULT_QUALITY_DIR,
    now=None,
    probes=None,
    tg_call=None,
):
    ts = int(now if now is not None else time.time())
    cfg_path = os.path.join(monitor_dir, 'config.json')
    db_path = os.path.join(monitor_dir, 'state.json')
    cfg = _load_json(cfg_path, {})
    state = _load_json(db_path, {'pending': [], 'cooldowns': {}, 'last_service_ok': True})
    env = _load_state_env(state_env_path)
    api_port = int(env.get('WEB_API_PORT', 9091))
    leak_threshold = max(2, int(env.get('WEB_LEAK_THRESHOLD', 4)))
    cert_path = env.get('WEB_CERT_PATH', '')

    if probes is None:
        nginx_ok = _is_service_active('nginx')
        telemt_ok = _is_service_active('telemt-web.service')
        api_token = _read_api_token(api_token_path)
        api_ready = False
        web_status, sessions_obj, active_ips_obj = {}, {}, {}
        if telemt_ok and api_token:
            try:
                st, _ = _loopback_get(api_port, '/v1/health/ready', api_token)
                api_ready = (st == 200)
            except Exception:
                api_ready = False
            try:
                _, web_status = _loopback_get(api_port, '/v1/runtime/web/status', api_token)
            except Exception:
                pass
            try:
                _, sessions_obj = _loopback_get(api_port, '/v1/runtime/web/sessions?limit=200', api_token)
            except Exception:
                pass
            try:
                _, active_ips_obj = _loopback_get(api_port, '/v1/stats/users/active-ips', api_token)
            except Exception:
                pass
        cert_days = check_cert_days_left(cert_path, now=ts)
        disk_pct = _check_disk_usage_pct()
        mem_pct, swap_pct = _check_mem_and_swap_pct()
        nginx_502 = _count_nginx_502()
        ntp_ok = _check_ntp_synced()
        dc_probe_ok = None
    else:
        nginx_ok = bool(probes.get('nginx_ok', True))
        telemt_ok = bool(probes.get('telemt_ok', True))
        api_ready = bool(probes.get('api_ready', True))
        web_status = probes.get('web_status') or {}
        sessions_obj = probes.get('sessions_obj') or {}
        active_ips_obj = probes.get('active_ips_obj') or {}
        cert_days = probes.get('cert_days')
        disk_pct = float(probes.get('disk_pct', 0.0))
        mem_pct = float(probes.get('mem_pct', 0.0))
        swap_pct = float(probes.get('swap_pct', 0.0))
        nginx_502 = int(probes.get('nginx_502', 0))
        ntp_ok = bool(probes.get('ntp_ok', True))
        dc_probe_ok = probes.get('dc_probe_ok')

    local_ok = bool(nginx_ok and telemt_ok and api_ready)
    err_counters = _extract_error_counters(web_status)
    err_counters['http_502'] = max(err_counters.get('http_502', 0), nginx_502)
    active_sessions, active_streams, leaks = _extract_counts_and_leaks(
        web_status, sessions_obj, active_ips_obj, leak_threshold
    )
    samples = _record_quality_sample(quality_dir, active_sessions, active_streams, local_ok, ts)

    result = {
        'ok': local_ok,
        'nginx_ok': nginx_ok,
        'telemt_ok': telemt_ok,
        'api_ready': api_ready,
        'active_sessions': active_sessions,
        'active_streams': active_streams,
        'leaks': leaks,
        'cert_days': cert_days,
        'disk_pct': disk_pct,
        'mem_pct': mem_pct,
        'swap_pct': swap_pct,
        'nginx_502': nginx_502,
        'ntp_ok': ntp_ok,
        'sent': 0,
    }

    if not cfg.get('enabled') or not cfg.get('bot_token') or not cfg.get('chat_id'):
        _atomic_write_json(db_path, state, 0o600)
        return result

    node_name = cfg.get('name', 'Telemt-WEB')

    # 1. Service down / recovery (2-sample confirmation avoids flapping noise)
    bad_streak = 0 if local_ok else int(state.get('bad_streak', 0)) + 1
    state['bad_streak'] = bad_streak
    prev_reported_down = bool(state.get('reported_down', False))
    if not local_ok and bad_streak >= 2 and not prev_reported_down:
        state['reported_down'] = True
        reasons = []
        if not nginx_ok:
            reasons.append('Nginx 未运行')
        if not telemt_ok:
            reasons.append('Telemt WEB 未运行')
        if not api_ready:
            reasons.append('Control API 未就绪')
        _enqueue(state, f'svc-down-{ts}', f"{node_name} · 服务异常\n" + '、'.join(reasons), ts, priority=0)
    elif local_ok and prev_reported_down:
        state['reported_down'] = False
        _enqueue(state, f'svc-ok-{ts}', f"{node_name} · 服务已恢复正常\n活跃会话：{active_sessions}", ts, priority=0)

    # 2. Multi-IP link leak alerts (NO raw client IPs ever included!)
    if cfg.get('leak_alert', True):
        for lk in leaks:
            if _cooldown_ok(state, f'leak:{lk["user"]}', ts, LEAK_COOLDOWN_SECS):
                _enqueue(
                    state,
                    f'leak-{lk["user"]}-{ts}',
                    f"{node_name} · 疑似链接泄露\n用户：{lk['user']}\n并发来源 IP 数：{lk['unique_ips']}（阈值 {leak_threshold}）\n建议：a user rotate {lk['user']}",
                    ts,
                    priority=0,
                )

    # 3. Silent-block traffic cliff detection
    if cfg.get('blackout_alert', True):
        cliff = _detect_blackout_from_samples(samples, active_sessions, local_ok, ts)
        if cliff and _cooldown_ok(state, 'blackout', ts, BLACKOUT_COOLDOWN_SECS):
            _enqueue(
                state,
                f'blackout-{ts}',
                f"{node_name} · 疑似外部静默封锁\n本机服务正常，但活跃会话从基线 {cliff['median']:.0f} 骤降至 {cliff['current']}。\n建议执行：a check，必要时 60 秒换域逃生：a rotate-domain",
                ts,
                priority=0,
            )

    # 4. Wildcard certificate expiry warning
    if cert_days is not None and cert_days < 14:
        lvl = '严重' if cert_days < 5 else '提醒'
        if _cooldown_ok(state, f'cert:{lvl}', ts, CERT_COOLDOWN_SECS):
            _enqueue(
                state,
                f'cert-{ts}',
                f"{node_name} · TLS 证书到期{lvl}\n剩余：{cert_days} 天\n请检查：a cert status",
                ts,
                priority=1,
            )

    # 5. Host disk, memory/swap, NTP, error spikes & silent DC stall checks
    if disk_pct > 90.0 and _cooldown_ok(state, 'disk', ts, RESOURCE_COOLDOWN_SECS):
        _enqueue(state, f'disk-{ts}', f"{node_name} · 磁盘空间预警\n根分区占用：{disk_pct:.1f}%", ts, priority=1)
    if (mem_pct > 88.0 or swap_pct > 40.0) and _cooldown_ok(state, 'mem', ts, RESOURCE_COOLDOWN_SECS):
        _enqueue(state, f'mem-{ts}', f"{node_name} · 1c1G 内存压力预警\n内存占用：{mem_pct:.1f}%  |  Swap：{swap_pct:.1f}%", ts, priority=1)
    if not ntp_ok and _cooldown_ok(state, 'ntp', ts, RESOURCE_COOLDOWN_SECS):
        _enqueue(state, f'ntp-{ts}', f"{node_name} · 时钟未同步\n请检查 chrony 服务状态。", ts, priority=1)
    prev_errs = state.get('last_err_counters') or {}
    spikes = [f'{k} +{v - int(prev_errs.get(k, 0))}' for k, v in err_counters.items() if v - int(prev_errs.get(k, 0)) >= 5]
    state['last_err_counters'] = err_counters
    if spikes and _cooldown_ok(state, 'errspike', ts, RESOURCE_COOLDOWN_SECS):
        _enqueue(state, f'errspike-{ts}', f"{node_name} · 异常计数增量告警\n" + '，'.join(spikes) + "\n建议运行：a diag-waterfall", ts, priority=1)
    dc_bad_streak = 0 if dc_probe_ok is not False else int(state.get('dc_bad_streak', 0)) + 1
    state['dc_bad_streak'] = dc_bad_streak
    if local_ok and dc_probe_ok is False and dc_bad_streak >= 2 and _cooldown_ok(state, 'dcstall', ts, BLACKOUT_COOLDOWN_SECS):
        _enqueue(state, f'dcstall-{ts}', f"{node_name} · 上游连接疑似假死\n本机 API 正常但连续 {dc_bad_streak} 次 DC 探针无应答。\n建议执行：a diag-waterfall 或 a tune upstream direct", ts, priority=0)

    # 6. Beijing-time (UTC+8) daily/weekly digests
    local_dt = dt.datetime.fromtimestamp(ts, ZONE)
    hhmm = cfg.get('at', '12:00')
    target_h, target_m = map(int, hhmm.split(':'))
    now_mins = local_dt.hour * 60 + local_dt.minute
    target_mins = target_h * 60 + target_m
    if now_mins >= target_mins:
        day_key = local_dt.strftime('%Y-%m-%d')
        if cfg.get('daily', True) and state.get('last_daily') != day_key:
            state['last_daily'] = day_key
            _enqueue(state, f'daily-{day_key}', _format_digest(cfg, samples, cert_days, disk_pct, 'daily', ts), ts, priority=2)
        week_key = local_dt.strftime('%G-W%V')
        if cfg.get('weekly', True) and local_dt.weekday() == 0 and state.get('last_weekly') != week_key:
            state['last_weekly'] = week_key
            _enqueue(state, f'weekly-{week_key}', _format_digest(cfg, samples, cert_days, disk_pct, 'weekly', ts), ts, priority=2)

    result['sent'] = _flush_queue(cfg, state, ts, tg_call=tg_call)
    state['last_tick'] = ts
    _atomic_write_json(db_path, state, 0o600)
    return result


def cmd_bind(monitor_dir, token_file=None, chat_id=None, name=None):
    cfg_path = os.path.join(monitor_dir, 'config.json')
    if token_file:
        with open(token_file, 'r', encoding='utf-8') as f:
            bot_token = f.read().strip()
    else:
        bot_token = getpass.getpass('请输入 Telegram Bot Token（输入隐藏）: ').strip()
    if not TOKEN_RE.fullmatch(bot_token):
        raise ValueError('Bot Token 格式无效')
    me = tg_api_call(bot_token, 'getMe')
    bot_user = me.get('username', '')
    if not chat_id:
        print(f'请先在 Telegram 中向 @{bot_user} 发送 /start，然后按回车自动匹配（或直接输入 Chat ID）:')
        manual = input('> ').strip()
        if manual and CHAT_ID_RE.fullmatch(manual):
            chat_id = manual
        else:
            updates = tg_api_call(bot_token, 'getUpdates', {'timeout': 5, 'limit': 20}) or []
            found = None
            for u in reversed(updates):
                msg = u.get('message') or u.get('edited_message') or {}
                cid = (msg.get('chat') or {}).get('id')
                if cid is not None:
                    found = str(cid)
                    break
            if not found:
                raise ValueError('未找到 /start 消息，请向机器人发送 /start 后重试，或使用 --chat-id 指定')
            chat_id = found
    if not CHAT_ID_RE.fullmatch(str(chat_id)):
        raise ValueError('Chat ID 格式无效')
    if not name:
        name = input('请输入此节点显示名称（例如 LA-A）[Telemt-WEB]: ').strip() or 'Telemt-WEB'
    name = _validate_name(name)
    cfg = {
        'enabled': True,
        'name': name,
        'bot_token': bot_token,
        'chat_id': str(chat_id),
        'at': '12:00',
        'daily': True,
        'weekly': True,
        'leak_alert': True,
        'blackout_alert': True,
    }
    if not send_tg_message(cfg, f'{name}\nTelemt WEB v3.0 监控绑定成功。'):
        raise RuntimeError('未能发送确认消息，请检查网络和 Chat ID')
    _atomic_write_json(cfg_path, cfg, 0o600)
    print(f'已绑定 @{bot_user}，节点名称：{name}')


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dir', default=DEFAULT_MONITOR_DIR)
    parser.add_argument('--state-env', default=DEFAULT_STATE_ENV)
    parser.add_argument('--api-token', default=DEFAULT_API_TOKEN)
    parser.add_argument('--quality-dir', default=DEFAULT_QUALITY_DIR)
    sub = parser.add_subparsers(dest='cmd', required=True)

    p_b = sub.add_parser('bind')
    p_b.add_argument('--token-file')
    p_b.add_argument('--chat-id')
    p_b.add_argument('--name')
    sub.add_parser('status')
    sub.add_parser('test')
    sub.add_parser('enable')
    sub.add_parser('disable')
    p_rn = sub.add_parser('rename')
    p_rn.add_argument('--name', required=True)
    p_st = sub.add_parser('settings')
    p_st.add_argument('--at')
    p_st.add_argument('--daily', choices=('on', 'off'))
    p_st.add_argument('--weekly', choices=('on', 'off'))
    p_st.add_argument('--leak-alert', choices=('on', 'off'))
    p_st.add_argument('--blackout-alert', choices=('on', 'off'))
    p_tk = sub.add_parser('tick')
    p_tk.add_argument('--json', action='store_true')
    p_rp = sub.add_parser('report')
    p_rp.add_argument('--kind', choices=('daily', 'weekly'), default='daily')

    args = parser.parse_args(argv)
    cfg_path = os.path.join(args.dir, 'config.json')
    db_path = os.path.join(args.dir, 'state.json')
    try:
        if args.cmd == 'bind':
            cmd_bind(args.dir, args.token_file, args.chat_id, args.name)
            return 0
        if args.cmd == 'tick':
            res = run_tick(args.dir, args.state_env, args.api_token, args.quality_dir)
            if args.json:
                print(json.dumps(res, ensure_ascii=False))
            return 0 if res['ok'] else 1
        cfg = _load_json(cfg_path, {})
        if args.cmd == 'status':
            if not cfg:
                print('监控状态：未绑定 TG Bot（本地巡检与质量采样仍正常运行）')
                return 0
            st = _load_json(db_path, {})
            print(f"节点名称：{cfg.get('name', 'Telemt-WEB')}")
            print(f"推送开关：{'开启' if cfg.get('enabled') else '关闭'}")
            print(f"日报/周报：{'开' if cfg.get('daily', True) else '关'} / {'开' if cfg.get('weekly', True) else '关'}（北京时间 {cfg.get('at', '12:00')}）")
            print(f"泄露/断崖预警：{'开' if cfg.get('leak_alert', True) else '关'} / {'开' if cfg.get('blackout_alert', True) else '关'}")
            print(f"待发队列：{len(st.get('pending') or [])}")
            return 0
        if not cfg:
            print('尚未绑定 TG Bot，请先执行：a monitor bind', file=sys.stderr)
            return 1
        if args.cmd == 'test':
            if not send_tg_message(cfg, f"{cfg['name']}\nTelemt WEB v3.0 监控测试消息。"):
                raise RuntimeError('发送测试消息失败')
            print('测试消息已发送。')
            return 0
        if args.cmd == 'enable':
            cfg['enabled'] = True
            _atomic_write_json(cfg_path, cfg, 0o600)
            print('已开启 TG Bot 通知。')
            return 0
        if args.cmd == 'disable':
            cfg['enabled'] = False
            _atomic_write_json(cfg_path, cfg, 0o600)
            print('已暂停 TG Bot 通知（保留配置）。')
            return 0
        if args.cmd == 'rename':
            cfg['name'] = _validate_name(args.name)
            _atomic_write_json(cfg_path, cfg, 0o600)
            print(f"节点名称已更新：{cfg['name']}")
            return 0
        if args.cmd == 'settings':
            if args.at:
                if not TIME_RE.fullmatch(args.at):
                    raise ValueError('时间格式须为 HH:MM')
                cfg['at'] = args.at
            if args.daily:
                cfg['daily'] = (args.daily == 'on')
            if args.weekly:
                cfg['weekly'] = (args.weekly == 'on')
            if args.leak_alert:
                cfg['leak_alert'] = (args.leak_alert == 'on')
            if args.blackout_alert:
                cfg['blackout_alert'] = (args.blackout_alert == 'on')
            _atomic_write_json(cfg_path, cfg, 0o600)
            print('监控设置已保存。')
            return 0
        if args.cmd == 'report':
            env = _load_state_env(args.state_env)
            q = _load_json(os.path.join(args.quality_dir, 'quality-v3.json'), {'samples': []})
            cert_days = check_cert_days_left(env.get('WEB_CERT_PATH', ''))
            text = _format_digest(cfg, q.get('samples') or [], cert_days, _check_disk_usage_pct(), args.kind, int(time.time()))
            if not send_tg_message(cfg, text):
                raise RuntimeError('发送报告失败')
            print('报告已发送。')
            return 0
    except (ValueError, RuntimeError, OSError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_MONITOR_PY
}

py_web_update() {
  python3 -I /dev/fd/3 "$@" 3<<'TDH_MOD_WEB_UPDATE_PY'
"""Standalone v3.x update verification and atomic rollback helper for Telemt WEB v3.0.
Zero v2 references; validates 3.x.y semver, bash syntax, self-test, and SHA-256 digests."""
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import time

SEMVER_V3_RE = re.compile(r'^3\.(?:0|[1-9]\d{0,4})\.(?:0|[1-9]\d{0,4})$')
VERSION_LINE_RE = re.compile(r"^readonly TDH_WEB_VERSION='([^']+)'$", re.M)
SHA256_RE = re.compile(r'^[0-9a-f]{64}$')


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def verify_binary(file_path, expected_sha256=''):
    if not os.path.isfile(file_path):
        raise ValueError(f'文件不存在：{file_path}')
    actual = sha256_file(file_path)
    expected = (expected_sha256 or '').strip().lower()
    if expected:
        if not SHA256_RE.fullmatch(expected):
            raise ValueError('expected_sha256 必须是 64 位小写十六进制')
        if actual != expected:
            raise ValueError(f'SHA-256 校验失败：实际 {actual} != 预期 {expected}')
    size = os.path.getsize(file_path)
    if size < 1024:
        raise ValueError(f'二进制文件异常过小：{size} 字节')
    return {'ok': True, 'file': file_path, 'sha256': actual, 'size': size}


def verify_script(file_path, run_self_test=True):
    if not os.path.isfile(file_path):
        raise ValueError(f'脚本不存在：{file_path}')
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
    m = VERSION_LINE_RE.search(content)
    if not m or not SEMVER_V3_RE.fullmatch(m.group(1)):
        raise ValueError('脚本缺少合法的 TDH_WEB_VERSION (3.x.y)')
    version = m.group(1)
    if shutil.which('bash'):
        syn = subprocess.run(['bash', '-n', file_path], capture_output=True, text=True, timeout=15)
        if syn.returncode != 0:
            raise ValueError(f'bash -n 语法校验失败：{syn.stderr.strip()[:200]}')
        if run_self_test:
            st = subprocess.run(['bash', file_path, '--self-test'], capture_output=True, text=True, timeout=20)
            if st.returncode != 0 or f'TELEMT_WEB_SELF_TEST_OK v{version}' not in st.stdout:
                raise ValueError('脚本 --self-test 校验失败')
    return {'ok': True, 'version': version, 'sha256': sha256_file(file_path)}


def atomic_swap_with_backup(src_path, dst_path, backup_dir, mode=0o755):
    os.makedirs(backup_dir, mode=0o700, exist_ok=True)
    stamp = time.strftime('%Y%m%dT%H%M%SZ', time.gmtime())
    prev_copy = ''
    if os.path.isfile(dst_path):
        prev_copy = os.path.join(backup_dir, f'{os.path.basename(dst_path)}.{stamp}.bak')
        shutil.copy2(dst_path, prev_copy)
        os.chmod(prev_copy, 0o600)
        shutil.copy2(dst_path, f'{dst_path}.previous')
        os.chmod(f'{dst_path}.previous', mode)
    tmp = os.path.join(os.path.dirname(os.path.abspath(dst_path)), f'.swap-{os.getpid()}.tmp')
    shutil.copy2(src_path, tmp)
    os.chmod(tmp, mode)
    os.replace(tmp, dst_path)
    return {'ok': True, 'dst': dst_path, 'backup': prev_copy}


def list_backups(backup_dir):
    if not os.path.isdir(backup_dir):
        return []
    items = []
    for name in sorted(os.listdir(backup_dir), reverse=True):
        if name.endswith('.tar.gz'):
            full = os.path.join(backup_dir, name)
            if os.path.isfile(full):
                items.append({
                    'name': name,
                    'path': full,
                    'size': os.path.getsize(full),
                    'mtime': int(os.path.getmtime(full)),
                })
    return items


def verify_backup_archive(archive_path):
    if not os.path.isfile(archive_path):
        raise ValueError(f'备份文件不存在：{archive_path}')
    required = {'state.env', 'users.json', 'telemt.toml', 'api.token'}
    names = set()
    with tarfile.open(archive_path, 'r:gz') as tf:
        for member in tf.getmembers():
            nm = member.name.lstrip('./')
            if nm.startswith('/') or '..' in nm.split('/'):
                raise ValueError(f'备份包包含危险路径：{member.name}')
            if member.issym() or member.islnk():
                raise ValueError(f'备份包不允许包含链接：{member.name}')
            names.add(nm)
    missing = sorted(required - names)
    if missing:
        raise ValueError(f'备份包缺少核心文件：{", ".join(missing)}')
    return {'ok': True, 'files': sorted(names)}


def verify_link_preservation(before_links, after_links):
    """Ensure every pre-upgrade tg://webproxy link remains byte-identical after upgrade."""
    before = [ln.strip() for ln in before_links if ln.strip().startswith('tg://webproxy?')]
    after = [ln.strip() for ln in after_links if ln.strip().startswith('tg://webproxy?')]
    before_set = set(before)
    after_set = set(after)
    missing = sorted(before_set - after_set)
    added = sorted(after_set - before_set)
    return {
        'ok': len(missing) == 0 and before == after,
        'before_count': len(before),
        'after_count': len(after),
        'missing_count': len(missing),
        'added_count': len(added),
    }


def verify_full_backup_archive(archive_path):
    """Validate an upgrade snapshot archive (core config required, extras allowed safely)."""
    res = verify_backup_archive(archive_path)
    optional = {'telemt-web.conf', '00-telemt-web-map.conf', '90-telemt-web.conf', 'core.env'}
    return {
        'ok': res['ok'],
        'files': res['files'],
        'has_extras': bool(optional.intersection(res['files'])),
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)

    p_vb = sub.add_parser('verify-binary')
    p_vb.add_argument('--file', required=True)
    p_vb.add_argument('--sha256', default='')

    p_vs = sub.add_parser('verify-script')
    p_vs.add_argument('--file', required=True)
    p_vs.add_argument('--no-self-test', action='store_true')

    p_lb = sub.add_parser('list-backups')
    p_lb.add_argument('--dir', default='/etc/telemt-web/backups')

    p_va = sub.add_parser('verify-backup')
    p_va.add_argument('--file', required=True)

    p_pb = sub.add_parser('plan-backup')
    p_pb.add_argument('--dir', default='/etc/telemt-web/backups')

    p_sw = sub.add_parser('swap')
    p_sw.add_argument('--src', required=True)
    p_sw.add_argument('--dst', required=True)
    p_sw.add_argument('--backup-dir', default='/etc/telemt-web/backups')
    p_sw.add_argument('--sha256', default='')

    p_lp = sub.add_parser('check-link-parity')
    p_lp.add_argument('--before', required=True)
    p_lp.add_argument('--after', required=True)

    p_pu = sub.add_parser('plan-upgrade')
    p_pu.add_argument('--dir', default='/etc/telemt-web/backups')

    args = parser.parse_args(argv)
    try:
        if args.cmd == 'verify-binary':
            print(json.dumps(verify_binary(args.file, args.sha256), ensure_ascii=False))
            return 0
        if args.cmd == 'verify-script':
            print(json.dumps(verify_script(args.file, not args.no_self_test), ensure_ascii=False))
            return 0
        if args.cmd == 'list-backups':
            print(json.dumps({'backups': list_backups(args.dir)}, ensure_ascii=False, indent=2))
            return 0
        if args.cmd == 'verify-backup':
            print(json.dumps(verify_backup_archive(args.file), ensure_ascii=False))
            return 0
        if args.cmd == 'plan-backup':
            stamp = time.strftime('%Y%m%dT%H%M%SZ', time.gmtime())
            dest = os.path.join(args.dir, f'telemt-web-{stamp}.tar.gz')
            print(json.dumps({'dest': dest, 'dir': args.dir, 'existing': len(list_backups(args.dir))}))
            return 0
        if args.cmd == 'swap':
            verify_binary(args.src, args.sha256)
            print(json.dumps(atomic_swap_with_backup(args.src, args.dst, args.backup_dir), ensure_ascii=False))
            return 0
        if args.cmd == 'check-link-parity':
            with open(args.before, 'r', encoding='utf-8') as f:
                before = f.read().splitlines()
            with open(args.after, 'r', encoding='utf-8') as f:
                after = f.read().splitlines()
            res = verify_link_preservation(before, after)
            print(json.dumps(res, ensure_ascii=False))
            return 0 if res['ok'] else 1
        if args.cmd == 'plan-upgrade':
            stamp = time.strftime('%Y%m%dT%H%M%SZ', time.gmtime())
            print(json.dumps({
                'ok': True,
                'backup': os.path.join(args.dir, f'upgrade-{stamp}.tar.gz'),
                'preserves': ['domain', 'base_path', 'users.json', 'certs', 'decoy', 'monitor', 'quality'],
            }, ensure_ascii=False))
            return 0
    except (ValueError, OSError, tarfile.TarError) as exc:
        print(f'错误：{exc}', file=sys.stderr)
        return 1
    return 1


if __name__ == '__main__':
    raise SystemExit(main())
TDH_MOD_WEB_UPDATE_PY
}

# ---------------------------------------------------------------------------
# Strict State Persistence (key=value parser; never sources untrusted code)
# ---------------------------------------------------------------------------
load_state() {
  [[ -f $TDH_WEB_STATE ]] || return 1
  local line key val
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line//$'\r'/}
    [[ -z $line || $line == \#* ]] && continue
    [[ $line == *=* ]] || continue
    key=${line%%=*}
    val=${line#*=}
    case $key in
      WEB_PUBLIC_IP)      WEB_PUBLIC_IP=$val ;;
      WEB_ROOT_DOMAIN)    WEB_ROOT_DOMAIN=$val ;;
      WEB_DOMAIN)         WEB_DOMAIN=$val ;;
      WEB_ZONE_ID)        WEB_ZONE_ID=$val ;;
      WEB_BASE_PATH)      WEB_BASE_PATH=$val ;;
      WEB_CERT_PATH)      WEB_CERT_PATH=$val ;;
      WEB_KEY_PATH)       WEB_KEY_PATH=$val ;;
      WEB_CERT_MODE)      WEB_CERT_MODE=$val ;;
      WEB_PORT)           [[ $val =~ ^[0-9]+$ ]] && WEB_PORT=$val ;;
      WEB_DECOY_PORT)     [[ $val =~ ^[0-9]+$ ]] && WEB_DECOY_PORT=$val ;;
      WEB_API_PORT)       [[ $val =~ ^[0-9]+$ ]] && WEB_API_PORT=$val ;;
      WEB_DECOY_MODE)     WEB_DECOY_MODE=$val ;;
      WEB_DECOY_ARCHETYPE) WEB_DECOY_ARCHETYPE=$val ;;
      WEB_DECOY_PATH)     WEB_DECOY_PATH=$val ;;
      WEB_DECOY_MIRROR_URL) WEB_DECOY_MIRROR_URL=$val ;;
      WEB_USE_ME)         [[ $val =~ ^[01]$ ]] && WEB_USE_ME=$val ;;
      WEB_HTTP3)          [[ $val =~ ^[01]$ ]] && WEB_HTTP3=$val ;;
      WEB_PQ_TLS)         [[ $val =~ ^[01]$ ]] && WEB_PQ_TLS=$val ;;
      WEB_PADDING)        [[ $val =~ ^[01]$ ]] && WEB_PADDING=$val ;;
      WEB_WINDOW_COALESCE) [[ $val =~ ^[0-9]+$ ]] && WEB_WINDOW_COALESCE=$val ;;
      WEB_DOWNLINK_COALESCE_MS) [[ $val =~ ^[0-9]+$ ]] && WEB_DOWNLINK_COALESCE_MS=$val ;;
      WEB_CARRIER)        WEB_CARRIER=$val ;;
      WEB_RAM_MB)         [[ $val =~ ^[0-9]+$ ]] && WEB_RAM_MB=$val ;;
      WEB_LEAK_THRESHOLD) [[ $val =~ ^[0-9]+$ ]] && WEB_LEAK_THRESHOLD=$val ;;
      WEB_PHASE)          WEB_PHASE=$val ;;
      *) warn "忽略未知状态键：${key}" ;;
    esac
  done <"$TDH_WEB_STATE"
  return 0
}

save_state() {
  write_private_file "$TDH_WEB_STATE" 0600 <<EOF
WEB_PUBLIC_IP=${WEB_PUBLIC_IP}
WEB_ROOT_DOMAIN=${WEB_ROOT_DOMAIN}
WEB_DOMAIN=${WEB_DOMAIN}
WEB_ZONE_ID=${WEB_ZONE_ID}
WEB_BASE_PATH=${WEB_BASE_PATH}
WEB_CERT_PATH=${WEB_CERT_PATH}
WEB_KEY_PATH=${WEB_KEY_PATH}
WEB_CERT_MODE=${WEB_CERT_MODE}
WEB_PORT=${WEB_PORT}
WEB_DECOY_PORT=${WEB_DECOY_PORT}
WEB_API_PORT=${WEB_API_PORT}
WEB_DECOY_MODE=${WEB_DECOY_MODE}
WEB_DECOY_ARCHETYPE=${WEB_DECOY_ARCHETYPE}
WEB_DECOY_PATH=${WEB_DECOY_PATH}
WEB_DECOY_MIRROR_URL=${WEB_DECOY_MIRROR_URL}
WEB_USE_ME=${WEB_USE_ME}
WEB_HTTP3=${WEB_HTTP3}
WEB_PQ_TLS=${WEB_PQ_TLS}
WEB_PADDING=${WEB_PADDING}
WEB_WINDOW_COALESCE=${WEB_WINDOW_COALESCE}
WEB_DOWNLINK_COALESCE_MS=${WEB_DOWNLINK_COALESCE_MS}
WEB_CARRIER=${WEB_CARRIER}
WEB_RAM_MB=${WEB_RAM_MB}
WEB_LEAK_THRESHOLD=${WEB_LEAK_THRESHOLD}
WEB_PHASE=${WEB_PHASE}
EOF
}

write_core_env_file() {
  local tmp
  tmp=$(mktemp "${TDH_WEB_DIR}/.core.env.XXXXXX")
  cat >"$tmp" <<EOF
# Managed by Telemt WEB v${TDH_WEB_VERSION} (read by telemt-web.service EnvironmentFile=-)
TELEMT_WEB_PADDING=${WEB_PADDING}
TELEMT_WEB_WINDOW_COALESCE=${WEB_WINDOW_COALESCE}
TELEMT_WEB_DOWNLINK_COALESCE_MS=${WEB_DOWNLINK_COALESCE_MS}
EOF
  if getent group telemt >/dev/null 2>&1; then
    chown root:telemt "$TDH_WEB_DIR"
    chmod 0750 "$TDH_WEB_DIR"
    chown root:telemt "$tmp"
    chmod 0640 "$tmp"
  else
    chmod 0600 "$tmp"
  fi
  mv -f -- "$tmp" "$TDH_WEB_CORE_ENV"
}

require_root() {
  (( EUID == 0 )) || die "请以 root 身份运行。"
}

check_debian13() {
  [[ -f /etc/os-release ]] || die "无法检测操作系统。"
  local id='' vid=''
  id=$(. /etc/os-release; printf '%s' "${ID:-}")
  vid=$(. /etc/os-release; printf '%s' "${VERSION_ID:-}")
  [[ $id == debian && $vid == 13 ]] || die "Telemt WEB v3.0 仅支持 Debian 13（当前：${id} ${vid}）。"
  [[ $(uname -m) == x86_64 ]] || die "目前仅支持 x86_64 架构。"
}

detect_ram_mb() {
  local kb
  kb=$(awk '/^MemTotal:/{print $2; exit}' /proc/meminfo 2>/dev/null || echo 1048576)
  [[ $kb =~ ^[0-9]+$ ]] || kb=1048576
  printf '%s' $(( kb / 1024 ))
}

detect_public_ipv4() {
  local ip=''
  ip=$(curl -4fsS --max-time 5 https://api.ipify.org 2>/dev/null || true)
  if [[ -z $ip ]]; then
    ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}' || true)
  fi
  printf '%s' "$ip"
}

# ---------------------------------------------------------------------------
# Config Rendering & Atomic Application
# ---------------------------------------------------------------------------
render_telemt_config_from_store() {
  local users_json api_token payload tmp
  [[ -f $TDH_WEB_API_TOKEN ]] || rand_hex 32 | write_private_file "$TDH_WEB_API_TOKEN" 0600
  api_token=$(cat "$TDH_WEB_API_TOKEN")
  users_json=$(py_web_users --store "$TDH_WEB_USERS" export-config-users)
  payload=$(python3 -I - "$WEB_DOMAIN" "$WEB_PUBLIC_IP" "$WEB_PORT" "$WEB_API_PORT" "$WEB_DECOY_PORT" "$WEB_BASE_PATH" "$WEB_RAM_MB" "$WEB_USE_ME" "$WEB_CARRIER" "$api_token" "$users_json" <<'PY'
import json, sys
_, dom, ip, wp, ap, dp, bp, ram, use_me, carrier, tok, users_raw = sys.argv
print(json.dumps({
    'domain': dom,
    'public_ip': ip,
    'web_port': int(wp),
    'api_port': int(ap),
    'decoy_port': int(dp),
    'base_path': bp,
    'ram_mb': int(ram),
    'use_middle_proxy': use_me == '1',
    'carrier': carrier,
    'api_token': tok,
    'users': json.loads(users_raw),
}))
PY
)
  tmp=$(mktemp "${TDH_WEB_DIR}/.telemt.toml.XXXXXX")
  printf '%s' "$payload" | py_web_config render-toml >"$tmp"
  if getent group telemt >/dev/null 2>&1; then
    chown root:telemt "$TDH_WEB_DIR"
    chmod 0750 "$TDH_WEB_DIR"
    chown root:telemt "$tmp"
    chmod 0640 "$tmp"
  else
    chmod 0600 "$tmp"
  fi
  mv -f -- "$tmp" "$TDH_WEB_CONFIG"
}

decoy_archetype_label() {
  case ${1:-auto} in
    journal) printf '%s' '窄栏衬线阅读风 (journal)' ;;
    studio)  printf '%s' '极简出版画廊风 (studio)' ;;
    atelier) printf '%s' '侧栏表格手账风 (atelier)' ;;
    archive) printf '%s' '深顶栏目录档案风 (archive)' ;;
    *)       printf '随机风格 (%s)' "${1:-auto}" ;;
  esac
}

resolve_decoy_archetype() {
  local raw=${1:-}
  raw=${raw//$'\r'/}
  raw=${raw#"${raw%%[![:space:]]*}"}
  raw=${raw%"${raw##*[![:space:]]}"}
  raw=${raw,,}
  case $raw in
    1|journal) printf '%s' 'journal' ;;
    2|studio)  printf '%s' 'studio' ;;
    3|atelier) printf '%s' 'atelier' ;;
    4|archive) printf '%s' 'archive' ;;
    5|auto)    printf '%s' 'auto' ;;
    *)         return 1 ;;
  esac
}

prompt_decoy_archetype() {
  local pick='' resolved=''
  printf '\n选择静态伪装页面风格（每次按随机种子生成独特标题与文案）：\n' >&2
  printf '  1. 窄栏衬线阅读风 (journal)\n' >&2
  printf '  2. 极简出版画廊风 (studio)\n' >&2
  printf '  3. 侧栏表格手账风 (atelier)\n' >&2
  printf '  4. 深顶栏目录档案风 (archive)\n' >&2
  printf '  5. 随机风格（自动挑选）\n' >&2
  while true; do
    printf '请选择伪装页面 [1-5] [5]: ' >&2
    if ! IFS= read -r pick; then
      printf '%s' 'auto'
      return 0
    fi
    pick=${pick//$'\r'/}
    pick=${pick#"${pick%%[![:space:]]*}"}
    pick=${pick%"${pick##*[![:space:]]}"}
    if [[ -z $pick ]]; then pick='5'; fi
    if resolved=$(resolve_decoy_archetype "$pick"); then
      printf '%s' "$resolved"
      return 0
    fi
    printf '无效选项，请输入 1-5。\n' >&2
  done
}

trim_input() {
  local v=${1:-}
  v=${v//$'\r'/}
  v=${v#"${v%%[![:space:]]*}"}
  v=${v%"${v##*[![:space:]]}"}
  printf '%s' "$v"
}

normalize_domain_input() {
  local d
  d=$(trim_input "${1:-}")
  d=${d,,}
  d=${d#http://}
  d=${d#https://}
  d=${d%%/*}
  d=${d%.}
  printf '%s' "$d"
}

setup_tls_ticket_rotation() {
  mkdir -p -- "$TDH_WEB_TICKETS_DIR"
  chmod 0750 -- "$TDH_WEB_TICKETS_DIR"
  if getent group www-data >/dev/null 2>&1; then
    chown root:www-data "$TDH_WEB_TICKETS_DIR" 2>/dev/null || true
  fi
  local i
  for i in 0 1 2; do
    if [[ ! -f "${TDH_WEB_TICKETS_DIR}/ticket-${i}.key" ]]; then
      openssl rand 80 >"${TDH_WEB_TICKETS_DIR}/ticket-${i}.key"
      chmod 0640 -- "${TDH_WEB_TICKETS_DIR}/ticket-${i}.key"
      if getent group www-data >/dev/null 2>&1; then
        chown root:www-data "${TDH_WEB_TICKETS_DIR}/ticket-${i}.key" 2>/dev/null || true
      fi
    fi
  done
  if [[ -d /etc/systemd/system ]]; then
    cat >"$TDH_WEB_TICKET_SCRIPT" <<EOF
#!/usr/bin/env bash
set -euo pipefail
dir='${TDH_WEB_TICKETS_DIR}'
mkdir -p -- "\$dir"
tmp="\$(mktemp "\$dir/.ticket.XXXXXX")"
openssl rand 80 >"\$tmp"
chmod 0640 -- "\$tmp"
if getent group www-data >/dev/null 2>&1; then chown root:www-data "\$tmp" 2>/dev/null || true; fi
if [[ -f "\$dir/ticket-1.key" ]]; then cp -af -- "\$dir/ticket-1.key" "\$dir/ticket-2.key"; chmod 0640 -- "\$dir/ticket-2.key"; fi
if [[ -f "\$dir/ticket-0.key" ]]; then cp -af -- "\$dir/ticket-0.key" "\$dir/ticket-1.key"; chmod 0640 -- "\$dir/ticket-1.key"; fi
mv -f -- "\$tmp" "\$dir/ticket-0.key"
chmod 0640 -- "\$dir/ticket-0.key"
if getent group www-data >/dev/null 2>&1; then chown root:www-data "\$dir/ticket-0.key" "\$dir/ticket-1.key" "\$dir/ticket-2.key" 2>/dev/null || true; fi
if systemctl is-active --quiet nginx && nginx -t >/dev/null 2>&1; then
  systemctl reload nginx
fi
EOF
    chmod 0755 -- "$TDH_WEB_TICKET_SCRIPT"
    cat >"$TDH_WEB_TICKET_SERVICE" <<EOF
[Unit]
Description=Rotate Telemt WEB TLS session ticket keys (3-key rolling ring)

[Service]
Type=oneshot
ExecStart=${TDH_WEB_TICKET_SCRIPT}
EOF
    cat >"$TDH_WEB_TICKET_TIMER" <<'EOF'
[Unit]
Description=Rotate Telemt WEB TLS session ticket keys every 2 hours

[Timer]
OnBootSec=10min
OnUnitActiveSec=2h
Persistent=true

[Install]
WantedBy=timers.target
EOF
    chmod 0644 -- "$TDH_WEB_TICKET_SERVICE" "$TDH_WEB_TICKET_TIMER"
    if command -v systemctl >/dev/null 2>&1; then
      systemctl daemon-reload >/dev/null 2>&1 || true
      systemctl enable --now telemt-web-ticket-rotate.timer >/dev/null 2>&1 || true
    fi
  fi
}

render_and_apply_nginx() {
  local decoy_root='' map_tmp site_tmp old_site='' old_map=''
  if [[ $WEB_DECOY_MODE == generated || $WEB_DECOY_MODE == static ]]; then
    decoy_root=${WEB_DECOY_PATH:-$TDH_WEB_DECOY_DIR}
  fi
  map_tmp=$(mktemp)
  site_tmp=$(mktemp)
  local -a map_args=(--telemt-port "$WEB_PORT" --keepalive 128 --keepalive-timeout 45s)
  local -a site_args=(--domain "$WEB_DOMAIN" --cert "$WEB_CERT_PATH" --key "$WEB_KEY_PATH" --decoy-port "$WEB_DECOY_PORT" --proxy-timeout 120 --ssl-buffer-size 16k)
  if [[ -f /usr/lib/nginx/modules/ngx_http_brotli_filter_module.so ]] && compgen -G '/etc/nginx/modules-enabled/*brotli*.conf' >/dev/null 2>&1; then
    site_args+=(--brotli)
  fi
  if (( WEB_HTTP3 )); then
    site_args+=(--http3)
  fi
  if (( WEB_PQ_TLS )); then
    site_args+=(--pq-tls)
  fi
  if [[ -n ${WEB_BASE_PATH:-} ]]; then
    site_args+=(--base-path "$WEB_BASE_PATH")
  fi
  local tki
  for tki in 0 1 2; do
    if [[ -f "${TDH_WEB_TICKETS_DIR}/ticket-${tki}.key" ]]; then
      site_args+=(--ticket-key "${TDH_WEB_TICKETS_DIR}/ticket-${tki}.key")
    fi
  done
  if [[ $WEB_DECOY_MODE == mirror && -n $WEB_DECOY_MIRROR_URL ]]; then
    mkdir -p -- /var/cache/nginx/telemt-decoy 2>/dev/null || true
    map_args+=(--mirror-cache)
    site_args+=(--decoy-mirror "$WEB_DECOY_MIRROR_URL")
  elif [[ -n $decoy_root ]]; then
    site_args+=(--decoy-webroot "$decoy_root")
  fi
  py_nginx_web render-map "${map_args[@]}" >"$map_tmp"
  py_nginx_web render-site "${site_args[@]}" >"$site_tmp"
  if [[ -f $TDH_WEB_NGINX_SITE ]]; then
    old_site=$(mktemp)
    cp -a -- "$TDH_WEB_NGINX_SITE" "$old_site"
  fi
  if [[ -f $TDH_WEB_NGINX_MAP ]]; then
    old_map=$(mktemp)
    cp -a -- "$TDH_WEB_NGINX_MAP" "$old_map"
  fi
  install -m 0644 -- "$map_tmp" "$TDH_WEB_NGINX_MAP"
  install -m 0644 -- "$site_tmp" "$TDH_WEB_NGINX_SITE"
  rm -f -- "$map_tmp" "$site_tmp"
  ln -sfn -- "$TDH_WEB_NGINX_SITE" "$TDH_WEB_NGINX_ENABLED"
  rm -f -- "$TDH_WEB_NGINX_DEFAULT"
  if ! nginx -t; then
    if [[ -n $old_site ]]; then
      mv -f -- "$old_site" "$TDH_WEB_NGINX_SITE"
    else
      rm -f -- "$TDH_WEB_NGINX_SITE" "$TDH_WEB_NGINX_ENABLED"
    fi
    if [[ -n $old_map ]]; then
      mv -f -- "$old_map" "$TDH_WEB_NGINX_MAP"
    else
      rm -f -- "$TDH_WEB_NGINX_MAP"
    fi
    die "Nginx 配置校验失败，已回滚原有站点配置。"
  fi
  if [[ -n $old_map ]]; then rm -f -- "$old_map"; fi
  if [[ -f /etc/nginx/nginx.conf ]]; then
    local conf_bak
    conf_bak=$(mktemp)
    cp -a -- /etc/nginx/nginx.conf "$conf_bak"
    sed -i -E 's/^([[:space:]]*worker_connections[[:space:]]+)768;/\14096;/' /etc/nginx/nginx.conf
    sed -i -E 's/^[[:space:]]*#[[:space:]]*multi_accept[[:space:]]+on;/\tmulti_accept on;/' /etc/nginx/nginx.conf
    if ! nginx -t >/dev/null 2>&1; then
      mv -f -- "$conf_bak" /etc/nginx/nginx.conf
    else
      rm -f -- "$conf_bak"
    fi
  fi
  if [[ -d /etc/systemd/system ]]; then
    local dropin='/etc/systemd/system/nginx.service.d/telemt-web.conf'
    if [[ ! -f $dropin ]] || ! grep -q 'LimitNOFILE=65535' "$dropin"; then
      mkdir -p -- /etc/systemd/system/nginx.service.d
      printf '[Service]\nLimitNOFILE=65535\n' >"$dropin"
      chmod 0644 -- "$dropin"
      if command -v systemctl >/dev/null 2>&1; then
        systemctl daemon-reload >/dev/null 2>&1 || true
      fi
    fi
  fi
  if [[ -n $old_site ]]; then rm -f -- "$old_site"; fi
  if systemctl is-active --quiet nginx; then
    systemctl reload nginx
  else
    systemctl enable --now nginx
  fi
}

write_systemd_unit() {
  local payload tmp
  payload=$(python3 -I - "$TDH_WEB_BIN" "$TDH_WEB_CONFIG" "$TDH_WEB_WORK_DIR" "$WEB_RAM_MB" <<'PY'
import json, sys
_, bp, cp, wd, ram = sys.argv
print(json.dumps({'bin_path': bp, 'config_path': cp, 'work_dir': wd, 'ram_mb': int(ram)}))
PY
)
  tmp=$(mktemp)
  printf '%s' "$payload" | py_web_config render-unit >"$tmp"
  install -m 0644 -- "$tmp" "$TDH_WEB_UNIT"
  rm -f -- "$tmp"
  systemctl daemon-reload
}

detect_ssh_ports() {
  local ports=''
  if command -v sshd >/dev/null 2>&1; then
    ports=$(sshd -T 2>/dev/null | awk 'tolower($1)=="port" && $2 ~ /^[0-9]+$/ {print $2}' | sort -nu | tr '\n' ' ')
  fi
  if [[ -z ${ports// /} ]]; then
    ports=$(grep -Eih '^[[:space:]]*Port[[:space:]]+[0-9]+' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null | awk '{print $2}' | sort -nu | tr '\n' ' ' || true)
  fi
  if [[ -z ${ports// /} ]]; then
    ports='22'
  fi
  printf '%s' "${ports% }"
}

ensure_low_ram_swap() {
  (( WEB_RAM_MB <= 1200 )) || return 0
  if swapon --show --noheadings 2>/dev/null | grep -q .; then
    return 0
  fi
  local free_mb
  free_mb=$(df -Pm / 2>/dev/null | awk 'NR==2{print $4}' || echo 0)
  if [[ ! $free_mb =~ ^[0-9]+$ ]] || (( free_mb < 4096 )); then
    warn "根分区可用空间不足 4 GiB，跳过自动创建 swapfile。"
    return 0
  fi
  if [[ ! -f /swapfile-telemt ]]; then
    info "检测到低内存环境（${WEB_RAM_MB} MiB），尝试创建 1 GiB 保护 swap……"
    if ! (fallocate -l 1024M /swapfile-telemt 2>/dev/null || dd if=/dev/zero of=/swapfile-telemt bs=1M count=1024 status=none); then
      warn "无法创建 /swapfile-telemt，继续运行。"
      rm -f -- /swapfile-telemt
      return 0
    fi
    chmod 0600 /swapfile-telemt
    if ! mkswap /swapfile-telemt >/dev/null 2>&1; then
      warn "mkswap 失败，移除 /swapfile-telemt。"
      rm -f -- /swapfile-telemt
      return 0
    fi
  fi
  if swapon /swapfile-telemt >/dev/null 2>&1; then
    if ! grep -qE '^[[:space:]]*/swapfile-telemt[[:space:]]' /etc/fstab 2>/dev/null; then
      printf '/swapfile-telemt none swap sw 0 0\n' >>/etc/fstab
    fi
    ok "已启用 1 GiB swap 保护（vm.swappiness=10）。"
  else
    warn "当前内核/容器不允许启用 swapfile，跳过。"
  fi
}

write_acme_port80_hooks() {
  mkdir -p -- "$TDH_WEB_HOOKS_DIR"
  chmod 0700 -- "$TDH_WEB_HOOKS_DIR"
  cat >"${TDH_WEB_HOOKS_DIR}/acme-port80-open.sh" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
if [[ -e /etc/nginx/sites-enabled/default ]]; then
  rm -f -- /etc/nginx/sites-enabled/default
  if systemctl is-active --quiet nginx && nginx -t >/dev/null 2>&1; then
    systemctl reload nginx >/dev/null 2>&1 || true
  fi
fi
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q 'Status: active'; then
  ufw delete deny 80/tcp >/dev/null 2>&1 || true
  ufw allow 80/tcp >/dev/null 2>&1 || true
elif command -v nft >/dev/null 2>&1 && nft list chain inet telemt_web acme_http >/dev/null 2>&1; then
  nft flush chain inet telemt_web acme_http
  nft add rule inet telemt_web acme_http tcp dport 80 accept
fi
HOOK
  cat >"${TDH_WEB_HOOKS_DIR}/acme-port80-close.sh" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q 'Status: active'; then
  ufw delete allow 80/tcp >/dev/null 2>&1 || true
  ufw deny 80/tcp >/dev/null 2>&1 || true
elif command -v nft >/dev/null 2>&1 && nft list chain inet telemt_web acme_http >/dev/null 2>&1; then
  nft flush chain inet telemt_web acme_http
fi
HOOK
  chmod 0755 -- "${TDH_WEB_HOOKS_DIR}/acme-port80-open.sh" "${TDH_WEB_HOOKS_DIR}/acme-port80-close.sh"
}

write_deploy_reload_hook() {
  mkdir -p -- "$(dirname -- "$TDH_WEB_DEPLOY_HOOK")"
  cat >"$TDH_WEB_DEPLOY_HOOK" <<'HOOK'
#!/usr/bin/env bash
set -euo pipefail
if systemctl is-active --quiet nginx; then
  nginx -t && systemctl reload nginx
fi
HOOK
  chmod 0755 -- "$TDH_WEB_DEPLOY_HOOK"
}

free_port80_for_acme() {
  rm -f -- "$TDH_WEB_NGINX_DEFAULT"
  local busy='' i=0
  if command -v ss >/dev/null 2>&1; then
    busy=$(ss -H -tln 'sport = :80' 2>/dev/null || true)
  fi
  if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet nginx; then
    if [[ ! -e $TDH_WEB_NGINX_ENABLED ]]; then
      info "释放默认 Nginx 对 TCP 80 端口的占用……"
      systemctl stop nginx
    elif [[ -n $busy ]]; then
      if nginx -t >/dev/null 2>&1; then
        systemctl reload nginx
      fi
    fi
  fi
  if command -v ss >/dev/null 2>&1; then
    for (( i = 0; i < 10; i++ )); do
      busy=$(ss -H -tln 'sport = :80' 2>/dev/null || true)
      if [[ -z $busy ]]; then
        return 0
      fi
      sleep 0.5
    done
    busy=$(ss -H -tlnp 'sport = :80' 2>/dev/null || true)
    if [[ -n $busy ]]; then
      warn "当前仍占用 TCP 80 端口的进程："
      printf '%s\n' "$busy" >&2
      die "TCP 80 端口仍被其他进程占用，请先停止该进程后重试。"
    fi
  fi
  return 0
}

issue_http01_cert() {
  local target_domain=$1
  write_acme_port80_hooks
  write_deploy_reload_hook
  free_port80_for_acme
  info "正在通过 HTTP-01 自动签发 ECDSA P-256 证书：${target_domain}（验证期间临时开放 TCP 80，完成后立即关闭）……"
  if ! certbot certonly \
    --standalone --preferred-challenges http \
    --pre-hook "${TDH_WEB_HOOKS_DIR}/acme-port80-open.sh" \
    --post-hook "${TDH_WEB_HOOKS_DIR}/acme-port80-close.sh" \
    --deploy-hook "$TDH_WEB_DEPLOY_HOOK" \
    --non-interactive --agree-tos --register-unsafely-without-email \
    --keep-until-expiring \
    --cert-name "${target_domain}" \
    --key-type ecdsa --elliptic-curve prime256v1 \
    -d "${target_domain}"; then
    "${TDH_WEB_HOOKS_DIR}/acme-port80-close.sh" >/dev/null 2>&1 || true
    die "HTTP-01 证书签发失败，TCP 80 已重新关闭。请检查域名解析与上方 Certbot 日志。"
  fi
  WEB_CERT_PATH="/etc/letsencrypt/live/${target_domain}/fullchain.pem"
  WEB_KEY_PATH="/etc/letsencrypt/live/${target_domain}/privkey.pem"
}

resolve_core_binary() {
  local explicit_bin=${1:-} core_url=${2:-} allow_unpinned=${3:-0}
  local candidate='' tmp_dl='' tmp_extract='' script_dir='' url='' using_default_url=0
  script_dir=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}" 2>/dev/null || printf '%s' "${BASH_SOURCE[0]}")")

  if [[ -n $explicit_bin ]]; then
    [[ -x $explicit_bin ]] || die "指定的核心不可执行：${explicit_bin}"
    candidate=$explicit_bin
  elif [[ -n $core_url ]]; then
    url=$core_url
  elif [[ -x "${script_dir}/telemt" ]]; then
    candidate="${script_dir}/telemt"
  elif [[ -x "${script_dir}/telemt-web-core" ]]; then
    candidate="${script_dir}/telemt-web-core"
  elif [[ -x "${PWD}/telemt" ]]; then
    candidate="${PWD}/telemt"
  elif [[ -x $TDH_WEB_BIN ]] && [[ $("$TDH_WEB_BIN" --version 2>/dev/null || true) == "telemt ${TDH_WEB_CORE_VERSION}" ]] && { (( allow_unpinned )) || py_web_update verify-binary --file "$TDH_WEB_BIN" --sha256 "$TDH_WEB_CORE_SHA256" >/dev/null 2>&1; }; then
    return 0
  elif [[ -n $TDH_WEB_CORE_URL ]]; then
    url=$TDH_WEB_CORE_URL
    using_default_url=1
  else
    die "未找到 Telemt ${TDH_WEB_CORE_VERSION} 核心二进制。请将 telemt 放在脚本同目录，或使用 --core-bin / --core-url 指定。"
  fi

  if [[ -n $url ]]; then
    tmp_dl=$(mktemp)
    info "正在从 HTTPS 下载 Telemt ${TDH_WEB_CORE_VERSION} 定制核心……"
    curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 \
      --connect-timeout 10 --max-time 180 --max-filesize 35000000 \
      --proto '=https' --proto-redir '=https' --tlsv1.2 \
      -o "$tmp_dl" "$url" || {
        rm -f -- "$tmp_dl"
        die "核心下载失败。"
      }
    local magic=''
    magic=$(od -An -tx1 -N2 "$tmp_dl" 2>/dev/null | tr -d ' \n' || true)
    if [[ $url == *.tar.gz || $url == *.tgz || $magic == 1f8b ]]; then
      if (( using_default_url && ! allow_unpinned )) && [[ -n $TDH_WEB_CORE_ARCHIVE_SHA256 ]]; then
        if ! py_web_update verify-binary --file "$tmp_dl" --sha256 "$TDH_WEB_CORE_ARCHIVE_SHA256" >/dev/null; then
          rm -f -- "$tmp_dl"
          die "核心压缩包 SHA-256 校验未通过。"
        fi
      fi
      tmp_extract=$(mktemp -d)
      if ! tar --no-same-owner -xzf "$tmp_dl" -C "$tmp_extract"; then
        rm -rf -- "$tmp_dl" "$tmp_extract"
        die "核心压缩包解压失败。"
      fi
      if [[ -f "${tmp_extract}/telemt" ]]; then
        candidate="${tmp_extract}/telemt"
      else
        rm -rf -- "$tmp_dl" "$tmp_extract"
        die "核心压缩包内缺少 telemt 可执行文件。"
      fi
      chmod 0755 -- "$candidate"
    else
      chmod 0755 -- "$tmp_dl"
      candidate=$tmp_dl
    fi
  fi

  if [[ -n $TDH_WEB_CORE_SHA256 && $allow_unpinned -eq 0 ]]; then
    if ! py_web_update verify-binary --file "$candidate" --sha256 "$TDH_WEB_CORE_SHA256" >/dev/null; then
      if [[ -n $tmp_dl ]]; then rm -f -- "$tmp_dl"; fi
      if [[ -n $tmp_extract ]]; then rm -rf -- "$tmp_extract"; fi
      die "核心二进制 SHA-256 校验未通过。"
    fi
  fi
  install -m 0755 -- "$candidate" "$TDH_WEB_BIN"
  CORE_BINARY_UPDATED=1
  if [[ -n $tmp_dl ]]; then rm -f -- "$tmp_dl"; fi
  if [[ -n $tmp_extract ]]; then rm -rf -- "$tmp_extract"; fi
  return 0
}

apply_sysctl_and_firewall() {
  local ram_mb=${WEB_RAM_MB:-0}
  if [[ ! $ram_mb =~ ^[0-9]+$ ]] || (( ram_mb < 256 )); then
    ram_mb=$(detect_ram_mb)
  fi
  local buf_max=16777216 netdev_backlog=16384 syn_backlog=8192
  if (( ram_mb <= 1200 )); then
    buf_max=8388608
    netdev_backlog=8192
    syn_backlog=4096
  fi

  mkdir -p -- "$(dirname -- "$TDH_WEB_MODULES_FILE")"
  cat >"$TDH_WEB_MODULES_FILE" <<'EOF'
tcp_bbr
sch_fq
EOF
  modprobe tcp_bbr >/dev/null 2>&1 || true
  modprobe sch_fq >/dev/null 2>&1 || true

  cat >"$TDH_WEB_SYSCTL_FILE" <<EOF
# Managed by Telemt WEB v3.2
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.core.rmem_max = ${buf_max}
net.core.wmem_max = ${buf_max}
net.ipv4.tcp_rmem = 4096 131072 ${buf_max}
net.ipv4.tcp_wmem = 4096 65536 ${buf_max}
net.core.somaxconn = 4096
net.core.netdev_max_backlog = ${netdev_backlog}
net.ipv4.tcp_max_syn_backlog = ${syn_backlog}
net.ipv4.tcp_window_scaling = 1
net.ipv4.tcp_timestamps = 1
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fastopen = 0
net.ipv4.tcp_notsent_lowat = 16384
net.ipv4.tcp_keepalive_time = 45
net.ipv4.tcp_keepalive_intvl = 10
net.ipv4.tcp_keepalive_probes = 4
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_ecn = 0
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_slow_start_after_idle = 0
vm.swappiness = 10
EOF
  sysctl --system >/dev/null 2>&1 || true
  if command -v tc >/dev/null 2>&1 && command -v ip >/dev/null 2>&1; then
    local default_if=''
    default_if=$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}' || true)
    if [[ -n $default_if ]]; then
      tc qdisc replace dev "$default_if" root fq >/dev/null 2>&1 || true
      if [[ -d /etc/systemd/system ]]; then
        cat >"$TDH_WEB_FQ_SERVICE" <<EOF
[Unit]
Description=Apply fq qdisc on default egress interface for Telemt WEB BBR pacing
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'dev=\$(ip -4 route show default | awk "{for(i=1;i<=NF;i++) if(\\\$i==\"dev\"){print \\\$(i+1); exit}}"); [ -n "\$dev" ] && tc qdisc replace dev "\$dev" root fq'
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
        chmod 0644 -- "$TDH_WEB_FQ_SERVICE"
        if command -v systemctl >/dev/null 2>&1; then
          systemctl daemon-reload >/dev/null 2>&1 || true
          systemctl enable telemt-web-fq.service >/dev/null 2>&1 || true
        fi
      fi
    fi
  fi
  if command -v systemctl >/dev/null 2>&1; then
    systemctl enable --now chrony >/dev/null 2>&1 || true
  fi

  local ssh_ports p ssh_rules=''
  ssh_ports=$(detect_ssh_ports)
  if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q 'Status: active'; then
    for p in $ssh_ports; do
      ufw allow "${p}/tcp" >/dev/null 2>&1 || true
    done
    ufw allow 443/tcp >/dev/null 2>&1 || true
    if (( WEB_HTTP3 )); then
      ufw allow 443/udp >/dev/null 2>&1 || true
    else
      ufw delete allow 443/udp >/dev/null 2>&1 || true
    fi
    ufw deny 80/tcp >/dev/null 2>&1 || true
    ok "已更新 UFW 防火墙（保留 SSH 端口：${ssh_ports}，开放 443/tcp$( (( WEB_HTTP3 )) && echo '+udp' )，关闭 80）。"
  elif command -v nft >/dev/null 2>&1; then
    for p in $ssh_ports; do
      ssh_rules+="        tcp dport ${p} accept"$'\n'
    done
    local quic_rule=''
    if (( WEB_HTTP3 )); then
      quic_rule=$'        udp dport 443 accept\n'
    fi
    mkdir -p -- "$(dirname -- "$TDH_WEB_NFT_FILE")"
    local tmp_nft
    tmp_nft=$(mktemp)
    cat >"$tmp_nft" <<EOF
table inet telemt_web
delete table inet telemt_web

table inet telemt_web {
    chain acme_http {
    }
    chain input {
        type filter hook input priority 0; policy drop;
        iif "lo" accept
        ct state established,related accept
        ct state invalid drop
        ip protocol icmp icmp type { echo-request, destination-unreachable, time-exceeded, parameter-problem } accept
        ip6 nexthdr icmpv6 icmpv6 type { echo-request, destination-unreachable, packet-too-big, time-exceeded, parameter-problem, nd-neighbor-solicit, nd-neighbor-advert, nd-router-solicit, nd-router-advert } accept
${ssh_rules}        tcp dport 443 accept
${quic_rule}        jump acme_http
        tcp dport 80 drop
    }
}
EOF
    if nft -c -f "$tmp_nft" >/dev/null 2>&1; then
      install -m 0644 -- "$tmp_nft" "$TDH_WEB_NFT_FILE"
      if [[ -f /etc/nftables.conf ]] && ! grep -qF "$TDH_WEB_NFT_FILE" /etc/nftables.conf; then
        printf '\ninclude "%s"\n' "$TDH_WEB_NFT_FILE" >>/etc/nftables.conf
      fi
      nft -f "$TDH_WEB_NFT_FILE"
      if [[ -f /etc/nftables.conf ]] && nft -c -f /etc/nftables.conf >/dev/null 2>&1; then
        systemctl enable --now nftables >/dev/null 2>&1 || true
      fi
      ok "已启用 nftables 防火墙（保留 SSH 端口：${ssh_ports}，开放 443/tcp$( (( WEB_HTTP3 )) && echo '+udp' )，平时关闭 80）。"
    else
      warn "nftables 规则校验未通过，未改动现有防火墙。"
    fi
    rm -f -- "$tmp_nft"
  fi
  write_acme_port80_hooks
}

install_watch_timer() {
  cat >"$TDH_WEB_WATCH_SERVICE" <<EOF
[Unit]
Description=Telemt WEB v3.2 5-minute auto-maintain & monitor
After=network-online.target nginx.service ${TDH_WEB_UNIT_NAME}

[Service]
Type=oneshot
ExecStart=${TDH_WEB_SELF} auto-maintain
TimeoutStartSec=60s
EOF
  cat >"$TDH_WEB_WATCH_TIMER" <<'EOF'
[Unit]
Description=Run Telemt WEB v3.2 auto-maintain every 5 minutes

[Timer]
OnBootSec=90s
OnUnitActiveSec=5min
AccuracySec=30s
Persistent=true

[Install]
WantedBy=timers.target
EOF
  chmod 0644 -- "$TDH_WEB_WATCH_SERVICE" "$TDH_WEB_WATCH_TIMER"
  systemctl daemon-reload
  systemctl enable --now "$TDH_WEB_WATCH_TIMER_NAME" >/dev/null 2>&1 || true
}

install_self() {
  local src='' tmp_self=''
  src=$(readlink -f -- "${BASH_SOURCE[0]:-}" 2>/dev/null || printf '%s' "${BASH_SOURCE[0]:-}")
  if [[ -f $src && $src != "$TDH_WEB_SELF" ]]; then
    install -m 0755 -- "$src" "$TDH_WEB_SELF"
  elif [[ ! -f $src ]]; then
    if [[ -n $TDH_WEB_SCRIPT_URL ]] && command -v curl >/dev/null 2>&1; then
      tmp_self=$(mktemp)
      if curl -q -fL --retry 3 --retry-max-time 60 --max-redirs 5 \
        --connect-timeout 10 --max-time 60 --max-filesize 1048576 \
        --proto '=https' --proto-redir '=https' --tlsv1.2 \
        -o "$tmp_self" "$TDH_WEB_SCRIPT_URL" \
        && py_web_update verify-script --file "$tmp_self" >/dev/null 2>&1 \
        && bash -n "$tmp_self"; then
        install -m 0755 -- "$tmp_self" "$TDH_WEB_SELF"
      elif [[ -x $TDH_WEB_SELF ]]; then
        warn "未能从远程下载新版管理脚本，保留现有 ${TDH_WEB_SELF}。"
      else
        rm -f -- "$tmp_self"
        die "无法下载或校验管理脚本：${TDH_WEB_SCRIPT_URL}"
      fi
      rm -f -- "$tmp_self"
    elif [[ -x $TDH_WEB_SELF ]]; then
      warn "管道模式无法读取脚本文件，保留现有 ${TDH_WEB_SELF}。"
    fi
  fi
  ln -sfn -- "$TDH_WEB_SELF" "$TDH_WEB_SHORTCUT"
}

wait_telemt_ready() {
  local max_secs=${1:-15} i=0
  while (( i < max_secs * 4 )); do
    if python3 -I -c "import socket; s=socket.create_connection(('127.0.0.1', ${WEB_PORT}), 0.25); s.close()" 2>/dev/null; then
      return 0
    fi
    sleep 0.25
    i=$(( i + 1 ))
  done
  return 1
}

bbr_socket_version() {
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

grub_kernel_entry() {
  python3 -I - "$1" <<'PY'
from pathlib import Path
import re, sys
release = sys.argv[1]
if not re.fullmatch(r'[a-zA-Z0-9.+_-]+', release):
    raise SystemExit(1)
cfg = Path('/boot/grub/grub.cfg').read_text(encoding='utf-8', errors='ignore')
menus = re.findall(r"'(gnulinux-advanced-[A-Za-z0-9_-]+)'", cfg)
items = re.findall(r"'(gnulinux-" + re.escape(release) + r"-advanced-[A-Za-z0-9_-]+)'", cfg)
if len(menus) != 1 or len(items) != 1:
    raise SystemExit(1)
print(menus[0] + '>' + items[0])
PY
}

prepare_bbr_kernel() (
  local release boot_entry test_entry env tmp source secure_boot downloaded=0
  release=$(uname -r)
  if [[ $(bbr_socket_version 2>/dev/null) == 3 ]]; then
    ok "新连接已使用 BBRv3（${release}）。"
    return 0
  fi
  if [[ $release != 6.12.*-amd64 || ! -s /boot/vmlinuz-$release || ! -s /boot/initrd.img-$release ||
        ! -f /boot/grub/grub.cfg || ! -x $TDH_WEB_SELF ]]; then
    die "当前内核（${release}）或引导环境不符合 XanMod LTS BBRv3 安全试启动条件。"
  fi
  if [[ -d /var/lib/dkms && -n $(ls -A /var/lib/dkms 2>/dev/null || true) ]]; then
    die "检测到 DKMS 外部驱动模块，为避免失联拒绝自动换核。"
  fi
  case $(systemd-detect-virt --vm 2>/dev/null || echo unknown) in
    kvm|qemu) ;;
    *) die "仅支持 KVM/QEMU 虚拟机安全试启动 BBRv3，当前环境保持原内核。" ;;
  esac
  if systemd-detect-virt --container --quiet 2>/dev/null; then
    die "容器环境不支持替换内核。"
  fi
  if [[ -d /sys/firmware/efi ]]; then
    secure_boot=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c
    if [[ -e $secure_boot ]]; then
      od -An -tu1 -v "$secure_boot" 2>/dev/null | awk 'NR==1 && NF==5 && $5==0 {ok=1} END {exit !(NR==1 && ok)}' || \
        die "无法确认 Secure Boot 已关闭，拒绝安装未签名 XanMod 内核。"
    fi
  fi
  if [[ $(findmnt -n -o FSTYPE -T /boot/grub 2>/dev/null || echo unknown) != ext4 ]]; then
    die "GRUB 分区非 ext4，不支持一次性 next_entry 安全试启动。"
  fi
  if ! command -v grub-reboot >/dev/null 2>&1 || ! command -v grub-editenv >/dev/null 2>&1; then
    die "缺少 grub-reboot / grub-editenv 工具。"
  fi
  local boot_kb root_kb
  boot_kb=$(df -Pk /boot 2>/dev/null | awk 'END {print $4}')
  root_kb=$(df -Pk / 2>/dev/null | awk 'END {print $4}')
  if (( boot_kb < 307200 || root_kb < 1200000 )); then
    die "磁盘空间不足（需要 /boot >= 300 MB，/ >= 1.2 GB）。"
  fi
  env=$(grub-editenv list 2>/dev/null || true)
  if grep -Eq '^(next_entry|saved_entry)=.' <<<"$env"; then
    die "已有其他 GRUB 待启动项，请先清理后再试。"
  fi
  boot_entry=$(grub_kernel_entry "$release") || die "未找到唯一的 Debian 原生内核 GRUB 项。"

  if [[ ! -e /boot/vmlinuz-$TDH_WEB_BBR_KERNEL ]]; then
    info "BBRv3  1/3  正在 HTTPS 下载 XanMod LTS 内核（约 100 MB，保留原内核回退）……"
    tmp=$(mktemp -d)
    trap 'rm -rf -- "$tmp"' EXIT
    for source in "https://downloads.sourceforge.net/project/xanmod/releases/lts/6.18.67-xanmod1/${TDH_WEB_BBR_KERNEL}" \
                  "https://deb.xanmod.org/pool/main/l/linux-upstream"; do
      if curl -q -fL --retry 2 --max-redirs 6 --connect-timeout 10 --max-time 180 --max-filesize 150000000 \
          --proto '=https' --proto-redir '=https' --tlsv1.2 "${source}/${TDH_WEB_BBR_DEB}" -o "${tmp}/${TDH_WEB_BBR_DEB}"; then
        downloaded=1
        break
      fi
    done
    (( downloaded )) || die "XanMod 内核包下载失败。"
    info "BBRv3  2/3  正在校验 SHA-256 并安装内核、生成 initramfs……"
    printf '%s  %s\n' "$TDH_WEB_BBR_SHA256" "${tmp}/${TDH_WEB_BBR_DEB}" | sha256sum -c - >/dev/null || \
      die "XanMod 内核包 SHA-256 校验未通过！"
    mkdir -p -- /etc/default/grub.d "$TDH_WEB_DIR"
    printf '%s\n' "$release" >"$TDH_WEB_BBR_STOCK_FILE"
    printf "GRUB_DEFAULT='%s'\n" "$boot_entry" >"$TDH_WEB_BBR_GUARD"
    chmod 0644 -- "$TDH_WEB_BBR_GUARD"
    if ! DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends --no-remove "${tmp}/${TDH_WEB_BBR_DEB}"; then
      if [[ ! -e /boot/vmlinuz-$TDH_WEB_BBR_KERNEL ]]; then
        rm -f -- "$TDH_WEB_BBR_GUARD" "$TDH_WEB_BBR_STOCK_FILE"
      fi
      die "XanMod 内核安装失败。"
    fi
  fi
  [[ -s /boot/vmlinuz-$TDH_WEB_BBR_KERNEL && -s /boot/initrd.img-$TDH_WEB_BBR_KERNEL ]] || die "新内核启动镜像不完整。"
  update-grub >/dev/null 2>&1 || die "update-grub 失败。"
  test_entry=$(grub_kernel_entry "$TDH_WEB_BBR_KERNEL") || die "未找到 XanMod 新内核 GRUB 项。"
  cat >"$TDH_WEB_BBR_UNIT" <<EOF
[Unit]
Description=Confirm Telemt WEB BBRv3 trial boot
ConditionKernelVersion=$TDH_WEB_BBR_KERNEL
ConditionPathExists=$TDH_WEB_BBR_GUARD
After=network-online.target nginx.service $TDH_WEB_UNIT_NAME telemt-web-fq.service
Wants=nginx.service $TDH_WEB_UNIT_NAME

[Service]
Type=oneshot
TimeoutStartSec=120
ExecStart=$TDH_WEB_SELF --confirm-bbr

[Install]
WantedBy=multi-user.target
EOF
  chmod 0644 -- "$TDH_WEB_BBR_UNIT"
  info "BBRv3  3/3  正在设置一次性 GRUB 试启动项（异常重启将自动回退原生内核）……"
  systemctl daemon-reload
  systemctl --quiet enable "$TDH_WEB_BBR_UNIT_NAME"
  grub-reboot "$test_entry"
  grub-editenv list | grep -Fxq "next_entry=$test_entry" || die "GRUB next_entry 写入校验失败。"
  ok "已安排下次开机试启动 BBRv3（${TDH_WEB_BBR_KERNEL}）；自检通过后自动固化，否则重启回退 ${release}。"
)

confirm_bbr_kernel() {
  require_root
  load_state || return 1
  [[ $(uname -r) == "$TDH_WEB_BBR_KERNEL" ]] || return 1
  [[ -f $TDH_WEB_BBR_GUARD && -f $TDH_WEB_BBR_STOCK_FILE ]] || return 1
  local release entry
  read -r release <"$TDH_WEB_BBR_STOCK_FILE"
  entry=$(grub_kernel_entry "$release") || return 1
  [[ $(cat "$TDH_WEB_BBR_GUARD") == "GRUB_DEFAULT='$entry'" ]] || return 1
  [[ $(bbr_socket_version 2>/dev/null) == 3 ]] || return 1
  local iface=''
  iface=$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}' || true)
  if [[ -n $iface ]]; then
    tc qdisc replace dev "$iface" root fq >/dev/null 2>&1 || true
  fi
  systemctl is-active --quiet nginx "$TDH_WEB_UNIT_NAME" || return 1
  wait_telemt_ready 20 || return 1
  mv -fT -- "$TDH_WEB_BBR_GUARD" "${TDH_WEB_BBR_GUARD}.confirming"
  if ! update-grub >/dev/null 2>&1 || ! awk -v kernel="/vmlinuz-$TDH_WEB_BBR_KERNEL" '
      $1 == "linux" {found = index($2, kernel) > 0; exit}
      END {exit !found}' /boot/grub/grub.cfg; then
    mv -fT -- "${TDH_WEB_BBR_GUARD}.confirming" "$TDH_WEB_BBR_GUARD"
    update-grub >/dev/null 2>&1 || true
    return 1
  fi
  rm -f -- "${TDH_WEB_BBR_GUARD}.confirming"
  systemctl disable "$TDH_WEB_BBR_UNIT_NAME" >/dev/null 2>&1 || true
  rm -f -- "$TDH_WEB_BBR_UNIT"
  systemctl daemon-reload
  ok "BBRv3（${TDH_WEB_BBR_KERNEL}）试启动自检通过，已固化为默认内核。"
}

boot_stock_once() {
  require_root
  [[ -f $TDH_WEB_BBR_STOCK_FILE ]] || die "未找到原生内核记录文件：${TDH_WEB_BBR_STOCK_FILE}"
  local release entry
  read -r release <"$TDH_WEB_BBR_STOCK_FILE"
  [[ $release == 6.12.*-amd64 && -s /boot/vmlinuz-$release && -s /boot/initrd.img-$release ]] || die "原生内核镜像已变更。"
  entry=$(grub_kernel_entry "$release") || die "未找到唯一的原生内核 GRUB 项。"
  grub-reboot "$entry"
  ok "下次开机将启动原生 Debian 内核 ${release} 一次。"
}

reload_telemt_graceful() {
  if systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
    if py_telemt_api --port "$WEB_API_PORT" --token-file "$TDH_WEB_API_TOKEN" reload --mode drain >/dev/null 2>&1; then
      ok "Telemt 配置已零中断热重载。"
    else
      warn "热重载接口未响应，改为重启 ${TDH_WEB_UNIT_NAME}。"
      systemctl restart "$TDH_WEB_UNIT_NAME"
    fi
  else
    systemctl enable --now "$TDH_WEB_UNIT_NAME"
  fi
}

# ---------------------------------------------------------------------------
# Core Operations
# ---------------------------------------------------------------------------
cmd_install() {
  require_root
  check_debian13
  local core_bin='' core_url='' root_domain='' domain_arg='' subdomain=''
  local cert_mode='' cert_file='' key_file=''
  local decoy_mode='generated' decoy_archetype='auto' decoy_arch_explicit=0 decoy_path='' decoy_mirror='' site_title='' use_me=1
  local public_ip_arg='' cf_token_file='' allow_unpinned=0 assume_yes=0 skip_dns_check=0 force_reinstall=0

  while (( $# )); do
    case $1 in
      --core-bin)            core_bin=${2:?}; shift 2 ;;
      --core-url)            core_url=${2:?}; shift 2 ;;
      --domain)              domain_arg=${2:?}; shift 2 ;;
      --root-domain)         root_domain=${2:?}; shift 2 ;;
      --subdomain)           subdomain=${2:?}; shift 2 ;;
      --cert-mode)           cert_mode=${2:?}; shift 2 ;;
      --cert-file)           cert_file=${2:?}; shift 2 ;;
      --key-file)            key_file=${2:?}; shift 2 ;;
      --public-ip)           public_ip_arg=${2:?}; shift 2 ;;
      --cf-token-file)       cf_token_file=${2:?}; shift 2 ;;
      --decoy-mode)          decoy_mode=${2:?}; shift 2 ;;
      --decoy-mirror)        decoy_mirror=${2:?}; decoy_mode='mirror'; shift 2 ;;
      --decoy-archetype)
        decoy_archetype=$(resolve_decoy_archetype "${2:?}") || die "未知伪装页面类型：${2}（可选 1-5 或 journal/studio/atelier/archive/auto）"
        decoy_arch_explicit=1
        shift 2 ;;
      --decoy-path)          decoy_path=${2:?}; shift 2 ;;
      --site-title)          site_title=${2:?}; shift 2 ;;
      --direct-dc)           use_me=0; shift ;;
      --base-path)           WEB_BASE_PATH=${2:?}; shift 2 ;;
      --allow-unpinned-core) allow_unpinned=1; shift ;;
      --skip-dns-check)      skip_dns_check=1; shift ;;
      --force-reinstall)     force_reinstall=1; shift ;;
      --yes|-y)              assume_yes=1; shift ;;
      *) die "未知安装参数：$1" ;;
    esac
  done

  if [[ -f $TDH_WEB_STATE ]] && (( ! force_reinstall )) && grep -q '^WEB_PHASE=ready$' "$TDH_WEB_STATE" 2>/dev/null; then
    info "检测到已部署的 Telemt WEB 实例，自动执行无损升级（保留全部域名、用户密钥与代理链接）……"
    local -a upg_args=()
    if [[ -n $core_bin ]]; then upg_args+=(--core-bin "$core_bin"); fi
    if [[ -n $core_url ]]; then upg_args+=(--core-url "$core_url"); fi
    if (( allow_unpinned )); then upg_args+=(--allow-unpinned-core); fi
    cmd_upgrade "${upg_args[@]}"
    return $?
  fi

  if [[ -z $cert_mode ]]; then
    if [[ -n $cert_file && -n $key_file ]]; then
      cert_mode='manual'
    elif [[ -n $cf_token_file || ( -n $root_domain && -z $domain_arg ) ]]; then
      cert_mode='cf-wildcard'
    elif (( assume_yes )); then
      cert_mode='http01'
    else
      printf '\n选择证书签发方式：\n'
      printf '  1. 自动签发证书（推荐，零 Cloudflare API Token；仅验证/续期时临时放行 80 端口 ~10 秒）\n'
      printf '  2. Cloudflare DNS-01 通配符证书（进阶，需 Scoped API Token，子域名不进 CT 日志）\n'
      local cm_pick=''
      while true; do
        cm_pick=$(prompt_line "请选择 [1-2]" "1")
        if [[ $cm_pick == 1 ]]; then
          cert_mode='http01'
          break
        elif [[ $cm_pick == 2 ]]; then
          cert_mode='cf-wildcard'
          break
        fi
        warn "无效选项，请输入 1 或 2。"
      done
    fi
  fi
  case $cert_mode in http01|cf-wildcard|manual) ;; *) die "未知证书模式：${cert_mode}" ;; esac
  WEB_CERT_MODE=$cert_mode

  local -a pkgs=(curl ca-certificates nginx libnginx-mod-http-brotli-filter certbot openssl python3 chrony nftables)
  if [[ $WEB_CERT_MODE == cf-wildcard ]]; then
    pkgs+=(python3-certbot-dns-cloudflare)
  fi
  info "安装 Debian 13 基础依赖……"
  DEBIAN_FRONTEND=noninteractive apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${pkgs[@]}"

  WEB_RAM_MB=$(detect_ram_mb)
  if [[ -n $public_ip_arg ]]; then
    WEB_PUBLIC_IP=$public_ip_arg
  elif (( assume_yes )); then
    WEB_PUBLIC_IP=$(detect_public_ipv4)
  else
    WEB_PUBLIC_IP=$(prompt_line "本机公网 IPv4" "$(detect_public_ipv4)")
  fi
  [[ -n $WEB_PUBLIC_IP ]] || die "公网 IPv4 不能为空。"
  python3 -I -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$WEB_PUBLIC_IP" 2>/dev/null || \
    die "公网 IPv4 格式无效：${WEB_PUBLIC_IP}"

  mkdir -p -- "$TDH_WEB_DIR" "$TDH_WEB_QUALITY_DIR" "$TDH_WEB_BACKUP_DIR" "$TDH_WEB_MONITOR_DIR" "$TDH_WEB_HOOKS_DIR"
  chmod 0700 -- "$TDH_WEB_QUALITY_DIR" "$TDH_WEB_BACKUP_DIR" "$TDH_WEB_MONITOR_DIR" "$TDH_WEB_HOOKS_DIR"
  if getent group telemt >/dev/null 2>&1; then
    chown root:telemt "$TDH_WEB_DIR"
    chmod 0750 "$TDH_WEB_DIR"
  else
    chmod 0700 "$TDH_WEB_DIR"
  fi

  if [[ $WEB_CERT_MODE == cf-wildcard ]]; then
    if [[ -z $root_domain ]]; then
      root_domain=$(prompt_line "Cloudflare 托管主域名（例如 example.com）")
    fi
    WEB_ROOT_DOMAIN=$(normalize_domain_input "$root_domain")
    [[ -n $WEB_ROOT_DOMAIN ]] || die "主域名不能为空。"

    if [[ -n $cf_token_file ]]; then
      [[ -f $cf_token_file ]] || die "Cloudflare Token 文件不存在：${cf_token_file}"
      install -m 0600 -- "$cf_token_file" "$TDH_WEB_CF_TOKEN"
    else
      local cf_token
      cf_token=$(prompt_secret "请粘贴 Cloudflare Scoped API Token（限定该域名 Zone:DNS:Edit，输入隐藏）")
      [[ -n $cf_token ]] || die "Cloudflare Token 不能为空。"
      printf '%s\n' "$cf_token" | write_private_file "$TDH_WEB_CF_TOKEN" 0600
    fi

    info "校验 Cloudflare Zone 权限……"
    local zone_json
    zone_json=$(py_cf_acme verify-zone --token-file "$TDH_WEB_CF_TOKEN" --root "$WEB_ROOT_DOMAIN")
    WEB_ZONE_ID=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["zone_id"])' <<<"$zone_json")
    ok "已验证 Cloudflare 区域：${WEB_ROOT_DOMAIN}"

    if [[ -z $subdomain ]]; then
      local suggested
      suggested=$(py_cf_acme gen-subdomain --root "$WEB_ROOT_DOMAIN")
      if (( assume_yes )); then
        subdomain=$suggested
      else
        subdomain=$(prompt_line "代理子域名（单级，不进 CT 日志）" "$suggested")
      fi
    fi
    WEB_DOMAIN=$(normalize_domain_input "$subdomain")
    [[ -n $WEB_DOMAIN ]] || die "代理子域名不能为空。"
    py_cf_acme check-wildcard --fqdn "$WEB_DOMAIN" --root "$WEB_ROOT_DOMAIN" >/dev/null || \
      die "子域名 ${WEB_DOMAIN} 必须是 *.${WEB_ROOT_DOMAIN} 的单级子域名。"

    info "写入灰云（DNS-Only）A 记录：${WEB_DOMAIN} -> ${WEB_PUBLIC_IP}"
    py_cf_acme upsert-dns --token-file "$TDH_WEB_CF_TOKEN" --zone-id "$WEB_ZONE_ID" \
      --fqdn "$WEB_DOMAIN" --ipv4 "$WEB_PUBLIC_IP" --ttl 300 >/dev/null
    ok "Cloudflare 灰云解析已就绪。"

    if [[ $decoy_mode == generated ]] && (( ! decoy_arch_explicit && ! assume_yes )); then
      decoy_archetype=$(prompt_decoy_archetype)
      decoy_arch_explicit=1
    fi

    ensure_low_ram_swap
    apply_sysctl_and_firewall

    info "申请通配符证书 *.${WEB_ROOT_DOMAIN}（DNS-01，公网 TCP 80 全程保持关闭）……"
    py_cf_acme write-cf-ini --token-file "$TDH_WEB_CF_TOKEN" --out "$TDH_WEB_CF_INI"
    certbot certonly \
      --dns-cloudflare \
      --dns-cloudflare-credentials "$TDH_WEB_CF_INI" \
      --dns-cloudflare-propagation-seconds 30 \
      --non-interactive --agree-tos --register-unsafely-without-email \
      --keep-until-expiring \
      --cert-name "${WEB_ROOT_DOMAIN}" \
      --key-type ecdsa --elliptic-curve prime256v1 \
      -d "*.${WEB_ROOT_DOMAIN}"
    WEB_CERT_PATH="/etc/letsencrypt/live/${WEB_ROOT_DOMAIN}/fullchain.pem"
    WEB_KEY_PATH="/etc/letsencrypt/live/${WEB_ROOT_DOMAIN}/privkey.pem"
    write_deploy_reload_hook
    ok "通配符证书已签发并配置无中断续期钩子。"
  elif [[ $WEB_CERT_MODE == http01 ]]; then
    if [[ -z $domain_arg ]]; then
      domain_arg=$(prompt_line "代理域名（请先将其灰云 A 记录指向 ${WEB_PUBLIC_IP}，例如 notes.example.com）")
    fi
    WEB_DOMAIN=$(normalize_domain_input "$domain_arg")
    [[ -n $WEB_DOMAIN ]] || die "代理域名不能为空。"
    if [[ -n $root_domain ]]; then
      WEB_ROOT_DOMAIN=$(normalize_domain_input "$root_domain")
    else
      WEB_ROOT_DOMAIN=$WEB_DOMAIN
    fi

    if (( skip_dns_check == 0 )); then
      info "正在执行灰云 DNS 预检……"
      py_cf_acme check-dns --fqdn "$WEB_DOMAIN" --ipv4 "$WEB_PUBLIC_IP" || \
        die "DNS 预检未通过，请按上方提示修改后重试。"
      ok "灰云 DNS 预检通过。"
    fi

    if [[ $decoy_mode == generated ]] && (( ! decoy_arch_explicit && ! assume_yes )); then
      decoy_archetype=$(prompt_decoy_archetype)
      decoy_arch_explicit=1
    fi

    ensure_low_ram_swap
    apply_sysctl_and_firewall
    issue_http01_cert "$WEB_DOMAIN"
    ok "ECDSA P-256 证书已签发，TCP 80 已立即关闭并配置自动无中断续期。"
  else
    [[ -n $domain_arg ]] || die "manual 模式必须提供 --domain"
    [[ -f $cert_file && -f $key_file ]] || die "manual 模式必须提供有效的 --cert-file 和 --key-file"
    WEB_DOMAIN=$(normalize_domain_input "$domain_arg")
    [[ -n $WEB_DOMAIN ]] || die "manual 模式代理域名不能为空。"
    if [[ -n $root_domain ]]; then
      WEB_ROOT_DOMAIN=$(normalize_domain_input "$root_domain")
    else
      WEB_ROOT_DOMAIN=$WEB_DOMAIN
    fi
    install -m 0644 -- "$cert_file" "${TDH_WEB_DIR}/manual-fullchain.pem"
    install -m 0600 -- "$key_file" "${TDH_WEB_DIR}/manual-privkey.pem"
    WEB_CERT_PATH="${TDH_WEB_DIR}/manual-fullchain.pem"
    WEB_KEY_PATH="${TDH_WEB_DIR}/manual-privkey.pem"
    if [[ $decoy_mode == generated ]] && (( ! decoy_arch_explicit && ! assume_yes )); then
      decoy_archetype=$(prompt_decoy_archetype)
      decoy_arch_explicit=1
    fi
    ensure_low_ram_swap
    apply_sysctl_and_firewall
    ok "已导入手动证书。"
  fi

  WEB_DECOY_MODE=$decoy_mode
  WEB_DECOY_ARCHETYPE=$decoy_archetype
  if [[ $WEB_DECOY_MODE == static ]]; then
    WEB_DECOY_PATH=${decoy_path:-$(prompt_line "请输入自有静态站点目录绝对路径")}
    py_nginx_web audit-decoy --webroot "$WEB_DECOY_PATH" || die "伪装站审计未通过，请修复后重试。"
  elif [[ $WEB_DECOY_MODE == generated ]]; then
    WEB_DECOY_PATH=$TDH_WEB_DECOY_DIR
    local decoy_res
    decoy_res=$(py_nginx_web init-decoy --webroot "$WEB_DECOY_PATH" --title "$site_title" --archetype "$WEB_DECOY_ARCHETYPE" --clean)
    WEB_DECOY_ARCHETYPE=$(python3 -I -c 'import json,sys; print(json.load(sys.stdin)["archetype"])' <<<"$decoy_res")
    py_nginx_web audit-decoy --webroot "$WEB_DECOY_PATH" >/dev/null
    ok "已生成独立静态伪装站（风格：$(decoy_archetype_label "$WEB_DECOY_ARCHETYPE")，无公用模板特征）。"
  elif [[ $WEB_DECOY_MODE == mirror ]]; then
    WEB_DECOY_MIRROR_URL=${decoy_mirror:-$(prompt_line "请输入镜像伪装源 URL（仅限 https:// 公开站点）")}
    WEB_DECOY_PATH=''
    ok "已配置本地缓存去 Cookie 镜像伪装源。"
  else
    WEB_DECOY_PATH=''
  fi

  id -u telemt >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin telemt
  mkdir -p -- "$TDH_WEB_WORK_DIR"
  chmod 0750 -- "$TDH_WEB_WORK_DIR"
  chown telemt:telemt "$TDH_WEB_WORK_DIR"

  resolve_core_binary "$core_bin" "$core_url" "$allow_unpinned"

  WEB_USE_ME=$use_me
  WEB_CARRIER='https'
  [[ -f $TDH_WEB_API_TOKEN ]] || rand_hex 32 | write_private_file "$TDH_WEB_API_TOKEN" 0600
  if [[ ! -f $TDH_WEB_USERS ]]; then
    py_web_users --store "$TDH_WEB_USERS" add --name default --mode dd >/dev/null
  else
    py_web_users --store "$TDH_WEB_USERS" upgrade-quotas >/dev/null || true
  fi

  WEB_PHASE='ready'
  save_state
  write_core_env_file
  render_telemt_config_from_store
  write_systemd_unit
  setup_tls_ticket_rotation
  render_and_apply_nginx
  systemctl enable "$TDH_WEB_UNIT_NAME" >/dev/null 2>&1 || true
  if (( CORE_BINARY_UPDATED )) && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
    info "检测到核心版本已更新，重启 ${TDH_WEB_UNIT_NAME} 切换至新核心……"
    systemctl restart "$TDH_WEB_UNIT_NAME"
  else
    reload_telemt_graceful
  fi
  install_self
  install_watch_timer

  ok "Telemt WEB v${TDH_WEB_VERSION} 安装完成！公网 TCP 80 已保持关闭。输入 a 查看运行状态与代理链接；后台每 5 分钟自动巡检自愈。"
  info "等待 Telemt WEB 核心就绪（最长 20 秒）……"
  local _wait_i=0
  while (( _wait_i < 20 )); do
    if python3 -I -c "import socket,sys; s=socket.create_connection(('127.0.0.1', ${WEB_PORT}), 0.5); s.close()" 2>/dev/null; then
      break
    fi
    sleep 1
    _wait_i=$(( _wait_i + 1 ))
  done
  if [[ $WEB_CERT_MODE == manual ]]; then
    cmd_check --cafile "$WEB_CERT_PATH" || warn "部分体检项存在提醒，请按上方提示检查。"
  else
    cmd_check || warn "部分体检项存在提醒，请按上方提示检查。"
  fi
  cmd_links default
}

cmd_links() {
  load_state || die "尚未初始化。"
  local user=''
  while (( $# )); do
    case $1 in
      --qr) shift ;;
      *) user=$1; shift ;;
    esac
  done
  local -a args=(--store "$TDH_WEB_USERS" links --host "$WEB_DOMAIN" --base-path "$WEB_BASE_PATH")
  if [[ -n $user ]]; then args+=(--name "$user"); fi
  py_web_users "${args[@]}"
}

cmd_user() {
  load_state || die "尚未初始化。"
  local action=${1:-list}
  shift || true
  case $action in
    list)
      py_web_users --store "$TDH_WEB_USERS" list ;;
    add)
      local uname=${1:?用法：a user add <用户名> [--expires YYYY-MM-DD]}
      shift
      py_web_users --store "$TDH_WEB_USERS" add --name "$uname" "$@"
      render_telemt_config_from_store
      reload_telemt_graceful
      cmd_links "$uname" ;;
    disable)
      local uname=${1:?用法：a user disable <用户名>}
      py_web_users --store "$TDH_WEB_USERS" disable --name "$uname"
      py_telemt_api --port "$WEB_API_PORT" --token-file "$TDH_WEB_API_TOKEN" disable-user --user "$uname" >/dev/null 2>&1 || true
      render_telemt_config_from_store
      reload_telemt_graceful ;;
    enable)
      local uname=${1:?用法：a user enable <用户名>}
      py_web_users --store "$TDH_WEB_USERS" enable --name "$uname"
      render_telemt_config_from_store
      reload_telemt_graceful ;;
    rotate)
      local uname=${1:?用法：a user rotate <用户名>}
      py_web_users --store "$TDH_WEB_USERS" rotate --name "$uname"
      render_telemt_config_from_store
      reload_telemt_graceful
      cmd_links "$uname" ;;
    revoke)
      local uname=${1:?用法：a user revoke <用户名>}
      py_telemt_api --port "$WEB_API_PORT" --token-file "$TDH_WEB_API_TOKEN" disable-user --user "$uname" >/dev/null 2>&1 || true
      py_web_users --store "$TDH_WEB_USERS" revoke --name "$uname"
      render_telemt_config_from_store
      reload_telemt_graceful ;;
    gc-expired)
      local res
      res=$(py_web_users --store "$TDH_WEB_USERS" gc-expired)
      printf '%s\n' "$res"
      render_telemt_config_from_store
      reload_telemt_graceful ;;
    *)
      die "用法：a user [list|add|disable|enable|rotate|revoke|gc-expired]" ;;
  esac
}

cmd_rotate_domain() {
  require_root
  load_state || die "尚未初始化。"
  local new_sub=${1:-}
  local old_domain=$WEB_DOMAIN
  if [[ $WEB_CERT_MODE == cf-wildcard ]]; then
    if [[ -z $new_sub ]]; then
      new_sub=$(py_cf_acme gen-subdomain --root "$WEB_ROOT_DOMAIN")
    fi
    py_cf_acme plan-rotate --old "$WEB_DOMAIN" --new "$new_sub" --root "$WEB_ROOT_DOMAIN" --ipv4 "$WEB_PUBLIC_IP" >/dev/null
    info "正在执行 60 秒免重签换域逃生：${WEB_DOMAIN} -> ${new_sub}"
    py_cf_acme upsert-dns --token-file "$TDH_WEB_CF_TOKEN" --zone-id "$WEB_ZONE_ID" \
      --fqdn "$new_sub" --ipv4 "$WEB_PUBLIC_IP" --ttl 60 >/dev/null
    WEB_DOMAIN=$new_sub
    save_state
    render_and_apply_nginx
    render_telemt_config_from_store
    reload_telemt_graceful
    ok "已完成无中断换域：${old_domain} -> ${WEB_DOMAIN}（零新证书签发、零新 CT 日志）。"
  else
    if [[ -z $new_sub ]]; then
      new_sub=$(prompt_line "请输入新的代理域名（请先将灰云 A 记录指向 ${WEB_PUBLIC_IP}）")
    fi
    new_sub=$(normalize_domain_input "$new_sub")
    [[ -n $new_sub && $new_sub != "$old_domain" ]] || die "新域名无效或与当前域名相同。"
    py_cf_acme check-dns --fqdn "$new_sub" --ipv4 "$WEB_PUBLIC_IP" || \
      die "新域名灰云 DNS 预检未通过。"
    issue_http01_cert "$new_sub"
    WEB_DOMAIN=$new_sub
    WEB_ROOT_DOMAIN=$new_sub
    save_state
    render_and_apply_nginx
    render_telemt_config_from_store
    reload_telemt_graceful
    ok "已完成零 Token 无中断换域：${old_domain} -> ${WEB_DOMAIN}（TCP 80 已重新关闭）。"
  fi
  cmd_links
}

cmd_check() {
  load_state || die "尚未初始化。"
  local cafile='' failed=0
  while (( $# )); do
    case $1 in
      --cafile) cafile=${2:?}; shift 2 ;;
      *) die "未知 check 参数：$1" ;;
    esac
  done
  local -a ca_args=()
  if [[ -n $cafile ]]; then ca_args=(--cafile "$cafile"); fi
  info "运行 9 向量 Anti-Oracle、零 Cookie 毒化、TLS 复用与日志零泄密审计……"
  py_web_audit --host 127.0.0.1 --port 443 --domain "$WEB_DOMAIN" \
    --base-path "$WEB_BASE_PATH" "${ca_args[@]}" --check-port80 \
    --log-path /var/log/nginx/access.log --log-path /var/log/nginx/telemt-web.error.log \
    --canary "$(cat "$TDH_WEB_API_TOKEN" 2>/dev/null || true)" || failed=1

  local first_user
  first_user=$(py_web_users --store "$TDH_WEB_USERS" export-config-users | python3 -I -c 'import json,sys; u=json.load(sys.stdin); print(json.dumps({"secret":u[0]["secret"],"mode":u[0]["secret_mode"]}) if u else "")')
  if [[ -n $first_user ]]; then
    local mode probe_json
    mode=$(python3 -I -c 'import json,sys; print(json.load(sys.stdin)["mode"])' <<<"$first_user")
    info "运行全载体真实端到端业务探针（https + websocket -> DC1/DC2/DC5）……"
    probe_json=$(printf '%s' "$first_user" | py_web_probe --host 127.0.0.1 --port 443 \
      --domain "$WEB_DOMAIN" --base-path "$WEB_BASE_PATH" --mode "$mode" "${ca_args[@]}" --json || true)
    if [[ -n $probe_json ]]; then
      printf '%s' "$probe_json" | py_web_quality --dir "$TDH_WEB_QUALITY_DIR" record-probe >/dev/null || true
      python3 -I /dev/fd/3 3<<'PY' <<<"$probe_json" || failed=1
import json, sys
r = json.load(sys.stdin)
print(f"WEB 业务探针：{r['passed']}/{r['total']}")
for x in r['results']:
    tag = '通过' if x['stage'] == 'ok' else f"失败({x['stage']})"
    print(f"  [{tag}] {x['carrier']} DC{x['dc']} ({x['ms']} ms)")
sys.exit(0 if r['ok'] else 1)
PY
    else
      failed=1
    fi
  else
    warn "没有启用用户，跳过业务探针。"
  fi
  return "$failed"
}

cmd_quality() {
  local action=${1:-summary}
  case $action in
    summary|show)
      py_web_quality --dir "$TDH_WEB_QUALITY_DIR" summary ;;
    leaks)
      load_state || die "尚未初始化。"
      py_telemt_api --port "$WEB_API_PORT" --token-file "$TDH_WEB_API_TOKEN" check-leaks --threshold "$WEB_LEAK_THRESHOLD" ;;
    *)
      die "用法：a quality [summary|leaks]" ;;
  esac
}

cmd_diag_waterfall() {
  load_state || die "尚未初始化。"
  local cafile='' json_out=0 dcs='1,2,4,5' carriers='websocket,https'
  while (( $# )); do
    case $1 in
      --cafile)   cafile=${2:?}; shift 2 ;;
      --dcs)      dcs=${2:?}; shift 2 ;;
      --carriers) carriers=${2:?}; shift 2 ;;
      --json)     json_out=1; shift ;;
      *) die "未知 diag-waterfall 参数：$1" ;;
    esac
  done
  local -a extra=()
  if [[ -n $cafile ]]; then extra+=(--cafile "$cafile"); fi
  if (( json_out )); then extra+=(--json); fi
  local first_user
  first_user=$(py_web_users --store "$TDH_WEB_USERS" export-config-users | python3 -I -c 'import json,sys; u=json.load(sys.stdin); print(json.dumps({"secret":u[0]["secret"],"mode":u[0]["secret_mode"]}) if u else "")')
  [[ -n $first_user ]] || die "没有启用用户，无法执行瀑布诊断。"
  local mode
  mode=$(python3 -I -c 'import json,sys; print(json.load(sys.stdin)["mode"])' <<<"$first_user")
  printf '%s' "$first_user" | py_web_probe --host 127.0.0.1 --port 443 \
    --domain "$WEB_DOMAIN" --base-path "$WEB_BASE_PATH" --mode "$mode" \
    --dcs "$dcs" --carriers "$carriers" "${extra[@]}" --waterfall
}

_snapshot_dir_for_upgrade() {
  printf '%s' "${TDH_WEB_BACKUP_DIR}/last-upgrade-state"
}

_rollback_last_upgrade() {
  local snap
  snap=$(_snapshot_dir_for_upgrade)
  if [[ ! -d $snap ]]; then
    warn "未找到可回滚的升级快照目录：${snap}"
    return 1
  fi
  warn "正在执行原子回滚至升级前状态……"
  local f
  for f in state.env users.json telemt.toml api.token core.env; do
    if [[ -f "${snap}/${f}" ]]; then
      install -m 0600 -- "${snap}/${f}" "${TDH_WEB_DIR}/${f}"
    fi
  done
  if getent group telemt >/dev/null 2>&1 && [[ -f $TDH_WEB_CONFIG ]]; then
    chown root:telemt "$TDH_WEB_CONFIG" 2>/dev/null || true
    chmod 0640 -- "$TDH_WEB_CONFIG" 2>/dev/null || true
  fi
  if [[ -f "${snap}/telemt-web.conf" ]]; then
    install -m 0644 -- "${snap}/telemt-web.conf" "$TDH_WEB_NGINX_SITE"
    ln -sfn -- "$TDH_WEB_NGINX_SITE" "$TDH_WEB_NGINX_ENABLED"
  fi
  if [[ -f "${snap}/00-telemt-web-map.conf" ]]; then
    install -m 0644 -- "${snap}/00-telemt-web-map.conf" "$TDH_WEB_NGINX_MAP"
  fi
  if [[ -f "${snap}/90-telemt-web.conf" ]]; then
    install -m 0644 -- "${snap}/90-telemt-web.conf" "$TDH_WEB_SYSCTL_FILE"
    sysctl --system >/dev/null 2>&1 || true
  fi
  if [[ -f "${snap}/telemt-web-core" ]]; then
    install -m 0755 -- "${snap}/telemt-web-core" "$TDH_WEB_BIN"
  fi
  if command -v nginx >/dev/null 2>&1 && nginx -t >/dev/null 2>&1 && command -v systemctl >/dev/null 2>&1; then
    systemctl reload nginx >/dev/null 2>&1 || true
  fi
  if command -v systemctl >/dev/null 2>&1 && systemctl is-enabled --quiet "$TDH_WEB_UNIT_NAME" 2>/dev/null; then
    systemctl restart "$TDH_WEB_UNIT_NAME" >/dev/null 2>&1 || true
  fi
  load_state || true
  ok "已回滚至升级前快照（原有域名、用户密钥、证书与代理链接已完整恢复）。"
  return 0
}

cmd_upgrade() {
  require_root
  load_state || die "未检测到已安装实例（${TDH_WEB_STATE}），请先执行 install。"
  local core_bin='' core_url='' allow_unpinned=0 skip_check=0 keep_core=0
  while (( $# )); do
    case $1 in
      --core-bin)            core_bin=${2:?}; shift 2 ;;
      --core-url)            core_url=${2:?}; shift 2 ;;
      --allow-unpinned-core) allow_unpinned=1; shift ;;
      --skip-check)          skip_check=1; shift ;;
      --keep-core)           keep_core=1; shift ;;
      *) die "未知 upgrade 参数：$1" ;;
    esac
  done

  # 1. Capture exact pre-upgrade proxy links for byte-for-byte parity verification
  local before_links after_links
  before_links=$(mktemp)
  after_links=$(mktemp)
  cmd_links >"$before_links" 2>/dev/null || true

  # 2. Full atomic snapshot before touching anything live
  local stamp archive snap
  stamp=$(date -u +%Y%m%dT%H%M%SZ)
  mkdir -p -- "$TDH_WEB_BACKUP_DIR"
  chmod 0700 -- "$TDH_WEB_BACKUP_DIR"
  archive="${TDH_WEB_BACKUP_DIR}/upgrade-${stamp}.tar.gz"
  umask 077
  local -a bk_items=()
  local item
  for item in state.env users.json telemt.toml api.token core.env; do
    if [[ -f "${TDH_WEB_DIR}/${item}" ]]; then bk_items+=("$item"); fi
  done
  if (( ${#bk_items[@]} > 0 )); then
    tar -czf "$archive" -C "$TDH_WEB_DIR" "${bk_items[@]}" 2>/dev/null
    chmod 0600 -- "$archive"
  fi

  snap=$(_snapshot_dir_for_upgrade)
  rm -rf -- "$snap"
  mkdir -p -- "$snap"
  chmod 0700 -- "$snap"
  for item in state.env users.json telemt.toml api.token core.env; do
    if [[ -f "${TDH_WEB_DIR}/${item}" ]]; then cp -a -- "${TDH_WEB_DIR}/${item}" "${snap}/${item}"; fi
  done
  if [[ -f $TDH_WEB_NGINX_SITE ]]; then cp -a -- "$TDH_WEB_NGINX_SITE" "${snap}/telemt-web.conf"; fi
  if [[ -f $TDH_WEB_NGINX_MAP ]]; then cp -a -- "$TDH_WEB_NGINX_MAP" "${snap}/00-telemt-web-map.conf"; fi
  if [[ -f $TDH_WEB_SYSCTL_FILE ]]; then cp -a -- "$TDH_WEB_SYSCTL_FILE" "${snap}/90-telemt-web.conf"; fi
  if [[ -x $TDH_WEB_BIN ]]; then cp -a -- "$TDH_WEB_BIN" "${snap}/telemt-web-core"; fi
  info "已创建升级前原子快照：${archive}"

  # 3. Preserve ALL existing user data/domain/cert/decoy/base_path; only fill missing v3.2 defaults
  CORE_BINARY_UPDATED=0
  WEB_PQ_TLS=${WEB_PQ_TLS:-0}
  WEB_PADDING=${WEB_PADDING:-1}
  WEB_WINDOW_COALESCE=${WEB_WINDOW_COALESCE:-262144}
  WEB_DOWNLINK_COALESCE_MS=${WEB_DOWNLINK_COALESCE_MS:-3}
  WEB_CARRIER=${WEB_CARRIER:-https}
  if [[ -f $TDH_WEB_USERS ]]; then
    py_web_users --store "$TDH_WEB_USERS" upgrade-quotas >/dev/null || true
  fi

  # 4. Stage & verify new core binary automatically whenever installed core != target
  local need_core=0 cur_ver='' pre_core_sha='' post_core_sha=''
  if [[ -n $core_bin || -n $core_url ]]; then
    need_core=1
  elif (( ! keep_core )); then
    if [[ ! -x $TDH_WEB_BIN ]]; then
      need_core=1
    else
      cur_ver=$("$TDH_WEB_BIN" --version 2>/dev/null || true)
      if [[ $cur_ver != "telemt ${TDH_WEB_CORE_VERSION}" ]]; then
        need_core=1
      elif [[ -n $TDH_WEB_CORE_SHA256 ]] && ! py_web_update verify-binary --file "$TDH_WEB_BIN" --sha256 "$TDH_WEB_CORE_SHA256" >/dev/null 2>&1; then
        need_core=1
      fi
    fi
  fi
  if (( need_core )); then
    if [[ -f $TDH_WEB_BIN ]]; then
      pre_core_sha=$(sha256sum "$TDH_WEB_BIN" 2>/dev/null | awk '{print $1}' || true)
    fi
    if ! (resolve_core_binary "$core_bin" "$core_url" "$allow_unpinned"); then
      rm -f -- "$before_links" "$after_links"
      _rollback_last_upgrade || true
      die "核心二进制校验或更新失败，已自动回滚。"
    fi
    if [[ -f $TDH_WEB_BIN ]]; then
      post_core_sha=$(sha256sum "$TDH_WEB_BIN" 2>/dev/null | awk '{print $1}' || true)
    fi
    if [[ $post_core_sha != "$pre_core_sha" ]]; then
      CORE_BINARY_UPDATED=1
    fi
  fi

  # 5. Apply v3.2 config, core.env, sysctl (live fq + TFO=0 + lowat=16384), tickets & Nginx
  if ! (
    save_state
    write_core_env_file
    render_telemt_config_from_store
    write_systemd_unit
    setup_tls_ticket_rotation
    apply_sysctl_and_firewall
    render_and_apply_nginx
  ); then
    rm -f -- "$before_links" "$after_links"
    _rollback_last_upgrade || true
    die "配置迁移或 Nginx 校验失败，已自动回滚至升级前状态。"
  fi

  # 6. Graceful reload or explicit brief core swap notice
  if (( CORE_BINARY_UPDATED )) && command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
    info "正在切换 Telemt 核心至 ${TDH_WEB_CORE_VERSION}（预计闪断 < 2 秒，客户端将自动恢复，原有代理链接 100% 保持不变）……"
    if ! systemctl restart "$TDH_WEB_UNIT_NAME"; then
      rm -f -- "$before_links" "$after_links"
      _rollback_last_upgrade || true
      die "新核心启动失败，已自动回滚至升级前核心与配置。"
    fi
  elif command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
    reload_telemt_graceful
  fi

  # 7. Verify 100% link parity byte-for-byte
  cmd_links >"$after_links" 2>/dev/null || true
  if ! py_web_update check-link-parity --before "$before_links" --after "$after_links" >/dev/null; then
    rm -f -- "$before_links" "$after_links"
    _rollback_last_upgrade || true
    die "升级后代理链接一致性校验未通过，已自动回滚！"
  fi
  rm -f -- "$before_links" "$after_links"

  # 8. Wait for local port readiness if service is running
  if (( ! skip_check )) && command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
    local _wi=0 _ready=0
    while (( _wi < 20 )); do
      if python3 -I -c "import socket; s=socket.create_connection(('127.0.0.1', ${WEB_PORT}), 0.5); s.close()" 2>/dev/null; then
        _ready=1; break
      fi
      sleep 1
      _wi=$(( _wi + 1 ))
    done
    if (( ! _ready )); then
      _rollback_last_upgrade || true
      die "升级后本地 WEB 端口未在 20 秒内就绪，已自动回滚。"
    fi
  fi

  install_self
  install_watch_timer
  ok "已无损升级至 Telemt WEB v${TDH_WEB_VERSION}（原有代理链接 100% 保持不变）。输入 a 查看状态；后台每 5 分钟自动巡检自愈。"
}
cmd_backup() {
  require_root
  load_state || die "尚未初始化。"
  local stamp dest
  stamp=$(date -u +%Y%m%dT%H%M%SZ)
  dest="${TDH_WEB_BACKUP_DIR}/telemt-web-${stamp}.tar.gz"
  umask 077
  tar -czf "$dest" -C "$TDH_WEB_DIR" state.env users.json telemt.toml api.token 2>/dev/null
  chmod 0600 "$dest"
  ok "已备份核心配置至：${dest}"
}

cmd_status() {
  if ! load_state 2>/dev/null; then
    printf 'Telemt WEB v%s  状态：未初始化\n' "$TDH_WEB_VERSION"
    return 0
  fi
  printf 'Telemt WEB v%s  （核心 %s）\n' "$TDH_WEB_VERSION" "$TDH_WEB_CORE_VERSION"
  panel_render_dashboard
  printf '\n'
  py_web_quality --dir "$TDH_WEB_QUALITY_DIR" summary
}

cmd_auto_maintain() {
  local emit_json=0
  while (( $# )); do
    case $1 in
      --json) emit_json=1; shift ;;
      *) die "未知 auto-maintain 参数：$1" ;;
    esac
  done

  local has_state=0
  if load_state 2>/dev/null; then
    has_state=1
  fi

  local -a actions=()
  local -a expired_disabled=()
  local backups_pruned=0
  local now_ts heal_allowed=0 renew_allowed=0
  now_ts=$(date +%s)

  # Load rate-limit state (max 2 auto-heals/hour, max 1 cert renew attempt/day)
  local rl_info='1 1'
  rl_info=$(python3 -I - "$TDH_WEB_AUTO_STATE" "$now_ts" <<'PY' 2>/dev/null || printf '1 1'
import json, os, sys
path, now = sys.argv[1], int(sys.argv[2])
data = {'last_heals': [], 'last_cert_renew': 0}
if os.path.isfile(path):
    try:
        loaded = json.load(open(path, 'r', encoding='utf-8'))
        if isinstance(loaded, dict):
            data.update(loaded)
    except (OSError, ValueError):
        pass
heals = [int(x) for x in (data.get('last_heals') or []) if isinstance(x, (int, float)) and now - int(x) < 3600]
last_renew = int(data.get('last_cert_renew') or 0)
print(1 if len(heals) < 2 else 0, 1 if now - last_renew >= 86400 else 0)
PY
)
  read -r heal_allowed renew_allowed <<<"$rl_info"
  local record_heal=0 record_renew=0

  # 1. Service Auto-Heal (root + systemd + ready instance only, rate-limited)
  if (( has_state && EUID == 0 )) && [[ $WEB_PHASE == ready ]] && command -v systemctl >/dev/null 2>&1; then
    if ! systemctl is-active --quiet nginx && command -v nginx >/dev/null 2>&1 && nginx -t >/dev/null 2>&1; then
      if (( heal_allowed )); then
        systemctl start nginx >/dev/null 2>&1 || true
        actions+=('nginx_restarted')
        record_heal=1
      fi
    fi
    if ! systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
      if (( heal_allowed )); then
        systemctl start "$TDH_WEB_UNIT_NAME" >/dev/null 2>&1 || true
        wait_telemt_ready 15 || true
        actions+=('telemt_started')
        record_heal=1
      fi
    else
      local port_ok=0
      if python3 -I -c "import socket; s=socket.create_connection(('127.0.0.1', ${WEB_PORT}), 1.0); s.close()" 2>/dev/null; then
        port_ok=1
      else
        sleep 2
        if python3 -I -c "import socket; s=socket.create_connection(('127.0.0.1', ${WEB_PORT}), 1.0); s.close()" 2>/dev/null; then
          port_ok=1
        fi
      fi
      if (( ! port_ok && heal_allowed )); then
        systemctl restart "$TDH_WEB_UNIT_NAME" >/dev/null 2>&1 || true
        wait_telemt_ready 15 || true
        actions+=('telemt_restarted')
        record_heal=1
      fi
    fi
  fi

  # 2. Network Stack Auto-Guard (fq qdisc + sysctl baseline)
  if (( has_state && EUID == 0 )); then
    if command -v tc >/dev/null 2>&1 && command -v ip >/dev/null 2>&1; then
      local iface='' cur_qd=''
      iface=$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}' || true)
      if [[ -n $iface ]]; then
        cur_qd=$(tc qdisc show dev "$iface" 2>/dev/null | awk 'NR==1{print $2}' || true)
        if [[ $cur_qd != fq ]]; then
          if tc qdisc replace dev "$iface" root fq >/dev/null 2>&1; then
            actions+=('fq_restored')
          fi
        fi
      fi
    fi
    if [[ -f $TDH_WEB_SYSCTL_FILE ]] && command -v sysctl >/dev/null 2>&1; then
      local cur_cc='' cur_tfo='' cur_lw=''
      cur_cc=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true)
      cur_tfo=$(sysctl -n net.ipv4.tcp_fastopen 2>/dev/null || true)
      cur_lw=$(sysctl -n net.ipv4.tcp_notsent_lowat 2>/dev/null || true)
      if [[ $cur_cc != bbr || $cur_tfo != 0 || $cur_lw != 16384 ]]; then
        if sysctl -p "$TDH_WEB_SYSCTL_FILE" >/dev/null 2>&1; then
          actions+=('sysctl_restored')
        fi
      fi
    fi
  fi

  # 3. TLS Session Ticket Rotation Guard
  if (( has_state && EUID == 0 )) && [[ $WEB_PHASE == ready ]] && command -v systemctl >/dev/null 2>&1; then
    if [[ ! -f "${TDH_WEB_TICKETS_DIR}/ticket-0.key" ]] || ! systemctl is-active --quiet telemt-web-ticket-rotate.timer; then
      setup_tls_ticket_rotation >/dev/null 2>&1 || true
      actions+=('tickets_restored')
    fi
  fi

  # 4. Expired User Auto-GC
  if [[ -f $TDH_WEB_USERS ]]; then
    local gc_json='' gc_lines=''
    gc_json=$(py_web_users --store "$TDH_WEB_USERS" gc-expired 2>/dev/null || true)
    if [[ -n $gc_json ]]; then
      gc_lines=$(python3 -I -c 'import json,sys; d=json.loads(sys.stdin.read()); print("\n".join(str(x) for x in (d.get("disabled") or [])))' <<<"$gc_json" 2>/dev/null || true)
      if [[ -n $gc_lines ]]; then
        local u_item
        while IFS= read -r u_item; do
          [[ -n $u_item ]] && expired_disabled+=("$u_item")
        done <<<"$gc_lines"
        actions+=('expired_users_gc')
        if (( has_state )); then
          render_telemt_config_from_store >/dev/null 2>&1 || true
          if (( EUID == 0 )) && command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
            reload_telemt_graceful >/dev/null 2>&1 || true
          fi
        fi
      fi
    fi
  fi

  # 5. Certificate Renewal Guard (< 21 days remaining, max once/24h)
  if (( has_state && EUID == 0 && renew_allowed )) && [[ $WEB_CERT_MODE != manual && -n $WEB_CERT_PATH && -f $WEB_CERT_PATH ]] && command -v certbot >/dev/null 2>&1; then
    local cert_days=''
    cert_days=$(python3 -I - "$WEB_CERT_PATH" "$now_ts" <<'PY' 2>/dev/null || true
import datetime as dt, subprocess, sys
r = subprocess.run(['openssl', 'x509', '-in', sys.argv[1], '-noout', '-enddate'], capture_output=True, text=True, timeout=5)
if r.returncode == 0 and r.stdout.startswith('notAfter='):
    exp = dt.datetime.strptime(r.stdout.split('=', 1)[1].strip(), '%b %d %H:%M:%S %Y %Z').replace(tzinfo=dt.timezone.utc)
    ref = dt.datetime.fromtimestamp(int(sys.argv[2]), dt.timezone.utc)
    print((exp - ref).days)
PY
)
    if [[ $cert_days =~ ^-?[0-9]+$ ]] && (( cert_days < 21 )); then
      record_renew=1
      actions+=('cert_renew_attempted')
      (cmd_cert renew) >/dev/null 2>&1 || true
    fi
  fi

  # 6. Backup Retention (keep 10 newest *.tar.gz archives)
  if [[ -d $TDH_WEB_BACKUP_DIR ]]; then
    backups_pruned=$(python3 -I - "$TDH_WEB_BACKUP_DIR" <<'PY' 2>/dev/null || printf '0'
import os, sys
d = sys.argv[1]
files = []
for name in os.listdir(d):
    if not name.endswith('.tar.gz'):
        continue
    p = os.path.join(d, name)
    if os.path.isfile(p) and not os.path.islink(p):
        try:
            files.append((os.path.getmtime(p), name, p))
        except OSError:
            pass
files.sort(key=lambda x: (x[0], x[1]), reverse=True)
pruned = 0
for _, _, p in files[10:]:
    try:
        os.unlink(p)
        pruned += 1
    except OSError:
        pass
print(pruned)
PY
)
    if [[ $backups_pruned =~ ^[0-9]+$ ]] && (( backups_pruned > 0 )); then
      actions+=('backups_pruned')
    fi
  fi

  # Persist rate-limit state atomically (0600)
  if [[ -d $TDH_WEB_DIR ]]; then
    python3 -I - "$TDH_WEB_AUTO_STATE" "$now_ts" "$record_heal" "$record_renew" <<'PY' 2>/dev/null || true
import json, os, sys
path, now, rh, rr = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
data = {'last_heals': [], 'last_cert_renew': 0}
if os.path.isfile(path):
    try:
        loaded = json.load(open(path, 'r', encoding='utf-8'))
        if isinstance(loaded, dict):
            data.update(loaded)
    except (OSError, ValueError):
        pass
heals = [int(x) for x in (data.get('last_heals') or []) if isinstance(x, (int, float)) and now - int(x) < 3600]
if rh:
    heals.append(now)
data['last_heals'] = heals
if rr:
    data['last_cert_renew'] = now
data['last_run'] = now
tmp = path + '.tmp'
fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
with os.fdopen(fd, 'w', encoding='utf-8') as f:
    json.dump(data, f)
os.replace(tmp, path)
PY
  fi

  # 7. Run monitor tick so 4-window quality history and TG alerts stay updated
  local mon_json=''
  mon_json=$(cmd_monitor tick --json 2>/dev/null || true)

  if (( emit_json )); then
    local act_str='' exp_str=''
    if (( ${#actions[@]} > 0 )); then
      act_str=$(printf '%s\n' "${actions[@]}")
    fi
    if (( ${#expired_disabled[@]} > 0 )); then
      exp_str=$(printf '%s\n' "${expired_disabled[@]}")
    fi
    python3 -I - "$act_str" "$exp_str" "$backups_pruned" "$mon_json" <<'PY'
import json, sys
actions = [x for x in sys.argv[1].splitlines() if x]
expired = [x for x in sys.argv[2].splitlines() if x]
pruned = int(sys.argv[3]) if sys.argv[3].isdigit() else 0
try:
    mon = json.loads(sys.argv[4]) if sys.argv[4].strip() else {}
except ValueError:
    mon = {}
ok = bool(mon.get('ok', True)) if mon else True
print(json.dumps({
    'ok': ok,
    'actions': actions,
    'expired_disabled': expired,
    'backups_pruned': pruned,
    'monitor': mon,
}, ensure_ascii=False))
PY
  fi
  return 0
}

cmd_speed() {
  load_state || die "尚未初始化。"
  printf '网络拥塞控制：%s  |  队列调度：%s\n' \
    "$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo unknown)" \
    "$(sysctl -n net.core.default_qdisc 2>/dev/null || echo unknown)"
  if [[ -f $TDH_WEB_API_TOKEN ]]; then
    local snap
    snap=$(py_telemt_api --port "$WEB_API_PORT" --token-file "$TDH_WEB_API_TOKEN" snapshot 2>/dev/null || true)
    if [[ -n $snap ]]; then
      python3 -I /dev/fd/3 3<<'PY' <<<"$snap"
import json, sys
s = json.load(sys.stdin)
print(f"实时状态：{'就绪' if s.get('healthy') else '未就绪'}  |  活跃会话：{s.get('active_sessions', 0)}  |  活跃流：{s.get('active_streams', 0)}")
PY
    fi
  fi
  py_web_quality --dir "$TDH_WEB_QUALITY_DIR" summary
}

cmd_cert() {
  load_state || die "尚未初始化。"
  local action=${1:-status}
  case $action in
    status)
      local cm_label='HTTP-01 零Token（80自动开关）'
      if [[ $WEB_CERT_MODE == cf-wildcard ]]; then cm_label='Cloudflare DNS-01 通配符'; fi
      if [[ $WEB_CERT_MODE == manual ]]; then cm_label='手动证书'; fi
      printf '证书模式：%s\n' "$cm_label"
      if [[ -n $WEB_CERT_PATH && -f $WEB_CERT_PATH ]]; then
        openssl x509 -in "$WEB_CERT_PATH" -noout -subject -issuer -dates -ext subjectAltName 2>/dev/null || true
        if [[ -x $TDH_WEB_DEPLOY_HOOK ]]; then
          ok "自动续期钩子已就绪。"
        else
          warn "缺少续期 reload 钩子。"
        fi
      else
        warn "未找到证书文件：${WEB_CERT_PATH:-未设置}"
      fi ;;
    renew)
      require_root
      write_deploy_reload_hook
      if [[ $WEB_CERT_MODE == http01 ]]; then
        write_acme_port80_hooks
        free_port80_for_acme
      fi
      local cname=${WEB_DOMAIN}
      if [[ $WEB_CERT_MODE == cf-wildcard ]]; then cname=${WEB_ROOT_DOMAIN}; fi
      certbot renew --cert-name "${cname}" --no-random-sleep-on-renew --deploy-hook "$TDH_WEB_DEPLOY_HOOK" ;;
    switch-wildcard)
      require_root
      local root_dom=${2:-} cf_tok_file=${3:-}
      if [[ -z $root_dom ]]; then
        root_dom=$(prompt_line "Cloudflare 托管主域名（须覆盖当前 ${WEB_DOMAIN}，例如 example.com）")
      fi
      root_dom=$(normalize_domain_input "$root_dom")
      py_cf_acme plan-switch-wildcard --fqdn "$WEB_DOMAIN" --root "$root_dom" --ipv4 "$WEB_PUBLIC_IP" >/dev/null || \
        die "当前域名 ${WEB_DOMAIN} 不在 *.${root_dom} 单级通配符覆盖范围内。"
      if [[ -n $cf_tok_file ]]; then
        [[ -f $cf_tok_file ]] || die "Token 文件不存在：${cf_tok_file}"
        install -m 0600 -- "$cf_tok_file" "$TDH_WEB_CF_TOKEN"
      elif [[ ! -f $TDH_WEB_CF_TOKEN ]]; then
        local cf_tok
        cf_tok=$(prompt_secret "请粘贴 Cloudflare Scoped API Token（限定 Zone:DNS:Edit，输入隐藏）")
        [[ -n $cf_tok ]] || die "Token 不能为空。"
        printf '%s\n' "$cf_tok" | write_private_file "$TDH_WEB_CF_TOKEN" 0600
      fi
      local zone_json
      zone_json=$(py_cf_acme verify-zone --token-file "$TDH_WEB_CF_TOKEN" --root "$root_dom")
      WEB_ZONE_ID=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["zone_id"])' <<<"$zone_json")
      WEB_ROOT_DOMAIN=$root_dom
      DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends python3-certbot-dns-cloudflare >/dev/null 2>&1 || true
      py_cf_acme write-cf-ini --token-file "$TDH_WEB_CF_TOKEN" --out "$TDH_WEB_CF_INI"
      certbot certonly \
        --dns-cloudflare \
        --dns-cloudflare-credentials "$TDH_WEB_CF_INI" \
        --dns-cloudflare-propagation-seconds 30 \
        --non-interactive --agree-tos --register-unsafely-without-email \
        --keep-until-expiring \
        --cert-name "${WEB_ROOT_DOMAIN}" \
        --key-type ecdsa --elliptic-curve prime256v1 \
        -d "*.${WEB_ROOT_DOMAIN}"
      WEB_CERT_MODE='cf-wildcard'
      WEB_CERT_PATH="/etc/letsencrypt/live/${WEB_ROOT_DOMAIN}/fullchain.pem"
      WEB_KEY_PATH="/etc/letsencrypt/live/${WEB_ROOT_DOMAIN}/privkey.pem"
      write_deploy_reload_hook
      save_state
      render_and_apply_nginx
      ok "已无损升级至 Cloudflare DNS-01 通配符证书（现有代理链接 100% 不变，TCP 80 永久关闭）。" ;;
    *)
      die "用法：a cert [status|renew|switch-wildcard [主域名] [token文件]]" ;;
  esac
}

cmd_decoy() {
  load_state || die "尚未初始化。"
  local action=${1:-status}
  shift || true
  case $action in
    status)
      printf '伪装模式：%s  |  风格：%s  |  目录：%s\n' \
        "$WEB_DECOY_MODE" "$(decoy_archetype_label "$WEB_DECOY_ARCHETYPE")" "${WEB_DECOY_PATH:-默认}" ;;
    audit)
      [[ -n $WEB_DECOY_PATH ]] || die "当前未配置静态伪装站目录。"
      py_nginx_web audit-decoy --webroot "$WEB_DECOY_PATH" ;;
    regenerate)
      require_root
      local title='' arch='' resolved_tmp=''
      if (( $# == 0 )); then
        arch=$(prompt_decoy_archetype)
      elif [[ ${1:-} == --* ]]; then
        while (( $# )); do
          case $1 in
            --archetype) arch=${2:?}; shift 2 ;;
            --title)     title=${2:?}; shift 2 ;;
            *) die "未知 decoy regenerate 参数：$1" ;;
          esac
        done
        if [[ -z $arch ]]; then arch=$(prompt_decoy_archetype); fi
      elif resolved_tmp=$(resolve_decoy_archetype "${1:-}"); then
        arch=$resolved_tmp
        title=${2:-}
      else
        title=${1:-}
        arch=${2:-auto}
      fi
      arch=$(resolve_decoy_archetype "$arch") || die "未知伪装页面类型：${arch}（可选 1-5 或 journal/studio/atelier/archive/auto）"
      WEB_DECOY_MODE='generated'
      WEB_DECOY_MIRROR_URL=''
      WEB_DECOY_PATH=$TDH_WEB_DECOY_DIR
      local decoy_res
      decoy_res=$(py_nginx_web init-decoy --webroot "$WEB_DECOY_PATH" --title "$title" --archetype "$arch" --clean)
      WEB_DECOY_ARCHETYPE=$(python3 -I -c 'import json,sys; print(json.load(sys.stdin)["archetype"])' <<<"$decoy_res")
      py_nginx_web audit-decoy --webroot "$WEB_DECOY_PATH"
      save_state
      render_and_apply_nginx
      ok "已切换并生成独立静态伪装站（风格：$(decoy_archetype_label "$WEB_DECOY_ARCHETYPE")）并平滑重载 Nginx。" ;;
    switch-static)
      require_root
      local new_dir=${1:?用法：a decoy switch-static <绝对目录路径>}
      py_nginx_web audit-decoy --webroot "$new_dir" || die "伪装站审计未通过。"
      WEB_DECOY_MODE='static'
      WEB_DECOY_PATH=$new_dir
      WEB_DECOY_MIRROR_URL=''
      save_state
      render_and_apply_nginx
      ok "已切换至自有静态伪装站并平滑重载 Nginx。" ;;
    switch-mirror)
      require_root
      local murl=${1:?用法：a decoy switch-mirror <https://良性公开静态站>}
      WEB_DECOY_MODE='mirror'
      WEB_DECOY_MIRROR_URL=$murl
      WEB_DECOY_PATH=''
      save_state
      render_and_apply_nginx
      ok "已切换至本地 16 MiB 缓存去 Cookie 镜像伪装模式并平滑重载 Nginx。" ;;
    *)
      die "用法：a decoy [status|audit|regenerate [1-5|风格] [标题]|switch-static <目录>|switch-mirror <https://url>]" ;;
  esac
}

cmd_monitor() {
  local action=${1:-status}
  shift || true
  if [[ $action == tick ]]; then
    py_web_monitor --dir "$TDH_WEB_MONITOR_DIR" --state-env "$TDH_WEB_STATE" \
      --api-token "$TDH_WEB_API_TOKEN" --quality-dir "$TDH_WEB_QUALITY_DIR" tick "$@"
    return $?
  fi
  if [[ $action == bind ]]; then
    require_root
    py_web_monitor --dir "$TDH_WEB_MONITOR_DIR" --state-env "$TDH_WEB_STATE" \
      --api-token "$TDH_WEB_API_TOKEN" --quality-dir "$TDH_WEB_QUALITY_DIR" bind "$@"
    install_watch_timer
    return $?
  fi
  py_web_monitor --dir "$TDH_WEB_MONITOR_DIR" --state-env "$TDH_WEB_STATE" \
    --api-token "$TDH_WEB_API_TOKEN" --quality-dir "$TDH_WEB_QUALITY_DIR" "$action" "$@"
}

cmd_restore() {
  require_root
  local archive=${1:-}
  if [[ -z $archive ]]; then
    py_web_update list-backups --dir "$TDH_WEB_BACKUP_DIR"
    return 0
  fi
  py_web_update verify-backup --file "$archive" >/dev/null || die "备份校验失败。"
  mkdir -p -- "$TDH_WEB_DIR"
  if getent group telemt >/dev/null 2>&1; then
    chown root:telemt "$TDH_WEB_DIR"
    chmod 0750 -- "$TDH_WEB_DIR"
  else
    chmod 0700 -- "$TDH_WEB_DIR"
  fi
  tar -xzf "$archive" -C "$TDH_WEB_DIR"
  chmod 0600 -- "$TDH_WEB_STATE" "$TDH_WEB_USERS" "$TDH_WEB_API_TOKEN" 2>/dev/null || true
  load_state
  render_telemt_config_from_store
  render_and_apply_nginx
  reload_telemt_graceful
  ok "已从备份恢复核心配置：${archive}"
}

cmd_recover() {
  require_root
  load_state || die "尚未初始化。"
  write_core_env_file
  render_telemt_config_from_store
  write_systemd_unit
  setup_tls_ticket_rotation
  render_and_apply_nginx
  systemctl restart "$TDH_WEB_UNIT_NAME"
  wait_telemt_ready 20 || warn "Telemt 本地端口在 20 秒内未就绪，请检查 journalctl。"
  ok "已完成配置重建与服务恢复。"
  cmd_check || true
}

cmd_tune() {
  load_state || die "尚未初始化。"
  local action=${1:-show}
  shift || true
  case $action in
    show)
      printf '兜底载体：%s  |  优先顺序：websocket -> https-lanes -> https\n' "$WEB_CARRIER"
      printf '上游模式：%s\n' "$( (( WEB_USE_ME )) && echo MiddleProxy-Hardened || echo Direct-DC )"
      printf 'HTTP/3 (QUIC)：%s  |  PQ-TLS (MLKEM)：%s\n' \
        "$( (( WEB_HTTP3 )) && echo 开启 || echo 关闭 )" \
        "$( (( WEB_PQ_TLS )) && echo 开启 || echo 关闭 )"
      printf '抗包长填充 (Patch 8)：%s  |  WINDOW 聚合 (Patch 9)：%s B  |  下行微聚合 (Patch 10)：%s ms\n' \
        "$( (( WEB_PADDING )) && echo 开启 || echo 关闭 )" \
        "$WEB_WINDOW_COALESCE" "$WEB_DOWNLINK_COALESCE_MS"
      printf 'base_path：%s\n' "${WEB_BASE_PATH:-/}"
      printf '泄露告警阈值：%s 并发来源 IP\n' "$WEB_LEAK_THRESHOLD"
      printf '内核 / 拥塞控制 / qdisc：%s / %s / %s\n' \
        "$(uname -r 2>/dev/null || echo unknown)" \
        "$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo unknown)" \
        "$(sysctl -n net.core.default_qdisc 2>/dev/null || echo unknown)" ;;
    carrier)
      require_root
      local c=${1:?用法：a tune carrier <https|https-lanes|websocket|websocket-lanes>}
      case $c in https|https-lanes|websocket|websocket-lanes) ;; *) die "不支持的载体：$c" ;; esac
      WEB_CARRIER=$c; save_state; render_telemt_config_from_store; reload_telemt_graceful
      ok "已更新兜底载体为：${WEB_CARRIER}" ;;
    upstream)
      require_root
      local m=${1:?用法：a tune upstream <me|direct>}
      case $m in me) WEB_USE_ME=1 ;; direct) WEB_USE_ME=0 ;; *) die "仅支持 me 或 direct" ;; esac
      save_state; render_telemt_config_from_store; reload_telemt_graceful
      ok "已更新上游模式：${m}" ;;
    base-path)
      require_root
      local bp=${1:-}
      WEB_BASE_PATH=$bp; save_state; render_telemt_config_from_store; reload_telemt_graceful
      ok "已更新 base_path：${WEB_BASE_PATH:-/}（请同步重新分发客户端链接）" ;;
    leak-threshold)
      require_root
      local n=${1:?用法：a tune leak-threshold <整数>=2>}
      if [[ ! $n =~ ^[0-9]+$ ]] || (( n < 2 || n > 100 )); then
        die "阈值须为 2-100 的整数"
      fi
      WEB_LEAK_THRESHOLD=$n; save_state
      ok "已更新泄露告警阈值：${WEB_LEAK_THRESHOLD}" ;;
    http3)
      require_root
      local h3=${1:?用法：a tune http3 <on|off>}
      case $h3 in on|1|enable) WEB_HTTP3=1 ;; off|0|disable) WEB_HTTP3=0 ;; *) die "仅支持 on 或 off" ;; esac
      save_state
      apply_sysctl_and_firewall
      render_and_apply_nginx
      ok "HTTP/3 (QUIC / UDP 443) 已$( (( WEB_HTTP3 )) && echo 开启 || echo 关闭 )。" ;;
    bbr)
      require_root
      apply_sysctl_and_firewall
      ok "已重新应用 BBR + 现场 fq + tcp_notsent_lowat=16384 + TFO=0 安全策略。" ;;
    pq-tls)
      require_root
      local pq=${1:?用法：a tune pq-tls <on|off>}
      case $pq in on|1|enable) WEB_PQ_TLS=1 ;; off|0|disable) WEB_PQ_TLS=0 ;; *) die "仅支持 on 或 off" ;; esac
      save_state; render_and_apply_nginx
      ok "后量子混合 TLS 曲线 (X25519MLKEM768) 已$( (( WEB_PQ_TLS )) && echo 开启 || echo 关闭（默认使用 X25519 零分片高速握手） )。" ;;
    padding)
      require_root
      local pd=${1:?用法：a tune padding <on|off>}
      case $pd in on|1|enable) WEB_PADDING=1 ;; off|0|disable) WEB_PADDING=0 ;; *) die "仅支持 on 或 off" ;; esac
      save_state; write_core_env_file
      if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
        systemctl restart "$TDH_WEB_UNIT_NAME"
        wait_telemt_ready 15 || warn "Telemt 本地端口未及时就绪，请检查日志。"
      fi
      ok "抗包长指纹填充 (Patch 8) 已$( (( WEB_PADDING )) && echo 开启 || echo 关闭 )。" ;;
    downlink-coalesce)
      require_root
      local dcms=${1:?用法：a tune downlink-coalesce <0-15>}
      if [[ ! $dcms =~ ^[0-9]+$ ]] || (( dcms > 15 )); then die "须为 0-15 毫秒整数"; fi
      WEB_DOWNLINK_COALESCE_MS=$dcms; save_state; write_core_env_file
      if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
        systemctl restart "$TDH_WEB_UNIT_NAME"
        wait_telemt_ready 15 || warn "Telemt 本地端口未及时就绪，请检查日志。"
      fi
      ok "HTTP 下行微聚合 (Patch 10) 已设为：${WEB_DOWNLINK_COALESCE_MS} ms。" ;;
    window-coalesce)
      require_root
      local wc=${1:?用法：a tune window-coalesce <0|字节数>}
      if [[ ! $wc =~ ^[0-9]+$ ]] || (( wc > 2097152 )); then die "须为 0-2097152 字节整数"; fi
      WEB_WINDOW_COALESCE=$wc; save_state; write_core_env_file
      if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet "$TDH_WEB_UNIT_NAME"; then
        systemctl restart "$TDH_WEB_UNIT_NAME"
        wait_telemt_ready 15 || warn "Telemt 本地端口未及时就绪，请检查日志。"
      fi
      ok "WINDOW 信用聚合阈值 (Patch 9) 已设为：${WEB_WINDOW_COALESCE} B。" ;;
    bbrv3)
      local ba=${1:-status}
      local kver cc qd bver
      kver=$(uname -r 2>/dev/null || echo unknown)
      cc=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo unknown)
      qd=$(sysctl -n net.core.default_qdisc 2>/dev/null || echo unknown)
      bver=$(bbr_socket_version 2>/dev/null || echo unknown)
      case $ba in
        status)
          printf '当前内核：%s  |  拥塞控制：%s (BBRv%s)  |  qdisc：%s\n' "$kver" "$cc" "$bver" "$qd"
          printf '目标试启动 LTS 内核：%s\n' "$TDH_WEB_BBR_KERNEL"
          if [[ -f $TDH_WEB_BBR_GUARD ]]; then
            printf '回退守卫：已激活（%s）\n' "$TDH_WEB_BBR_GUARD"
          fi
          if command -v grub-editenv >/dev/null 2>&1; then
            grub-editenv list 2>/dev/null || true
          fi ;;
        enable)
          require_root
          prepare_bbr_kernel ;;
        confirm)
          confirm_bbr_kernel ;;
        stock-once)
          boot_stock_once ;;
        revert)
          require_root
          if command -v grub-editenv >/dev/null 2>&1; then
            grub-editenv - unset next_entry >/dev/null 2>&1 || true
          fi
          rm -f -- "$TDH_WEB_BBR_GUARD" "$TDH_WEB_BBR_UNIT"
          systemctl disable "$TDH_WEB_BBR_UNIT_NAME" >/dev/null 2>&1 || true
          systemctl daemon-reload >/dev/null 2>&1 || true
          ok "已清除一次性 GRUB 试启动项与确认单元，下次重启将使用系统默认原生内核。" ;;
        *)
          die "用法：a tune bbrv3 [status|enable|confirm|stock-once|revert]" ;;
      esac ;;
    *)
      die "用法：a tune [show|carrier <c>|upstream <me|direct>|http3 <on|off>|pq-tls <on|off>|padding <on|off>|downlink-coalesce <0-15>|window-coalesce <0-2097152>|bbrv3 <status|enable|confirm|stock-once|revert>|base-path <p>|leak-threshold <n>|bbr]" ;;
  esac
}

cmd_update() {
  local action=${1:-status}
  shift || true
  case $action in
    status)
      printf '脚本版本：Telemt WEB v%s\n' "$TDH_WEB_VERSION"
      printf '目标核心：%s\n' "$TDH_WEB_CORE_VERSION"
      if [[ -x $TDH_WEB_BIN ]]; then
        printf '已装核心：%s\n' "$("$TDH_WEB_BIN" --version 2>/dev/null || echo unknown)"
      fi
      if [[ -n $TDH_WEB_CORE_SHA256 ]]; then
        printf '锁定 SHA256：%s\n' "$TDH_WEB_CORE_SHA256"
      fi ;;
    verify-core)
      local f=${1:?用法：a update verify-core <文件> [sha256]}
      local sha=${2:-$TDH_WEB_CORE_SHA256}
      py_web_update verify-binary --file "$f" --sha256 "$sha" ;;
    upgrade-core)
      require_root
      local f=${1:?用法：a update upgrade-core <文件> [sha256]}
      local sha=${2:-$TDH_WEB_CORE_SHA256}
      py_web_update swap --src "$f" --dst "$TDH_WEB_BIN" --backup-dir "$TDH_WEB_BACKUP_DIR" --sha256 "$sha"
      systemctl restart "$TDH_WEB_UNIT_NAME"
      ok "核心已原子升级并重启生效（旧版保留于 ${TDH_WEB_BIN}.previous）。" ;;
    apply)
      local local_only=0
      local -a apply_args=()
      while (( $# )); do
        case $1 in
          --local) local_only=1; shift ;;
          *) apply_args+=("$1"); shift ;;
        esac
      done
      if (( local_only )); then
        cmd_upgrade "${apply_args[@]}"
      else
        require_root
        local tmp_upd=''
        tmp_upd=$(mktemp)
        info "正在下载并校验最新 Telemt WEB 管理脚本……"
        curl -q -fL --retry 3 --retry-max-time 60 --max-redirs 5 \
          --connect-timeout 10 --max-time 60 --max-filesize 1048576 \
          --proto '=https' --proto-redir '=https' --tlsv1.2 \
          -o "$tmp_upd" "$TDH_WEB_SCRIPT_URL" || { rm -f -- "$tmp_upd"; die "下载最新管理脚本失败。"; }
        py_web_update verify-script --file "$tmp_upd" >/dev/null || { rm -f -- "$tmp_upd"; die "最新管理脚本校验未通过。"; }
        bash -n "$tmp_upd" || { rm -f -- "$tmp_upd"; die "最新管理脚本语法检查未通过。"; }
        install -m 0755 -- "$tmp_upd" "$TDH_WEB_SELF"
        ln -sfn -- "$TDH_WEB_SELF" "$TDH_WEB_SHORTCUT"
        rm -f -- "$tmp_upd"
        exec "$TDH_WEB_SELF" upgrade "${apply_args[@]}"
      fi ;;
    rollback)
      require_root
      _rollback_last_upgrade ;;
    *)
      die "用法：a update [status|apply|rollback|verify-core <文件> [sha256]|upgrade-core <文件> [sha256]]" ;;
  esac
}

cmd_uninstall() {
  require_root
  confirm_yn "确认停止并卸载 Telemt WEB v3.2（保留 /etc/telemt-web/backups）？" n || return 0
  systemctl disable --now "$TDH_WEB_WATCH_TIMER_NAME" >/dev/null 2>&1 || true
  systemctl disable --now telemt-web-ticket-rotate.timer >/dev/null 2>&1 || true
  systemctl disable --now telemt-web-fq.service >/dev/null 2>&1 || true
  systemctl disable --now "$TDH_WEB_BBR_UNIT_NAME" >/dev/null 2>&1 || true
  systemctl disable --now "$TDH_WEB_UNIT_NAME" >/dev/null 2>&1 || true
  rm -f -- "$TDH_WEB_UNIT" "$TDH_WEB_WATCH_SERVICE" "$TDH_WEB_WATCH_TIMER" \
    "$TDH_WEB_FQ_SERVICE" "$TDH_WEB_TICKET_SERVICE" "$TDH_WEB_TICKET_TIMER" "$TDH_WEB_TICKET_SCRIPT" \
    "$TDH_WEB_BBR_UNIT" "$TDH_WEB_NGINX_ENABLED" "$TDH_WEB_NGINX_SITE" "$TDH_WEB_NGINX_MAP" \
    "$TDH_WEB_SYSCTL_FILE" "$TDH_WEB_MODULES_FILE" \
    /etc/systemd/system/nginx.service.d/telemt-web.conf
  nginx -t >/dev/null 2>&1 && systemctl reload nginx >/dev/null 2>&1 || true
  systemctl daemon-reload
  ok "已停止服务并移除运行单元。"
}

# ---------------------------------------------------------------------------
# Interactive Control Panel (minimalist plain-language dashboard + 1..5, 0)
# ---------------------------------------------------------------------------
panel_header() {
  local title=$1
  if [[ -t 1 ]]; then clear || true; fi
  printf '============================================================\n'
  printf '  Telemt WEB v%s  |  %s\n' "$TDH_WEB_VERSION" "$title"
  printf '============================================================\n\n'
}

panel_pause() {
  if [[ -t 0 ]]; then
    printf '\n按回车继续…'
    IFS= read -r _ || true
  fi
}

panel_render_dashboard() {
  if ! load_state 2>/dev/null; then
    printf '  运行状态：未初始化（运行 install 开始部署）\n'
    printf '  后台托管：安装后自动开启每 5 分钟巡检与自愈\n'
    return 0
  fi
  timeout 2 python3 -I - "$WEB_DOMAIN" "${WEB_CERT_PATH:-}" "$WEB_API_PORT" "$TDH_WEB_API_TOKEN" \
    "$TDH_WEB_USERS" "$TDH_WEB_QUALITY_DIR" "$TDH_WEB_MONITOR_DIR" "$TDH_WEB_UNIT_NAME" "$TDH_WEB_WATCH_TIMER_NAME" <<'PY' 2>/dev/null || printf '  代理域名：%s  |  运行状态读取超时\n' "$WEB_DOMAIN"
import datetime as dt, json, os, shutil, socket, subprocess, sys, urllib.request

domain, cert_path, api_port, token_path, users_path, q_dir, m_dir, unit_name, timer_name = sys.argv[1:10]

def is_active(unit):
    if not shutil.which('systemctl'):
        return None
    try:
        r = subprocess.run(['systemctl', 'is-active', unit], capture_output=True, text=True, timeout=0.6)
        return r.returncode == 0 and r.stdout.strip() == 'active'
    except Exception:
        return None

ngx = is_active('nginx')
tlm = is_active(unit_name)
tmr = is_active(timer_name)

if ngx is True and tlm is True:
    status_txt = '正常（代理 + 伪装站均在线）'
elif ngx is None and tlm is None:
    status_txt = '未检测到 systemd（离线预览）'
else:
    bad = []
    if tlm is not True:
        bad.append('代理未运行')
    if ngx is not True:
        bad.append('伪装站未运行')
    status_txt = '异常（' + '、'.join(bad) + '）'

cert_txt = '未知'
if cert_path and os.path.isfile(cert_path):
    try:
        r = subprocess.run(['openssl', 'x509', '-in', cert_path, '-noout', '-enddate'], capture_output=True, text=True, timeout=0.6)
        if r.returncode == 0 and r.stdout.startswith('notAfter='):
            exp = dt.datetime.strptime(r.stdout.split('=', 1)[1].strip(), '%b %d %H:%M:%S %Y %Z').replace(tzinfo=dt.timezone.utc)
            days = (exp - dt.datetime.now(dt.timezone.utc)).days
            cert_txt = f'剩余 {days} 天（自动续期）'
    except Exception:
        pass

active_u, total_u = 0, 0
if os.path.isfile(users_path):
    try:
        ud = json.load(open(users_path, 'r', encoding='utf-8'))
        ulist = ud.get('users') or []
        total_u = len(ulist)
        active_u = sum(1 for u in ulist if u.get('enabled', True))
    except Exception:
        pass

sessions, streams = 0, 0
if tlm is True and os.path.isfile(token_path):
    try:
        tok = open(token_path, 'r', encoding='utf-8').read().strip()
        req = urllib.request.Request(
            f'http://127.0.0.1:{int(api_port)}/v1/runtime/web/status',
            headers={'Authorization': f'Bearer {tok}'},
        )
        with urllib.request.urlopen(req, timeout=0.5) as resp:
            obj = json.loads(resp.read().decode('utf-8', 'ignore'))
            data = obj.get('data') if isinstance(obj, dict) and isinstance(obj.get('data'), dict) else obj
            if isinstance(data, dict):
                sessions = int(data.get('active_sessions') or 0)
                streams = int(data.get('active_streams') or 0)
    except Exception:
        pass

def fmt_avail(samples, span, now_ts):
    recent = [s for s in samples if s.get('at', 0) >= now_ts - span]
    if not recent:
        return '采集中'
    ok_c = sum(1 for s in recent if s.get('local_ok', True))
    return f'{ok_c * 100.0 / len(recent):.1f}%'

q_path = os.path.join(q_dir, 'quality-v3.json')
q_30m = q_24h = q_7d = '采集中'
if os.path.isfile(q_path):
    try:
        qd = json.load(open(q_path, 'r', encoding='utf-8'))
        samps = qd.get('samples') or []
        now_ts = int(dt.datetime.now(dt.timezone.utc).timestamp())
        q_30m = fmt_avail(samps, 1800, now_ts)
        q_24h = fmt_avail(samps, 86400, now_ts)
        q_7d = fmt_avail(samps, 7 * 86400, now_ts)
    except Exception:
        pass

mem_pct = 0.0
try:
    vals = {}
    with open('/proc/meminfo', 'r', encoding='utf-8') as f:
        for line in f:
            p = line.split()
            if len(p) >= 2 and p[1].isdigit():
                vals[p[0].rstrip(':')] = int(p[1])
    mt = vals.get('MemTotal', 0)
    if mt > 0:
        mem_pct = (mt - vals.get('MemAvailable', mt)) * 100.0 / mt
except Exception:
    pass

disk_pct = 0.0
try:
    du = shutil.disk_usage('/')
    if du.total > 0:
        disk_pct = du.used * 100.0 / du.total
except Exception:
    pass

cc = 'unknown'
qdisc = 'unknown'
bbr_label = 'unknown'
try:
    cc = open('/proc/sys/net/ipv4/tcp_congestion_control', 'r', encoding='utf-8').read().strip()
except Exception:
    pass
try:
    qdisc = open('/proc/sys/net/core/default_qdisc', 'r', encoding='utf-8').read().strip()
except Exception:
    pass
if cc in ('bbr', 'bbr2', 'bbr3'):
    try:
        with socket.socket() as ls, socket.socket() as cl:
            ls.bind(('127.0.0.1', 0))
            ls.listen(1)
            cl.settimeout(0.5)
            cl.connect(ls.getsockname())
            with ls.accept()[0]:
                info = cl.getsockopt(socket.IPPROTO_TCP, getattr(socket, 'TCP_CC_INFO', 26), 128)
                if len(info) == 20 and cc == 'bbr':
                    bbr_label = 'BBRv1'
                elif len(info) >= 52 and info[39] in (2, 3):
                    bbr_label = f'BBRv{info[39]}'
                else:
                    bbr_label = cc.upper()
    except Exception:
        bbr_label = cc.upper()
else:
    bbr_label = cc

tg_on = False
m_cfg = os.path.join(m_dir, 'config.json')
if os.path.isfile(m_cfg):
    try:
        mc = json.load(open(m_cfg, 'r', encoding='utf-8'))
        tg_on = bool(mc.get('enabled') and mc.get('bot_token') and mc.get('chat_id'))
    except Exception:
        pass

host_state = '已开启' if tmr is True else ('未开启' if tmr is False else '待部署')
tg_suffix = ' · TG 通知已开' if tg_on else ''

print(f'  运行状态：{status_txt}')
print(f'  代理域名：{domain}  |  证书{cert_txt}')
print(f'  当前在线：{sessions} 个连接 / {streams} 条流  |  启用用户：{active_u}/{total_u} 人')
print(f'  线路健康：30分 {q_30m}  |  24小时 {q_24h}  |  7天 {q_7d}')
print(f'  系统状态：内存 {mem_pct:.1f}%  |  硬盘 {disk_pct:.1f}%  |  网络加速：{bbr_label} + {qdisc}')
print(f'  后台托管：每 5 分钟自动巡检 / 自愈 / 续期 / 防封优化（{host_state}）{tg_suffix}')
PY
}

panel_main_menu() {
  local choice=''
  while true; do
    panel_header "状态总览"
    panel_render_dashboard
    printf '\n------------------------------------------------------------\n\n'
    printf '  1. 查看代理链接\n'
    printf '  2. 管理用户（加人 / 换密钥 / 停用）\n'
    printf '  3. 一键体检（测通不通 + 看延迟）\n'
    printf '  4. 换域名 / 换伪装站\n'
    printf '  5. 系统维护（通知 / 升级 / BBRv3 加速 / 修复 / 卸载）\n'
    printf '\n'
    printf '  0. 退出\n\n'
    printf '请选择 [0-5]: '
    IFS= read -r choice || return 0
    choice=$(trim_input "$choice")
    case $choice in
      1) panel_header '查看代理链接'; (cmd_links) || true; panel_pause ;;
      2)
        panel_header '管理用户'
        (cmd_user list) || true
        printf '\n  1. 新增用户  2. 重置密钥  3. 停用用户  4. 启用用户  5. 删除用户  0. 返回\n'
        local uact=''; IFS= read -r -p '选择操作 [0-5]: ' uact || true
        uact=$(trim_input "$uact")
        case $uact in
          1) local un=''; IFS= read -r -p '用户名: ' un || true; un=$(trim_input "$un"); if [[ -n $un ]]; then (cmd_user add "$un") || true; fi ;;
          2) local un=''; IFS= read -r -p '用户名: ' un || true; un=$(trim_input "$un"); if [[ -n $un ]]; then (cmd_user rotate "$un") || true; fi ;;
          3) local un=''; IFS= read -r -p '用户名: ' un || true; un=$(trim_input "$un"); if [[ -n $un ]]; then (cmd_user disable "$un") || true; fi ;;
          4) local un=''; IFS= read -r -p '用户名: ' un || true; un=$(trim_input "$un"); if [[ -n $un ]]; then (cmd_user enable "$un") || true; fi ;;
          5) local un=''; IFS= read -r -p '用户名: ' un || true; un=$(trim_input "$un"); if [[ -n $un ]]; then (cmd_user revoke "$un") || true; fi ;;
          *) ;;
        esac
        panel_pause ;;
      3)
        panel_header '一键体检'
        (cmd_check) || true
        printf '\n'
        (cmd_diag_waterfall) || true
        printf '\n'
        py_web_quality --dir "$TDH_WEB_QUALITY_DIR" summary || true
        panel_pause ;;
      4)
        panel_header '换域名 / 换伪装站'
        printf '  当前域名：%s  |  当前伪装站：%s\n\n' "${WEB_DOMAIN:-未初始化}" "$(decoy_archetype_label "$WEB_DECOY_ARCHETYPE")"
        printf '  1. 换个新域名  2. 换个伪装网站风格  3. 切换为 CF 通配符证书（免开80端口）  0. 返回\n'
        local dact=''; IFS= read -r -p '选择操作 [0-3]: ' dact || true
        dact=$(trim_input "$dact")
        case $dact in
          1) (cmd_rotate_domain) || true ;;
          2) (cmd_decoy regenerate) || true ;;
          3) (cmd_cert switch-wildcard) || true ;;
          *) ;;
        esac
        panel_pause ;;
      5)
        panel_header '系统维护'
        local cur_bbr='unknown'
        cur_bbr=$(bbr_socket_version 2>/dev/null || echo unknown)
        printf '  当前版本：v%s（核心 %s）  |  网络加速：BBRv%s\n' "$TDH_WEB_VERSION" "$TDH_WEB_CORE_VERSION" "$cur_bbr"
        (cmd_monitor status) || true
        printf '\n  1. 通知提醒（TG 机器人）  2. 检查并无损升级  3. 开启 / 查看 BBRv3 加速  4. 故障一键修复 / 回滚 / 备份  5. 卸载服务  0. 返回\n'
        local sact=''; IFS= read -r -p '选择操作 [0-5]: ' sact || true
        sact=$(trim_input "$sact")
        case $sact in
          1)
            printf '\n  1. 绑定 TG 机器人  2. 发一条测试消息  3. 开启通知  4. 暂停通知  0. 返回\n'
            local mact=''; IFS= read -r -p '选择操作 [0-4]: ' mact || true
            mact=$(trim_input "$mact")
            case $mact in
              1) (cmd_monitor bind) || true ;;
              2) (cmd_monitor test) || true ;;
              3) (cmd_monitor enable) || true ;;
              4) (cmd_monitor disable) || true ;;
              *) ;;
            esac ;;
          2) (cmd_update apply) || true ;;
          3)
            if [[ $cur_bbr == 3 ]]; then
              ok "当前已启用 BBRv3 加速，已是最佳状态，无需操作。"
            else
              printf '\n说明：安装 XanMod LTS 内核（6.18.67-x64v1-xanmod1）以启用 BBRv3 拥塞控制，自检通过自动固化，异常重启自动回退原内核。\n'
              if confirm_yn "确认下载并安排下次重启试启用 BBRv3（异常会自动回退原内核）？" n; then
                (cmd_tune bbrv3 enable) || true
              fi
            fi ;;
          4)
            printf '\n  1. 一键修复服务与配置  2. 回滚到上次升级前  3. 立即备份配置  0. 返回\n'
            local ract=''; IFS= read -r -p '选择操作 [0-3]: ' ract || true
            ract=$(trim_input "$ract")
            case $ract in
              1) (cmd_recover) || true ;;
              2) (cmd_update rollback) || true ;;
              3) (cmd_backup) || true ;;
              *) ;;
            esac ;;
          5) (cmd_uninstall) || true ;;
          *) ;;
        esac
        panel_pause ;;
      0) return 0 ;;
      *) printf '无效选项，请输入 0-5。\n' ;;
    esac
  done
}

run_self_test() {
  python3 -I - <<'PY'
import sys
assert sys.version_info >= (3, 9)
print('SELF_TEST_PY_OK')
PY
  py_web_config limits --ram-mb 1024 >/dev/null
  py_nginx_web render-map >/dev/null
  py_cf_acme check-wildcard --fqdn a.example.com --root example.com >/dev/null
  py_web_quality --dir /tmp/tdh-web-selftest-nonexistent summary >/dev/null
  py_web_monitor --dir /tmp/tdh-web-selftest-nonexistent status >/dev/null
  py_web_update plan-backup --dir /tmp/tdh-web-selftest-nonexistent >/dev/null
  printf 'TELEMT_WEB_SELF_TEST_OK v%s\n' "$TDH_WEB_VERSION"
}

main() {
  local cmd=${1:-panel}
  shift || true
  case $cmd in
    panel)
      if [[ ! -f $TDH_WEB_STATE && $EUID -eq 0 && -t 0 ]]; then
        cmd_install "$@"
      elif [[ -f $TDH_WEB_STATE && ! -t 0 && $EUID -eq 0 ]] && grep -q '^WEB_PHASE=ready$' "$TDH_WEB_STATE" 2>/dev/null; then
        cmd_upgrade "$@"
      else
        panel_main_menu
      fi ;;
    install)       cmd_install "$@" ;;
    upgrade)       cmd_upgrade "$@" ;;
    diag-waterfall) cmd_diag_waterfall "$@" ;;
    links)         cmd_links "$@" ;;
    user)          cmd_user "$@" ;;
    check)         cmd_check "$@" ;;
    speed)         cmd_speed "$@" ;;
    quality)       cmd_quality "$@" ;;
    cert)          cmd_cert "$@" ;;
    decoy)         cmd_decoy "$@" ;;
    monitor)       cmd_monitor "$@" ;;
    rotate-domain) cmd_rotate_domain "$@" ;;
    backup)        cmd_backup "$@" ;;
    restore)       cmd_restore "$@" ;;
    recover)       cmd_recover "$@" ;;
    tune)          cmd_tune "$@" ;;
    update)        cmd_update "$@" ;;
    status)        cmd_status "$@" ;;
    auto-maintain) cmd_auto_maintain "$@" ;;
    uninstall)     cmd_uninstall "$@" ;;
    --confirm-bbr) confirm_bbr_kernel ;;
    --version|-v)  printf 'telemt-web %s (core %s)\n' "$TDH_WEB_VERSION" "$TDH_WEB_CORE_VERSION" ;;
    --self-test)   run_self_test ;;
    *)             die "未知命令：${cmd}（可用：install|upgrade|diag-waterfall|links|user|check|speed|quality|cert|decoy|monitor|rotate-domain|backup|restore|recover|tune|update|status|auto-maintain|uninstall|--self-test）" ;;
  esac
}

if [[ ${TDH_WEB_SOURCE_ONLY:-0} != 1 ]]; then
  main "$@"
fi

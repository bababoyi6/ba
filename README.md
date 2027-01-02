# Telemt WEB v3.2.1 一键安装与无损升级

全新独立 **Telegram 官方原生 WEB 代理** 一键部署与无损维护工具（定制核心 `Telemt 3.5.18+tdh.web4`），面向 **Debian 13 x86_64**、**纯 IPv4 VPS** 与 **全官方 Telegram 客户端（iOS / Android / Windows / macOS / Linux）**。

## 一键无损升级（从 `v3.2.0` / `v3.1.0` / `v3.0.x` 升级至 `v3.2.1`）

**100% 保留原有 `tg://webproxy` 代理链接、用户密钥、配额、域名、证书、伪装站及监控配置**，升级前自动创建原子快照，失败自动回滚：

```bash
bash -c 'set -euo pipefail; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.2.1/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "90d0c5389db4a577ee56f799ed05ad0935c6371edbdef070652593407f1bb97d" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" upgrade'
```

## 全新一键安装（Debian 13 x86_64）

先在任意 DNS 面板（含 Cloudflare 灰云 / 仅 DNS）把域名 A 记录指向本机公网 IPv4，再执行（**零 Cloudflare API Token**）：

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt WEB] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if [[ $(uname -m) != x86_64 ]]; then echo "[Telemt WEB] 目前仅支持 x86_64 架构。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt WEB] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt WEB] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt WEB] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt WEB] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.2.1/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "90d0c5389db4a577ee56f799ed05ad0935c6371edbdef070652593407f1bb97d" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" install'
```

## v3.2.1 核心升级要点（定制核心 `Telemt 3.5.18+tdh.web4`）

- **桥接页真正落入 TCP IW10 单飞行窗**：
  - 核心 `Permissions-Policy` 由 `465 B` 精简至 `60 B`，总响应头压至 `774 B`；桥接页脚本精简并合并为单一 `<script nonce=...>`。
  - Nginx 仅对桥接入口（`location = /` 或 `location = /<base_path>/`）启用缓冲并提升至 `gzip_comp_level 9` / `brotli_comp_level 9`（`/api/v1/*` 与 WebSocket 仍保持 `proxy_buffering off` 零额外缓冲）。
  - 实测线长：`gzip` **`13,432 B + 774 B = 14,206 B <= 14,480 B`**（MTU 1500 IW10 达标）；`br` **`13,012–13,052 B + 774 B = 13,786–13,826 B <= 13,880 B`**（MSS 1440 与 MTU 1500 IW10 双达标）。
- **双向抗指纹填充（`Patch 8` + `X-Client-Trace`）**：
  - 下行桥接 HTML 随机长度注释（`32–144 B`）+ 已认证载体随机 `Server-Timing`；上行新增随机分段十六进制 `X-Client-Trace`（`17–53` 字符，重试复用同一值，不触发凭据扫描，不作用于伪装站）。
- **真 XanMod LTS BBRv3 安全试启动引擎**：
  - `a tune bbrv3 [status|enable|confirm|stock-once|revert]` 完整移植并实机验证 XanMod LTS `6.18.67-x64v1-xanmod1`（SHA-256 锁定 + `grub-reboot` 一次性试启动 + `telemt-web-bbr-confirm.service` 自检固化，异常重启自动回退原内核）。
- **TLS 1.3 会话复用审计修复 & 票据轮换加固**：
  - `a check` 与 `a diag-waterfall` 在读取首个 `HEAD /` 响应后捕获 TLS 1.3 post-handshake `NewSessionTicket`（实测 `会话复用=是`），并正确报告 `br` 与 `gzip` 线长。
  - 2 小时滚动 3-key TLS Session Ticket 轮换脚本显式保持 `0640 root:www-data`。
- **完整延续 `v3.2.0` 全部优势**：
  - `Patch 7` 投机预握手、`Patch 9` `WINDOW` 聚合（消除 R11 提前弹出 `/down`）、`Patch 10` HTTP `3 ms` 自适应微聚合（WS `0 ms`）；默认 `X25519:prime256v1:secp384r1` 消除大包分片；`>= 15 KB` 四风格独立零 Cookie 静态伪装站；`monitor tick` 新增 `mem_pct`、`swap_pct`、`nginx_502`；`a update rollback` 原子回滚。

> 安装完成后输入 `a` 打开控制面板。旧版 **v2.7.1** MTProxy FakeTLS 脚本仍保留在 `v2.7.1` 标签与 `main/telemt-dual-hop.sh`，与 v3.x 目录（`/etc/telemt-web/`、`telemt-web.service`）完全隔离，互不干扰。

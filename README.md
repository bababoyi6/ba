# Telemt WEB v3.2.0 一键安装与无损升级

全新独立 **Telegram 官方原生 WEB 代理** 一键部署与无损维护工具（定制核心 `Telemt 3.5.18+tdh.web3`），面向 **Debian 13 x86_64**、**纯 IPv4 VPS** 与 **全官方 Telegram 客户端（iOS / Android / Windows / macOS / Linux）**。

## 一键无损升级（从 `v3.1.0` / `v3.0.x` 升级至 `v3.2.0`）

**100% 保留原有 `tg://webproxy` 代理链接、用户密钥、配额、域名、证书、伪装站及监控配置**，升级前自动创建原子快照，失败自动回滚：

```bash
bash -c 'set -euo pipefail; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.2.0/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "3319948239372bfe34b871e0866ba541df5ef87b025d4b42d8bb4784082de70e" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" upgrade'
```

## 全新一键安装（Debian 13 x86_64）

先在任意 DNS 面板（含 Cloudflare 灰云 / 仅 DNS）把域名 A 记录指向本机公网 IPv4，再执行（**零 Cloudflare API Token**）：

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt WEB] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if [[ $(uname -m) != x86_64 ]]; then echo "[Telemt WEB] 目前仅支持 x86_64 架构。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt WEB] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt WEB] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt WEB] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt WEB] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.2.0/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "3319948239372bfe34b871e0866ba541df5ef87b025d4b42d8bb4784082de70e" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" install'
```

## v3.2.0 核心升级要点

- **定制核心 `Telemt 3.5.18+tdh.web3`（10 项核心补丁，全套 CI 验证通过）**：
  - **Patch 7 投机预握手 + Android 自适应轮询**：桥接页加载即发起 `POST /api/v1/session`，消除首连串行等待；Android `4/10/25 ms` 快速探测；页面关闭自动 `DELETE` 清理。
  - **Patch 8 抗包长填充**：桥接 HTML `64–320 B` 随机注释 + 已认证载体响应随机 `Server-Timing`（严格不作用于伪装站/未认证路径），压缩后仍稳守 TCP IW10 单飞行窗。
  - **Patch 9 `WINDOW` 信用合并（消除 R11 提前弹出 `/down`）**：`262,144 B` 阈值并搭便车随真实 `DATA`/`CLOSE`/`PONG` 捎带下发，彻底消除 `https`/`https-lanes` 每次首包多余的 1 个 RTT。
  - **Patch 10 HTTP 自适应微合并（默认 `3 ms`）**：仅作用于 HTTP 长轮询小包，WebSocket 保持 `0 ms` 零延迟。
- **全双工 `websocket` 优先 & 传输层去抖动**：
  - 默认载体顺序调整为 `websocket → https-lanes → https`；实机生效 `tc fq` + `tcp_fastopen = 0` + `tcp_notsent_lowat = 16384` + `tcp_keepalive_time = 45`。
  - 默认强制 `X25519:prime256v1:secp384r1`（覆盖 `default_server`，消除 OpenSSL 3.5 大包 `X25519MLKEM768` 分片；可按需 `a tune pq-tls on` 切换）。
  - Nginx `upstream keepalive 128` + `keepalive_timeout 45s` 对齐核心 `120s`，消除竞态 `502`；2 小时滚动 3-key TLS Session Ticket 轮换。
- **9 向量防探测审计与镜像伪装站**：
  - 新增第 8/9 向量（零 `Set-Cookie` 毒化、TLS 复用与 Keep-Alive 卫生）及 `a diag-waterfall` 毫秒瀑布诊断。
  - 新增 Tier-2 本地 `16 MiB` 去 Cookie 静态缓存镜像伪装（`a decoy switch-mirror <https-url>`），反 SSRF、默认不改变已部署伪装站。
- **1c1G 低内存优化与原子回滚**：1 GiB 档位单 IP 上限提升至 `32` 会话 / `64` 引导凭据，空闲内存较 `v3.1.0` 进一步降低；支持 `a update rollback` 一键回滚。

> 安装完成后输入 `a` 打开控制面板。旧版 **v2.7.1** MTProxy FakeTLS 脚本仍保留在 `v2.7.1` 标签与 `main/telemt-dual-hop.sh`，与 v3.x 目录（`/etc/telemt-web/`、`telemt-web.service`）完全隔离，互不干扰。

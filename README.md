# Telemt WEB v3.1.0 一键安装

全新独立 **Telegram 官方原生 WEB 代理** 一键部署与管理工具（定制核心 `Telemt 3.5.18+tdh.web2`），面向 **Debian 13 x86_64**、**纯 IPv4 VPS** 与 **全官方 Telegram 客户端（iOS / Android / Windows / macOS / Linux）**。

在全新 Debian 13 上用 `root` 登录 SSH，**先在任意 DNS 面板（含 Cloudflare 灰云 / 仅 DNS）把域名 A 记录指向本机公网 IPv4**，然后复制整行命令运行（**零 Cloudflare API Token**）：

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt WEB] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if [[ $(uname -m) != x86_64 ]]; then echo "[Telemt WEB] 目前仅支持 x86_64 架构。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt WEB] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt WEB] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt WEB] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt WEB] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.1.0/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "d3fa012496e39e74ac4c6ba97771ec0ea901d42f1f9b0a2f963342720b50c821" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.0 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" install'
```

## v3.1.0 核心特性

- **定制核心 `Telemt 3.5.18+tdh.web2`（IW10 单飞行窗 + 回环 `TCP_NODELAY`）**：无损压缩内置桥接 JS（`68.1 KB → 40.8 KB`，Brotli `13.2 KB` / Gzip `13.6 KB`，双双进入 `< 14.48 KB` TCP IW10 单次往返），保留全部 29 项上游行为测试通过，叠加回环 `TCP_NODELAY`、控制帧优先公平调度与防节拍器抖动。
- **高并发会话 & 零警告运维**：单用户默认配额升级为 `24` 会话 / `512` 流（自动平滑升级旧用户），`nftables.service` 启用并自检重启安全，Nginx 零警告，可选 `a tune http3 on|off`（默认关闭），手动 `a cert renew` 秒级执行。

- **首连极速优化（First-Connect Turbo）**：默认载体调整为 HTTP/2 原生 `https-lanes` 优先（省去额外 TCP+TLS+WebSocket Upgrade 往返，保留 `https` 兼容原生 iOS），开启 `carrier_probe_coalesce_ms = 5`（合并 `OPEN+DATA` 省 1 RTT）、`Brotli` / `gzip_comp_level 6` 仅压缩文本桥接页（不压缩二进制代理流）、TLS 1.3 `X25519MLKEM768` + 1 小时 `ssl_session_tickets on` 会话复用与 `http2_max_concurrent_streams 256`。

- **Debian 13 实机兼容修复**：移除 `00-telemt-web-map.conf` 中与 Debian 默认 `nginx.conf` 重复的 `server_tokens off;` 指令（保留各 `server {}` 块独立关闭），并完善 `nginx -t` 失败时的原子回滚。

- **极致隐蔽与抗探测加固**：启用 OpenSSL 3.5 自动混合后量子密钥交换（`ssl_ecdh_curve auto`）、伪造 `Host` 头直接返回 `421` 零默认页暴露、`error_log ... error` 降噪、Nginx `LimitNOFILE=65535` + `worker_connections 4096` 与 16 MiB（低内存 8 MiB）高 BDP TCP 缓冲；体检新增第 7 项伪造 `Host` 隔离审计。

- **数字选择伪装页面 & 零二维码纯净链接**：安装时与控制面板（`a` → `5` → `4`）均支持 `1-5` 数字选择独立静态伪装站风格，切换时自动清理旧文件且 443 零中断；仅输出干净的 `tg://webproxy` 与 `https://t.me/webproxy` 链接，不展示二维码、不安装 `qrencode`。
- **零冲突 HTTP-01 自动签发**：签发/续期证书前自动移除并释放 Debian 默认 Nginx 站点对 TCP 80 的占用（已有 443 站点时仅平滑 reload，零中断），失败时确保立即重新关闭 TCP 80；支持 `--keep-until-expiring` 幂等重跑。

- **零 Cloudflare API Token 默认安装**：内置灰云（DNS-Only）解析自动预检；`nftables` / `ufw` 平时彻底关闭 TCP 80，仅在 Certbot 签发/续期 HTTP-01 ECDSA P-384 证书时短暂开放约 10 秒后立即清空关闭，443 零中断。
- **进阶可选 Cloudflare DNS-01 通配符模式**：`sudo a` 或 `--cert-mode cf-wildcard --root-domain example.com` 可启用通配符证书（代理子域名不进 CT 日志、支持 60 秒免重签换域逃生）。
- **4 套结构完全不同的独立静态伪装站**：`journal` / `studio` / `atelier` / `archive`（随机 DOM、CSS 路径、配色、路由与内联 SVG 图标，零外部脚本、零 CDN、零 Service Worker），亦支持自有静态站目录。
- **定制核心 `Telemt 3.5.18+tdh.web1`**：安装器自动从 GitHub Release 下载并严格校验压缩包与二进制双重 SHA-256；集成 iOS 控制帧优先公平调度、向下有界随机抖动、Decoy 指纹净化与高 RTT Linux TCP 自动缓冲。
- **安全与日常运维**：Nginx 7 条硬铁律（`access_log off`、零缓冲、零重试、未知 SNI 拒绝握手、零 Oracle）、零 Linux Capabilities 运行、BBR + `fq`、低内存 1 GiB swap 保护、5 分钟本地巡检与可选 TG Bot 告警（泄露 / 静默封锁 / 证书到期 / 日周报）；安装后输入 `a` 打开控制面板。

> 旧版 **v2.7.1** MTProxy FakeTLS 脚本仍保留在 `v2.7.1` 标签与 `main/telemt-dual-hop.sh`，与 v3.0 目录（`/etc/telemt-web/`、`telemt-web.service`）完全隔离，互不干扰。

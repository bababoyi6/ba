# Telemt WEB v3.2.2 一键安装与无损升级

全新独立 **Telegram 官方原生 WEB 代理** 一键部署与自动维护工具（定制核心 `Telemt 3.5.18+tdh.web4`），面向 **Debian 13 x86_64**、**纯 IPv4 VPS** 与 **全官方 Telegram 客户端（iOS / Android / Windows / macOS / Linux）**。

## 一键无损升级（从 `v3.2.x` / `v3.1.0` / `v3.0.x` 升级至 `v3.2.2`）

**100% 保留原有 `tg://webproxy` 代理链接、用户密钥、配额、域名、证书、伪装站及监控配置**；从 `v3.2.1` 升级至 `v3.2.2` **零重启、零闪断**，升级前自动创建原子快照，失败自动回滚：

```bash
bash -c 'set -euo pipefail; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.2.2/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "c12f0250bd94014f66b7a73359d9ece84b8ff66810aac226aa4f3d8f088c1e13" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" upgrade'
```

## 全新一键安装（Debian 13 x86_64）

先在任意 DNS 面板（含 Cloudflare 灰云 / 仅 DNS）把域名 A 记录指向本机公网 IPv4，再执行（**零 Cloudflare API Token**）：

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt WEB] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if [[ $(uname -m) != x86_64 ]]; then echo "[Telemt WEB] 目前仅支持 x86_64 架构。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt WEB] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt WEB] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt WEB] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt WEB] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v3.2.2/telemt-web.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "c12f0250bd94014f66b7a73359d9ece84b8ff66810aac226aa4f3d8f088c1e13" "$tmp" | sha256sum --check; grep -Fqx "# Telemt WEB v3.2 — Standalone Native Telegram WEB Proxy Manager (Debian 13 x86_64)" "$tmp"; bash -n "$tmp"; as_root bash "$tmp" install'
```

## v3.2.2 更新亮点（全自动托管 + 极简大白话面板）

- **极简 5 项状态总览面板（输入 `a` 秒开）**：
  - 顶部直显 **运行状态、域名与证书剩余天数、在线连接数与启用用户、30分/24小时/7天线路健康、内存/硬盘/BBR 加速、后台托管状态**。
  - 主菜单精简为 5 个大白话入口：`1. 查看代理链接`、`2. 管理用户`、`3. 一键体检`、`4. 换域名 / 换伪装站`、`5. 系统维护`、`0. 退出`。所有底层调优命令（`a tune ...` 等）仍保留给脚本/CLI 使用。
- **后台每 5 分钟全自动维护引擎（`a auto-maintain`）**：
  - **服务自愈**（限流每小时最多 2 次）：异常自动拉起 `nginx` / `telemt-web.service`。
  - **网络参数守护**：自动恢复 `tc fq` 队列调度与 BBR / `TFO=0` / `lowat=16384`。
  - **TLS 票据轮换守护**：自动保持 3-key 滚动轮换与 `0640 root:www-data`。
  - **过期用户自动清理**：自动停用过期账号并零中断热重载。
  - **证书续期守护**：剩余 `< 21` 天自动触发续期（24 小时防抖）。
  - **备份自动瘦身**：仅保留最近 10 份备份快照，避免占满小盘。
  - **质量采样与 TG 告警**：同步记录四窗口质量数据并触发泄露/断崖/内存/502 告警。
- **延续 `v3.2.1` + `Telemt 3.5.18+tdh.web4` 全部性能与隐蔽性**：
  - 桥接页实测落入 TCP IW10 单飞行窗（`gzip` 达标 MTU 1500，`br` 双达标 MSS 1440 & MTU 1500）。
  - 双向抗指纹填充（`Patch 8` + `X-Client-Trace`）、`Patch 7` 投机预握手、`Patch 9` `WINDOW` 聚合、`Patch 10` HTTP `3 ms` 微聚合（WS `0 ms`）、真 XanMod LTS `6.18.67-x64v1-xanmod1` BBRv3 引擎、`>= 15 KB` 独立零 Cookie 伪装站。

> 安装完成后输入 `a` 查看状态与链接即可，其余全部交给后台自动托管。旧版 **v2.7.1** MTProxy FakeTLS 脚本仍保留在 `v2.7.1` 标签与 `main/telemt-dual-hop.sh`，与 v3.x 目录（`/etc/telemt-web/`、`telemt-web.service`）完全隔离。

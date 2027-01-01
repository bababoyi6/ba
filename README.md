# Telemt 一键安装 · v2.7.0

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.7.0/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "2d87516c5474e8d4a9d583056b810c37f9c7183bc9704aac00ff898a4f04096a" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## v2.7.0 更新

- **真实应答检查（`a probe` / 面板 `5 → 4`）**：经本机代理按官方三记录 FakeTLS 边界并发探测 **DC1、DC2、DC5（新加坡/亚洲主力）** 的真实 MTProto 应答（启用 `TCP_NODELAY`，瞬态抖动自动复查 1 次），不触碰公网第三方或暴露密钥。
- **本机 30 分钟质量窗口（`a quality` / 面板 `5 → 3`）**：仅保存脱敏数字聚合指标（权限 `0600`），可选开启每分钟 3 秒本机定时采样（默认关闭），`a speed` 自动追加趋势与分段瓶颈归因。
- **低延迟网络调优（支持升级热刷新）**：升级 `tcp_keepalive`（`120s/15s×4`）降低国内运营商 CGNAT 空闲断连，新增 `tcp_fin_timeout=15`、`tcp_notsent_lowat=131072`（控制 BBR 发送队列积压）、`tcp_ecn=0`；`a update` 仅对受管规则文件无重启热刷新，不中断现有连接。
- **防探测加固与拟真伪装站**：本地 Nginx 伪装站新增 80 端口 `default_server` 静默丢弃块（`return 444`），防止裸 IP / 错 Host 扫描泄露跳转；`/assets/` 增加 24 小时缓存头，页脚使用自然版本号样式；延续双子域名独立双链接（`failover + splice`）、EC-384 SAN 证书与默认 `TLS_TICKETS=0`（严格 3 记录 FakeTLS 兼容官方客户端）。
- **运维与安全修复**：强化跨进程 `/proc/net/tcp*` 排空保护、前向迁移方向校验、自定义网卡/队列保留、A 线溢流容量精确统计，以及事务化旧 TLS 票据维护（`a tls-check --maintenance` / 面板 `5 → 5`）。

## 控制面板（`a`）

极简 8 项高频直达操作，进阶命令行子命令全部保留：

- **1. 查看代理链接**（配对中为「继续配对」，后端为「查看配对回执」）
- **2. 实时测速**（含近 30 分钟趋势对比）
- **3. 配置 / 更换伪装域名**（单机与入口显示，配好自动做 7 向量检查）
- **4. TG Bot 监控**
- **5. 故障检查 / 重启服务**（含 30 分钟线路质量、Telegram 应答检查与按需 TLS 维护）
- **6. 检查更新**
- **7. 卸载代理**
- **8. 重装 Debian 13**（确认后自动清理待完成的内核试启动状态并默认生成 `root` + 16 位随机强密码）

已有 v2.x 节点直接运行 `sudo a update` 即可签名平滑升级到 v2.7.0（保留全部现有配置与运行中连接；若旧节点仍有 `TLS_TICKETS=1|2`，按 `a status` 提示在维护窗口处理）。

# Telemt 一键安装 · v2.6.0

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.6.0/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "628f47c680b08f3400f2c374ae46cd039717700fd3a787488e181f82266cddf0" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## v2.6.0 更新

- **双子域名独立双链接（`failover` + `splice`）**：三机中转同走 TCP 443，支持多级子域名与智能兄弟域名提示；单张 Let's Encrypt EC-384 SAN 证书同时覆盖线路 A / 线路 B 两个域名；Cloudflare 提示统一为「仅 DNS（灰云），TTL 自动」。
- **拟真多文件伪装站与 Nginx 加固**：内置 4 套按域名确定性选取的静态站模板（`index.html`、`assets/style.css`、`404.html`、`robots.txt`、`favicon.svg`），彻底告别固定 3 行英文模板；Nginx 同步启用 `gzip`、自定义 404、`Strict-Transport-Security` 与 `Referrer-Policy`。
- **真机冷重启验证与诊断闭环**：修复 `wg-quick` `ExecStartPost` 在 systemd 下的转义警告（改调 `--apply-wg-offload`，重启/重载后 `rx-udp-gro-forwarding: on` 稳定生效且零警告）；`ethtool` 改为全角色基础依赖；`diagnose` 新增入口与单机本地 Nginx 状态与证书剩余天数（`< 7` 天告警）检查；优化 `a route status` 输出；默认关闭伪造 `NewSessionTicket`（`TLS_TICKETS=0`），严格返回 3 条 TLS 记录兼容官方 Telegram 手机/电脑客户端。

## 控制面板（`a`）

极简 8 项高频直达操作，底层优化（PMTU、低内存自动 Swap、UDP GRO 持久化、当前网卡 `fq` 队列、双线路 `failover + splice`、兼容环境 BBRv3 安全试启动）均在安装时全自动应用；进阶命令行子命令全部保留：

- **1. 查看代理链接**（配对中为「继续配对」，后端为「查看配对回执」）
- **2. 实时测速**
- **3. 配置 / 更换伪装域名**（单机与入口显示，配好自动做 7 向量检查）
- **4. TG Bot 监控**
- **5. 故障检查 / 重启服务**
- **6. 检查更新**
- **7. 卸载代理**
- **8. 重装 Debian 13**（确认后自动清理待完成的内核试启动状态并默认生成 `root` + 16 位随机强密码）

已有 v2.x 节点直接运行 `sudo a update` 即可签名平滑升级到 v2.6.0（保留全部现有配置与运行中连接）。

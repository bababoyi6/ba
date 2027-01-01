# Telemt 一键安装 · v2.7.1

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.7.1/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "87074bd88b30fb9c06df236dcaa16163f8135b0c1715e4c836062799ffb101cf" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## v2.7.1 更新

- **修复全部不连续菜单编号与角色提示**：后端主面板改为连续 `1..7, 0`（质量与 TLS 维护提示对应 `面板 4 → 3` / `4 → 4`），入口/单机保持 `1..8, 0`（`面板 5 → 3` / `5 → 4` / `5 → 5`），同步修复健康菜单、异常恢复菜单、全新安装向导（`x86_64: 1..3, 0` / `aarch64: 1..2, 0`）和双后端已配对重试菜单（`1, 0`）。
- **双域名独立伪装站**：本地 Nginx 为每个域名渲染独立 `server {}` 块与独立静态根目录（主站拦截 `/sites/`），按子域名前缀智能匹配不同模板与配色（如 `docs.` 呈现 *Developer Docs*、`status.` 呈现 *Service Status*），确保两个链接访问呈现的网站内容、样式、图标与 404 页面完全不同。
- **从 `v2.7.0` 直接无损升级**：运行 `sudo a update` 即可升级——**0 次 HAProxy 重载、0 次 Telemt 重启、0 断连**；受管 Nginx 伪装站会自动生成双站点并执行 `nginx -t` 校验（失败自动回滚）后平滑重载，不覆盖自定义 Nginx 配置。

## 延续的 v2.7.0 核心能力

- **真实应答检查（`a probe`）**：并发探测 **DC1、DC2、DC5** 的真实 MTProto 应答（严格 3 记录 FakeTLS，`TCP_NODELAY`，瞬态抖动自动复查 1 次）。
- **本机 30 分钟质量窗口（`a quality`）**：脱敏纯数字聚合记录（`0600`），默认关闭后台采样；`a speed` 自动追加趋势与分段瓶颈归因。
- **低延迟调优**：`tcp_keepalive`（`120s/15s×4`）、`tcp_fin_timeout=15`、`tcp_notsent_lowat=131072`、`tcp_ecn=0`（升级自动热刷新受管 sysctl）。
- **防探测加固**：80 端口 `default_server` 静默丢弃（`return 444`）、`/assets/` 缓存头、自然版本号页脚、双子域名独立双链接（`failover + splice`）、EC-384 SAN 证书及默认 `TLS_TICKETS=0`。

已有 v2.x 节点直接运行 `sudo a update` 即可签名平滑升级到 v2.7.1。

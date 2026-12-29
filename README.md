# Telemt 一键安装 · v2.5.2

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.5.2/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "cc8dc21f8e1538dc2e21ffedf434fab606d5013b733538cafd6ad506ac484eb4" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## v2.5.2 更新

- **适配新版 `acme.sh`（默认 EC-384）**：Let's Encrypt 自动签发（HTTP-01 与 Cloudflare DNS API）均改为 `--keylength ec-384 --server letsencrypt`，Nginx `ssl_ecdh_curve` 增加 `secp384r1`。
- **修复 `umask 077` 权限继承导致 HTTP-01 验证失败**：对 `apt-get`、`.well-known/acme-challenge` 目录创建（含已存在的 `.well-known`）、`get.acme.sh` 与 `acme.sh --issue -w` 局部切回 `umask 022`，保留 `/root/.acme.sh` 私密权限 `0700`。
- **加固 `sudo`、Nginx 与回滚清理**：为 `get.acme.sh` 与所有 `acme.sh` 调用显式设置 `HOME=/root`；两种签发模式统一禁用默认站点并在失败时恢复；续期重载改为 `systemctl try-reload-or-restart nginx`；回滚开始时清除 `ERR` 陷阱并覆盖部分创建的伪装目录（恢复 `a decoy status` 仅在 `decoy.managed` 存在时读取）。

## 控制面板（`a`）

极简 8 项高频直达操作，底层优化（PMTU、1 GiB Swap、UDP GRO、入口 `spillover 70% + splice`、兼容环境 BBRv3 安全试启动）均在安装时全自动应用；进阶命令行子命令（`a route`/`a splice`/`a pmtu`/`a bbr-*`/`a stealth`/`a decoy`/`a upstream`/`a core-*` 等）全部保留：

- **1. 查看代理链接**（配对中为「继续配对」，后端为「查看配对回执」）
- **2. 实时测速**
- **3. 配置 / 更换伪装域名**（单机与入口显示，配好自动做 6 向量检查）
- **4. TG Bot 监控**
- **5. 故障检查 / 重启服务**
- **6. 检查更新**
- **7. 卸载代理**
- **8. 重装 Debian 13**（确认后自动清理待完成的内核试启动状态并默认生成 `root` + 16 位随机强密码）

已有 v2.x 节点直接运行 `sudo a update` 即可签名平滑升级到 v2.5.2（v2.5.1 → v2.5.2 入口零重载，保留全部现有配置与策略）。

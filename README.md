# Telemt 一键安装 · v2.5.0

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.5.0/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "1df6f0ac45e00c7d7bab9d6b3963c489fd42e989dae985dc7692822de256aabd" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## v2.5.0 更新

- **极简控制面板**：将 `a` 控制面板精简为 8 项高频直达操作（移除多余子菜单；后端自动隐藏域名设置；「2. 实时测速」一键直达）。
- **安装时全自动优化**：PMTU 黑洞探测（全角色）、入口兼容时自动安排 BBRv3 安全试启动（可加 `--stock-kernel` 跳过）、入口向导默认 `spillover 70% + splice`、1 GiB Swap、UDP GRO 全部改为安装时自动应用，不再堆在面板里。
- 已有进阶命令行子命令（`a route`、`a splice`、`a pmtu`、`a bbr-*`、`a stealth`、`a decoy`、`a upstream`、`a core-*` 等）全部保留。

## 安装向导（小白友好）

首次运行直接进入交互式安装向导，可一键选择：

1. **单机直连（1 台 Debian 13 x86_64）**：
   - 自动进入**域名伪装向导**：粘贴域名（自动清理 `https://`、空格和路径）→ 实时检测 DNS A 记录与 Cloudflare 小黄云（灰云仅 DNS，TTL 60s）→ 默认推荐免 Token 的 **Let's Encrypt HTTP-01 自动申请证书**（也支持 Cloudflare DNS API）；也可选默认 `apple.com` 快速安装。
   - 自动完成 1 GiB Swap、PMTU 黑洞探测与兼容环境 BBRv3 安全试启动（也可选保留当前内核）。
2. **三机中转（入口 + 两台后端）**：
   - 入口走同一套域名伪装向导，一键按推荐最优配置（`spillover 70% + splice` + Swap + PMTU + UDP GRO + 兼容时 BBRv3）完成安装，无需再手动选调度策略。
   - 生成的加入码自动同步伪装域名与内网 Nginx 端口到两台后端。

## 控制面板（`a`）

- **1. 查看代理链接**（配对中为「继续配对」，后端为「查看配对回执」）
- **2. 实时测速**
- **3. 配置 / 更换伪装域名**（单机与入口显示，配好自动做 6 向量检查）
- **4. TG Bot 监控**
- **5. 故障检查 / 重启服务**
- **6. 检查更新**
- **7. 卸载代理**
- **8. 重装 Debian 13**（确认后自动清理待完成的内核试启动状态并默认生成 `root` + 16 位随机强密码）

已有 v2.x 节点直接运行 `sudo a update` 即可签名平滑升级到 v2.5.0，现有连接与策略保持不变。

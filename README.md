# Telemt 一键安装 · v2.4.1

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.4.1/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "40a6cb90adb10204e145cb10c879ebb63efe5504773007da2bb2f049e7bff1a2" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## v2.4.1 更新

- **重装 Debian 13 可靠性修复**：在用户明确确认重装（输入 `y`）后，自动清理待完成的 BBRv3 内核试启动与 GRUB `next_entry`，不再阻塞重装；默认生成 `root` + 16 位随机强密码并通过 `--username root --password` 传入 `reinstall.sh`，无需再按回车确认用户名与密码。

## 安装向导（小白友好）

首次运行直接进入交互式安装向导，可一键选择：

1. **单机直连（1 台 Debian 13 x86_64）**：
   - 自动进入**域名伪装向导**：粘贴你的域名（自动清理 `https://`、空格和路径）→ 实时检测 DNS A 记录与 Cloudflare 小黄云（灰云仅 DNS，TTL 60s）→ 默认推荐免 Token 的 **Let's Encrypt HTTP-01 自动申请证书**（也支持 Cloudflare DNS API）。
   - 若暂未准备域名，也可选默认 `apple.com` 快速安装，后续随时在控制面板第 2 项一键切换。
   - 兼容的 KVM/QEMU 新装默认安排 XanMod LTS 6.18.67（BBRv3）试启动，重启后运行 `a bbr-status` 核实；也可选择保留当前内核。
2. **三机中转（入口 + 两台后端）**：
   - 入口先走同一套**域名伪装向导**，默认推荐 **`spillover 70%` + `splice`**（LA 2G 主扛，超阈值自动溢流 NY 1G，社区只需一个固定链接）。
   - 生成的加入码（Join Code）自动携带伪装域名与内网 Nginx 端口，后端 A/B 粘贴加入码后全自动对齐伪装配置，无需手敲参数。

## 控制面板与日常管理

输入 `a` 打开全新的仪表盘控制面板，顶部实时显示节点角色、CPU/内存/Swap、代理状态、伪装域名与证书剩余天数、后端健康、分流/splice 策略、BBRv3 与监控状态：

- **1. 查看 / 复制代理链接**（配对中显示「继续配对」，后端显示「查看配对回执」）
- **2. 域名伪装与防封锁中心**：一键配置/更换自有域名与本地 Nginx 伪装站、运行 6 向量主动探测自检、查看证书有效期、切换非 TLS 平滑回落、恢复默认 `apple.com`
- **3. 性能与线路优化中心**：BBRv3 试启动/查看/回退、1 GiB Swap、分流策略、HAProxy `splice`、PMTU 黑洞探测、UDP GRO 加速、上游模式切换、核心版本维护
- **4. 实时测速与网络诊断**：实时速度与瓶颈自动归因、综合诊断、TLS 1.3 检查、性能采样
- **5. TG Bot 监控** / **6. 节点维护与故障恢复** / **7. 检查更新 / 版本回退** / **8. 卸载代理** / **9. 重装 Debian 13**

已有 v2.x 节点直接运行 `sudo a update` 即可签名平滑升级到 v2.4.1，现有连接与策略保持不变。

## 重装 Debian 13（清空系统盘）

首次菜单和已安装的面板均选「9. 重装 Debian 13」。只在需要清盘时使用。请先异地备份并确认可以使用服务商控制台。输入 `y` 后自动清理待完成的内核试启动状态并生成 `root` + 16 位随机强密码，随后调用 [bin456789/reinstall](https://github.com/bin456789/reinstall)（固定版本并校验）。请先记录终端输出的 `Username: root` 与 `Password:` 再手动重启；重启前可用工具提示的 `reset` 命令取消。

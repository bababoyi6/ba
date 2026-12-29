# Telemt 一键安装 · v2.3.0

在全新 Debian 13 上用 root 登录 SSH，复制整行命令。缺少 curl 和 CA 证书时会自动安装。下载后先校验 SHA-256。已有 v1.x 的服务器请继续使用原管理器，本版不迁移旧配置。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v2.3.0/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "db67ad062aab3d2892ec2ca8f53f0ecaeb286c5c9a7f325c02e403b2fb81b2aa" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## 单机直连

一台 Debian 13 x86_64 VPS，需公网 IPv4、至少 1 vCPU、768 MiB 内存及空闲 TCP 443 和 19091。安全组只需为代理放行 TCP 443。安装结束后复制代理链接，妥善保管。

- 选择 **1 台** → **按推荐配置安装**，兼容的 KVM/QEMU 新装默认准备 XanMod LTS 6.18.67（BBRv3）。当前内核可立即提供服务。看到试启动提示后，请在合适的时间重启 VPS，再用 `a bbr-status` 查看实际版本。试启动通过 BBRv3 和服务检查后才设为默认。如果试启动失败，可从 VPS 控制台再次重启，或在 GRUB 高级选项选择原生内核。
- 也可选择保留当前内核。Secure Boot、安全启动状态未知、容器、特殊引导配置或资源不足等环境也会保留当前内核。
- 已启用新内核时，`a bbr-stock-once` 可安排下次启动一次原生内核。内核包按固定摘要安装，系统内核维护由管理员负责。卸载代理会保留已安装的内核包。

新装单机默认开启本机无响应检查。管理和代理端口持续不接收新连接时才尝试重启，现有连接会断开，代理链接保持不变。已有单机更新管理脚本后可运行 `a watchdog on` 开启，`a watchdog off` 关闭。

## 三机中转

三台分别运行安装命令，选择三台服务器。先在入口生成两份加入码，再分别安装后端 A、B，将回执交回入口。入口使用两条固定链接，三台都保留系统内核。兼容的入口节点也可按需运行 `a bbr-enable` 执行安全 BBRv3 试启动（启动后核验 WireGuard 双隧道、HAProxy 四路径与 443 监听）。

## v2.3.0 新增能力

- **低内存与稳定性护栏**：`a swap-setup` 幂等创建 1 GiB 交换文件；按内存分级限制缓冲预算与 systemd `MemoryHigh`/`MemoryMax`；健康代理改为 `/proc/net/tcp` 非侵入式监听检查，消除无效 PROXY v2 探针日志；journald 限制 100M/7d；`direct_watch` 活跃流量防误杀；`a pmtu [status|on|off]` 按需启用 PMTU 黑洞探测；`a wg-offload` 检测并启用 UDP GRO 转发。
- **单链接调度与转发加速**：入口支持 `a route [status|failover|spillover [30-95]|weighted [w1 w2]]` 与 `a splice [status|on|off]`，默认保持原有配置；`a upstream [status|direct|me] --maintenance` 支持按需切换上游模式并自动回滚。
- **强伪装与单链接迁移**：`a decoy setup <域名>` 部署仅监听本机/内网的轻量 Nginx TLS 1.3 伪装源站；`a stealth [status|vet|enable|non-tls-fallback|reset]` 支持自定义域名、Cloudflare 灰云检测、非 TLS 平滑回落与时延归一化（请勿对大流量代理开启橙云代理）；`a stealth-check` 执行 6 向量主动探测自检；`a entry-migrate [export|import|rebind-entry-ip]` 提供 `TDHM1` 加密导出导入与后端放行更新。
- **观测与更新韧性**：`a speed` 新增主机健康与瓶颈自动归因；管理器更新支持双公钥过渡签名校验（`NEXT_ROOT_KEY`）。

## 日常管理

已有 v2.x 可运行 `a update`。标准三机入口会在同一次更新中校验配置并平滑重载 HAProxy（更新 `option tcp-smart-connect`、`tcp-ut 90s` 及 443 连接保护），新连接由新进程接管，已有连接由旧进程继续处理。用 `a status` 查看「连接保护 已启用」。自定义入口配置或维护中的后端会让迁移停下并保留配置。

传输文件时用 `a speed` 看全机当前收发速度、分段延迟与瓶颈归因。多网卡只统计默认 IPv4 出口。

输入 `a` 清理可见区域并打开面板，保留 SSH 滚动历史。输入 `a status` 可单独查看安装阶段与服务状态。单机与入口首页显示 BBRv3 实际状态。输入 `a links` 查看私密链接，`a diagnose` 检查服务。请勿分享密钥、加入码或回执。

- 选择「3. TG Bot 监控」或输入 `a monitor` 开启自带监控。首次绑定输入 Bot Token，打开脚本生成的链接并在 Telegram 点「开始」。可自定义服务器名。新绑定默认开启日报、周报和 SSH 登录提醒。报告时间默认是北京时间 12:00，周报在周一发送。监控首页显示报告时间和登录提醒状态。已开启监控的旧配置如果显示 SSH 提醒「待启用」，运行 `a monitor doctor` 即可开启。
- `a update` 查看签名版本，确认后更新管理器和内置监控。`a update-rollback` 回退上一次管理器更新。
- 重启、核心维护与内核试启动会断开当前连接。卸载时可选择保留配置，完全卸载会删除密钥。

## 重装 Debian 13（清空系统盘）

首次菜单和已安装的面板均选「5. 重装 Debian 13」。只在需要清盘时使用。请先异地备份并确认可以使用服务商控制台。输入 y 后调用 [bin456789/reinstall](https://github.com/bin456789/reinstall)，仅入口脚本固定版本并校验。保管好登录信息，按提示手动重启，系统盘所有分区和代理密钥都会被清除。重启前可用工具提示的 reset 命令取消。

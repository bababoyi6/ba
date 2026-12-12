# Telemt 一键安装

重装 Debian 13 后，使用 root 登录 SSH，复制下面整行命令运行。缺少 curl 和 CA 证书时会自动安装。单机选 **4** 或 **5**，三机依次选 **1、2、3**。命令下载固定版本 v1.9.1 并校验 SHA-256。

```bash
bash -c 'set -euo pipefail; if ! (unset ID VERSION_ID; . /etc/os-release && [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]]); then echo "[Telemt] 仅支持 Debian 13，未开始安装。" >&2; exit 1; fi; if (( EUID != 0 )) && ! command -v sudo >/dev/null; then echo "[Telemt] 请以 root 身份运行。" >&2; exit 1; fi; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] 正在安装 curl 和 CA 证书"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] 正在下载并校验安装脚本"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v1.9.1/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "f4e682972b4d4e3a2399fcc3d6cdac63a98eb80ccce71bd567913b9e0530bb35" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## 单机直连

一台 Debian 13 x86_64 VPS，需公网 IPv4、至少 1 vCPU、768 MiB 内存及空闲 TCP 443 和 19091。安全组只需为代理放行 TCP 443。安装结束后复制代理链接，妥善保管。

- 选择 **4**，兼容的 KVM/QEMU 新装默认准备 XanMod LTS 6.18.67（BBRv3）。当前内核可立即提供服务。看到试启动提示后，请在合适的时间重启 VPS，再用 `a bbr-status` 查看实际版本。试启动通过 BBRv3 和服务检查后才设为默认。如果试启动失败，可从 VPS 控制台再次重启，或在 GRUB 高级选项选择原生内核。
- 选择 **5**，保留当前内核。Secure Boot、安全启动状态未知、容器、特殊引导配置或资源不足等环境也会保留当前内核。
- 已启用新内核时，`a bbr-stock-once` 可安排下次启动一次原生内核。内核包按固定摘要安装，系统内核维护由管理员负责。卸载代理会保留已安装的内核包。

新装单机默认开启本机无响应检查。管理和代理端口持续不接收新连接时才尝试重启，现有连接会断开，代理链接保持不变。已有单机更新管理脚本后可运行 `a watchdog on` 开启，`a watchdog off` 关闭。

## 三机中转

仅支持 Debian 13。三台 VPS 分别执行同一行命令，第一台选入口，另外两台分别选后端 VPS1 和 VPS2。按提示传递加入码和回执码，最后在入口获取代理链接。中转使用当前系统内核的 BBR 和 fq。

安装后输入 `a` 打开菜单。常用命令包括 `a diagnose`、`a links`、`a perf` 和 `a recover`。

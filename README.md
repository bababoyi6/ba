# Telemt 一键安装

在 VPS 上运行以下命令，按菜单选择单机直连或三机中转。命令下载固定版本 v1.8.0 并校验 SHA-256。

```bash
bash -c 'set -euo pipefail; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] Installing curl and CA certificates"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] Downloading the pinned installer"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v1.8.0/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "519d08d33efa8f6d4e5506cbc2daf99762adce9b8c3f744b03c3a31cd73d8ac3" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

## 单机直连

一台 Debian 13 x86_64 VPS，需公网 IPv4、至少 1 vCPU、768 MiB 内存及空闲 TCP 443 和 19091。安全组只需为代理放行 TCP 443。安装结束后复制代理链接，妥善保管。

- 选择 **4**，兼容的 KVM/QEMU 新装默认准备 XanMod LTS 6.18.67（BBRv3）。当前内核可立即提供服务。看到试启动提示后，请在合适的时间重启 VPS，再用 `a bbr-status` 查看实际版本。试启动通过 BBRv3 和服务检查后才设为默认。如果试启动失败，可从 VPS 控制台再次重启，或在 GRUB 高级选项选择原生内核。
- 选择 **5**，保留当前内核。Secure Boot、安全启动状态未知、容器、特殊引导配置或资源不足等环境也会保留当前内核。
- 已启用新内核时，`a bbr-stock-once` 可安排下次启动一次原生内核。内核包按固定摘要安装，系统内核维护由管理员负责。卸载代理会保留已安装的内核包。

## 三机中转

支持 Debian 13 和 Ubuntu 22.04。三台 VPS 分别执行同一行命令，第一台选入口，另外两台分别选后端 VPS1 和 VPS2。按提示传递加入码和回执码，最后在入口获取代理链接。中转使用当前系统内核的 BBR 和 fq。

安装后输入 `a` 打开菜单。常用命令包括 `a diagnose`、`a links`、`a perf` 和 `a recover`。

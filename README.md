# Telemt Dual-Hop 一键安装

支持 Debian 13 和 Ubuntu 22.04。三台 VPS 分别运行同一行命令，再按菜单选择入口、后端 VPS1 或 VPS2。

```bash
bash -c 'set -euo pipefail; umask 077; tmp=$(mktemp); trap '\''rm -f -- "$tmp"'\'' EXIT; trap "exit 129" HUP; trap "exit 130" INT; trap "exit 143" TERM; as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }; if ! command -v curl >/dev/null || ! test -s /etc/ssl/certs/ca-certificates.crt; then apt_bootstrap() { as_root env LC_ALL=C DEBIAN_FRONTEND=noninteractive timeout --kill-after=10 180 apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Use-Pty=0 -o Acquire::Retries=2 -o Acquire::http::Timeout=20 -o Acquire::https::Timeout=20 "$@" </dev/null; }; printf "%s\n" "[Telemt] Installing curl and CA certificates"; deadline=$((SECONDS+60)); until apt_bootstrap -o APT::Update::Error-Mode=any update -qq 2>"$tmp"; do cat "$tmp" >&2; (( SECONDS < deadline )) && grep -Eq "Could not get lock|Unable to lock directory" "$tmp" || exit 1; sleep 5; done; apt_bootstrap install -y --no-install-recommends ca-certificates curl || { rc=$?; printf "[Telemt] APT failed (%s)\n" "$rc" >&2; exit "$rc"; }; fi; printf "%s\n" "[Telemt] Downloading the pinned installer"; curl -q -fL --retry 3 --retry-max-time 120 --max-redirs 5 --connect-timeout 10 --max-time 120 --max-filesize 1048576 --proto "=https" --proto-redir "=https" --tlsv1.2 https://raw.githubusercontent.com/bababoyi6/ba/v1.7.10/telemt-dual-hop.sh -o "$tmp"; test -s "$tmp"; printf "%s  %s\n" "4014d776dc6417b9d7b60330ec3525536e5f4cb38eb26304613d3f67fa428796" "$tmp" | sha256sum --check; grep -Fqx "# Telemt Dual-Hop - three VPS / two native MTProxy links" "$tmp"; bash -n "$tmp"; as_root bash "$tmp"'
```

两台后端生成回执后，将回执录入入口并获取代理链接。安装完成可用 a 打开管理菜单。x86_64 新装默认 replay1，aarch64 使用锁定的官方核心。

已有节点可运行本页的同一行命令，把管理器更新到新下载地址。

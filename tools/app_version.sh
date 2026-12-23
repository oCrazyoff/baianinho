#!/usr/bin/env bash
# Dados da versão que o app e o site leem. Uso no builds.yml:
#   tools/app_version.sh code          -> número que o Android compara (0.14.2 = 1402)
#   tools/app_version.sh json [apk]    -> version.json; sem apk, o app não oferece atualização
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^config\/version="\([0-9.]*\)"\r\?$/\1/p' project.godot)
protocol=$(sed -n 's/^const VERSION: int = \([0-9]*\).*/\1/p' net/net_protocol.gd)
IFS=. read -r major minor patch <<< "$version"
[ -n "$patch" ] && [ -n "$protocol" ] || { echo "não achei a versão" >&2; exit 1; }
case "$1" in
	code) echo $((major * 1000000 + minor * 100 + patch)) ;;
	json) printf '{"version": "%s", "protocol": %s, "apk": "%s"}\n' "$version" "$protocol" "${2:-}" ;;
esac

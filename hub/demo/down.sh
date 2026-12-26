#!/bin/sh
# Stops what setup.sh started: the demo project, then the hub. The hub's database and the project's
# volumes stay, so running setup.sh again keeps the same project, roles and history. With
# --everything, they go too: the next setup.sh is a first start, with a new project and password.
set -eu

KIT=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
EGZO=${EGZO:-$(command -v egzo 2>/dev/null || true)}
PORT=${PORT:-8080}
STATE=${STATE:-${XDG_DATA_HOME:-$HOME/.local/share}/egzo/hub-demo}
DEMO=${DEMO:-$STATE/demo}
EVERYTHING=${1:-}

say() { printf 'quickstart: %s\n' "$*"; }

unset HTTP_PROXY HTTPS_PROXY http_proxy https_proxy ALL_PROXY all_proxy NO_PROXY no_proxy

if [ -f "$DEMO/egzo.yaml" ] && [ -n "$EGZO" ]; then
	say "taking the demo project down"
	(cd "$DEMO" && "$EGZO" project down --force) || true
fi

ENGINE=docker
if [ -n "$EGZO" ]; then
	case "$("$EGZO" system check 2>/dev/null || true)" in
	*"engine: Podman"*) ENGINE=podman ;;
	esac
fi
compose_hub() {
	if [ "$ENGINE" = podman ]; then
		podman compose -f "$KIT/compose.yaml" "$@"
	else
		docker compose -f "$KIT/compose.yaml" "$@"
	fi
}

ADMIN_PASSWORD=$(sed -n '1p' "$STATE/admin-password" 2>/dev/null || true)
PUBLIC_URL="http://localhost:$PORT"
export PORT EGZO_PUBLIC_URL="$PUBLIC_URL" EGZO_LINK_URL="$PUBLIC_URL" EGZO_ADMIN_PASSWORD="${ADMIN_PASSWORD:-unused}"
if [ "$EVERYTHING" = "--everything" ]; then
	compose_hub down --volumes 2>/dev/null || true
else
	compose_hub down 2>/dev/null || true
fi

if [ "$EVERYTHING" = "--everything" ]; then
	say "removing the demo project's files, volumes and the hub's database"
	rm -rf "$STATE"
	for v in $("$ENGINE" volume ls -q --filter label=ai.egzo.project=hub-demo 2>/dev/null || true); do
		"$ENGINE" volume rm "$v" >/dev/null 2>&1 || true
	done
fi
say "done"

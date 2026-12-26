#!/bin/sh
# The quick start: a hub on this machine, and a demo project linked to it with an agent whose three
# ports (HTTP, TCP, UDP) are open for this machine. It runs no model and needs no credential.
#
#   ./setup.sh            # the hub, a linked demo project and its agent
#   ./setup.sh hub        # only the hub, for a project of your own
#
# Everything can be moved: PORT, LINK_URL, ADMIN_PASSWORD, STATE (where login and the project live),
# DEMO (the project directory), EGZO (the CLI), EGZO_HUB_VERSION, and EGZO_IMAGE (a local sidecar).
set -eu

KIT=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
MODE=${1:-all}
case "$MODE" in
all | hub) ;;
-h | --help)
	echo "usage: $0 [hub]"
	exit 0
	;;
*)
	echo "usage: $0 [hub]" >&2
	exit 2
	;;
esac
EGZO=${EGZO:-$(command -v egzo 2>/dev/null || true)}
PORT=${PORT:-8080}
STATE=${STATE:-${XDG_DATA_HOME:-$HOME/.local/share}/egzo/hub-demo}
DEMO=${DEMO:-$STATE/demo}
HUB_VERSION=${EGZO_HUB_VERSION:-0.22.0}

say() { printf 'quickstart: %s\n' "$*"; }
die() { printf 'quickstart: %s\n' "$*" >&2; exit 1; }

[ -n "$EGZO" ] || die "no egzo on PATH: install it, or set EGZO=/path/to/egzo"
[ -x "$EGZO" ] || die "EGZO=$EGZO is not executable"
command -v curl >/dev/null 2>&1 || die "curl is not on PATH"
command -v docker >/dev/null 2>&1 || die "docker is not on PATH (the hub runs as a container)"

# The demo reaches the hub directly: an ambient proxy (an egzo sandbox has one) would take over the
# link's dial to the host and cannot reach it.
unset HTTP_PROXY HTTPS_PROXY http_proxy https_proxy ALL_PROXY all_proxy NO_PROXY no_proxy

ENGINE=docker
case "$("$EGZO" system check 2>/dev/null || true)" in
*"engine: Podman"*)
	ENGINE=podman
	command -v podman >/dev/null 2>&1 || die "egzo uses Podman, but podman is not on PATH"
	;;
esac

compose_hub() {
	if [ "$ENGINE" = podman ]; then
		podman compose -f "$KIT/compose.yaml" "$@"
	else
		docker compose -f "$KIT/compose.yaml" "$@"
	fi
}

if [ "$ENGINE" = podman ]; then
	compose_hub version >/dev/null 2>&1 || die "podman compose is not available"
else
	compose_hub version >/dev/null 2>&1 || die "docker compose is not available"
fi

mkdir -p "$STATE"
chmod 700 "$STATE" 2>/dev/null || true

ADMIN_PASSWORD=${ADMIN_PASSWORD:-}
if [ -z "$ADMIN_PASSWORD" ] && [ -s "$STATE/admin-password" ]; then
	ADMIN_PASSWORD=$(sed -n '1p' "$STATE/admin-password")
fi
if [ -z "$ADMIN_PASSWORD" ]; then
	ADMIN_PASSWORD=$(head -c 12 /dev/urandom | od -An -tx1 | tr -d ' \n')
fi
(umask 077; printf '%s\n' "$ADMIN_PASSWORD" >"$STATE/admin-password")

PUBLIC_URL=${PUBLIC_URL:-http://localhost:$PORT}
if [ -z "${LINK_URL:-}" ]; then
	if [ "$ENGINE" = podman ]; then
		LINK_URL="http://host.containers.internal:$PORT"
	else
		# A project's link runs in a container, where localhost is the link itself. The host's bridge
		# gateway is where a port published on this machine answers.
		GATEWAY=$(docker network inspect bridge --format '{{range .IPAM.Config}}{{.Gateway}}{{end}}' 2>/dev/null || true)
		[ -n "$GATEWAY" ] || GATEWAY=$(hostname -I 2>/dev/null | awk '{print $1}')
		[ -n "$GATEWAY" ] || die "cannot find this machine's address for the project link: set LINK_URL"
		LINK_URL="http://$GATEWAY:$PORT"
	fi
fi
LINK_URL=${LINK_URL%/}
PUBLIC_URL=${PUBLIC_URL%/}

say "starting the hub on $PUBLIC_URL (projects link to $LINK_URL)"
if ! PORT="$PORT" EGZO_PUBLIC_URL="$PUBLIC_URL" EGZO_LINK_URL="$LINK_URL" \
	EGZO_ADMIN_PASSWORD="$ADMIN_PASSWORD" EGZO_HUB_VERSION="$HUB_VERSION" \
	compose_hub up -d --wait --wait-timeout 120 >"$STATE/compose.log" 2>&1; then
	cat "$STATE/compose.log" >&2
	die "could not start the hub (is port $PORT free?)"
fi
for _ in $(seq 1 120); do
	curl -fsS --max-time 3 "http://localhost:$PORT/healthz" >/dev/null 2>&1 && break
	sleep 1
done
curl -fsS --max-time 3 "http://localhost:$PORT/healthz" >/dev/null 2>&1 || die "the hub did not answer on http://localhost:$PORT"

if [ "$MODE" = hub ]; then
	cat <<EOF

egzo hub is up

  hub       $PUBLIC_URL
  sign in   admin / $ADMIN_PASSWORD
  link URL  $LINK_URL

Put "hub: $LINK_URL" in a project's egzo.yaml, run "egzo project up", make a link code under
Settings, Links, and run "egzo project register". To try the built-in no-model demo instead, run
"$0" without "hub". Web previews are off on this hub (no EGZO_PREVIEW_DOMAIN); local ports work.

  stop: $KIT/down.sh
  remove everything: $KIT/down.sh --everything
EOF
	exit 0
fi

mkdir -p "$DEMO/agent"
IMAGE_CLI=$ENGINE
if ! "$IMAGE_CLI" image inspect docker.io/library/python:3-alpine >/dev/null 2>&1; then
	say "pulling python:3-alpine for the demo agent"
	"$IMAGE_CLI" pull docker.io/library/python:3-alpine >/dev/null || die "could not pull python:3-alpine"
fi

# The demo project: a copy of the kit's template, with this machine's link address and the CLI's own
# binary for the stand-in agent (`egzo agent run` inside it gives the agent its terminal and status).
sed "s|^hub: .*|hub: $LINK_URL|" "$KIT/demo/egzo.yaml" >"$DEMO/egzo.yaml.tmp"
mv "$DEMO/egzo.yaml.tmp" "$DEMO/egzo.yaml"
cp "$KIT/agent/Dockerfile" "$DEMO/agent/Dockerfile"
cp "$KIT/agent/demo-tui" "$DEMO/agent/demo-tui"
cp "$EGZO" "$DEMO/agent/egzo"
chmod +x "$DEMO/agent/demo-tui" "$DEMO/agent/egzo"
if [ ! -f "$DEMO/.env" ]; then
	(umask 077; printf 'EGZO_PROJECT_SECRET_KEY=%s\n' "$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')" >"$DEMO/.env")
fi

run_egzo() { (cd "$DEMO" && "$EGZO" "$@"); }

say "bringing up $DEMO (builds the stand-in demo agent image)"
set +e
up_out=$(run_egzo project up 2>&1)
up_status=$?
set -e
if [ "$up_status" -ne 0 ]; then
	printf '%s\n' "$up_out" >&2
	die "egzo project up failed"
fi
printf '%s\n' "$up_out" | sed -n '/^build image/p; /^create /p; /^publish /p; /^link:/p; /^warning:/p' || true

check=""
registered=0
for _ in $(seq 1 30); do
	check=$(run_egzo project check 2>&1 || true)
	case "$check" in
	*"linked to "*) registered=1; break ;;
	*"not registered"*) break ;;
	*) sleep 1 ;;
	esac
done
if [ "$registered" -eq 0 ]; then
	case "$check" in
	*"not registered"*) ;;
	*)
		printf '%s\n' "$check" >&2
		die "the project's link is not ready"
		;;
	esac
	say "linking the demo project (a link code from the hub's admin API)"
	json_password=$(printf '%s' "$ADMIN_PASSWORD" | sed 's/\\/\\\\/g; s/"/\\"/g')
	jar=$(mktemp)
	trap 'rm -f "$jar"' EXIT HUP INT TERM
	curl -fsS -c "$jar" -H 'content-type: application/json' -H "Origin: $PUBLIC_URL" \
		--data "{\"username\":\"admin\",\"password\":\"$json_password\"}" "$PUBLIC_URL/auth/login" >/dev/null ||
		die "could not sign in as admin on the hub (is the password in $STATE/admin-password?)"
	code=$(curl -fsS -b "$jar" -X POST -H 'content-type: application/json' -H "Origin: $PUBLIC_URL" -d '{}' \
		"$PUBLIC_URL/api/v1/links/codes" | sed -n 's/.*"code":"\([^"]*\)".*/\1/p')
	rm -f "$jar"
	trap - EXIT HUP INT TERM
	[ -n "$code" ] || die "the hub made no link code"
	printf '%s\n' "$code" | run_egzo project register || die "egzo project register failed"
fi

if ! run_egzo agent ls 2>/dev/null | awk '$1 == "demo-1" { found = 1 } END { exit !found }'; then
	say "spawning the demo agent"
	run_egzo agent spawn demo demo-1 >/dev/null || die "could not spawn the demo agent"
else
	state=$(run_egzo agent ls 2>/dev/null | awk '$1 == "demo-1" { print $3; exit }')
	if [ "$state" != "running" ]; then
		say "starting the demo agent"
		run_egzo agent start demo-1 >/dev/null || die "could not start the demo agent"
	fi
fi

ports_json=""
ports_ready=0
for _ in $(seq 1 120); do
	if run_egzo ps 2>/dev/null | awk '$1 == "demo-1" && /site:local/ && /db:local/ && /voice:local/ { found = 1 } END { exit !found }'; then
		ports_json=$(run_egzo ps --json 2>/dev/null || true)
		ports_ready=1
		break
	fi
	sleep 1
done
addresses=""
if [ "$ports_ready" -eq 1 ]; then
	addresses=$(printf '%s\n' "$ports_json" | awk '
		/^    "name": "demo-1",/ { in_agent = 1 }
		in_agent && /^    "exposed": \[/ { in_exp = 1; next }
		in_exp && /^    \],?$/ { in_exp = 0; in_agent = 0; next }
		in_exp && /"name":/ { name = $0; sub(/^.*"name": "/, "", name); sub(/".*$/, "", name) }
		in_exp && /"address":/ { addr = $0; sub(/^.*"address": "/, "", addr); sub(/".*$/, "", addr); print name "=" addr }
	')
fi
addr_of() { printf '%s\n' "$addresses" | sed -n "s/^$1=//p"; }
http_addr=$(addr_of site)
tcp_addr=$(addr_of db)
udp_addr=$(addr_of voice)

cat <<EOF

egzo quick start is up

  hub       $PUBLIC_URL
  sign in   admin / $ADMIN_PASSWORD
  project   $DEMO (linked to $LINK_URL)
  agent     demo-1

EOF
if [ "$ports_ready" -eq 1 ]; then
	cat <<EOF
  ports, open for this machine (the agent's stand-in servers):
    http  $http_addr   answers http:demo
    tcp   $tcp_addr   sends back tcp:demo: joined to what you send
    udp   $udp_addr   sends back udp:demo: joined to what you send

EOF
else
	printf "  ports: not open yet: run \"egzo ps\" in %s; in the agent type serve\n\n" "$DEMO"
fi
cat <<EOF
  Web previews are off on this local hub (it has no EGZO_PREVIEW_DOMAIN): use the local ports.
  In the hub, spawn more demo agents or attach to demo-1; the agent's terminal has help, serve, unserve.
  To link a project of your own, put "hub: $LINK_URL" in its egzo.yaml, run "egzo project up", make a
  link code under Settings, Links, and run "egzo project register".

  stop the demo:    $KIT/down.sh
  or remove it all: $KIT/down.sh --everything
EOF

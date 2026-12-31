#!/bin/sh
# On the host: installs a release of egzo, then runs `egzo project up` in each project.
#   upgrade.sh VERSION PROJECT_DIR...      (VERSION: 0.24.0, or latest)
set -eu
PATH="$HOME/.local/bin:$PATH"
export EGZO_VERSION="$1"
shift

echo "before: $(egzo version)"
curl -fsSL -o install.sh https://github.com/egzo-ai/egzo/releases/latest/download/install.sh
sh install.sh
echo "after: $(egzo version)"

failed=
for dir; do
	echo "== $dir"
	(cd "$dir" && egzo project up) || failed="$failed $dir"
done
[ -z "$failed" ] || { echo "FAILED: up did not finish in:$failed"; exit 1; }

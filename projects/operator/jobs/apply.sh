#!/bin/sh
# On the host: applies change.patch to a project, checks it and runs `egzo project up`. Puts the files back if that fails.
#   apply.sh PROJECT_DIR
set -eu
PATH="$HOME/.local/bin:$PATH"
patch=$PWD/change.patch
cd "$1"

# No fuzz: a file that changed since the agent read it is refused, before anything is written.
if ! patch -p1 --batch --forward --fuzz=0 --dry-run <"$patch"; then
	echo "FAILED: the patch does not apply to the files as they are now. Nothing was written."
	exit 1
fi
patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch <"$patch"

if ! egzo project check; then
	patch -p1 --batch -R --no-backup-if-mismatch <"$patch"
	echo "FAILED: the check refused the change. The files are back as they were, and nothing was restarted."
	exit 1
fi
if ! egzo project up; then
	patch -p1 --batch -R --no-backup-if-mismatch <"$patch"
	echo "FAILED: up refused the change. The files are back as they were; running up with them."
	egzo project up || echo "FAILED: up fails with the old files too: look at the project on the host."
	exit 1
fi
egzo ps

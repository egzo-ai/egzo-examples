#!/bin/sh
# In the job: copies the bundle to a temporary directory of the host, and runs one of its scripts there.
#   ./on-host.sh SCRIPT [ARG...]      (no spaces in the arguments; ~ is the home on the host)
#
# The script writes to a file on the host, not to the connection: if the job is killed halfway, the script still runs to its
# end, so apply.sh can put the files back. Only the end comes back: egzo keeps 8 KB, and errors come last.
set -eu
dir=$(ssh host mktemp -d)
scp -q ./* "host:$dir/"
# shellcheck disable=SC2029  # $dir and the arguments are meant to expand here
ssh host "cd $dir && { sh ./$* >output 2>&1 </dev/null; s=\$?; tail -c 7000 output; rm -rf $dir; echo \"exit status: \$s\"; exit \$s; }"

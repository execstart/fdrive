#!/usr/bin/env bash
# Puts fdrive's source at a commit into a new folder and applies the FreeBSD port.
# usage: source.sh <commit> <new folder>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
commit=$1 out=$2
upstream=${UPSTREAM:-https://github.com/mickael-kerjean/fdrive.git}

git init -q "$out"
cd "$out"
git fetch -q --depth 1 "$upstream" "$commit"
git checkout -q --detach FETCH_HEAD
[ "$(git rev-parse HEAD)" = "$commit" ]

git apply "$here/fdrive-freebsd.patch" || { echo "::error::the FreeBSD patch doesn't fit fdrive ${commit:0:7} any more and needs an update"; exit 1; }
git diff --stat

# cargo checks every library against the checksum in fdrive's own lock file.
cargo fetch --locked --target x86_64-unknown-freebsd

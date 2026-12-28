#!/usr/bin/env bash
# Decides what to build, as key=value lines for $GITHUB_OUTPUT.
# usage: version.sh [<fdrive commit>]   (default: the newest one)
#
# fdrive has no releases, so the package version is made from the commit:
#   0.1.0 . 20261228 . 252 . g359473f
#   |       |          |     the commit
#   |       |          number of commits up to it, which orders those of the same day
#   |       its date in UTC
#   fdrive's own version
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
upstream=${UPSTREAM:-https://github.com/mickael-kerjean/fdrive.git}
wanted=${1:-}

# The history alone, without the files.
repo=$(mktemp -d); trap 'rm -rf "$repo"' EXIT
git init -q --bare "$repo"; cd "$repo"
git remote add origin "$upstream"
git fetch -q --filter=tree:0 origin HEAD
newest=$(git rev-parse FETCH_HEAD)
commit=$newest
if [ -n "$wanted" ]; then
    [[ $wanted =~ ^[0-9a-f]{7,40}$ ]] || { echo "::error::not a commit: '$wanted'" >&2; exit 1; }
    # GitHub also serves commits of forks under the original's address: accept only fdrive's own.
    commit=$(git rev-list "$newest" | grep "^$wanted" || true)
    [[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "::error::'$wanted' is not one commit in fdrive's history" >&2; exit 1; }
fi

base=$(git show "$commit:crates/fdrive-linux/Cargo.toml" | sed -n 's/^version = "\(.*\)"/\1/p' | head -n 1)
[[ $base =~ ^[0-9]+(\.[0-9]+)*$ ]] || { echo "::error::can't use fdrive's version '$base' for a package" >&2; exit 1; }
day=$(TZ=UTC git log -1 --date=format-local:%Y%m%d --format=%cd "$commit")
count=$(git rev-list --count "$commit")

revision=$(awk -v c="$commit" '$1 == c {print $2}' "$here/revisions")
[[ $revision =~ ^[0-9]*$ ]] || { echo "::error::bad revision for $commit: '$revision'" >&2; exit 1; }
pkgversion=$base.$day.$count.g${commit:0:7}${revision:+_$revision}

echo "commit=$commit"
echo "newest=$([ "$commit" = "$newest" ] && echo true || echo false)"
echo "pkgversion=$pkgversion"
echo "tag=freebsd-$pkgversion"

#!/usr/bin/env bash
# Prints the environment for compiling against a sysroot, as KEY=value lines for $GITHUB_ENV.
# usage: cross-env.sh <sysroot> <folder for the compiler wrappers>
set -euo pipefail
sys=$(realpath "$1"); mkdir -p "$2"; bin=$(realpath "$2")
for c in clang clang++; do
    printf '#!/bin/sh\nexec %s --target=x86_64-unknown-freebsd15.1 --sysroot=%s "$@"\n' "$c" "$sys" > "$bin/fbsd-$c"
    chmod +x "$bin/fbsd-$c"
done
local=$sys/usr/local
cat <<EOF
CC_x86_64_unknown_freebsd=$bin/fbsd-clang
CXX_x86_64_unknown_freebsd=$bin/fbsd-clang++
AR_x86_64_unknown_freebsd=$(command -v llvm-ar)
RANLIB_x86_64_unknown_freebsd=$(command -v llvm-ranlib)
CARGO_TARGET_X86_64_UNKNOWN_FREEBSD_LINKER=$bin/fbsd-clang
CARGO_TARGET_X86_64_UNKNOWN_FREEBSD_RUSTFLAGS=-Clink-arg=-fuse-ld=lld -Clink-arg=-L$local/lib -Clink-arg=-Wl,-rpath-link,$local/lib
PKG_CONFIG_ALLOW_CROSS=1
PKG_CONFIG_SYSROOT_DIR=$sys
PKG_CONFIG_LIBDIR=$local/libdata/pkgconfig:$local/share/pkgconfig:$sys/usr/libdata/pkgconfig
EOF

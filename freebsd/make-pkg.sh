#!/bin/sh
# Turns the compiled fdrive and fdrive-gtk binaries into FreeBSD packages.
# usage: make-pkg.sh <source dir> <binary dir> <output dir>
set -eu
SRC=$(realpath "$1"); BIN=$(realpath "$2"); mkdir -p "$3"; OUT=$(realpath "$3")
PKG=${PKG:-pkg}
: "${VERSION:?the package version, as version.sh prints it}"
ABI=${ABI:-$($PKG config ABI)}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT

# "name: {origin, version}" for each package name given, from DEPS_FILE or else as recorded by pkg
deps() {
    for name in "$@"; do
        if [ -n "${DEPS_FILE:-}" ]; then line=$(grep "^  $name:" "$DEPS_FILE" || true)
        else line=$($PKG query '  %n: {origin: "%o", version: "%v"}' "$name" || true)
        fi
        [ -n "$line" ] || { echo "missing dependency: $name" >&2; exit 1; }
        printf '%s\n' "$line"
    done
}

build() { # name comment desc deps...
    name=$1; comment=$2; desc=$3; shift 3
    root=$W/$name; meta=$W/$name.meta
    mkdir -p "$meta" "$root/usr/local/bin" "$root/usr/local/share/licenses/$name-$VERSION"
    install -m 755 "$BIN/$name" "$root/usr/local/bin/$name"
    ${STRIP:-strip} "$root/usr/local/bin/$name"
    install -m 644 "$SRC/LICENSE" "$root/usr/local/share/licenses/$name-$VERSION/LICENSE"
    if [ "$name" = fdrive-gtk ]; then
        mkdir -p "$root/usr/local/share/applications" "$root/usr/local/share/icons/hicolor/scalable/apps"
        install -m 644 "$SRC/crates/fdrive-core/icons/icon-base.svg" \
            "$root/usr/local/share/icons/hicolor/scalable/apps/fdrive.svg"
        cat > "$root/usr/local/share/applications/fdrive-gtk.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Filestash Drive
Comment=$comment
Exec=fdrive-gtk
Icon=fdrive
Terminal=false
Categories=Network;FileTransfer;
EOF
    fi
    list=$(deps "$@")
    cat > "$meta/+MANIFEST" <<EOF
name: $name
version: "$VERSION"
origin: filesystems/$name
comment: "$comment"
desc: "$desc"
maintainer: "local@localhost"
www: "https://github.com/mickael-kerjean/fdrive"
abi: "$ABI"
prefix: /usr/local
categories: [filesystems]
licenselogic: single
licenses: [$LICENSE_ID]
deps: {
$list
}
messages: [{type: install, message: <<EOM
Mounting as a regular account needs the FUSE module and vfs.usermount (run as root):

  sysrc kld_list+=fusefs
  kldload -n fusefs
  sysrc -f /etc/sysctl.conf vfs.usermount=1
  sysctl vfs.usermount=1

EOM
}]
EOF
    (cd "$root" && find . -type f | sed 's|^\.||' | sort) > "$W/$name.plist"
    $PKG create -M "$meta/+MANIFEST" -r "$root" -p "$W/$name.plist" -o "$OUT"
}

LICENSE_ID=${LICENSE_ID:-AGPLv3}
build fdrive "Filestash Drive daemon and command line client" \
    "Mounts a Filestash or SFTP server as a synced local folder, through FUSE. Command line and daemon."
build fdrive-gtk "Filestash Drive desktop client" \
    "Mounts a Filestash or SFTP server as a synced local folder, through FUSE. GTK tray application." \
    gtk3 glib gdk-pixbuf2 librsvg2-rust libayatana-appindicator webkit2-gtk_41
ls -l "$OUT"

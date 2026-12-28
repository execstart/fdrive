# fdrive for FreeBSD

Unofficial FreeBSD 15 amd64 packages of [fdrive](https://github.com/mickael-kerjean/fdrive), the Filestash drive client, built by GitHub Actions. fdrive's developers do not make or support them, so please do not report FreeBSD problems to them.

| Package | Contents | Runtime dependencies |
|---|---|---|
| `fdrive` | Daemon and command line client | Base system only |
| `fdrive-gtk` | Desktop tray application | GTK 3, WebKitGTK 4.1, librsvg, Ayatana AppIndicator |

## Install

As root, with one or both packages from the [releases](../../../releases):

```sh
pkg install ./fdrive-gtk-<version>.pkg
```

FreeBSD 15.1 or newer is required. Mounting from a regular account needs FUSE, set up once per machine as root:

```sh
sysrc kld_list+=fusefs
kldload -n fusefs
sysrc -f /etc/sysctl.conf vfs.usermount=1
sysctl vfs.usermount=1
```

`vfs.usermount=1` lets every regular account mount file systems on directories it owns.

Both programs mount on `~/Filestash`, and only one can run at a time per account.

## Package versions

fdrive has no releases, so the version comes from the commit that was built, for example `0.1.0.20261228.252.g359473f`:

| Part | Meaning |
|---|---|
| `0.1.0` | fdrive's own version |
| `20261228` | Date of the commit, in UTC |
| `252` | Number of commits up to it, which orders those of the same day |
| `g359473f` | The commit: `359473f` |

A revision such as `_1` follows only when the same commit had to be rebuilt.

## How they are built

The [workflow](../.github/workflows/freebsd.yml) cross-compiles on Linux:

1. `version.sh` finds fdrive's newest commit.
2. `source.sh` downloads that source from fdrive's own repository and applies the port. The Rust libraries are checked against fdrive's lock file.
3. `sysroot.py` downloads FreeBSD's base system and libraries, checking checksums and FreeBSD's signature on its package list.
4. `cross-env.sh` sets up `clang` and `cargo` for FreeBSD.
5. `check-binary.py` makes sure every library and symbol the programs need exists on FreeBSD.
6. `make-pkg.sh` creates the packages.

The copy of fdrive's source in this repository is not used, so it does not need to be kept in sync.

| Trigger | Result |
|---|---|
| Every day | A build when fdrive has a commit that was not built yet |
| A change in `freebsd/` or the workflow | A build of the newest commit |
| **Run workflow** in the Actions tab | A build of the newest commit, or of the one entered |

The packages are attached to the run as an artifact, kept for 14 days. They are also published as a release only while `PUBLISH_RELEASES` in the workflow is `"true"`, for fdrive's newest commit, and never twice for the same package version.

A build that fails is tried again every day until it works.

## When a build fails

| Message | Fix |
|---|---|
| The patch does not fit | fdrive changed the same lines: update `fdrive-freebsd.patch` |
| A library or symbol is missing | fdrive uses something new: add its package to `WANT` in `sysroot.py` and to the dependencies in `make-pkg.sh`, or extend the patch |
| `base.txz` cannot be downloaded | FreeBSD retired that release: update `RELEASE` and `BASE_SHA256` in `sysroot.py`, and the version in `cross-env.sh` |

After a change for a commit that already has a package, add it to `revisions`.

GitHub turns off a scheduled workflow after 60 days without repository activity. **Enable workflow** in the Actions tab turns it on again.

## What the port changes

| Area | Reason |
|---|---|
| `Cargo.toml` (two files) | The FUSE and GTK dependencies were enabled for Linux only |
| Extended attributes | FreeBSD's libc has no `XATTR_CREATE` and `XATTR_REPLACE`; a missing attribute is `ENOATTR`, not `ENODATA` |
| Thumbnailer detection | Uses `sysctl`, because `/proc` is not mounted by default |
| Stale mounts | A dead FUSE mount still answers `stat` on FreeBSD, so the check opens the directory and detaches with `umount -f` |
| Unmounting a busy folder | FreeBSD has no lazy unmount, so a busy folder is forced off at exit |
| Accessibility bridge | `fdrive-gtk` sets `NO_AT_BRIDGE=1` at startup, because `libatk-bridge` crashes when the sign in page loads |
| Daemon socket | Falls back to `~/.local/share/filestash` when `XDG_RUNTIME_DIR` is not set |

## License

fdrive is licensed under [AGPL-3.0](../LICENSE), and so is the port. Each build includes the exact source of the packages and the files used to build them.

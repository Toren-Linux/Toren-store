<p align="center">
  <img src="public/logo-mark.png" alt="Toren Store" width="140">
</p>

# Toren Store

[![CI](https://github.com/TOREN-OS/toren-store/actions/workflows/ci.yml/badge.svg)](https://github.com/TOREN-OS/toren-store/actions/workflows/ci.yml)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)
[![Contributor Covenant](https://img.shields.io/badge/Contributor%20Covenant-2.1-4ba3ce.svg)](CODE_OF_CONDUCT.md)

The software store of the **[Toren Linux](https://github.com/mohitjoer/TOREN-OS)** desktop:
a Quickshell showroom window and a small Rust data plane that browse, search, install and
remove software. [NOTICE.md](NOTICE.md) contains licensing and third-party notices.

| Shelf              | What it offers                                                          | Where it comes from                                                                                     |
| ------------------ | ----------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| **Apps**           | vlc, gimp, blender, keepassxc, steam and the rest of the Discover seeds | Void Linux's repositories via XBPS (`xbps-query`, and `/usr/bin/tpm` or `xbps-install` / `xbps-remove`), plus 158 Flathub seed apps when `flatpak` is installed |
| **Plugins**        | widgets, overlays, integrations                                         | `catalog/plugins/*.json`; install runs `toren plugin install <upstream> --yes` (and enables desktop widgets) |
| **Bar and dock styles** | how the bar and the dock look                                      | `catalog/barstyles/*.json` and `catalog/dockstyles/*.json` name desktop settings; Apply writes them     |

Deliberately: **no remote registry, no snapshot cache**. The catalogue is the
checked-in JSON under `catalog/`, the package manager and the plugin folder. Flatpak is
only used when the local `flatpak` CLI is present (for its seed apps, search, install and
remove; `details apps ID` also downloads Flathub's app list if missing and queries
`flatpak remote-info` for sizes). There is no meta-store to reconcile against, so a
machine with no network still renders its whole shelf.

## Architecture

```mermaid
flowchart TD
    W[Quickshell window<br>ui/store.qml] -->|JSON lines| C[toren-store data plane<br>cmd/toren-store]
    C -->|xbps-query| XBPS[Apps — xbps]
    C -->|catalog/*.json| PJ[Plugins, bar and dock styles]
    C -->|pkexec tpm, or xbps-install / xbps-remove| PKG[polkit install path]
    C -->|toren plugin install| PLG[plugin kit]
```

- `cmd/toren-store/` — the Rust data plane (`src/`): one JSON contract for every
  source (`src/model.rs`), concurrent provider probing, the polkit privilege path (this
  process never holds a privilege and never runs sudo), and the catalogue
  revision `check` compares.
- `ui/` — the Quickshell window: the showroom stage, product covers and detail
  overlays, search shelf and status readout. Its logic lives in `ui/lib/store.js`
  beside its tests.
- `plugins/` — the plugins the store itself carries, one folder each; their
  catalogue entries name this repository.
- `catalog/` — the local catalogue: `plugins/`, `barstyles/`, `dockstyles/`, one JSON
  manifest per item. `make install` stages it to `/usr/share/toren/store/catalog/`,
  so a checkout update changes the shelf without a rebuild.

## The commands

```bash
toren-store catalog                  # the whole shelf as JSON
toren-store catalog --category barstyles       # one category, alone
toren-store catalog --refresh                  # bypass any fresh in-process cache
toren-store search "video editor"              # XBPS and Flatpak hits (up to 60), JSON
toren-store details apps vlc                   # details and sizes for one app, JSON lines
toren-store check                              # {"revision","updateAvailable","offline"}
toren-store install apps vlc                   # {"stage","percent"} progress lines
toren-store remove apps vlc
toren-store open discover                      # the OS-session subcommands
toren-store settings barstyles                 # (need the Toren shell installed)
toren-store --version                          # what the About page shows
```

Every reading command answers JSON and writes nothing else to stdout. Every failing
invocation answers one sentence on stderr and exits 1. While an install or a removal
works, one `{"stage","percent"}` JSON line per step goes to stdout — `AUTHORIZING`,
then `INSTALLING` (or `REMOVING`) — and a failure is still a single sentence on stderr,
which the window shows. Once `tpm` or `xbps` is running as root the store cannot stop it, so a
transaction that has started runs to its end rather than leave a half-configured system.

`check` tells whether the catalogue moved: a revision (a SHA-256 over what the catalogue
offers, ignoring volatile state), `updateAvailable` only when the revision has moved
past the one the user last looked at, and an `offline` flag. Viewing the catalogue
acknowledges its revision; `check` never does.

The full manual — the JSON contract, how each install happens, the revision, the
window-manager gate, and how to author catalogue entries — is
[docs/store.md](docs/store.md).

## Development

Prerequisites: a Rust toolchain (stable, edition 2021, with `cargo fmt`), Node.js 22+
for the window's JavaScript tests, `jq`, and a Toren Linux session to run the window in
(note below). The crate's dependencies are pinned in `cmd/toren-store/Cargo.toml` and
`cmd/toren-store/Cargo.lock`. `qmllint` comes with Qt's declarative tools. On Toren Linux, all of it is one command:

```bash
tpm install rust cargo gcc make jq nodejs qt6-declarative-devel qt6-declarative-tools
```

Every day:

```bash
make build                        # builds bin/toren-store
make test                         # cargo tests + the window's node --test suite
(cd cmd/toren-store && cargo fmt --check && cargo test --locked && cargo build --release --locked)
find ui -name '*.qml' -exec /usr/lib/qt6/bin/qmllint {} +  # errors fail; the Quickshell/qs.Ui warnings are expected
```

The window is not a runnable quickshell config in this tree: the entry file
`ui/store.qml` is the distribution's `shell/store.qml` byte-for-byte, written to sit
at the quickshell root — beside the shell's `store/` directory and its `qs.Ui` kit —
which the OS session provides. Start it the way the shell does:
`toren-store open discover`.

[CONTRIBUTING.md](CONTRIBUTING.md) carries the rules that matter: the byte-identical
mirrors in the TOREN-OS tree, the JSON contract you may not break, the commit style,
and the licence.

## Community

- Found a bug? [Open a bug report](https://github.com/TOREN-OS/toren-store/issues/new?template=bug_report.yml).
- Security problems go through private reporting, not public issues —
  [SECURITY.md](SECURITY.md).
- Behaviour expectations: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## Licence and origin

Everything in this repository is **GPL-3.0** ([LICENSE](LICENSE)). See
[NOTICE.md](NOTICE.md) for licensing details.

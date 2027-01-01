# Security

## Scope

This repository is the standalone Toren Store: the `toren-store` Rust data plane
(`cmd/toren-store/`), the Quickshell window (`ui/`), and the catalogue
manifests (`catalog/`). Reports about the code in this tree belong here.

Out of scope: the distribution itself
([`mohitjoer/TOREN-OS`](https://github.com/mohitjoer/TOREN-OS)), XBPS and polkit,
Quickshell, and the plugin kit (`toren plugin`). Anything at
those seams is still welcome if the store's side caused or exposed it.

## The honest threat model

What an attacker could do through or around this process:

- **Privilege escalation is polkit's problem, not this code's.** The store
  never holds a privilege and never runs `sudo`; installs and removals go
  through `pkexec /usr/bin/tpm` (checked with `version`), or
  `pkexec xbps-install` / `xbps-remove` where `/usr/bin/tpm` is not installed.
  Declined prompts surface as sentences, never silent failures.
- **A plugin install executes third-party upstream code.** `install plugins <id>`
  hands the entry's `upstream` repo to `toren plugin install`, which clones and
  installs it. The catalogue in this repository curates those links; treat an
  unexpected `upstream` in any catalogue file — in a PR, in a mirror, or on
  disk — as a supply-chain issue of the highest severity.
- **Ids are input.** The apps and plugins providers match strict id regexes
  before reading a filesystem path or running a command. The style providers
  only apply an id already loaded from `catalog/barstyles/` or
  `catalog/dockstyles/`, and CI checks those manifest ids.
- **What the store writes in the user's space:**
  - the seen-revision stamp (`$XDG_CACHE_HOME/toren-store/seen-revision`,
    default `~/.cache/toren-store/seen-revision`).
  - `bar` or `dock` keys in `$XDG_CONFIG_HOME/toren/desktop/config.json`
    (default `~/.config/toren/desktop/config.json`) when applying a bar or dock
    style.
  - plugins via `toren plugin install` / `remove` / `enable --desktop` (or
    removing `$XDG_DATA_HOME/toren/plugins/<id>` if `toren` is not installed).
  - Flatpak user apps and remotes via `flatpak remote-add --user`,
    `install --user`, `uninstall --user`, and `update --user --appstream`.
- **Network use.** `catalog` is local (`xbps-query`, `flatpak list` if
  installed, `catalog/` JSON, installed plugins, and `desktop/config.json`).
  `search` also calls `flatpak search` when `flatpak` is installed.
  `details apps ID` downloads Flathub's app list if it is missing and queries
  `flatpak remote-info --user flathub` for sizes.

## Reporting

**Do not open a public issue for a security problem.** Open the repository's
_Report a vulnerability_ form on GitHub (Security → Reports) and describe the
outcome, the exact command sequence against it, and versions in play. Private
reports stay private while they are being fixed.

You can expect an initial reply within a few days. Fixes land on `main` first
(the distribution consumes source builds of this tree), and disclosure is
coordinated with the reporter — credit unless anonymity is requested.

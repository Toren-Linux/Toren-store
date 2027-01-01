# The store

This repository is the standalone home of Toren Linux's software store: the Quickshell
window (`ui/`), the `toren-store` command (`cmd/toren-store/`) and the local
catalogue (`catalog/`). The pieces and the ledger live in [NOTICE](../NOTICE.md). In the distribution itself the trees are
byte-identical mirrors of this one (`desktop/cmd/toren-store/`,
`shell/store.qml` + `shell/store/`, `desktop/catalog/`); this copy is canonical.

| Piece         | Where                                                                                         | What it does                                                                                                                                                                                    |
| ------------- | --------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `toren-store` | `cmd/toren-store`                                                                             | The data plane: catalogue, search, check, install, remove, open, settings.                                                                                                                      |
| The window    | `ui/store.qml` and the components beside it (`ui/*.qml`, `ui/Singletons/`, `ui/lib/store.js`) | The store window; the logic sits beside its `node --test` suite.                                                                                                                                |
| `catalog/`    | `catalog/<kind>/*.json`                                                                       | Local catalogue manifests, staged by `make install` to `/usr/share/toren/store/catalog/`. A checkout update changes the shelf without a rebuild. |

On disk the installed layout is `/usr/bin/toren-store` plus
`/usr/share/toren/store/{ui,catalog}`. The catalogue loader also accepts a
checkout (it walks up from the working directory and the executable looking for
`catalog/<kind>`), which is what makes `cargo test` work without an install.

The window's entry file is byte-identical with the distribution's
`shell/store.qml`: it is written to sit at a quickshell root, beside the
shell's `store/` directory and its `qs.Ui` kit. In this repository it is
source — mirrored into the distribution — and the runnable arrangement lives
there; `toren-store open discover` starts the window through the OS session
wrapper.

## The commands

```text
toren-store catalog [--refresh] [--category ID]   JSON: categories and items
toren-store search QUERY                          JSON: {"items": [...]} from the archive
toren-store details apps ID                       JSON: everything known about one app
toren-store check                                 JSON: {"revision","updateAvailable","offline"}
toren-store install CATEGORY ID                   progress lines on stdout, an error on stderr
toren-store remove CATEGORY ID
toren-store open SECTION                          discover | library | a window section
toren-store settings CATEGORY [ID]                opens Settings (toren-shell hub open) on its page
toren-store --version                             the version the About page shows ("i" in the header)
```

Every reading command answers JSON on stdout and nothing else. Every failing
invocation answers one sentence on stderr and exits 1; `main` prefixes it with
`toren-store: ` for a terminal, the window prints the sentence as it comes.
The [JSON contract](../cmd/toren-store/src/model.rs) is the source of truth for
field names — `Catalog`, `Category`, `Item` — and the window reads them
unchanged, every page in the same shape.

`catalog` has four categories. `apps` is a shelf of thirty Void packages
(`src/provider_xbps.rs`), with version and home page read from `xbps-query`, and,
when `flatpak` is available, 158 Flathub apps
(`src/flathub_shelf.rs`). Each carries `metadata.topic`, the filter it is under
on the Apps page, and `metadata.rank`, its place on Flathub's popularity list,
which orders that page and the home rows. `plugins`
reads the local catalogue under `catalog/plugins/`: each entry carries an
`upstream` repo, and installed means a folder in `~/.local/share/toren/plugins`
(`$XDG_DATA_HOME` honoured). `barstyles` and `dockstyles` read JSON manifests
under `catalog/barstyles/` and `catalog/dockstyles/` and mark active any style
whose `metadata.settings.<group>` values match
`~/.config/toren/desktop/config.json` (`$XDG_CONFIG_HOME` honoured).
Any other category is an error — `rices`, `lockscreens`, `themes`, `bundles` and
the rest exist only as window sections, with no catalogue behind them.

`details apps ID` is what a product page shows beyond the catalogue row:
description, developer, licence, newest version and its date, sizes, pictures
and links. It prints up to three JSON lines: what is on disk at once, again if
Flathub's app list was missing and had to be downloaded, and again if
`flatpak remote-info --user flathub` returned sizes. Flathub apps
are described by the AppStream file flatpak keeps beside its icons. A Void
package takes version, licence and sizes from `xbps-query -R --show`, and text
and pictures from the same app's Flathub entry; command-line tools without one
are described in `src/app_notes.rs`. Pictures are named by address and loaded by
the window, which needs Qt's TLS plugin (`qt6-plugin-tls-openssl`).

Flags: `--refresh` bypasses any fresh in-process cache, `--category` builds one
category alone. A full catalogue with items acknowledges its revision to disk; a
category-scoped query never acknowledges — it is a read, not a viewing.

## How an install happens

The window runs `toren-store install CATEGORY ID`. The store prints one
`{"stage","percent"}` JSON line per step on stdout — a negative percent means
the step has no number — and one sentence on stderr, which the window shows.

`apps` handles native packages from Void Linux's repositories (and Flatpak app
IDs through `flatpak --user` when `flatpak` is installed):

1. `toren-store` runs `pkexec /usr/bin/tpm install -y --from void vlc` (or
   `remove`) when `/usr/bin/tpm version` starts with `tpm `, and otherwise
   `pkexec xbps-install -y vlc` (or `xbps-remove`), directly; there is no
   helper in between. polkit asks the session's authentication agent, which is
   `toren-shell`, for the password. Nothing in the store runs `sudo`.
2. The store brackets the transaction with `AUTHORIZING`, then `INSTALLING`
   (or `REMOVING`) at 100, since xbps cannot number one transaction.
3. A declined prompt, or no agent to ask, ends `pkexec` with 126 or 127, and the
   store reports that authorization was declined. Any other failure is reported
   with the package manager's own message.

The window cancels with SIGTERM or SIGINT. Once `pkexec` has started `tpm` or
`xbps` as root, the store cannot signal it, so a transaction that has started runs to its
end rather than leave a half-configured system. `toren-store` also ignores
`SIGPIPE` and `SIGHUP`, so closing the window never kills a transaction partway.

`plugins` installs nothing itself. The catalogue entry names the upstream repo,
and the store runs `toren plugin install <upstream> --yes` (if that fails with
`no manifest.json` and `git` is installed, it clones the repo into a temporary
directory and installs from `metadata.path`, `plugins/<id>`, or `<id>`). When
`metadata.hosts` includes `desktopWidget`, it then runs
`toren plugin enable <id> --desktop`. Remove runs `toren plugin remove <id>`
(or deletes `$XDG_DATA_HOME/toren/plugins/<id>` if `toren` is not installed).
Without an `upstream` link there is no payload — an empty folder is not a
plugin — so the store refuses, and its error names the command that would work.

`barstyles` and `dockstyles` apply settings: installing writes the entry's
`metadata.settings.<group>` keys (`bar` or `dock`) into
`~/.config/toren/desktop/config.json` (`$XDG_CONFIG_HOME` honoured) and emits
`APPLYING` at 100. Removing refuses because the styles are part of the desktop.

## The revision

Every freshly built catalogue gets a revision: a SHA-256 over the sorted
identity of its items — category, id, version, manifest digest, the declared
window manager, a digest of declared package managers, the paused state and the
declared upstream links — everything an upstream change can alter, and nothing
volatile (local install state, timestamps). Viewing the catalogue acknowledges
the revision by writing it to `~/.cache/toren-store/seen-revision`
(`XDG_CACHE_HOME` honoured), and only when it shows items — an empty first
view, which is an offline machine, never becomes the seen baseline.

`check` builds the catalogue again and answers
`{"revision","updateAvailable","offline"}`. It never writes the seen revision:
`updateAvailable` is true only when a revision has been seen at all, the
machine is not offline, and the revision differs. The window does not ask: it builds the catalogue
each time it opens and after every install or removal, and "Check for updates"
on the Library page builds it again.

`offline` is the catalogue's honesty flag: it is raised when a source failed to
load (or serves only a cache) and nothing in the answer proves that an upstream
was reachable. A provider that fails spoils only its own category record —
its `offline`, `cachedAt` and `error` — while the others still render.

## The window-manager gate

A catalogue item may name the window manager it was authored against
(`requiredWindowManager`). The store
asks the running provider once per launch — `toren wm status`, whose
`Provider:` line is the answer — and compares names; a third provider needs no
change in the store. An item named for another manager stays listed and keeps
any installed copy removable, but install and update are refused, so a control
that cannot work is never offered as if it could. An item that names nothing
runs anywhere, and a machine whose provider cannot be read gates nothing.

## Search

`search` reads `xbps-query -Rs`, keeps the hits where every word is in the
name or the one-line summary, folds in `flatpak search` results when `flatpak`
is installed, ranks an exact name first, then a prefix, then a substring, ties
by shorter name, and keeps up to 60 items. It also marks what is installed. The
query gets 20 seconds; the window runs it after a typed query pauses and shows
the hits with the shelf. An archive that answers nothing answers
`{"items": []}`, not an error.

## Open and settings

`open` starts the store window under its lock (`/usr/share/toren/session/toren-store`,
the session wrapper the OS ships) and calls `nav open` on it through quickshell
ipc, retrying for 3 s while the window settles; a second instance exits at the
lock, so the call simply reaches the first. It accepts `discover`, `library`
and the window's sections — `apps`, `barstyles`, `themes`, `colorschemes`, ...
(the names beyond the four categories are the window's own routes, empty until
a catalogue exists).

`settings` maps a category to the Settings page that manages it (`rices`,
`themes`, `barstyles`, and `dockstyles` to `appearance`; `plugins` and `bundles`
to `addons`; `fastfetch` to `fastfetch`) and asks `toren-shell hub open` for
that page; a category without one is an error.

## Authoring catalogue entries

One JSON file per item under `catalog/<kind>/`. Fictional files are skipped
silently by the loaders — a manifest that does not parse or whose id misses the
grammar vanishes from its shelf — which is why CI validates the data loudly
(the `catalog` job). A healthy entry carries at least:

```json
{
  "id": "weather",
  "category": "plugins",
  "name": "Weather",
  "summary": "Forecast island for the bar",
  "description": "...",
  "author": "...",
  "version": "0.1.0",
  "upstream": "https://github.com/USER/toren-plugin-weather"
}
```

For a plugin the `upstream` line is load-bearing: without it the entry has no
payload and install refuses, naming the command that would work. Id grammars:

| Kind                     | id grammar                                                                                                          |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------- |
| `plugins`                | `^[a-z0-9][a-z0-9-]*$` — enforced at load and by `toren plugin`, so an id can never escape its directory or read as an option |
| `dockstyles`, `barstyles` | `^[a-z0-9][a-z0-9._-]*$` — checked by CI (not by the loader at runtime)                                            |

Optional gates on any entry: `requiredWindowManager` (the gate above),
`requiredPackageManagers` (e.g. `["xbps"]`), `downloadPaused` with
`downloadPauseReason` (the item stays listed and removable, marked UNDER
CONSTRUCTION). Items honor the wider `Item` contract — tags, accent, surface,
kind, licence, screenshots — when a downstream page wants them.

`barstyles` and `dockstyles` manifests must carry non-empty
`metadata.settings.bar` or `metadata.settings.dock`; the loader skips any file
that does not parse or lacks settings under its group.

The catalogue ships empty of fiction today: `plugins/` and `themes/` carry no
entries at all, because a shelf entry is a promise — a plugin promises a real
upstream repo, a theme promises files that exist — and an entry that cannot
honor its promise is worse than no entry. Drop real ones in; the shelves pick
them up on the next build.

## What is not here, and why

- **No remote registry.** Toren Store's catalogues are the local JSON files in
  `catalog/`, the package manager and the plugin folder, and the local files
  are also the cached content — there is no snapshot of a registry to
  reconcile.
- **No stored Flatpak mirror.** When `flatpak` is installed on the host, the Apps
  provider merges its Flathub shelf, folds `flatpak search` results into
  `toren-store search`, and installs or removes Flatpak app ids through
  `flatpak --user`; there is no separate Flatpak shelf or registry copy.
- **No sudo.** The privilege path is polkit: `pkexec /usr/bin/tpm`, or
  `pkexec xbps-*` directly. The store process never holds a privilege.

## Checks

```sh
(cd cmd/toren-store && cargo fmt --check && cargo test --locked && cargo build --release --locked)
node --test ui/lib/store.test.mjs
find ui -name '*.qml' -exec /usr/lib/qt6/bin/qmllint {} +  # errors fail; the Quickshell/qs.Ui warnings are expected
```

CI runs the same set plus the catalogue-data validation; see
`.github/workflows/ci.yml`.

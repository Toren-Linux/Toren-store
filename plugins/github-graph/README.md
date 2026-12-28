# GitHub Graph

A Toren shell plugin (`github-graph`) for the desktop: your GitHub contributions
of the last year, with today's count and your current streak.

![The widget](assets/preview-widget.png)

## Use

It needs the GitHub command line program (`github-cli`), signed in:

```
gh auth login
toren-store install plugins github-graph
```

Drag it to move it, and drag its bottom right corner to resize it. The button in
its other corner has its size, its colours, a lock, and hiding it. Point at a day to read its count;
click your name to open your profile.

## What it reads and writes

- Runs `gh api graphql` every 15 minutes (every minute while that fails). `gh`
  talks to `api.github.com` with your own sign-in; the plugin never sees the
  token.
- Keeps the last answer in `pluginApi.stateDir` (`contributions.json`), so the
  graph is there at login and without a network.
- Opens `https://github.com/<you>` in the browser when you click your name.
- No privileged actions.

## Settings

| key     | type   | default  | description                                  |
| ------- | ------ | -------- | -------------------------------------------- |
| colours | choice | `github` | GitHub's greens, or the wallpaper's colour   |

## Author

mohitjoer <mohitjoe.r@gmail.com>: this plugin is community-made (`official` is
false).

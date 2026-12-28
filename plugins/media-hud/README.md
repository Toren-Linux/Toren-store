# Media HUD

A Toren shell plugin (`media-hud`) for the desktop: what is playing, with its
cover, progress and controls.

![The widget](assets/preview-widget.png)

## Use

```
toren-store install plugins media-hud
```

Drag it to move it, and drag its bottom right corner to resize it. The button in
its other corner has its size, its settings, a lock, and hiding it.

## What it reads and writes

- Listens to the players on the session bus (MPRIS) and sends them play, pause,
  next and previous when you press a button.
- Loads the cover from the address the player gives, which can be on the
  internet.
- Writes no files, and has no privileged actions.

## Settings

| key        | type   | default | description     |
| ---------- | ------ | ------- | --------------- |
| showArtist | toggle | true    | Show the artist |


## Author

mohitjoer <mohitjoe.r@gmail.com>: this plugin is community-made (`official` is
false).

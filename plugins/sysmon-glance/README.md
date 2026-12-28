# Sysmon Glance

A Toren shell plugin (`sysmon-glance`) for the desktop: processor, memory and
temperature.

![The widget](assets/preview-widget.png)

## Use

```
toren-store install plugins sysmon-glance
```

Drag it to move it, and drag its bottom right corner to resize it. The button in
its other corner has its size, its settings, a lock, and hiding it.

## What it reads and writes

- Reads `/proc/stat`, `/proc/meminfo` and the processor's temperature sensor.
- Runs `bin/cpu-sensor` once at the start to find that sensor, and
  `toren-sysmon ui` when you press Open monitor.
- Writes no files, uses no network and has no privileged actions.

## Settings

| key             | type   | default | description              |
| --------------- | ------ | ------- | ------------------------ |
| showTemp        | toggle | true    | Show the temperature     |
| pollIntervalSec | int    | 2       | Seconds between readings |


## Author

mohitjoer <mohitjoe.r@gmail.com>: this plugin is community-made (`official` is
false).

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository overview

An experimental IoT repository (mainly M5Stack). Each top-level directory is an independent tool/service with no dependencies between directories; each has its own README. When adding a new directory, also add a row to the directory table in the root `README.md`. READMEs at the root are written in Japanese.

## Build / upload

There is no build system, linter, or test suite. Projects are Arduino sketches built and flashed from the Arduino IDE or the VS Code Arduino extension. The board settings live in `.vscode/arduino.json`:

- Board (FQBN): `esp32:esp32:m5stack-core-esp32`
- Options: `FlashMode=qio,FlashFreq=80,PartitionScheme=default,UploadSpeed=921600,DebugLevel=none,EraseFlash=none`

Equivalent `arduino-cli` commands (requires the `esp32` core and the `M5Stack` library installed):

```sh
arduino-cli compile --fqbn esp32:esp32:m5stack-core-esp32 display_namecard
arduino-cli upload  --fqbn esp32:esp32:m5stack-core-esp32 -p <PORT> display_namecard
```

Each sketch directory name must match its `.ino` file name (Arduino convention).

## Projects

- `display_namecard/` — Uses the legacy `M5Stack.h` library (not M5Unified). On boot it lists the SD card contents on the LCD, then repeatedly draws `/namecard.jpg` from the SD card; button C powers the device off. The image must be placed on the SD card separately — it is not in the repo.

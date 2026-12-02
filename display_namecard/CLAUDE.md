# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this directory.

## Build / upload

There is no build system, linter, or test suite. This is an Arduino sketch built and flashed from the Arduino IDE or the VS Code Arduino extension. Board settings are in the repository root's `.vscode/arduino.json`:

- Board (FQBN): `esp32:esp32:m5stack-core-esp32`
- Options: `FlashMode=qio,FlashFreq=80,PartitionScheme=default,UploadSpeed=921600,DebugLevel=none,EraseFlash=none`

Equivalent `arduino-cli` commands, run from the repository root (requires the `esp32` core and the `M5Stack` library installed):

```sh
arduino-cli compile --fqbn esp32:esp32:m5stack-core-esp32 display_namecard
arduino-cli upload  --fqbn esp32:esp32:m5stack-core-esp32 -p <PORT> display_namecard
```

The directory name must match the `.ino` file name (Arduino convention).

## How it works

- Uses the legacy `M5Stack.h` library (not M5Unified).
- `setup()` lists the SD card contents on the LCD.
- `loop()` repeatedly draws `/namecard.jpg` from the SD card; button C powers the device off.
- The image must be placed on the SD card separately — it is not in the repo.

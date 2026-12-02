# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this directory.

## What this is

An experimental project to read an office access card with a **PN532** NFC module on a
**Raspberry Pi Zero WH v1**, identify its type, and (where technically possible) clone it to a
writable "magic" card — a personal "forgot my card" workaround, tested only on the owner's own
card and office. See `README.md` (Japanese) for the roadmap and the authorization/feasibility
caveats; keep those caveats intact in any edits.

## Hardware reality that constrains everything

- PN532 is **13.56 MHz only**. 125 kHz access cards (HID Prox, EM4100) cannot be read at all —
  do not propose code paths that pretend otherwise; the correct response is "different hardware".
- Clonability depends on card type (SAK): MIFARE Classic (SAK `08`/`18`) is usually clonable via
  key recovery (mfoc/mfcuk) + a Gen1a/Gen2 magic card; **DESFire (SAK `20`) is not clonable** —
  do not present a DESFire clone as achievable.

## Layout / tooling

- No build system. Shell scripts are run **on the Raspberry Pi**, not in CI or the cloud container.
- `scripts/setup.sh`  — installs `libnfc-bin`/`libnfc-examples`, configures the Pi UART for a
  PN532 in HSU mode, writes `/etc/nfc/libnfc.conf`. Requires a reboot.
- `scripts/identify.sh` — Step 1: runs `nfc-scan-device` / `nfc-list` and interprets the SAK.
- `docs/01_hardware.md` — wiring (UART default; I2C alternative).
- `docs/02_card_types.md` — SAK → card type → next step.

Default transport is **UART (HSU)** because the distro `libnfc` package ships with the UART driver
but typically *not* the I2C/SPI drivers (those need a source rebuild). Prefer UART unless the user
explicitly wants I2C.

## Progress

The project is step-based. Step 1 (identification) is the current focus; Steps 2–5 (dump, clone,
verify, carry) are described in `README.md` but not yet implemented.

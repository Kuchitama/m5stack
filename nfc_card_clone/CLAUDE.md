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
- Clonability depends on card type (SAK): MIFARE Classic (SAK `08`/`18`) is usually recoverable via
  key cracking (mfoc/mfcuk); **DESFire (SAK `20`) is not clonable** — do not present a DESFire clone
  as achievable.
- Step 3 "behave as the same card" is done by **PN532 emulation** (`nfc-emulate-uid`), not by writing
  a magic card — see `docs/adr/0004-clone-via-pn532-emulation.md`. Emulation reproduces UID-based auth;
  it cannot fully emulate MIFARE Classic CRYPTO1 sector auth (PN532 CRYPTO1 is initiator-side only), so
  whether the office reader checks UID-only vs sector keys is the open question that gates feasibility.

## Layout / tooling

- No build system. Shell scripts are run **on the Raspberry Pi**, not in CI or the cloud container.
- `scripts/setup.sh`  — UART path: installs `libnfc-bin`/`libnfc-examples`, configures the Pi UART
  for a PN532 in HSU mode, writes `/etc/nfc/libnfc.conf`. Requires a reboot.
- `scripts/setup_i2c.sh` — I2C path: builds libnfc from source with the `pn532_i2c` driver (the
  distro package lacks it), enables the I2C bus at a reduced baudrate (PN532 clock stretching),
  writes the I2C `/etc/nfc/libnfc.conf`. Requires a reboot.
- `scripts/identify.sh` — Step 1: runs `nfc-scan-device` / `nfc-list` and interprets the SAK.
  **Transport-agnostic** — it only reads `/etc/nfc/libnfc.conf`, so it works unchanged for UART or I2C.
- `docs/01_hardware.md` — wiring for both UART and I2C (each with a Mermaid pin diagram).
- `docs/02_card_types.md` — SAK → card type → next step.
- `docs/adr/` — Architecture Decision Records (hardware, toolchain, transport, clone method).
  When a design choice here is made or reversed, add/update an ADR rather than only editing prose.

Two transports are supported. **UART (HSU)** is the lighter path: the distro `libnfc` package ships
the UART driver, no rebuild. **I2C** needs a libnfc source rebuild (distro package omits the I2C/SPI
drivers) and a lowered bus speed because the Pi's hardware I2C mishandles the PN532's clock
stretching; for the heavy mfoc step (Step 2), UART tends to be more reliable.

## Progress

The project is step-based. Step 1 (identification) is the current focus; Steps 2–5 (dump, clone,
verify, carry) are described in `README.md` but not yet implemented.

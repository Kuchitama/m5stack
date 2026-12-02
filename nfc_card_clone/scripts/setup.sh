#!/usr/bin/env bash
#
# Step 1 setup: install libnfc and prepare the Raspberry Pi Zero's UART for a
# PN532 running in HSU (UART) mode. Run this ON THE RASPBERRY PI, then reboot.
#
#   chmod +x scripts/setup.sh
#   ./scripts/setup.sh
#   sudo reboot
#
set -euo pipefail

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "This script is meant to run on the Raspberry Pi (Linux)." >&2
  exit 1
fi

# Raspberry Pi OS: Bookworm uses /boot/firmware, older uses /boot.
BOOT=/boot/firmware
[[ -f "$BOOT/config.txt" ]] || BOOT=/boot
CONFIG="$BOOT/config.txt"
CMDLINE="$BOOT/cmdline.txt"

echo "[1/4] Installing libnfc tools (nfc-list, nfc-scan-device) ..."
sudo apt-get update
sudo apt-get install -y libnfc-bin libnfc-examples

echo "[2/4] Writing /etc/nfc/libnfc.conf (PN532 over UART) ..."
sudo mkdir -p /etc/nfc
sudo tee /etc/nfc/libnfc.conf >/dev/null <<'EOF'
# PN532 via High Speed UART (HSU). The PN532 DIP switch must be set to HSU.
device.name = "PN532 UART"
device.connstring = "pn532_uart:/dev/serial0"
EOF

echo "[3/4] Freeing the UART (enable_uart, disable-bt, drop serial console) ..."
# enable_uart=1
if ! grep -qE '^\s*enable_uart=1' "$CONFIG"; then
  echo 'enable_uart=1' | sudo tee -a "$CONFIG" >/dev/null
fi
# Hand the good PL011 UART to the GPIO header on Pi Zero W (frees it from BT).
if ! grep -qE '^\s*dtoverlay=disable-bt' "$CONFIG"; then
  echo 'dtoverlay=disable-bt' | sudo tee -a "$CONFIG" >/dev/null
fi
# Remove the serial login console so libnfc owns the port.
if grep -q 'console=serial0,115200' "$CMDLINE"; then
  sudo sed -i 's/console=serial0,115200 //g' "$CMDLINE"
fi
# Make sure the BT-serial service won't grab the port.
sudo systemctl disable hciuart 2>/dev/null || true

echo "[4/4] Done."
echo
echo "Boot config dir : $BOOT"
echo "A REBOOT is required for the UART changes to take effect:"
echo
echo "    sudo reboot"
echo
echo "After reboot, verify and read a card:"
echo "    ls -l /dev/serial0"
echo "    ./scripts/identify.sh"

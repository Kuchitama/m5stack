#!/usr/bin/env bash
#
# Step 1 (I2C variant): build libnfc from source WITH the PN532 I2C driver and
# configure the Raspberry Pi's I2C bus for a PN532 running in I2C mode.
#
# Why a source build? The distro package (libnfc-bin) is compiled WITHOUT the
# pn532_i2c / pn532_spi drivers, so apt alone cannot talk to a PN532 over I2C.
# UART needs no rebuild; I2C does. See docs/01_hardware.md.
#
#   chmod +x scripts/setup_i2c.sh
#   ./scripts/setup_i2c.sh
#   sudo reboot
#
set -euo pipefail

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "Run this on the Raspberry Pi (Linux)." >&2
  exit 1
fi

LIBNFC_VER="${LIBNFC_VER:-1.8.0}"

# Raspberry Pi OS: Bookworm uses /boot/firmware, older uses /boot.
BOOT=/boot/firmware
[[ -f "$BOOT/config.txt" ]] || BOOT=/boot
CONFIG="$BOOT/config.txt"

echo "[1/5] Installing build dependencies + i2c-tools ..."
sudo apt-get update
sudo apt-get install -y build-essential autoconf automake libtool pkg-config \
  libusb-dev i2c-tools wget

echo "[2/5] Enabling the I2C bus (reduced baudrate for PN532 clock stretching) ..."
# Enable hardware I2C.
if ! grep -qE '^\s*dtparam=i2c_arm=on' "$CONFIG"; then
  echo 'dtparam=i2c_arm=on' | sudo tee -a "$CONFIG" >/dev/null
fi
# The Pi's hardware I2C has a clock-stretching quirk and the PN532 stretches the
# clock. Run the bus at 100 kHz; drop to 50000 / 32000 if you see read errors,
# or switch to software I2C (dtoverlay=i2c-gpio) — see docs/01_hardware.md.
if ! grep -qE '^\s*dtparam=i2c_arm_baudrate=' "$CONFIG"; then
  echo 'dtparam=i2c_arm_baudrate=100000' | sudo tee -a "$CONFIG" >/dev/null
fi
# Ensure the userspace device node module loads at boot.
if ! grep -qE '^\s*i2c-dev' /etc/modules 2>/dev/null; then
  echo 'i2c-dev' | sudo tee -a /etc/modules >/dev/null
fi

echo "[3/5] Building libnfc ${LIBNFC_VER} from source with the I2C driver ..."
# Built into a temp dir; artifacts are left there (harmless) to avoid an rm.
SRC="$(mktemp -d)"
cd "$SRC"
wget -q "https://github.com/nfc-tools/libnfc/releases/download/libnfc-${LIBNFC_VER}/libnfc-${LIBNFC_VER}.tar.bz2"
tar xjf "libnfc-${LIBNFC_VER}.tar.bz2"
cd "libnfc-${LIBNFC_VER}"
# --sysconfdir=/etc so libnfc reads /etc/nfc/libnfc.conf (same path as the UART setup).
# --prefix=/usr/local so these binaries shadow any apt-installed ones on PATH.
./configure --prefix=/usr/local --sysconfdir=/etc \
  --with-drivers=pn532_i2c,pn532_uart,pn532_spi
make -j"$(nproc)"
sudo make install
sudo ldconfig

echo "[4/5] Writing /etc/nfc/libnfc.conf (PN532 over I2C) ..."
sudo mkdir -p /etc/nfc
sudo tee /etc/nfc/libnfc.conf >/dev/null <<'EOF'
# PN532 via I2C. The PN532 DIP switch must be set to I2C.
device.name = "PN532 I2C"
device.connstring = "pn532_i2c:/dev/i2c-1"
EOF

echo "[5/5] Done."
echo
echo "libnfc (I2C-enabled) installed at: $(command -v nfc-list || echo /usr/local/bin/nfc-list)"
echo "Build tree left in: $SRC  (safe to delete manually)"
echo "Boot config: $CONFIG"
echo
echo "REBOOT, then verify the PN532 is on the bus (expect address 0x24):"
echo "    sudo reboot"
echo "    i2cdetect -y 1"
echo "    ./scripts/identify.sh"

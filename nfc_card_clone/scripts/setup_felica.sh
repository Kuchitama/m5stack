#!/usr/bin/env bash
#
# Step 2/3 (FeliCa): install nfcpy in a venv. nfcpy has much better FeliCa (Type 3)
# support than libnfc — service enumeration and card (target) emulation.
# Run on the Pi:
#
#   ./scripts/setup_felica.sh
#
set -euo pipefail

echo "[1/3] Installing python venv tooling ..."
sudo apt-get update
sudo apt-get install -y python3-venv python3-pip

VENV="$HOME/.venv-felica"
echo "[2/3] Creating venv at $VENV and installing nfcpy ..."
python3 -m venv "$VENV"
"$VENV/bin/pip" install --upgrade pip
"$VENV/bin/pip" install nfcpy

echo "[3/3] Done."
echo
echo "nfcpy は PN532 を直接開きます（libnfc ツールと同時に使わないこと）。"
echo "シリアルポートへのアクセス権が無い場合:  sudo usermod -aG dialout \$USER  後に再ログイン"
echo
echo "自己診断:"
echo "    $VENV/bin/python -m nfc"
echo "調査 / エミュレーション:"
echo "    $VENV/bin/python scripts/felica_probe.py"
echo "    $VENV/bin/python scripts/felica_emulate.py"

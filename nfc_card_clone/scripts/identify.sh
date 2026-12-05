#!/usr/bin/env bash
#
# Step 1: identify a card. Checks the PN532 is reachable, reads whatever card is
# presented, and interprets the SAK so you know how (or whether) it can be cloned.
#
#   ./scripts/identify.sh
#
set -uo pipefail

echo "== 1. PN532 device check =="
if ! nfc-scan-device -v 2>&1 | tee /tmp/nfc-scan.txt | grep -qiE 'pn53|chip|device'; then
  cat /tmp/nfc-scan.txt
  cat <<'MSG'

PN532 not detected. Check:
  - DIP switch is on HSU (UART)
  - wiring (PN532 TX -> Pi RXD/GPIO15, PN532 RX -> Pi TXD/GPIO14, cross-over)
  - /etc/nfc/libnfc.conf points at pn532_uart:/dev/serial0
  - you rebooted after scripts/setup.sh
MSG
  exit 1
fi
cat /tmp/nfc-scan.txt
echo

echo "== 2. Tap a 13.56 MHz card on the PN532 now =="
OUT="$(nfc-list -v 2>&1)"
echo "$OUT"
echo

if echo "$OUT" | grep -qi 'FeliCa'; then
  echo ">> Detected: FeliCa. 読取は可能だがクローンは別難易度。"
  exit 0
fi

if ! echo "$OUT" | grep -qiE 'ISO/IEC 14443A|target'; then
  cat <<'MSG'
>> No 13.56 MHz card was read.

考えられる原因:
  1. 125kHz カード (HID Prox / EM4100 等) → PN532 では読めません。ハード変更が必要。
  2. カードがうまくかざせていない / 距離が遠い。
  3. 配線・DIP スイッチ・設定の問題 → docs/01_hardware.md を参照。
MSG
  exit 1
fi

# Extract the last hex byte on the SAK line.
SAK="$(echo "$OUT" | grep -i 'SAK' | grep -oiE '[0-9a-f]{2}' | tail -1 | tr '[:upper:]' '[:lower:]')"
UID="$(echo "$OUT" | grep -i 'UID' | head -1 | sed -E 's/.*:\s*//')"

echo "== 3. Interpretation =="
echo "UID : ${UID:-?}"
echo "SAK : ${SAK:-?}"
case "$SAK" in
  00) echo ">> MIFARE Ultralight / NTAG。UID 固定なら複製容易、UID 認証ありなら要マジックカード。" ;;
  08) echo ">> MIFARE Classic 1K。クローン見込み高。→ Step 2 (mfoc でキー解析)。" ;;
  09) echo ">> MIFARE Mini。→ Step 2。" ;;
  18) echo ">> MIFARE Classic 4K。クローン見込み高。→ Step 2 (mfoc でキー解析)。" ;;
  10|11) echo ">> MIFARE Plus (SL2)。Classic 互換モードなら可能性あり。" ;;
  20) echo ">> ISO14443-4 (DESFire 等)。暗号認証のため実質クローン不可。ここで打ち止め。" ;;
  28) echo ">> SmartMX + Classic emu。Classic 相当として試す余地あり。" ;;
  38) echo ">> SmartMX + Classic 4K emu。同上。" ;;
  *)  echo ">> 未分類の SAK。docs/02_card_types.md を参照して判断してください。" ;;
esac
echo
echo "詳しい早見表: docs/02_card_types.md"

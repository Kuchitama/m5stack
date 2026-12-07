#!/usr/bin/env bash
#
# Step 1: identify a card. Checks the PN532 is reachable, polls for a card for a
# few seconds, then interprets the result so you know how (or whether) it can be
# cloned. Transport-agnostic: it only uses whatever /etc/nfc/libnfc.conf defines.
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

echo "== 2. カードを PN532 のアンテナ面に平らに当て続けてください（最大 ~15 秒待機） =="
# A non-zero "... target(s) found" line means something was actually read.
FOUND_RE='[1-9][0-9]*[[:space:]].*target\(s\) found'
OUT=""
for _ in $(seq 1 15); do
  OUT="$(nfc-list -v 2>&1)"
  if echo "$OUT" | grep -qE "$FOUND_RE"; then
    break
  fi
  printf '.'
  sleep 0.6
done
echo
echo "$OUT"
echo

if ! echo "$OUT" | grep -qE "$FOUND_RE"; then
  cat <<'MSG'
>> カードを読めませんでした（0 targets）。

考えられる原因:
  1. スキャン中にカードがアンテナから離れていた
     → カードを PN532 のアンテナ面に平らに密着させたまま、もう一度実行。
  2. 125kHz カード (HID Prox / EM4100 等) → PN532 では読めません。ハード変更が必要。
  3. カードが金属面や他のカードと重なっている → 1 枚だけでかざす。
MSG
  exit 1
fi

# FeliCa? (match only a real, non-zero detection)
if echo "$OUT" | grep -qiE "[1-9][0-9]*[[:space:]]+Felica.*found"; then
  IDM="$(echo "$OUT" | grep -iE 'NFCID2|IDm' | head -1 | sed -E 's/.*:[[:space:]]*//')"
  echo ">> FeliCa を検出。IDm: ${IDM:-?}"
  echo "   読取は可能だがクローンは別難易度（Suica 等の FeliCa 規格）。"
  exit 0
fi

# ISO/IEC 14443A: parse SAK / UID
SAK="$(echo "$OUT" | grep -i 'SAK' | grep -oiE '[0-9a-f]{2}' | tail -1 | tr '[:upper:]' '[:lower:]')"
UID="$(echo "$OUT" | grep -iE 'UID' | head -1 | sed -E 's/.*:[[:space:]]*//')"

echo "== 3. Interpretation =="
echo "UID : ${UID:-?}"
echo "SAK : ${SAK:-?}"
case "$SAK" in
  00) echo ">> MIFARE Ultralight / NTAG。UID ベース判定なら UID エミュレーションで対応可。" ;;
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

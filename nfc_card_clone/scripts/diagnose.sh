#!/usr/bin/env bash
#
# Diagnose "pn53x_check_communication error" — the PN532 is not responding over UART.
# The serial port opened, but the chip did not answer: usually UART assignment,
# wiring (TX/RX cross), DIP switch, or power. Run on the Pi:
#
#   ./scripts/diagnose.sh
#
set -uo pipefail

echo "===== 1. /dev/serial0 target  (want ttyAMA0, NOT ttyS0) ====="
ls -l /dev/serial0 /dev/serial1 2>&1
echo "  ttyAMA0 = PL011 (reliable).  ttyS0 = mini-UART (flaky on Pi Zero W => disable-bt NOT applied)."

echo
echo "===== 2. Boot config (enable_uart / disable-bt) ====="
for f in /boot/firmware/config.txt /boot/config.txt; do
  [ -f "$f" ] && { echo "-- $f --"; grep -nE 'enable_uart|disable-bt|core_freq|dtparam=uart' "$f" || echo "  (no matching lines)"; }
done

echo
echo "===== 3. Serial console / Bluetooth UART service (want inactive/disabled) ====="
for f in /boot/firmware/cmdline.txt /boot/cmdline.txt; do
  [ -f "$f" ] && { echo "-- $f --"; cat "$f"; }
done
for svc in serial-getty@ttyAMA0 serial-getty@ttyS0 hciuart; do
  printf "  %-26s %s\n" "$svc" "$(systemctl is-active "$svc" 2>/dev/null || echo unknown)"
done

echo
echo "===== 4. Port in kernel log ====="
sudo dmesg 2>/dev/null | grep -iE 'ttyAMA|ttyS0|serial|uart' | tail -n 15 || echo "  (dmesg unavailable)"

echo
echo "===== 5. libnfc config ====="
cat /etc/nfc/libnfc.conf 2>/dev/null || echo "  (missing)"

echo
echo "===== 6. PN532 probe (debug) ====="
LIBNFC_LOG_LEVEL=3 nfc-scan-device -v 2>&1 | tail -n 20

cat <<'NEXT'

----- 読み方 / 対処 -----
[1 が /dev/serial0 -> ttyS0 の場合]  disable-bt が効いていない。
   - 2 の config.txt に dtoverlay=disable-bt があるか、正しいファイル(/boot/firmware を優先)かを確認。
   - 無ければ該当 config.txt に追記して  sudo reboot。

[1 が ttyAMA0 なのに失敗する場合]  ほぼ配線か DIP か電源。
   - 配線は必ずクロス:
       PN532 TXD -> Pi pin10 (GPIO15 / RXD)
       PN532 RXD -> Pi pin8  (GPIO14 / TXD)
       GND は共通。VCC は 3.3V(pin1)。
   - DIP は HSU = 両方 OFF(0,0)。クローン基板はシルクが逆のことがあるので、逆位置も試す。
   - 電源不足だと無反応になることがある。3.3V で不安定なら 5V(pin2)給電も試す
     (その場合 PN532 の TXD が 5V になり Pi の RX には本来 3.3V が望ましい点に留意)。

[Pi 側 UART 単体を確認したい(ループバック)]  PN532 を外し、Pi の pin8 <-> pin10 を直結:
   sudo apt-get install -y python3-serial
   python3 -c "import serial,time;s=serial.Serial('/dev/serial0',115200,timeout=1);s.write(b'X');time.sleep(.1);print('loopback:',s.read(4))"
   'X'(b'X') が返れば Pi の UART は正常 => 原因は PN532 側(配線/DIP/電源)。
   何も返らなければ Pi の UART 設定側の問題。
NEXT

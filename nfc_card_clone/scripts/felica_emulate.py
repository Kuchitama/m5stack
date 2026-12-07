#!/usr/bin/env python3
"""
Step 3 (FeliCa): emulate the card's IDm with the PN532 and observe the reader.

Puts the PN532 into FeliCa (Type 3) target mode, answering the reader's Polling
with the captured IDm / PMm / System Code. This is the decisive test:

  - If the office reader authenticates on the IDm (+ system code) only, it should
    accept this and open. => clone-by-emulation works.
  - If the reader then issues Read Without Encryption / authenticated reads for a
    service, we cannot satisfy them (we don't have the data/keys). Run with --debug
    to see those commands in the log => the card is secured and NOT clonable here.

Run on the Pi via the nfcpy venv:
    ~/.venv-felica/bin/python scripts/felica_emulate.py            # uses ../.card.local
    ~/.venv-felica/bin/python scripts/felica_emulate.py --debug    # show reader commands
    ~/.venv-felica/bin/python scripts/felica_emulate.py --idm 01160500... --pmm 0332... --sys 8034

NOTE: nfcpy FeliCa target emulation on the PN532 is experimental; exact behavior
can vary by nfcpy/firmware version. Its primary job here is the IDm-only test and
revealing what the reader asks for.
"""
import argparse
import json
import logging
import os
import struct
import sys

try:
    import nfc
except ImportError:
    sys.exit("nfcpy がありません。./scripts/setup_felica.sh を実行し、venv の python で起動してください。")

DEVICE = "tty:AMA0:pn532"
CARD_FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".card.local")


def _hexbytes(s):
    return bytes.fromhex(s.replace(" ", "").replace(":", ""))


def load_card(args):
    if args.idm:
        idm = _hexbytes(args.idm)
        pmm = _hexbytes(args.pmm) if args.pmm else b"\x00" * 8
        sysc = int(args.sys, 16) if args.sys else 0xFFFF
    elif os.path.exists(CARD_FILE):
        d = json.load(open(CARD_FILE))
        idm, pmm, sysc = _hexbytes(d["idm"]), _hexbytes(d["pmm"]), int(d["sys"], 16)
    else:
        sys.exit("IDm 不明。先に felica_probe.py を実行するか、--idm/--pmm/--sys を指定してください。")
    if len(idm) != 8 or len(pmm) != 8:
        sys.exit("IDm/PMm は各 8 バイトである必要があります。")
    return idm, pmm, sysc


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--idm")
    ap.add_argument("--pmm")
    ap.add_argument("--sys")
    ap.add_argument("--debug", action="store_true", help="リーダとのやり取りをログ表示")
    args = ap.parse_args()

    if args.debug:
        logging.basicConfig(level=logging.DEBUG)
        logging.getLogger("nfc").setLevel(logging.DEBUG)

    idm, pmm, sysc = load_card(args)
    sensf_res = b"\x01" + idm + pmm + struct.pack(">H", sysc)

    print("IDm %s / SYS %04x でエミュレーション開始。リーダにかざしてください（Ctrl-C で終了）。"
          % (" ".join("%02x" % b for b in idm), sysc))

    def on_startup(target):
        target.sensf_res = sensf_res
        return target

    def on_connect(tag):
        print(">> リーダに認識されました（Polling 応答成功 = IDm 受理）:", tag)
        print("   このあとリーダがサービス読取を要求するなら --debug のログに現れます。")
        return True

    def on_release(tag):
        print(">> リーダから離脱")
        return True

    with nfc.ContactlessFrontend(DEVICE) as clf:
        try:
            while True:
                clf.connect(card={"on-startup": on_startup,
                                  "on-connect": on_connect,
                                  "on-release": on_release})
        except KeyboardInterrupt:
            print("\n終了")


if __name__ == "__main__":
    main()

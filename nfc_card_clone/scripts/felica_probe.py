#!/usr/bin/env python3
"""
Step 2 (FeliCa): probe the card to understand its structure.

Enumerates the system codes and service codes on a FeliCa card and tries to read
each service. The goal is to judge whether the card is effectively "IDm-only"
(no readable application data) or carries secured services (encrypted; not
clonable without the card keys).

Run on the Pi (PN532 on UART/HSU), via the nfcpy venv from setup_felica.sh:
    ~/.venv-felica/bin/python scripts/felica_probe.py

It also writes the captured IDm/PMm/SystemCode to ../.card.local (gitignored) so
felica_emulate.py can reuse them. The IDm is sensitive — keep it out of git.
"""
import json
import os
import struct
import sys

try:
    import nfc
    import nfc.tag.tt3
except ImportError:
    sys.exit("nfcpy がありません。先に ./scripts/setup_felica.sh を実行し、venv の python で起動してください。")

DEVICE = "tty:AMA0:pn532"  # /dev/serial0 -> ttyAMA0
CARD_FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".card.local")


def hexs(b):
    return " ".join("%02x" % x for x in bytearray(b))


def search_service_codes(tag):
    """Enumerate area/service nodes via the FeliCa 'Search Service Code' (0x0A) command."""
    nodes = []
    for idx in range(0, 0x10000):
        try:
            rsp = tag.send_cmd_recv_rsp(0x0A, struct.pack("<H", idx), 0.3, check_status=False)
        except Exception:
            break
        if not rsp or len(rsp) < 2 or rsp[0:2] == b"\xff\xff":
            break
        if len(rsp) >= 4:          # area node
            nodes.append(("area", struct.unpack("<H", rsp[0:2])[0]))
        else:                       # service node
            nodes.append(("service", struct.unpack("<H", rsp[0:2])[0]))
    return nodes


def try_read(tag, code):
    """Attempt Read Without Encryption of block 0 of a service code."""
    try:
        sc = nfc.tag.tt3.ServiceCode(code >> 6, code & 0x3F)
        bc = nfc.tag.tt3.BlockCode(0, service=0)
        data = tag.read_without_encryption([sc], [bc])
        return True, bytes(data)
    except Exception as e:
        return False, str(e)


def on_connect(tag):
    print("=" * 60)
    print("Tag:", tag)
    if not isinstance(tag, nfc.tag.tt3.Type3Tag):
        print(">> FeliCa(Type3) ではありません:", type(tag).__name__)
        return False

    idm, pmm, sys0 = tag.idm, tag.pmm, tag.sys
    print("IDm :", hexs(idm))
    print("PMm :", hexs(pmm))
    print("SYS :", "%04x" % sys0)

    try:
        syscodes = tag.request_system_code()
    except Exception as e:
        syscodes = [sys0]
        print("request_system_code 失敗:", e)
    print("System codes:", ", ".join("%04x" % s for s in syscodes))

    readable = protected = 0
    for sysc in syscodes:
        print("-" * 60)
        print("System %04x" % sysc)
        try:
            tag.polling(system_code=sysc)
        except Exception as e:
            print("  polling 失敗:", e)
            continue
        nodes = search_service_codes(tag)
        if not nodes:
            print("  サービスを列挙できず（素の IDm のみの可能性）")
            continue
        for kind, code in nodes:
            if kind == "area":
                print("  [area]    %04x" % code)
                continue
            ok, res = try_read(tag, code)
            if ok:
                readable += 1
                print("  [service] %04x  読取OK: %s" % (code, hexs(res[:16])))
            else:
                protected += 1
                print("  [service] %04x  読取NG（鍵/暗号が必要）" % code)

    print("=" * 60)
    print("まとめ: 読取OK=%d / 保護=%d サービス" % (readable, protected))
    if readable == 0:
        print(">> 素の IDm 判定の可能性 → Step 3 (IDm エミュレーション) を試す価値あり。")
    else:
        print(">> 読取可能なデータあり。ただし入退室判定に使う領域は暗号保護が通常。")
        print("   保護サービスが多いほど複製耐性が高い（= エミュレーションでは通らない公算）。")

    # Save for the emulator (gitignored). IDm is sensitive — do not commit.
    try:
        json.dump({"idm": hexs(idm), "pmm": hexs(pmm), "sys": "%04x" % sys0},
                  open(CARD_FILE, "w"))
        print("\nカード情報を保存:", CARD_FILE, "（.gitignore 済み。git に入れないこと）")
    except Exception as e:
        print("保存失敗:", e)
    return False


def main():
    try:
        clf = nfc.ContactlessFrontend(DEVICE)
    except Exception as e:
        sys.exit("PN532 を開けません (%s): %s\n権限不足なら dialout グループ追加か sudo で。" % (DEVICE, e))
    print("カードを PN532 に当ててください（最大 ~10 秒待機）...")
    try:
        clf.connect(rdwr={"on-connect": on_connect, "iterations": 10, "interval": 1.0})
    finally:
        clf.close()


if __name__ == "__main__":
    main()

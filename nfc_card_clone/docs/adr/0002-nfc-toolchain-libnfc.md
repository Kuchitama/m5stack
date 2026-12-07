# 0002. NFC ツールチェーンに libnfc を採用

- ステータス: Accepted
- 日付: 2026-12-02

## コンテキスト

このプロジェクトは単なる読取ではなく、MIFARE Classic のキー解析（Step 2）と
エミュレーションによる提示（Step 3、→ ADR 0004）まで行う。これらを一貫して扱えるツール基盤が必要。

## 決定

**libnfc** を土台にする。付随して以下のツール群を使う:

- `nfc-list` / `nfc-scan-device` … カード識別（Step 1）
- `mfoc` / `mfcuk` … MIFARE Classic のキー解析（Step 2）
- `nfc-mfclassic` … 全セクタのダンプ読取（Step 2）
- `nfc-emulate-uid` 等 … UID エミュレーションでリーダに提示（Step 3、→ ADR 0004）

補足（FeliCa 判明後）: 対象カードは FeliCa だった（→ ADR 0005）。FeliCa の調査・Type3 エミュレーションは
libnfc では弱いため、この経路では **nfcpy** を併用する（`felica_probe.py` / `felica_emulate.py`）。
識別（`identify.sh`）までは引き続き libnfc を使う。

## 検討した代替案

| 案 | 評価 |
| --- | --- |
| **libnfc 系**（採用） | クラック（mfoc/mfcuk）と書込（nfc-mfclassic）まで揃う。情報も豊富。 |
| nfcpy (Python) | 読取・NDEF 中心。Classic のキー解析や低レベル操作のエコシステムが弱い。 |
| Adafruit CircuitPython PN532 / py532lib | API は手軽だが同様にクラック系ツールがなく、Step 2-3 を自前実装する羽目になる。 |

## 影響

- Step 2-3 で既存ツール（mfoc, nfc-mfclassic）をそのまま活用でき、実装負担が小さい。
- libnfc の接続ドライバ事情が接続方式の選択に影響する: distro パッケージは UART ドライバを含むが
  I2C/SPI ドライバを含まないことが多い。→ 接続方式の決定は ADR 0003 で扱う。
- 識別スクリプト `identify.sh` は libnfc の CLI に薄く被せる形とし、接続方式に依存しない設計にする。

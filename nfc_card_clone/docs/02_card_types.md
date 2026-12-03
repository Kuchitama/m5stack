# カード種別の判定（SAK / ATQA の読み方）

`identify.sh`（＝ `nfc-list -v`）が 13.56MHz カードを検出すると、こんな出力が出る:

```
ISO/IEC 14443A (106 kbps) target:
    ATQA (SENS_RES): 00  04
       UID (NFCID1): de ad be ef
      SAK (SEL_RES): 08
```

- **UID**: カードの識別子。クローンでこれを一致させる必要があることが多い。
- **SAK**: カード方式を見分ける主要な手がかり。

## SAK 早見表

| SAK | 方式 | クローン見込み | 次のステップ |
| --- | --- | --- | --- |
| `00` | MIFARE Ultralight / NTAG | 条件付き | UID ベースの判定なら UID エミュレーションで対応可 |
| `08` | MIFARE Classic 1K | **高い** | → Step 2（mfoc でキー解析） |
| `09` | MIFARE Mini | 高い | → Step 2 |
| `18` | MIFARE Classic 4K | **高い** | → Step 2 |
| `10` / `11` | MIFARE Plus (SL2) | 中 | Classic 互換モードなら可能性あり |
| `20` | ISO 14443-4 (DESFire 等) | **実質不可** | 暗号認証。複製耐性あり＝ここで打ち止め |
| `28` | SmartMX + Classic emu | 中 | Classic 相当として試す余地あり |
| `38` | SmartMX + Classic 4K emu | 中 | 同上 |

> FeliCa の場合は `FeliCa (212 kbps) target` と表示される。読取は可能だがクローンは別難易度。

## 何も検出されない場合

`identify.sh` が「何も読めない」で終わるときの主な原因:

1. **125kHz カード**（HID Prox / EM4100 等）→ PN532 では物理的に読めない。ハード変更が必要。
2. 配線ミス / DIP スイッチが HSU になっていない → `docs/01_hardware.md` を再確認。
3. PN532 自体が認識されていない → `nfc-scan-device -v` でデバイスが出るか確認。

## 判定後の分岐

- **MIFARE Classic（SAK 08 / 18）** → Step 2 へ。mfoc / mfcuk でキーを解析し全セクタをダンプ。
  Step 3 では PN532 エミュレーションでリーダに提示する（まず UID ベース。リーダが鍵認証まで行うかは
  要確認。詳細は [ADR 0004](./adr/0004-clone-via-pn532-emulation.md)）。
- **DESFire（SAK 20）** → クローン不可。実験としては「複製耐性を確認」という結論で区切る。
- **Ultralight / NTAG（SAK 00）** → データ構造を確認し、UID 認証の有無で可否が変わる。
- **125kHz / 無反応** → PN532 非対応。別アプローチを検討。

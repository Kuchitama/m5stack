# NFC Card Clone (PN532)

自社オフィスのセキュリティカードを PN532 NFC モジュールで読み取り、内容をクローンして
「カード忘れ」時の代替として使えるかを検証する実験的プロジェクト。段階的（Step 制）で進める。

> ⚠️ 前提・運用ルール
> - **自分が正規に発行を受けている、自社オフィスのカード**のみを対象とする実験です。
> - 他人のカードの複製や、許可されていない設備への利用は行いません。
> - 実運用（常用）に進める前に、情報システム／総務の了承を取ること。
> - カード種別によってはクローン**不可**（後述）。読めない・複製できない＝そのカードが複製耐性を持つということで、それ自体が有用な検証結果。

## ハードウェア

- **Raspberry Pi Zero WH v1**（まずはこれで検証）
- **PN532 NFC RFID モジュール**（13.56MHz / HSU・I2C・SPI 切替式の V3 基板を想定）
- Step 3 は PN532 エミュレーションで行うため、追加の物理カードは不要（→ [ADR 0004](./docs/adr/0004-clone-via-pn532-emulation.md)）

### 重要: PN532 は 13.56MHz 専用

オフィスの入退室カードは大きく2系統に分かれる:

| 周波数 | 代表的な方式 | PN532 |
| --- | --- | --- |
| **13.56MHz** | MIFARE Classic / DESFire / FeliCa / NTAG 等 | ✅ 読める |
| **125kHz** | HID Prox / EM4100 / EM4200 等 | ❌ **読めない（別ハードが必要）** |

→ まず **Step 1** でどちらかを判定する。125kHz だった場合はこのアプローチは使えないので、
125kHz 対応リーダ／ライタ（例: Proxmark3 など）へ方針転換する。

## ロードマップ

- [x] **Step 0**: プロジェクト作成・方針決定
- [x] **Step 1: カード識別** … 対象は **FeliCa**（System Code `0x8034` = 自社システム独自コード）と判明 → [ADR 0005](./docs/adr/0005-target-card-is-felica.md)
- [ ] **Step 2: FeliCa 調査** … nfcpy で system/service を列挙し、IDm のみか暗号サービス有りかを把握（`felica_probe.py`）← **いまここ**
- [ ] **Step 3: IDm エミュレーション** … PN532 を FeliCa ターゲットにし IDm を提示、実リーダで解錠可否を検証（`felica_emulate.py`）
- [ ] **Step 4: 判定** … 解錠できれば成立 / できなければ複製耐性ありで打ち止め
- [ ] **Step 5: 携帯運用** … 成立時のみ、常用に向けた構成の検討

> 詳細は [`docs/03_felica.md`](./docs/03_felica.md)。FeliCa は IDm を書き換える物理クローンが不可で、
> 唯一の道が IDm エミュレーション。成否は「リーダが IDm だけ見るか / 暗号サービスまで読むか」で決まる。

### カード種別ごとの見込み

| カード | クローン見込み | 補足 |
| --- | --- | --- |
| MIFARE Classic 1K/4K | 条件付き | リーダが UID 判定ならエミュレーションで可。CRYPTO1 鍵認証まで行う場合は要検証（[ADR 0004](./docs/adr/0004-clone-via-pn532-emulation.md)） |
| MIFARE Ultralight / NTAG | 条件付き | UID ベース判定なら UID エミュレーションで対応 |
| MIFARE DESFire (EV1/EV2) | **実質不可** | 相互認証（AES/3DES）で複製耐性あり |
| FeliCa | 困難 | 読取は可だが複製は別難易度 |
| 125kHz (HID/EM) | PN532 では不可 | ハード変更が必要 |

## Step 1 のやり方

配線の詳細は [`docs/01_hardware.md`](./docs/01_hardware.md)、
読み取り結果の読み方は [`docs/02_card_types.md`](./docs/02_card_types.md) を参照。

1. PN532 の DIP スイッチを接続方式（**HSU(UART)** 推奨 / **I2C** も可）に設定し、Pi と配線する
2. Pi 上でセットアップを実行 → **再起動**
   - UART: `scripts/setup.sh`（apt の libnfc でOK・軽い）
   - I2C: `scripts/setup_i2c.sh`（libnfc 再ビルドが必要・2本配線）
3. `scripts/identify.sh` を実行し、カードをかざす（UART/I2C 共通）
4. 出力された SAK から種別を判定 → Step 2 以降の方針を決める

> UART と I2C の違い・クロックストレッチ対処は `docs/01_hardware.md` を参照。

> このリポジトリは Pi 側で動かすスクリプト・ドキュメント一式です。クラウド環境では
> ハードがないため実行確認はできません。実機（Pi Zero WH）上で実行してください。

## 設計判断の記録 (ADR)

ハードウェア選定・ツールチェーン・接続方式などの検討と決定は [`docs/adr/`](./docs/adr/) に記録している。

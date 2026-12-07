# m5stack

M5Stack などを使った IoT 関係の実験用リポジトリです。

## 構成

各ディレクトリはそれぞれ独立したツール／サービスになっています。
ディレクトリ間に依存関係はなく、個別にビルド・実行できます。
使い方や詳細は各ディレクトリの README を参照してください。

| ディレクトリ | 概要 |
| --- | --- |
| [display_namecard](./display_namecard) | M5Stack の LCD に名刺を表示する Arduino スケッチ |
| [nfc_card_clone](./nfc_card_clone) | PN532 + Raspberry Pi でオフィスのセキュリティカードを読取・クローンする実験 |

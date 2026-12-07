# Architecture Decision Records (ADR)

このプロジェクトで検討・決定した事項の記録。1 決定 = 1 ファイル。
形式は [Michael Nygard 版 ADR](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) に準拠
（ステータス / コンテキスト / 決定 / 検討した代替案 / 影響）。

| # | タイトル | ステータス |
| --- | --- | --- |
| [0001](./0001-hardware-platform.md) | ハードウェア: Raspberry Pi Zero WH + PN532 で始める | Accepted |
| [0002](./0002-nfc-toolchain-libnfc.md) | NFC ツールチェーンに libnfc を採用 | Accepted |
| [0003](./0003-pn532-transport-uart.md) | PN532 の接続方式に UART (HSU) を採用 | Accepted |
| [0004](./0004-clone-via-pn532-emulation.md) | 「同じカードとして振る舞う」は PN532 エミュレーションで実現する | Accepted |
| [0005](./0005-target-card-is-felica.md) | 対象カードは FeliCa — IDm エミュレーションで可否を検証する | Accepted / 検証中 |

> ステータス: Proposed（提案中・未検証）/ Accepted（採用）/ Superseded（別 ADR で置換）。
> 決定を覆す場合は既存 ADR を書き換えず、新しい ADR を追加して旧 ADR を Superseded にする。

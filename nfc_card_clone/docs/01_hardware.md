# Step 1 配線ガイド（PN532 ↔ Raspberry Pi Zero WH）

PN532 は HSU(UART) / I2C / SPI を切り替えられる。ここでは **libnfc の標準パッケージでそのまま
使える HSU(UART)** を推奨とする（I2C/SPI は後述のとおり libnfc の再ビルドが必要なことが多い）。

## 1. PN532 の DIP スイッチを HSU に

赤い V3 基板の 2連 DIP スイッチ（SET0 / SET1）を **HSU** の位置へ。
（基板シルクの印字に従うこと。代表例: HSU=`0,0` / I2C=`1,0` / SPI=`0,1`）

## 2. 配線（UART）

PN532 を **3.3V 給電**にすると TXD が 3.3V 振幅になり、Pi の RX(GPIO15) にそのまま繋げて安全。

| PN532 ピン | Pi Zero 物理ピン | 機能 |
| --- | --- | --- |
| VCC | 1 番 | 3.3V |
| GND | 6 番 | GND |
| TXD (TX) | 10 番 | GPIO15 / RXD（Pi が受信） |
| RXD (RX) | 8 番 | GPIO14 / TXD（Pi が送信） |

> TX↔RX はクロスで接続する（PN532 TX → Pi RX、PN532 RX → Pi TX）。

```
 PN532            Pi Zero (header)
 VCC  ──────────── pin1  3V3
 GND  ──────────── pin6  GND
 TXD  ──────────── pin10 GPIO15 (RXD)
 RXD  ──────────── pin8  GPIO14 (TXD)
```

結線図（矢印の向きが TX↔RX のクロスを表す）:

```mermaid
graph LR
  subgraph PN532["PN532（HSU / UART モード）"]
    V[VCC]
    G[GND]
    T[TXD]
    R[RXD]
  end
  subgraph PI["Raspberry Pi Zero WH"]
    P1["pin1 · 3V3"]
    P6["pin6 · GND"]
    P10["pin10 · GPIO15 / RXD"]
    P8["pin8 · GPIO14 / TXD"]
  end
  V ===|"3.3V"| P1
  G ===|"GND"| P6
  T -->|"TX → RX"| P10
  P8 -->|"TX → RX"| R
  classDef pwr fill:#ffe5e5,stroke:#c00;
  classDef gnd fill:#eee,stroke:#333;
  class V,P1 pwr;
  class G,P6 gnd;
```

## 3. Pi 側の UART を空ける

`scripts/setup.sh` が以下を自動で行う:

- `enable_uart=1` を config.txt に追加
- `dtoverlay=disable-bt` を追加（Pi Zero **W** は Bluetooth が優秀な PL011 UART を占有しているため、
  これを外して GPIO 側へ回し、`/dev/serial0` を安定動作させる）
- cmdline.txt からシリアルコンソール（`console=serial0,115200`）を除去

適用後は **再起動が必須**。

手動でやる場合は `sudo raspi-config` → *Interface Options* → *Serial Port*
→ ログインシェル= **No** / シリアルHW= **Yes**、さらに上記 `disable-bt` を追記。

## 4. 確認

再起動後:

```sh
ls -l /dev/serial0      # → ttyAMA0 へのシンボリックリンクであること
./scripts/identify.sh
```

---

## 代替: I2C で繋ぐ場合（上級）

I2C は配線が SDA/SCL の2本で済むが、**Raspbian/Debian の libnfc パッケージは I2C/SPI ドライバ無効で
ビルドされていることが多く**、その場合は libnfc をソースから
`--with-drivers=pn532_i2c,pn532_uart,pn532_spi` 付きで再ビルドする必要がある。

配線（I2C）:

| PN532 | Pi Zero | 機能 |
| --- | --- | --- |
| VCC | pin1 | 3.3V |
| GND | pin6 | GND |
| SDA | pin3 | GPIO2 / SDA1 |
| SCL | pin5 | GPIO3 / SCL1 |

`/etc/nfc/libnfc.conf`:

```
device.name = "PN532 I2C"
device.connstring = "pn532_i2c:/dev/i2c-1"
```

`sudo raspi-config` で I2C を有効化し、`i2cdetect -y 1` で `0x24` が見えれば配線OK。
まずは UART で Step 1 を通し、必要になったら I2C を検討するのがおすすめ。

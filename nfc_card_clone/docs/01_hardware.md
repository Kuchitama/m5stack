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

### ピン配置図

緑枠が UART 配線で使う4ピン。`pin1` は基板の四角パッド側が目印。`pin8`・`pin10` は隣同士で、
ループバックA（下記トラブルシュート）はこの2本を直結する。

![Raspberry Pi Zero WH ピン配置（PN532 UART 配線）](./images/pi_pinout.png)

> 図は `docs/images/gen_pinout.py` で再生成できる（SVG は `docs/images/pi_pinout.svg`）。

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

## 別方式: I2C で繋ぐ場合

配線が SDA/SCL の2本で済むのが利点。UART とどちらを使ってもよいが、I2C には2つの前提がある。

1. **libnfc の再ビルドが必要**: Raspbian/Debian の `libnfc-bin` は I2C/SPI ドライバ無効でビルド
   されているため、`nfc-list` 等を I2C で使うには libnfc をソースから
   `--with-drivers=pn532_i2c,pn532_uart,pn532_spi` 付きで再ビルドする（`scripts/setup_i2c.sh` が自動化）。
2. **クロックストレッチの癖**: Pi の HW I2C はクロックストレッチに弱く、PN532 はこれを使う。
   バス速度を 100kHz 以下に落として回避する（`setup_i2c.sh` が `i2c_arm_baudrate=100000` を設定）。
   重い処理（Step 2 の mfoc）で不安定なら速度をさらに下げるか、ソフト I2C（後述）か UART を使う。

### 1. DIP スイッチを I2C に

2連 DIP を **I2C** の位置へ（基板シルクに従う。代表例: I2C=`1,0`）。

### 2. 配線（I2C）

I2C はバスなので TX/RX のようなクロスはなく、SDA↔SDA / SCL↔SCL でまっすぐ繋ぐ。

| PN532 ピン | Pi Zero 物理ピン | 機能 |
| --- | --- | --- |
| VCC | 1 番 | 3.3V |
| GND | 6 番 | GND |
| SDA | 3 番 | GPIO2 / SDA1 |
| SCL | 5 番 | GPIO3 / SCL1 |

```mermaid
graph LR
  subgraph PN532["PN532（I2C モード）"]
    V[VCC]
    G[GND]
    SDA[SDA]
    SCL[SCL]
  end
  subgraph PI["Raspberry Pi Zero WH"]
    P1["pin1 · 3V3"]
    P6["pin6 · GND"]
    P3["pin3 · GPIO2 / SDA1"]
    P5["pin5 · GPIO3 / SCL1"]
  end
  V ===|"3.3V"| P1
  G ===|"GND"| P6
  SDA ---|"SDA"| P3
  SCL ---|"SCL"| P5
  classDef pwr fill:#ffe5e5,stroke:#c00;
  classDef gnd fill:#eee,stroke:#333;
  class V,P1 pwr;
  class G,P6 gnd;
```

### 3. セットアップ ＆ 確認

```sh
./scripts/setup_i2c.sh     # 依存導入 + libnfc 再ビルド + I2C 有効化 + libnfc.conf
sudo reboot
i2cdetect -y 1             # 0x24 が見えれば配線OK（PN532 の I2C アドレス）
./scripts/identify.sh      # 以降は UART と共通（libnfc.conf を見るだけ）
```

`/etc/nfc/libnfc.conf`（`setup_i2c.sh` が生成）:

```
device.name = "PN532 I2C"
device.connstring = "pn532_i2c:/dev/i2c-1"
```

### クロックストレッチで読めない時

`i2cdetect` では見えるのに `identify.sh` が失敗／不安定な場合、クロックストレッチが原因のことが多い。

- まず速度を下げる: config.txt の `dtparam=i2c_arm_baudrate=100000` を `50000` や `32000` へ。
- それでも不安定なら**ソフト I2C**（GPIO ビットバング。クロックストレッチを正しく扱える）に切替:
  config.txt に `dtoverlay=i2c-gpio,bus=3,i2c_gpio_sda=23,i2c_gpio_scl=24` を追加し、配線を
  GPIO23(pin16)=SDA / GPIO24(pin18)=SCL に変更、`libnfc.conf` を `pn532_i2c:/dev/i2c-3` にする。

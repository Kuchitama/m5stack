# Step 2-3: FeliCa カードの調査とエミュレーション

Step 1 で、対象カードが **FeliCa**（System Code `0x8034` = 自社システム独自コード、公開規格ではない）
と判明した。MIFARE Classic と異なり FeliCa は:

- **IDm を書き換えられる「マジックカード」が存在しない** → 物理複製は不可。
- **PN532 は FeliCa のエミュレーションが可能** → 現実的な道は「Pi+PN532 で IDm を提示」する一択。
- 成否は**リーダが何を見るか**で決まる:
  - IDm（＋システムコード）だけで判定 → エミュレーションで解錠できる可能性あり。
  - 暗号認証付きのサービス読取まで行う → 鍵が必要で**実質クローン不可**（DESFire 同様）。

> 注意: 暗号保護された FeliCa は、Flipper/Proxmark/ChameleonUltra 等の別機器でも複製できない。
> 「IDm のみ判定か否か」がこのカードの全てを決める。

## ツール: nfcpy

FeliCa は libnfc より [nfcpy](https://nfcpy.readthedocs.io/) が得意（system/service 列挙・Type3 エミュレーション）。

```sh
./scripts/setup_felica.sh          # venv を作り nfcpy を導入
# 以降は venv の python で実行する:
~/.venv-felica/bin/python scripts/felica_probe.py
```

> 権限エラー時: `sudo usermod -aG dialout $USER` して再ログイン、または sudo で venv python を実行。
> nfcpy は PN532 を直接開くので、libnfc ツール（identify.sh 等）と**同時に動かさない**こと。

## Step 2: カード調査 (`felica_probe.py`)

カードのシステムコードとサービスコードを列挙し、各サービスの読取可否を判定する。

```sh
~/.venv-felica/bin/python scripts/felica_probe.py
```

出力の見かた:

- `読取OK=0 / 保護=N` … 読める生データが無い → **素の IDm 判定の可能性**。Step 3 を試す価値あり。
- `読取OK>0` … 読めるデータあり。ただし入退室判定に使う領域は暗号保護が通常で、
  **保護サービスが多いほど複製耐性が高い**（＝エミュレーションでは通らない公算）。

調査結果として IDm/PMm/SystemCode を `../.card.local`（**gitignore 済み**）に保存し、Step 3 で再利用する。

## Step 3: IDm エミュレーション (`felica_emulate.py`)

PN532 を FeliCa ターゲットにして、保存した IDm をリーダに提示する。**最終的な可否判定**。

```sh
~/.venv-felica/bin/python scripts/felica_emulate.py          # .card.local を使用
~/.venv-felica/bin/python scripts/felica_emulate.py --debug  # リーダの要求コマンドを表示
```

判定:

| 挙動 | 意味 |
| --- | --- |
| リーダが解錠した | **IDm のみ判定** → エミュレーションでのクローン成立 🎉 |
| 認識されるが解錠しない / `--debug` でサービス読取要求が出る | リーダが**暗号サービスを読む** → 鍵が無く不可（複製耐性あり） |
| 全く認識されない | エミュレーション設定（sensf_res 等）か PN532 の target 対応の要調整 |

> `felica_emulate.py` の FeliCa ターゲット動作は nfcpy/ファームのバージョンに依存する実験的機能。
> 主目的は「IDm のみで通るか」の検証と、リーダが何を要求するかの観察。

## セキュリティ / 運用

- **IDm はリポジトリにコミットしない**（IDm-only システムでは事実上の認証情報）。実データは `.card.local` に置き git 管理外。
- 自社オフィスの自分のカードでのみ検証する。常用前に情シス/総務の了承を取る。

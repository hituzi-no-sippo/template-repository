# template-repository

新しいリポジトリを作るときの土台にするテンプレート。
開発に使うツールを [aqua](https://aquaproj.github.io) (CLI ツールをバージョンを固定して入れるツール) で管理する。言語ごとのツールは入れていない。

## 使い始める

glibc を使う Linux (Debian、Ubuntu、Arch Linux など。amd64 か arm64) で動く。Git、curl、bash が要る。

### 1. aqua を入れる

`aqua version` が動くなら、インストールは要らない。PATH の設定だけを確かめる。

```bash
curl -sSfLO https://raw.githubusercontent.com/aquaproj/aqua-installer/v4.2.1/aqua-installer
echo "1f7d1aa992a4119ab3f36a06a9f04e128d8fd89569d8e98e5598971b4934df7c  aqua-installer" | sha256sum -c - &&
  bash aqua-installer -v v2.66.1
rm aqua-installer
```

`sha256sum` が `OK` を出さなければ、ダウンロードしたファイルが想定と違うので、`aqua-installer` は動かない。
ほかの入れ方は、[aqua の文書](https://aquaproj.github.io/docs/install)にある。

aqua が入れたツールを使えるように、PATH を設定する。シェルの設定ファイルにも同じ行を書く。

```bash
export PATH="${AQUA_ROOT_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/aquaproj-aqua}/bin:$PATH"
```

fish では次のように書く。

```fish
fish_add_path --move --prepend ~/.local/share/aquaproj-aqua/bin
```

`AQUA_ROOT_DIR` か `XDG_DATA_HOME` を設定しているなら、fish のパスを bash の行と同じ場所に替える。

### 2. リポジトリを取る

```bash
git clone https://github.com/hituzi-no-sippo/template-repository.git
cd template-repository
```

テンプレートから作ったリポジトリでは、URL とディレクトリの名前を、作ったリポジトリのものに替える。

### 3. ツールを入れる

```bash
aqua install
```

aqua は、ダウンロードしたファイルを `aqua-checksums.json` の checksum と比べ、違えば失敗する。

### 4. 確かめる

```bash
hk --version
pkl --version
```

`imports/hk.yaml` と `imports/pkl.yaml` に書いたバージョンが出れば、開発環境はできている。
違うバージョンが出たら、別の場所に入れたものが先に見つかっている。`which -a hk pkl` で場所を調べ、aqua の `bin` を PATH の先頭に置く。

## ツールの置き場所

次の順に、最初に当てはまる所で管理する。

1. aqua で入れられるツール:
   `imports/<種類>.yaml`
2. uv、bun、pnpm などのパッケージマネージャーをプロジェクトが使っていて、そこで入れられるツール:
   そのパッケージマネージャー
3. どちらでも入れられないツール:
   [mise](https://mise.jdx.dev) の `mise.toml`

aqua にあっても、aqua のものでは動かないと分かったツールは mise で入れ、理由を `mise.toml` のコメントに書く。例えば `oxfmt` は、aqua のものが標準入力を読めないので、mise の `npm:oxfmt` で入れる。

mise で管理するツールはまだないので、`mise.toml` は置いていない。最初の 1 つを足すときに作る。

### バージョンの書き方

範囲や `latest` を使わず、`2.19.0` のように全部の桁を書く。

### aqua のツールを足す

1. `imports/<種類>.yaml` に書く。`<種類>` は [hk-config の `imports/`](https://github.com/hituzi-no-sippo/hk-config/tree/main/imports) と同じ名前にする。言語を足すときは、`imports/python.yaml` のようにファイルを 1 つ足す。`aqua.yaml` は `imports/` のファイルを全部読むので、変えなくてよい

   ```yaml
   ---
   packages:
     - name: astral-sh/ruff@0.17.8
   ```

2. checksum を足してから、ツールを入れる

   ```bash
   aqua update-checksum
   aqua install
   ```

3. `imports/` のファイルと `aqua-checksums.json` を、同じコミットに入れる

バージョンを変えるときも、2 と 3 を行う。使わなくなったバージョンの checksum は、`aqua update-checksum --prune` で消す。

## 自動更新

[Renovate](https://docs.renovatebot.com) (依存の更新の PR を作るツール) は、`.renovaterc.json` で止めている。設定を書くまで、バージョンは手で上げる。

## ライセンス

[MIT License](LICENSE)

# template-repository

新しいリポジトリを作るときの土台にするテンプレート。
開発に使うツールを [aqua](https://aquaproj.github.io) (CLI ツールをバージョンを固定して入れるツール) で管理する。言語ごとのツールは入れていない。

## 使い始める

glibc を使う Linux (Debian、Ubuntu、Arch Linux など。amd64 か arm64) で動く。Git、curl、bash と、Node.js が使う libatomic (Debian と Ubuntu では `libatomic1`、Arch Linux では `libatomic`) が要る。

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

### 2. mise を入れる

aqua で入れると動かないツールは、[mise](https://mise.jdx.dev) (ツールをバージョンを固定して入れる別のツール) で入れる。`mise version` が動き、`which mise` が aqua の `bin` を指していなければ、インストールは要らない。PATH の設定だけを確かめる。

```bash
curl -sSfLo mise-install.sh https://github.com/jdx/mise/releases/download/v2026.12.14/install.sh
echo "9d812eea8ad0e8efa0a3ed87864c9c2de59a2da9881c6730b4b421e740caa88d  mise-install.sh" | sha256sum -c - &&
  MISE_VERSION=v2026.12.14 sh mise-install.sh
rm mise-install.sh
```

aqua の mise では、mise で入れたツールが `command is not found` で失敗する。aqua で mise を入れているなら、aqua の設定から消し、上のコマンドで入れ直す。

mise と、mise が入れたツールを使えるように、PATH を設定する。シェルの設定ファイルにも同じ行を書く。

```bash
export PATH="$PATH:$HOME/.local/bin:${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/shims"
```

fish では次のように書く。

```fish
fish_add_path --append ~/.local/bin ~/.local/share/mise/shims
```

`MISE_DATA_DIR` か `XDG_DATA_HOME` を設定しているなら、fish のパスを bash の行と同じ場所に替える。

### 3. リポジトリを取る

```bash
git clone https://github.com/hituzi-no-sippo/template-repository.git
cd template-repository
```

テンプレートから作ったリポジトリでは、URL とディレクトリの名前を、作ったリポジトリのものに替える。

### 4. ツールを入れる

```bash
aqua install
mise trust
mise install
```

aqua は、ダウンロードしたファイルを `aqua-checksums.json` の checksum と比べ、違えば失敗する。

`mise trust` は、このリポジトリの `mise.toml` を読むことを mise に許す。

### 5. バージョンを確かめる

```bash
hk --version
pkl --version
oxfmt --version
```

`imports/hk.yaml`、`imports/pkl.yaml`、`mise.toml` に書いたバージョンが出ることを確かめる。
違うバージョンが出たら、別の場所に入れたものが先に見つかっている。`which -a hk pkl oxfmt` で場所を調べる。

- `hk` か `pkl` が違うとき:
  aqua の `bin` を PATH の先頭に置く
- `oxfmt` が違うとき:
  aqua のグローバルの設定に `oxfmt` があれば消す

## ツールの置き場所

次の順に、最初に当てはまる所で管理する。

1. aqua で入れられるツール:
   `imports/<種類>.yaml`
2. uv、bun、pnpm などのパッケージマネージャーをプロジェクトが使っていて、そこで入れられるツール:
   そのパッケージマネージャー
3. どちらでも入れられないツール:
   mise の `mise.toml`

aqua にあっても、aqua のものでは動かないと分かったツールは mise で入れ、理由を `mise.toml` のコメントに書く。例えば `oxfmt` は、aqua のものが標準入力を読めないので、mise の `npm:oxfmt` で入れる。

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

### mise のツールを足す

`mise.toml` の `[tools]` に書いてから、`mise install` を実行する。`mise.lock` を置いていないので、mise は checksum を比べない。

## 自動更新

[Renovate](https://docs.renovatebot.com) (依存の更新の PR を作るツール) は、`.renovaterc.json` で止めている。設定を書くまで、バージョンは手で上げる。

## ライセンス

[MIT License](LICENSE)

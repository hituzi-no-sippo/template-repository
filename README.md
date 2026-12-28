# template-repository

新しいリポジトリを作るときの土台にするテンプレート。
開発に使うツールを [aqua](https://aquaproj.github.io) (CLI ツールをバージョンを固定して入れるツール) で管理する。リントとフォーマットは、[hk](https://hk.jdx.dev) (Git の hook でリンタやフォーマッタを動かすツール) が、[hk-config](https://github.com/hituzi-no-sippo/hk-config) (hk の設定のプリセット) を読んで動かす。言語ごとのツールは入れていない。

## 使い始める

glibc を使う Linux (Debian、Ubuntu、Arch Linux など。amd64 か arm64) で動く。Git、curl、bash と、Node.js が使う libatomic (Debian と Ubuntu では `libatomic1`、Arch Linux では `libatomic`) が要る。

### 1. aqua を入れる

`aqua version` が動くなら、インストールは要らない。PATH の設定だけを確かめる。

```bash
curl -sSfLO https://raw.githubusercontent.com/aquaproj/aqua-installer/v4.2.1/aqua-installer
echo "1f7d1aa992a4119ab3f36a06a9f04e128d8fd89569d8e98e5598971b4934df7c  aqua-installer" | sha256sum -c - &&
  bash aqua-installer -v v2.66.6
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

### 4. ツールと hook を入れる

```bash
aqua exec -- go-task setup
```

[go-task](https://taskfile.dev) (`Taskfile.yml` に書いた処理を動かすツール) が、次のことをする。clone ごとに 1 回実行する。何度実行してもよく、2 回目からは `go-task setup` でも動く。

- `aqua.yaml` と `mise.toml` のツールを入れる。aqua は、ダウンロードしたファイルを `aqua-checksums.json` の checksum と比べ、違えば失敗する。mise には、このリポジトリの `mise.toml` を読むことを許す (`mise trust`)
- PATH で最初に見つかる `hk` が、このリポジトリのバージョンかを確かめる
- `origin/HEAD` (remote の default branch の記録) がなければ作る。push するコミットの秘密情報を調べる範囲を決めるのに使う
- Git の hook を入れる。コミットと push のたびに、hk が検査を動かすようになる

最後に `setup: Done.` と出れば終わり。`setup: FAILED.` と出たら、hook が動かず、検査なしでコミットできてしまうことがある。その上に出たエラーを直し、もう一度実行してからコミットする。

remote がまだないリポジトリでは、`origin/HEAD` を作らずに終わる。remote を足して push した後に、もう一度実行する。

`hk fix` が Markdown などの整形で失敗したら、`oxfmt --version` が `mise.toml` のバージョンかを確かめる。違えば、aqua のグローバルの設定から `oxfmt` を消す。`pkl` の検査が失敗したら、`pkl --version` が `imports/pkl.yaml` のバージョンかを確かめる。違えば、aqua の `bin` を PATH の先頭に置く。

テンプレートから作ったリポジトリでは、「[main を守る](#main-を守る)」の設定も 1 回行う。

## リントとフォーマット

```bash
hk check --all
hk fix --all
```

`hk check` は調べるだけで、`hk fix` は直せるものを直す。リンクの検査は、外のサイトに接続する。

`go-task setup` の後は、次の hook も動く。

- `pre-commit`:
  コミットするファイルを調べ、直せるものは直してコミットに入れる。main への直接のコミットは止めるので、ブランチを作ってからコミットする
- `commit-msg`:
  コミットメッセージが [Conventional Commits](https://www.conventionalcommits.org) の形かを調べる。`cog.toml` に足した型 `deps` (依存の更新) も使える
- `pre-push`:
  push するコミットに、秘密情報がないかと、署名があるかを調べる。変えたファイルのリントとフォーマットも調べる

### 検査を変える

- 検査を外す:
  `hk.pkl` の `new {}` に、`new { step = List("signed_commits") }` のように名前を書く。コミットに署名しないなら、この `signed_commits` を外す
- `typos` が正しい語を誤りとみなす:
  `_typos.toml` の `[default.extend-words]` に語を足す
- hk-config のバージョンを変える:
  `hk.pkl` の 2 つの URL を同じタグにする

ほかの変え方と、検査ごとの注意は、[hk-config の README](https://github.com/hituzi-no-sippo/hk-config#readme) にある。

### 言語のツールを足す

hk-config は、ファイルの種類を見て検査を選ぶ。例えば、`*.py` のファイルを足すと、Python の検査が動き、ツールがなければ失敗する。言語を使い始めるときに、ツールを足す。

1. 言語のファイルを `git add` してから `hk check --all --no-fail-fast` を実行し、足りないツールを調べる
2. hk-config の [`imports/`](https://github.com/hituzi-no-sippo/hk-config/tree/main/imports) に、その言語のファイルがあれば、「[hk-config のツールを写す](#hk-config-のツールを写す)」の手順で足す
3. まだ足りないツールは、「[ツールの置き場所](#ツールの置き場所)」の順に足す所を決める。hk-config の [`mise.toml`](https://github.com/hituzi-no-sippo/hk-config/blob/main/mise.toml) にあれば、同じバージョンを使う
4. もう一度 `hk check --all` を実行する

使わない検査は、ツールを入れずに外してよい。

テスト、カバレッジ、mutation testing (コードをわざと壊し、テストが気づくかを調べる方法) のツールは、[docs/testing.md](docs/testing.md) の手順で足す。

## CI

`.github/workflows/ci.yaml` が、PR と main への push で、GitHub Actions の次のジョブを動かす。hook を入れ忘れた変更も、PR で検査される。

- `check`:
  `hk check --all` (リンクの検査を除く) と、`actions.lock` の SHA がタグと合っているかの検査。PR では、コミットの履歴に秘密情報がないかと、コミットメッセージの形も調べる。署名があるかは調べない
- `links`:
  リンクの検査。外のサイトの障害で PR が止まらないように、失敗してもマージできる
- `required`:
  `check` が成功したかをまとめる。マージの条件にするのは、このジョブだけ

ジョブを足すときは、`required` の `needs` にも足す。足さないと、そのジョブが失敗してもマージできる。

CI が入れるのは、aqua と mise のツールだけ。uv や bun などで足したツールを `hk check` が使うなら、`check` のジョブに、そのツールを入れる手順も足す。

CI で秘密情報が見つかったら、その値はもう GitHub に push されている。コミットを消すだけで済ませず、鍵を無効にする。

### main を守る

CI が失敗した変更を main に入れないためには、GitHub の設定も要る。設定はテンプレートから引き継がれないので、作ったリポジトリごとに 1 回、リポジトリの中で次を実行する。[GitHub CLI](https://cli.github.com) (`gh`) と、リポジトリの管理者の権限が要る。GitHub Free では、公開リポジトリだけで使える。

マージの方法を merge commit だけにし、CI が通ったら自動でマージする機能 (auto-merge) を使えるようにする。

```bash
gh repo edit --enable-merge-commit --enable-squash-merge=false --enable-rebase-merge=false --enable-auto-merge
```

main への直接の push、force push、`required` が通っていない PR のマージを、所有者も含めて禁じる。

```bash
gh api --method POST 'repos/{owner}/{repo}/rulesets' --input - <<'JSON'
{
  "name": "main-pull-request",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "bypass_actors": [],
  "rules": [
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 0,
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": false,
        "allowed_merge_methods": ["merge"]
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": false,
        "required_status_checks": [{ "context": "required", "integration_id": 15368 }]
      }
    }
  ]
}
JSON
```

`15368` は GitHub Actions の ID。ほかのアプリが出した同じ名前の結果を、CI の成功として数えないために指定する。

設定した後は、ブランチを push して PR を作り、`required` が通ってからマージする。

```bash
gh pr merge <number> --merge --delete-branch
```

### 脆弱性の報告を受ける

[docs/SECURITY.md](docs/SECURITY.md) は、GitHub の「Report a vulnerability」から報告するように案内している。このボタンは、リポジトリごとに次を実行すると出る。公開リポジトリだけで使える。

```bash
gh api --method PUT 'repos/{owner}/{repo}/private-vulnerability-reporting'
```

非公開のリポジトリでは、`docs/SECURITY.md` の報告の方法を、使う連絡先に書き換える。

### ワークフローの action を変える

`uses:` には、`@v7.0.1` のように完全なバージョンのタグを書く。タグが指すコミットの SHA は `.github/workflows/actions.lock` に記録する。`uses:` を変えたら、次で書き直し、同じコミットに入れる。GitHub に問い合わせるので、先に `gh auth login` でログインするか、`GH_TOKEN` を設定する。

```bash
gh-actions-lock
```

## ツールの置き場所

次の順に、最初に当てはまる所で管理する。

1. aqua で入れられるツール:
   hk-config の [`imports/`](https://github.com/hituzi-no-sippo/hk-config/tree/main/imports) にあるものは `imports/<種類>.yaml`、ないものは `aqua.yaml`
2. uv、bun、pnpm などのパッケージマネージャーをプロジェクトが使っていて、そこで入れられるツール:
   そのパッケージマネージャー
3. どちらでも入れられないツール:
   mise の `mise.toml`

aqua にあっても、aqua のものでは動かないと分かったツールは mise で入れ、理由を `mise.toml` のコメントに書く。例えば `oxfmt` は、aqua のものが標準入力を読めないので、mise の `npm:oxfmt` で入れる。

### バージョンの書き方

範囲や `latest` を使わず、`2.19.0` のように全部の桁を書く。

### hk-config のツールを写す

`KIND` に、hk-config の `imports/` にあるファイルの名前を書く。

```bash
go-task tools:add KIND=python
```

`hk.pkl` が読むバージョンの hk-config から `imports/python.yaml` を写し、checksum を足して、ツールを入れる。変わった `imports/` のファイルと `aqua-checksums.json` を、同じコミットに入れる。

hk-config のバージョンを上げて、要るツールが増えたときも、同じコマンドを使う。ファイルを丸ごと置き換えるので、出てきた差分を読み、手で上げたバージョンが下がっていれば戻す。使わないツールは消してよい。

### aqua のツールを足す

1. hk-config にないツールを、`aqua.yaml` の `packages` に書く。`imports/` のファイルに書くと、hk-config から写したときに消える

   ```yaml
   - name: cli/cli@v2.108.0
   ```

2. checksum を足してから、ツールを入れる

   ```bash
   aqua update-checksum
   aqua install
   ```

3. `aqua.yaml` と `aqua-checksums.json` を、同じコミットに入れる

`imports/` のツールのバージョンを手で変えるときも、2 を行い、変えたファイルと `aqua-checksums.json` を同じコミットに入れる。使わなくなったバージョンの checksum は、`aqua update-checksum --prune` で消す。

### mise のツールを足す

`mise.toml` の `[tools]` に書いてから、`mise install` を実行する。`mise.lock` を置いていないので、mise は checksum を比べない。

## リリース

`go-task release` が、CI の通った main にタグを打ち、マージした PR の一覧を付けて GitHub Release を作る。手順は [docs/releasing.md](docs/releasing.md) にある。

## 自動更新

[Renovate](https://docs.renovatebot.com) (依存の更新の PR を作るツール) は、`.renovaterc.json` で止めている。設定を書くまで、バージョンは手で上げる。

## ライセンス

[MIT License](LICENSE)

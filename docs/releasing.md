# リリース

main の最新のコミットにタグを打ち、GitHub Release を作る。

aqua が入れるツールのほかに、[GitHub CLI](https://cli.github.com) (`gh`) と、リポジトリに書きこめる権限が要る。先に `gh auth login` でログインする。

## 版を決める

版は `v0.1.0` の形にする。[Semantic Versioning](https://semver.org/lang/ja/) に従って上げる。

## 手順

1. リリースノートの下書きを作る

   ```bash
   go-task release:notes VERSION=<version> > /tmp/release-notes.md
   ```

2. `/tmp/release-notes.md` に、利用者が知ることと、変えることを書く。`TODO` のコメント (`<!--` から `-->` まで) は消す。コメントにある PR の一覧は、文章を考えるための写し。`go-task release` が最後に一覧を足すので、文章には書かない

3. main の CI の `required` が通っていることを確かめ、リリースする

   ```bash
   go-task release VERSION=<version> NOTES=/tmp/release-notes.md
   ```

## go-task release がすること

`scripts/release.sh` が次の順に動く。どれかが失敗すると止まる。途中で止まったら、原因を直して同じコマンドをもう一度実行する。GitHub にタグがあれば、main に新しいコミットがあっても、そのタグのまま 3 から続ける。手で push したタグも同じ扱いになり、CI の結果は確かめない。

1. `required` が、main の最新のコミットで通ったかを GitHub に聞く。通っていなければ、タグを打たない
2. タグを作り、タグだけを push する
3. GitHub Release を作る。文章は、`NOTES` のファイルの後ろに、[git-cliff](https://git-cliff.org) (コミットメッセージから変更の一覧を作るツール) で作った PR の一覧を足したもの

次の版を出した後は、止まった前の版をもう一度実行しない。前の版の PR は、次の版の一覧に入っている。

## マージした PR の一覧

GitHub Release がある前の版から、今の版のタグまでにマージした PR を、git-cliff が PR の題名で並べる。Release を作れなかった版の PR も、次の版の一覧に入る。最初の版には付かない。リポジトリに変更履歴のファイルは置かず、GitHub Release だけに書く。

分け方は `cliff.toml` で決める。題名の型が `refactor`、`style`、`build`、`test`、`ci`、`chore` の PR は、利用者に関わらないので載せない。`!` の付いた PR は、どの型でも Breaking changes に載せる。
題名に型がない PR と、`cliff.toml` にない型の PR は Other に入る。リリースした後に見つけた誤りは、GitHub Release の文章を直接直す。

## 出したタグを直したいとき

タグを付け直さず、直した次の版を出す。付け直すと、前のタグを取得した人と、後から取得した人で中身が違う。

## しくみを変えるとき

`cliff.toml` か `scripts/` のリリースのスクリプトを変えたら、`go-task release:test` でテストする。手元の仮のリポジトリと偽の `gh` を使うので、GitHub には何も書かない。CI の `check` のジョブも同じテストを動かす。

リリースしないリポジトリでは、次を消す。

- `cliff.toml`、`docs/releasing.md`、`tests/release.bats`
- `scripts/` の `release.sh`、`release-notes.sh`、`release-changes.sh`、`previous-release.sh`
- `Taskfile.yml` の `release` で始まるタスク
- `.github/workflows/ci.yaml` の `go-task release:test` の手順 (`if:` の行も)
- `aqua.yaml` の `git-cliff` と `bats-core`。消した後に `aqua update-checksum --prune` を実行する
- `README.md` と `AGENTS.md` の「リリース」の節

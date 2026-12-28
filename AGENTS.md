# AGENTS.md

ツールの入れ方、検査の変え方、CI、GitHub の設定の手順は [README.md](README.md) にある。

## 作業を始める前に

clone か worktree を作ったら、`aqua exec -- go-task setup` を実行する。失敗したまま進めると、hook が動かず、検査なしでコミットされる。

## 設計を決める

- 仕様:
  要件や完了の条件が曖昧な依頼では、実装の前に `/grill-with-docs` を打つように使用者に提案する。質問で仕様を詰め、用語と判断を文書に書くスキルで、使用者が打ったときだけ動く。[mattpocock/skills](https://github.com/mattpocock/skills#readme) にある
- UI:
  Web などの画面を作る、変えるときは、[impeccable](https://impeccable.style/) のスキルを使う

どちらかのスキルが入っていなければ、リンク先の入れ方を使用者に知らせ、入れるかを聞く。

### プロジェクトの決まりを読む

一般的なやり方より、次の文書に書いた決まりを優先する。

- 機能を足す、削る、仕様で迷うとき:
  [docs/PRODUCT.md](docs/PRODUCT.md) (利用者、やること、やらないこと、優先順位)
- 画面の見た目、操作、文言を変えるとき:
  [docs/DESIGN.md](docs/DESIGN.md) (見た目と操作の原則)
- 認証、権限、秘密情報、外からの入力、依存の追加に関わるとき:
  [docs/SECURITY.md](docs/SECURITY.md) (守るもの、攻撃者、信頼の境界、対策しないもの)

問いのまま残っている項目は、まだ決まっていない。テンプレートから作ったリポジトリでは、作業に関わる問いを使用者に聞き、答えに書き換える。`/grill-with-docs` か `/impeccable init` で仕様を詰めるなら、その中で聞く。

impeccable も `docs/PRODUCT.md` と `docs/DESIGN.md` を読む。impeccable の手順がルートに書くように指示しても、`docs/` のファイルを書き換える。ルートに `PRODUCT.md` か `DESIGN.md` を作ると、impeccable が `docs/` のファイルを読まなくなる。

### 用語と判断を書く

- 用語:
  [GLOSSARY.md](GLOSSARY.md) に書く。文書、コード、画面の文言では、ここで決めた語を使う。形式は [GLOSSARY-FORMAT.md](https://github.com/mattpocock/skills/blob/main/skills/engineering/domain-modeling/GLOSSARY-FORMAT.md) に従う
- 判断:
  後から変えにくく、理由を知らないと不思議に見え、ほかの案と比べて決めたものを、ADR (決めたことと理由の記録) として `docs/adr/0001-<slug>.md` の形で書く。設計を変える前に、関係する ADR を読む

## ツールを足す

次の順に、最初に当てはまる所で管理する。バージョンは `2.19.0` のように全部の桁を書く。

1. aqua で入れられるツール:
   hk-config の [`imports/`](https://github.com/hituzi-no-sippo/hk-config/tree/main/imports) にあるものは、`go-task tools:add KIND=<種類>` で `imports/<種類>.yaml` に写す。ないものは `aqua.yaml` に書く
2. プロジェクトが使うパッケージマネージャー (uv、bun、pnpm など) で入れられるツール:
   そのパッケージマネージャー
3. どちらでも入れられないツールと、aqua のものでは動かないツール:
   `mise.toml`

`imports/` のファイルは hk-config から写すたびに置き換わるので、hk-config にないツールを書かない。

コマンドは README の「[ツールの置き場所](README.md#ツールの置き場所)」にある。
ツールがなくて hk が失敗すると、hk は `mise use` を勧めるが、上の順で入れる。

### hk と go-task の分担

- hk:
  リント、フォーマット、コミットと push のときの検査。`hk.pkl` は [hk-config](https://github.com/hituzi-no-sippo/hk-config) を読む
- go-task:
  hk でできない処理 (clone した後の準備、ビルド、リリースなど) を `Taskfile.yml` に書く。リントとフォーマットは `hk check` と `hk fix` で動かし、タスクにしない

### Vite+ を使うとき

[Vite+](https://viteplus.dev) は oxlint と oxfmt を含むので、この 2 つを別に入れない。hk は、ルートの `package.json` に `vite-plus` があると、`vp check` を動かす。
Vite+ を入れた後に `vp hooks disable` を実行する。Vite+ が git の hook の場所を変え、hk の hook が動かなくなることがあるため。

### Ruby を使うとき

Ruby と gem は [rv](https://github.com/spinel-coop/rv) で入れる。使えるのは Ruby 3.2 以上。

1. `go-task tools:add KIND=ruby` で rv を入れる

2. Ruby のバージョンを決める。`.ruby-version` ができる

   ```bash
   rv ruby pin <3.4.12 のように全部の桁>
   ```

3. gem を足す、更新するときは、`Gemfile` を書いてから `Gemfile.lock` を作り、gem を入れる。rv 0.7.2 には `rv add` と `rv sync` がないので、Bundler を使う

   ```bash
   rv run bundle lock
   rv clean-install
   ```

   lock にある gem を新しくするときは、1 行目を `rv run bundle lock --update <gem>` にする

4. gem のコマンドは `bundle exec` を付けて動かす。付けないと、`Gemfile.lock` と違うバージョンが動くことがある

   ```bash
   rv run bundle exec <command>
   ```

clone した後と CI では、`rv clean-install` だけで、`Gemfile.lock` のとおりに Ruby と gem が入る。

## テストを書く

テストは `go-task test`、カバレッジ (テストが通っていない行) は `go-task coverage` で動かす。
言語を決めて最初のコードを足すときは、[docs/testing.md](docs/testing.md) の手順で、`test`、`coverage`、`mutation` のタスクと CI を設定する。設定するまで、どのタスクも `NOT SET UP` と出して失敗する。

テストを書いた後と直した後に、`go-task mutation BASE=origin/HEAD` を実行する。変えたファイルのコードをわざと少し壊し、テストが失敗しなかった壊し方を出す (mutation testing)。出た壊し方ごとに、テストを足すか、足さない理由を報告に書く。テストだけを変えたときの動かし方と、結果の読み方は、[docs/testing.md](docs/testing.md#mutation-testing-の読み方) にある。

## 作業を終える前に確かめる

ファイルを変えたら、作業が終わったと報告する前に、verify スキル ([.claude/skills/verify/SKILL.md](.claude/skills/verify/SKILL.md)) で、変えたものを実際に動かして確かめる。

アプリ (画面、コマンド、API) を足したら、ほかの機能を作る前に、verify スキルの「アプリの動かし方」を埋める。空のままでは、どの変更も「検証済み」と報告できない。

## マージの前にレビューする

verify スキルの判定が出たら、変更をコミットし、push する前に、Claude Code のセッションの中で `/code-review medium` を実行する。今のブランチの変更からバグを探す、Claude Code に組み込みのレビューで、`medium` は調べる深さ。

使用者が `code-review` という名前のスキルを入れていると、`/code-review` は組み込みのレビューではなくそのスキルを動かす。そのときは、別名の `/review medium` を打つように使用者に頼む。エージェントは Skill ツールから別名を呼べない。

指摘は、コードを読むか再現して確かめる。正しければ直す。動きを変える直しをしたときは、verify スキルとレビューをやり直す。やり直しは 2 回までにし、まだ直すべき指摘が出るなら、push せずに使用者に知らせる。直さない指摘は、理由を報告に書く。

## リリース

タグと GitHub Release は、[docs/releasing.md](docs/releasing.md) の手順で `go-task release` が作る。公開されて戻しにくいので、実行する前に使用者に聞く。リリースノートの一覧には、PR の題名がそのまま載る。

## main への変更は PR を通す

ブランチを push して PR を作り、CI の `required` が通ってから、GitHub で merge commit としてマージする。main への直接の push と、squash と rebase のマージは使わない。

```bash
gh pr merge <number> --merge --delete-branch
```

コミットメッセージと PR の題名は [Conventional Commits](https://www.conventionalcommits.org) の形で書く。依存の更新には `deps` を使う。

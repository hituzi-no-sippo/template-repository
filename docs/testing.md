# テスト

`go-task test` がテストを動かし、`go-task coverage` がテストを動かしてカバレッジ (テストがコードのどこを通ったか) を出す。手元と CI で同じコマンドを使う。

テンプレートには言語がないので、どちらのタスクも `NOT SET UP` と出して失敗する。何も測らずに成功すると、測ったと誤解するため。言語を決めたら、最初のテストと一緒に下の手順で設定する。

文書だけ、設定だけのようにテストを持たないリポジトリでは、`Taskfile.yml` の 2 つのタスクと、`AGENTS.md` の「テストを書く」の節を消す。

## カバレッジの読み方

カバレッジで分かるのは、テストが通っていない行だけ。通った行の結果が正しいかは分からない。
割合を上げるためではなく、通っていない行を見て、テストが要るのに抜けている動きを探すために使う。

割合が基準を下回ったら CI を失敗させる設定は、テンプレートでは決めていない。割合を上げるためだけのテストが増えるため。基準が要るプロジェクトは、自分で値を決める。

## ツールを選ぶ

言語に標準の機能があれば、その機能を使う。なければ、次を満たすものを選ぶ。

- 通っていない行の番号を、端末に出せる。CI のログとエージェントが読めるようにするため
- 一度も読みこまれないファイルを 0% として出せる。出せないと、テストのないファイルに気づけない
- テストが失敗したら、カバレッジのコマンドも 0 以外の終了コードで終わる

### 言語ごとの候補

2026-12-28 に、各ツールの公式の文書で調べた。オプションは、使うバージョンの文書で確かめる。

- Python:
  [pytest-cov](https://pytest-cov.readthedocs.io)。手順は「[例: Python](#例-python)」にある
- JavaScript、TypeScript:
  [Vitest](https://vitest.dev/guide/coverage) と `@vitest/coverage-v8` を、同じバージョンで入れる。コマンドは `vitest run --coverage`。読みこまれないファイルも出すように `coverage.include` を、テストが失敗しても表を出すように `coverage.reportOnFailure` を設定する。`bun test --coverage` は、読みこまれないファイルを出せない
- Go:
  標準の `go test -coverprofile=cover.out ./...` と、続けて `go tool cover -func=cover.out`。端末に出るのは関数ごとの割合。通っていない行は `go tool cover -html=cover.out` で見る
- Rust:
  [cargo-llvm-cov](https://github.com/taiki-e/cargo-llvm-cov)。aqua で入れ、`rustup component add llvm-tools-preview` も実行する。コマンドは `cargo llvm-cov --workspace --show-missing-lines`
- Ruby:
  [SimpleCov](https://github.com/simplecov-ruby/simplecov)。読みこまれないファイルも出すように、`cover` に対象のファイルを文字列の glob で書く。通っていない行は、テストの後に `bundle exec simplecov uncovered --missing` で端末に出す

## タスクを設定する

1. 言語のツールを、README の「[言語のツールを足す](../README.md#言語のツールを足す)」の手順で足す
2. テストとカバレッジのツールを、言語のパッケージマネージャーで足す。測る対象のディレクトリも設定する。lock ファイルができると、hk が依存の脆弱性を osv-scanner で調べるので、`go-task tools:add KIND=dependencies` も実行する
3. `Taskfile.yml` の `test` と `coverage` から `preconditions` を消し、`cmds` にコマンドを書く。2 つのタスクの上のコメントも消す
4. ツールが作るファイルを `.gitignore` に足す
5. `hk fix --all` で、ツールが作ったファイルの書式を整える
6. `go-task coverage` を実行し、通っていない行が出ることを確かめる。テストを 1 つわざと失敗させ、`go-task coverage` も失敗することを確かめてから戻す
7. 「[CI に足す](#ci-に足す)」の手順で、CI でも動かす

### 例: Python

[uv](https://docs.astral.sh/uv/) で、`src/` にコードを、`tests/` にテストを置くプロジェクトの例。

uv と、Python の検査のツールを入れ、テストのツールを足す。`pyproject.toml` がまだなければ、先に `uv init --package` で作る。

```bash
go-task tools:add KIND=python
uv add --dev pytest pytest-cov
go-task tools:add KIND=dependencies
```

`pyproject.toml` に、測る対象を書く。`source` があると、テストが読みこまないファイルも 0% で出る。`branch` は、`if` の両側を通ったかも測る。

```toml
[tool.coverage.run]
branch = true
source = ["src"]
```

`Taskfile.yml` の 2 つのタスクを、次のように書き換える。

```yaml
tasks:
  test:
    desc: Run the tests
    cmds:
      - uv run pytest {{.CLI_ARGS}}

  coverage:
    desc: Run the tests and show which lines they did not run
    cmds:
      - uv run pytest --cov --cov-report=term-missing {{.CLI_ARGS}}
```

`.gitignore` に足す。

```gitignore
# Python
__pycache__/
.coverage
```

`go-task coverage` の出力の `Missing` の列が、通っていない行の番号。`4->6` のような形は、4 行目から 6 行目へ進む分岐を通っていないことを表す。

## CI に足す

`.github/workflows/ci.yaml` の `jobs` に、次のジョブを足す。`go-task coverage` はテストも動かすので、`go-task test` を別に動かさなくてよい。カバレッジは、ジョブのログに出る。

```yaml
jobs:
  test:
    runs-on: ubuntu-26.04
    timeout-minutes: 10
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7.0.1
        with:
          persist-credentials: false
      - uses: aquaproj/aqua-installer@v4.2.1
        with:
          aqua_version: v2.66.6
          # Download the tools here, as in the job `check`.
          aqua_opts: ''
      - run: go-task coverage
```

`uses:` と `aqua_version` のバージョンは、`check` のジョブに合わせる。
aqua が入れない言語の処理系やパッケージが要るなら、`go-task coverage` の前に入れる手順を足す。上の Python の例では、`uv run` が Python とパッケージを入れるので要らない。

`check` のジョブの `hk check` も、パッケージを読む検査 (型の検査など) を動かすなら、その前にパッケージを入れる手順が要る。上の Python の例では、テストが `pytest` を import すると、`ty` が `pytest` を見つけられずに失敗するので、`hk check --all` の行の前に次を足す。

```yaml
jobs:
  check:
    steps:
      - run: uv sync --locked
```

テストが失敗した PR をマージできないように、`required` のジョブの `needs` に `test` を足す。

```yaml
jobs:
  required:
    needs: [check, test]
```

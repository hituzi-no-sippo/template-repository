# テスト

次の 3 つのタスクを、手元と CI で同じように使う。

- `go-task test`:
  テストを動かす
- `go-task coverage`:
  テストを動かし、カバレッジ (テストがコードのどこを通ったか) を出す
- `go-task mutation`:
  コードをわざと少し壊してテストを動かし、テストが失敗しなかった壊し方を出す (mutation testing)。`BASE=origin/main` を付けると、そのコミットから変えたファイルだけを壊す

テンプレートには言語がないので、どのタスクも `NOT SET UP` と出して失敗する。何も測らずに成功すると、測ったと誤解するため。言語を決めたら、最初のテストと一緒に下の手順で設定する。

文書だけ、設定だけのようにテストを持たないリポジトリでは、`Taskfile.yml` の 3 つのタスクと、`AGENTS.md` の「テストを書く」の節を消す。

## カバレッジの読み方

カバレッジで分かるのは、テストが通っていない行だけ。通った行の結果が正しいかは分からない。
割合を上げるためではなく、通っていない行を見て、テストが要るのに抜けている動きを探すために使う。

割合が基準を下回ったら CI を失敗させる設定は、テンプレートでは決めていない。割合を上げるためだけのテストが増えるため。基準が要るプロジェクトは、自分で値を決める。

## mutation testing の読み方

カバレッジが 100% でも、結果を確かめていないテストは誤りに気づけない。mutation testing は、`>=` を `>` に変えるように 1 か所ずつ壊し、テストが失敗するかを見る。壊してもテストが通ったら、テストはその動きを守っていない。

テストを書いた後と直した後に使う。

- コードを変えたとき:
  `go-task mutation BASE=origin/HEAD`。コミットしていない変更も対象になる
- テストだけを変えたとき:
  `go-task mutation`。変えたコードがないので、`BASE` を付けると何も壊さない

出た壊し方を、次のどちらかに分ける。

- テストを足す:
  利用者か呼び出し側から見える動きが変わるもの。足した後にもう一度動かし、出なくなったことを確かめる
- 足さない:
  壊しても動きが同じものと、ログの文言のように確かめる価値が小さいもの。理由を PR か作業の報告に書く

テストが通っていないコードの壊し方も出る。先にカバレッジを見て、テストを足すかを決める。

壊しても動きが同じ壊し方は、どんなテストでも見つけられない。そのため、気づかなかった壊し方が残っていてもタスクは成功で終わり、割合の基準も決めていない。

壊した数だけテストを動かすので、時間がかかる。hk の hook には入れない。

## カバレッジのツールを選ぶ

言語に標準の機能があれば、その機能を使う。なければ、次を満たすものを選ぶ。

- 通っていない行の番号を、端末に出せる。CI のログとエージェントが読めるようにするため
- 一度も読みこまれないファイルを 0% として出せる。出せないと、テストのないファイルに気づけない
- テストが失敗したら、カバレッジのコマンドも 0 以外の終了コードで終わる

### カバレッジのツールの候補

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

## mutation testing のツールを選ぶ

次を満たすものを選ぶ。

- 気づかなかった壊し方を、ファイル、場所、変えた中身が分かる形で端末に出せる
- 壊すファイルか行を絞れる。PR で全体を壊すと時間がかかるため
- 壊す前のテストが失敗したら、0 以外の終了コードで終わる

### mutation testing のツールの候補

2026-12-28 に、各ツールの公式の文書とソースで調べた。動かしたのは Python の mutmut だけ。オプションは、使うバージョンの文書で確かめる。

- Python:
  [mutmut](https://github.com/boxed/mutmut) 3.10.0。手順は「[例: Python](#例-python)」にある。関数の外のコードと、デコレーターの付いた関数は壊さない
- JavaScript、TypeScript:
  [Stryker](https://stryker-mutator.io/docs/stryker-js/introduction/) 10.2.0。`@stryker-mutator/core` と `@stryker-mutator/vitest-runner` を同じバージョンで入れ、`testRunner` を `vitest` にする。コマンドは `stryker run`。変えたファイルは、`git diff --name-only` の結果をカンマでつないで `--mutate` に渡す
- Go:
  [gremlins](https://github.com/go-gremlins/gremlins) 0.10.2。aqua にないので、`go get -tool` で `go.mod` に足す。コマンドは `go tool gremlins unleash --output-statuses lc --output-diff-statuses l`。変えた行だけなら `--diff origin/main` を付ける
- Rust:
  [cargo-mutants](https://mutants.rs) 27.1.0。aqua にないので、mise の `cargo:cargo-mutants` で入れる。コマンドは `cargo mutants --diff`。変えた行だけなら、`git diff` の結果のファイルを `--in-diff` に渡す。気づかなかった壊し方があると 2、時間切れがあると 3 で終わるので、タスクではこの 2 つを成功として扱う
- Ruby:
  [mutant](https://github.com/mbj/mutant) 0.17.1。公開されたオープンソースのほかは有料なので、使う前に[料金の条件](https://github.com/mbj/mutant/blob/main/docs/commercial.md)を読む。コマンドは `bundle exec mutant run`。変えたメソッドだけなら `--since origin/main` を付ける。気づかなかった壊し方があると 1 で終わり、テストの失敗と見分けにくい

変えたファイルが 1 つもないときに、絞りこみなしでツールを動かすと、全体を壊してしまう。その場合は、ツールを動かさずに成功で終わらせる。

## タスクを設定する

1. 言語のツールを、README の「[言語のツールを足す](../README.md#言語のツールを足す)」の手順で足す
2. テスト、カバレッジ、mutation testing のツールを、言語のパッケージマネージャーで足す。測る対象のディレクトリも設定する。lock ファイルができると、hk が依存の脆弱性を osv-scanner で調べるので、`go-task tools:add KIND=dependencies` も実行する
3. `Taskfile.yml` の `test`、`coverage`、`mutation` から `preconditions` を消し、`cmds` にコマンドを書く。3 つのタスクの上のコメントも消す
4. ツールが作るファイルを `.gitignore` に足す
5. `hk fix --all` で、ツールが作ったファイルの書式を整える
6. `go-task coverage` を実行し、通っていない行が出ることを確かめる。テストを 1 つわざと失敗させ、`go-task coverage` も失敗することを確かめてから戻す
7. テストの確かめを 1 つわざと消し、`go-task mutation` に、気づかなかった壊し方が増えることを確かめてから戻す。続けて `go-task test` を実行し、mutation testing のツールが作ったファイルをテストとして読まないことも確かめる
8. 「[CI に足す](#ci-に足す)」の手順で、CI でも動かす

### 例: Python

[uv](https://docs.astral.sh/uv/) で、`src/` にコードを、`tests/` にテストを置くプロジェクトの例。

uv と、Python の検査のツールを入れ、テストのツールを足す。`pyproject.toml` がまだなければ、先に `uv init --package` で作る。

```bash
go-task tools:add KIND=python
uv add --dev pytest pytest-cov mutmut
go-task tools:add KIND=dependencies
```

`pyproject.toml` に、測る対象を書く。`source` があると、テストが読みこまないファイルも 0% で出る。`branch` は、`if` の両側を通ったかも測る。`testpaths` がないと、mutmut が `mutants/` に写したテストも pytest が読み、失敗する。

```toml
[tool.pytest.ini_options]
testpaths = ["tests"]

[tool.coverage.run]
branch = true
source = ["src"]
```

`Taskfile.yml` の 3 つのタスクを、次のように書き換える。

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

  mutation:
    desc: Break the code in small ways and show the changes that no test noticed, only in the files changed since a commit with `BASE=<commit>`
    cmds:
      - scripts/mutation.sh {{.BASE | default "" | q}}
```

mutmut には、変えたファイルだけを壊すオプションと、気づかなかった壊し方の中身をまとめて出すコマンドがない。`scripts/mutation.sh` に次を書き、`chmod +x scripts/mutation.sh` を実行する。

```bash
#!/usr/bin/env bash
# Break the code in small ways with mutmut, and show the changes that no test noticed.
# Usage: scripts/mutation.sh [<base>]
# With <base>, such as origin/main, break only the files that changed since then.
set -euo pipefail

base=${1:-}
cd "$(dirname "${BASH_SOURCE[0]}")/.."

patterns=()
if [ -n "$base" ]; then
  # Also the changes that are not committed, and the new files.
  # Without `core.quotePath=false`, git escapes a name that is not ASCII.
  files=$(git -c core.quotePath=false diff --name-only --diff-filter=d --merge-base --end-of-options "$base" -- 'src/*.py')
  files+=$'\n'$(git -c core.quotePath=false ls-files --others --exclude-standard -- 'src/*.py')
  files=$(sed '/^$/d' <<<"$files")
  if [ -z "$files" ]; then
    echo "mutation: No Python file in src/ changed since $base."
    exit
  fi
  while IFS= read -r file; do
    # mutmut calls src/shop/price.py `shop.price`, and src/shop/__init__.py `shop`.
    module=${file#src/}
    module=${module%.py}
    module=${module%/__init__}
    # `x_` starts the name of a function, and `xǁ` the name of a method.
    patterns+=("${module//\//.}.x[_ǁ]*")
  done <<<"$files"
fi

# mutmut keeps the results of earlier runs, even when a helper of the tests changed.
rm -rf mutants

log=$(mktemp)
trap 'rm -f "$log"' EXIT
if ! uv run mutmut run "${patterns[@]}" 2>&1 | tee "$log"; then
  grep --quiet 'Filtered for specific mutants, but nothing matches' "$log" || exit 1
  echo "mutation: The files that changed since $base have no function to break."
  exit
fi

results=$(uv run mutmut results)
survived=$(sed -nE 's/^ *(.+): (survived|suspicious)$/\1/p' <<<"$results")
for name in $survived; do
  uv run mutmut show "$name"
done
grep ': no tests$' <<<"$results" || true
echo "mutation: $(wc -w <<<"$survived") changes survived the tests, and $(grep -c ': no tests$' <<<"$results" || true) are in code that no test runs."
```

`.gitignore` に足す。

```gitignore
# Python
__pycache__/
.coverage
mutants/
```

`go-task coverage` の出力の `Missing` の列が、通っていない行の番号。`4->6` のような形は、4 行目から 6 行目へ進む分岐を通っていないことを表す。

`go-task mutation` は、気づかなかった壊し方を diff で出す。`@@` の行番号は、ファイルではなく関数の先頭から数えたもの。`no tests` は、どのテストも呼ばない関数の壊し方を表す。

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

### mutation testing を CI に足す

PR では変えたファイルだけを、週に 1 回は全体を壊す。変えたファイルだけでは、テストを弱くした変更と、ほかのファイルへの影響に気づけないため。

PR のために、`ci.yaml` の `jobs` に次を足す。`fetch-depth: 0` がないと、PR の元のブランチと比べられない。

```yaml
jobs:
  # Not in `needs` of `required`: a person decides whether a change that survived needs a test.
  mutation:
    if: github.event_name == 'pull_request'
    runs-on: ubuntu-26.04
    timeout-minutes: 30
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7.0.1
        with:
          persist-credentials: false
          # The base branch too, to find the files that changed.
          fetch-depth: 0
      - uses: aquaproj/aqua-installer@v4.2.1
        with:
          aqua_version: v2.66.6
          # Download the tools here, as in the job `check`.
          aqua_opts: ''
      - run: go-task mutation BASE="origin/$BASE_REF"
        env:
          BASE_REF: ${{ github.base_ref }}
```

全体のために、`.github/workflows/mutation.yaml` を作る。

```yaml
name: mutation

on:
  schedule:
    # Every Monday at 03:17 in Japan.
    - cron: '17 18 * * 0'
  workflow_dispatch:

permissions: {}

concurrency:
  group: ${{ github.workflow }}
  cancel-in-progress: false

jobs:
  mutation:
    runs-on: ubuntu-26.04
    timeout-minutes: 120
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7.0.1
        with:
          persist-credentials: false
      - uses: aquaproj/aqua-installer@v4.2.1
        with:
          aqua_version: v2.66.6
          # Download the tools here, as in the job `check` of ci.yaml.
          aqua_opts: ''
      - run: go-task mutation
```

ワークフローのファイルを足したので、README の「[ワークフローの action を変える](../README.md#ワークフローの-action-を変える)」のコマンドで `actions.lock` を書き直す。

どちらも、結果はジョブのログに出る。気づかなかった壊し方があってもジョブは成功するので、PR をマージする前と、週に 1 回の実行の後にログを読む。

# AiTF

[English](README.md) | [한국어](README.ko.md) | **日本語** | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF(AI Task Force)は、複数の AI にロールを分担させて同時に作業させ、互いの回答を名前を伏せて評価させたうえで、リーダーが判定するスキル兼プラグインです。Claude Code、Codex(ChatGPT)、Antigravity(Gemini)のどれから始めても構いません。
中心となる経路は、各社公式 CLI の**ログイン(サブスクリプション)** による呼び出しです。ローカルモデルと有料 API はオプションです。

| コマンド (Claude Code) | 内容 |
|---|---|
| `/hyper_research <テーマ>` | 深掘り調査:調査 → 相互評価 → リーダー判定 → プレゼンターのレポート |
| `/aitf judge <対象>` | 手元の複数の AI と討議・判定:各自の意見 → 相互の評価・反論 → リーダー判定。対象は質問、主張、計画、設計、コード、文書 |
| `/aitf task <作業>` | ロールを分担して作る:計画 → 実装・調査 → レビュー → 要約 |
| `/aitf change [変えるもの]` | 設定の変更:ロールの AI・モデル・effort、新しいロール(ローカルモデル、ウェブの Deep Research)、ロールのルールトピック、設定の削除。引数なしで使うと全体の設定:接続済みの AI を確認 → ロールごとの AI・モデル・effort → 接続テスト。初回利用時は自動的に先に実行されます |

Codex と Antigravity では `aitf` スキルを名前で呼び出します。例:`aitf judge <対象>`、`aitf change`、`aitf change leader=claude:sonnet`。

## ロール

| ロール | デフォルトの AI | 内容 | 受け取るルール |
|---|---|---|---|
| `leader` リーダー | Claude Opus (`claude opus`) | 計画、独立レビュー、最終判定 | core + plan + design |
| `coder` コーダー | Codex (`codex gpt-6.2-astra`) | 実装、計算、再現 | core + coding + design + experiment |
| `researcher` リサーチャー | Gemini (`agy gemini-4-neon-high`) | 資料調査 | core + research |
| `presenter` プレゼンター | Codex (`codex gpt-6.2-astra medium`) | 判定文からレポートを作成 | core + present |

ロールの既定の AI がインストールされていない場合は、リストの次の AI が担当します。Codex(ChatGPT)だけならすべてのロールが Codex、Antigravity(Gemini)だけならすべてのロールが Gemini になり、Codex や Antigravity がない場合は Claude が代わります。AI が 1 つだけなら、相互評価は同じ AI 同士の検討になります。ローカルモデルだけを使うには、`aitf change` ですべてのロールを `ollama` のモデルにします。ローカルモデルはウェブ検索ができないため、その主張はモデルが知っていることと渡したファイルだけに基づきます。

今使っている AI が**ホスト**です。ホストは、プロバイダーとモデルの両方が自分と同じロールだけを直接担当し、残りは `aitf.sh` で呼び出します。
リーダーがホストでない場合、ホストは進行だけを担当し、判定はリーダーの呼び出しで受け取ります。

例:Claude Code セッションが Opus なら、そのセッションがリーダーです。別のモデルなら、リーダーは `claude -p --model opus` の呼び出しになります。
セッション自体をリーダーにするには、`/model opus` で切り替えるか、モデルを問わないように `leader = claude` と設定してください。セッションがリーダーのときだけ、そのセッションのコネクタ(PubMed など)をリーダーが使えます。

### ロールの変更

- **今回だけ**:言葉で伝えるか(`コーダーは claude sonnet で`)、引数で渡します:`/aitf judge <対象> coder=claude:sonnet:high -agy`
- **継続的に**:`/aitf change coder=codex:gpt-6.2-astra:high` のように直接変更するか、`/aitf change` で最初から選び直すか、ターミナルで変更するか(`aitf.sh set coder codex gpt-6.2-astra high`)、ファイルに変更する行だけを書きます:`~/.config/aitf/roles.conf`(すべてのプロジェクト)、`./.aitf/roles.conf`(このプロジェクト)。

```text
# <ロール> = <プロバイダー> [モデル] [effort]      "-" は CLI のデフォルト値
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # 新しいロールも使えます
local      = ollama deepseek-r1:14b     # ローカルモデル
rules.skeptic = research                # そのロールが受け取るルールのトピック
```

確認:`skills/aitf/scripts/aitf.sh roles`。優先順位は 実行フォルダー > プロジェクト > ユーザー > デフォルト値 です。

`/aitf change` が変更するのは**ロールを担当する AI** です(判定するリーダーを含む)。今対話しているホスト自体のモデルは、そのアプリのモデル選択メニューで変更します。

## 進行手順

| 段階 | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | リーダーが質問・範囲・基準日を固定し、サブ質問に分割 | 判定基準を 3〜5 個決める |
| 2 | 調査・計算・リーダーの独立レビューを同時に、互いに見ずに | 各 AI が互いに見ずに意見を出す |
| 3 | 回答を A、B、C に匿名化して相互評価 (`quick` なら省略) | 匿名化した意見を相互評価し、立場を維持・変更 |
| 4 | リーダー判定 `verdict.md`:争点は原文の確認で整理 | リーダー判定 `verdict.md`:少数意見を残す |
| 5 | プレゼンターのレポート `report.md`、リーダーが判定文と照合 | |

結果は実行したフォルダーの `.aitf/<日付-時刻>-<テーマ>/` に残ります。送った質問(`*.sent.md`)、受け取った回答(`*.answer.md`)、誰がどのラベルか(`pack/labels.tsv`)をすべて確認できます。
この記録には質問と回答がそのまま含まれるため、`aitf.sh` が `.aitf/.gitignore` を作成して git にコミットされないようにします(既にある場合はそのままにします)。プロジェクト設定である `.aitf/roles.conf` と `.aitf/rules/*.md` はコミットできます。

設計の根拠:

| 設計 | 根拠 |
|---|---|
| 最初のラウンドは互いに見ずに回答する | 複数モデルの独立した回答と討論が事実性を高める (Du 2023, arXiv:2305.14325) |
| 評価時に名前を消し、自分の回答は除いて受け取る | LLM 評価者は順序・長さ・自分の回答に偏る (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076)。Karpathy の llm-council も同じ理由で匿名化 |
| 多数決ではなくリーダーが原文で確認する | 討論中に正しい回答が多数・同調に押されて誤った回答に変わる (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| 追加ラウンドは最大 1 回 | 討論は他の方法より安定して優れているわけではなく、コストが大きい (Smit 2023, arXiv:2311.17371) |

## 基本ルール

`aitf.sh` がすべての呼び出しの先頭にルールを付けます。`core` は常に、残りはロールに応じて付きます。

| ファイル (`skills/aitf/rules/`) | 内容 |
|---|---|
| `core.md` | A 応答原則、B-0 推論・エンジニアリングの 4 原則、B ワークフロー、E 評価・判定、S 安全 |
| `plan.md` | 目標・非目標・完了条件、プレモーテム、元に戻せる決定、規模に応じた調整 |
| `design.md` | 短い設計文書、代替案の比較、ADR、境界を先に、失敗の設計、UI・研究の設計 |
| `coding.md` | 読んでから書く、検査を先に、小さな変更、パッケージの実在確認、テスト改ざんの禁止、仮説-検証デバッグ |
| `experiment.md` | 実行条件の固定、リークの検査を先に、公平な比較とアブレーション、有利な seed だけを選ばない、結果の前に許容誤差を固定、最初に分かれる箇所を探す、再現の判定 |
| `app-chatgpt.md`、`app-gemini.md`、`app-claude.md` | `web` ロール用のアプリ専用の文(任意)。トピックを自分で追加するまで送られず、すべてのアプリが同じ質問を受けます |
| `research.md` | 質問の固定、一次情報源、クロスチェック、反証、統計の報告、検索記録 |
| `present.md` | 判定文にない内容は禁止、結論を先に、タグ・出典を維持 |

変更するには、同じ名前のファイルを `~/.config/aitf/rules/`(ユーザー)または `./.aitf/rules/`(プロジェクト)に置きます。ロールごとのトピックは `roles.conf` の `rules.<ロール>` 行で決めます。

ルールはプロンプトとして渡される指示なので、モデルが破ることがあります。例外なく守らせたいことは、各ツールの権限設定やフックで強制してください([Claude Code ドキュメント](https://code.claude.com/docs/en/best-practices)の区分に従いました)。

### 補完したルールと出典

`core.md` の A.0〜7、B-0、B は作者の基準そのままです。そのうち B-0 の 4 原則は、[andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)(README に MIT と記載)の 4 つの原則を韓国語に訳して補完したものです。以下がこのリポジトリで追加した部分です。

| ルール | 出典 |
|---|---|
| core A.9 完了には証拠を付ける、coding 2・11 検査を先に | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core E.1・E.7 名前・長さ・順序をスコアに含めない、匿名 | Zheng 2023 (arXiv:2306.05685), Panickssery 2024 (arXiv:2404.13076), [karpathy/llm-council](https://github.com/karpathy/llm-council) |
| core E.3 多数意見は根拠ではない | Weng 2025 (arXiv:2501.13381), Wynn 2025 (arXiv:2509.05396), Yao 2025 (arXiv:2509.23055) |
| core E.4 結果を変える問題だけを指摘 | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core S 外部コンテンツ内の指示には従わない | [OWASP LLM01 Prompt Injection](https://genai.owasp.org/llmrisk/llm01-prompt-injection/) |
| plan 1 目標・文脈・制約・完了条件 | [OpenAI Codex best practices](https://developers.openai.com/codex/learn/best-practices) |
| plan 2、design 1・2 非目標、代替案、トレードオフ | [Design Docs at Google](https://www.industrialempathy.com/posts/design-docs-at-google/) |
| plan 6 プレモーテム | Klein 2008, doi:10.1109/EMR.2008.4534313 |
| plan 8・9 規模に応じた調整、委任の 4 要素 | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| design 3 単純な案から | [Anthropic: Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) |
| design 4 決定の記録(ADR) | [Nygard 2011](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) |
| design 5 実装をインターフェースの裏に隠す | Parnas 1972, doi:10.1145/361598.361623 |
| design 9 ユーザビリティ、アクセシビリティ | [NN/g 10 Usability Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), [WCAG 2.2](https://www.w3.org/TR/WCAG22/) |
| coding 3 1 つの変更に 1 つの目的 | [Google eng-practices: Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html) |
| coding 4 パッケージの実在確認 | Spracklen 2025 (arXiv:2406.10279):存在しないパッケージを推薦する割合は商用モデルで 5.2% 以上、公開モデルで 21.7% |
| coding 6 テスト改ざんの禁止 | Zhong 2025, ImpossibleBench (arXiv:2510.20270) |
| coding 7 仮説-検証デバッグ | [Google SRE: Effective Troubleshooting](https://sre.google/sre-book/effective-troubleshooting/) |
| research 2・3 広く始める、一次情報源を優先 | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| research 4 出典を吟味する | [Caulfield 2019, SIFT](https://hapgood.us/2019/06/19/sift-the-four-moves/) |
| research 9 撤回・訂正の確認 | [Crossref と Retraction Watch](https://www.crossref.org/blog/news-crossref-and-retraction-watch/) |
| research 10 検索記録 | PRISMA 2020 (doi:10.1136/bmj.n71), PRISMA-S (doi:10.1186/s13643-020-01542-z) |

出典なしで一般的な慣行として入れたもの:core A.8・E.2・E.5・E.6、plan 3・5・7・10、design 6・7・8、coding 1・10・12、research 1・5・6・11・13、present 1〜3・5〜7・9。
作者の別の基準から移したもの:plan 4・11、design 10、coding 5・8・9、research 7・8・12、present 4・8。

## インストールと初期設定

必要なもの:bash(macOS、Linux。Windows は WSL または Git Bash)と、使いたい AI の公式 CLI 2 つ以上(`claude`、`codex`、`agy`)。

### 1. インストール

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh` は、このコンピューターで見つけた CLI ごとにスキルを入れ、接続状態とロール表を表示します。更新するには `./AiTF/install.sh --update` を実行します。`git pull` で最新版を取得し、その版をインストールします。削除するのは古い AiTF の版のコマンドファイルだけで(同じ名前でも自分で作ったファイルは残します)、設定には触れません。プラグインとして入れた場合は、その CLI のプラグイン管理で更新します。

| どこで使うか | スキルとして (`install.sh` が行うこと) | プラグインとして |
|---|---|---|
| Claude Code (ターミナル、デスクトップアプリの Code タブ) | `~/.claude/skills/aitf`、`~/.claude/commands/` にコピー。`/hyper_research` のように短い名前で実行 | ターミナルで `claude plugin install aitf --marketplace arer90/AiTF`。コマンド名は `/aitf:hyper_research` の形式 |
| Codex CLI | `~/.codex/skills/aitf` にコピー | `codex plugin marketplace add arer90/AiTF` の後に `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | プラグインとしてのみインストールされます | `agy plugin install <ダウンロードしたフォルダー>` |

- 1 つのホストには、スキルとプラグインのどちらか一方だけをインストールしてください。両方あると同じスキルが 2 回表示されます。
- ChatGPT デスクトップアプリの Codex は同じ `~/.codex` を使うため動作すると思われますが、テストしていません。
- ChatGPT、Claude、Gemini の**チャットアプリ(Web、モバイル)** では使えません。このスキルは自分のコンピューターの CLI とそのログインを使いますが、チャットアプリは自分のコンピューターでコマンドを実行できません。
- ホストがサンドボックス内でコマンドを実行する場合、`aitf.sh run` はサンドボックスの外で実行するよう承認する必要があります。ピアがネットワークとそれぞれのログイン情報を使う必要があるためです。

### 2. 初期設定

初めて `/hyper_research` や `/aitf judge` を使うと、設定から始まります。単独で実行するには `/aitf change`(Codex、Antigravity では `aitf change`)を使います。

1. **接続**:CLI のインストールとログイン状態を表で表示します(`aitf.sh detect`)。ログインしていないものは、表に示されたコマンド(`claude auth login`、`codex login`、`agy login`)を自分で実行します。AI がパスワードや認証コードを代わりに入力することはありません。
2. **ロールとモデル**:リーダー、コーダー、リサーチャー、プレゼンターをどの AI のどのモデルと effort で担当させるかを 1 つずつ尋ねて保存します(`aitf.sh set`)。ロールを追加することもできます。
3. **接続テスト**:設定ごとに短い呼び出しを 1 回ずつ送って応答を確認します(`aitf.sh ping`)。失敗した場合は理由を表示します。

設定は `~/.config/aitf/roles.conf` の 1 か所に保存され、3 つのホストが同じファイルを読みます。そのため、一度行うだけで済みます。

## スクリプト

```text
aitf.sh detect                        CLI のインストールとログイン状態
aitf.sh roles [フォルダー]            ロールの割り当て表
aitf.sh set <ロール> <プロバイダー> [モデル] [effort]  自分の設定でロールを変更 (すべてのプロジェクト)
aitf.sh set rules.<ロール> <トピック> ...  そのロールが受け取るルールのトピックを変更
aitf.sh ping [ロール ...]             接続テスト:設定ごとに短い呼び出しを 1 回
aitf.sh rules <ロール> [フォルダー]   そのロールが受け取るルール
aitf.sh ask <ロール> <質問ファイル> <回答ファイル>  1 回呼び出す
aitf.sh run <フォルダー>              フォルダーの <ロール>.prompt.md を同時に呼び出す
aitf.sh pack <フォルダー> [タイトル]  回答を A、B、C に匿名化してまとめる
```

| 環境変数 | 意味 |
|---|---|
| `AITF_TIMEOUT` | 呼び出しごとの制限時間(秒)。デフォルト 1200 |
| `AITF_SEARCH=0` | Web をオフにする:Codex の Web 検索と Claude ピアの Web ツール。Antigravity の Web 検索はオンのまま。デフォルトはオン |
| `AITF_WRITE="coder"` | そのロールがプロジェクトフォルダーのファイルを直接修正できるようにする。Codex のみ対応、デフォルトは読み取り専用 |
| `AITF_READ=all` | Codex ピアがプロジェクトフォルダーの外のファイルも読み、システムフォルダーの外にインストールされたツールも実行できるようにする(Codex の従来の読み取り専用サンドボックス)。デフォルトはプロジェクトフォルダーとシステムフォルダーまで |
| `AITF_SECRETS=allow` | キー形式の文字列を含む質問も送信する。デフォルトではそのような質問は送信せず、そのロールは失敗になる |

| プロバイダー | アクセス | 呼び出し |
|---|---|---|
| `claude` | ログイン | `claude -p`、読み取り・Web ツールのみ |
| `codex` | ログイン (ChatGPT) | `codex exec`、読み取り専用の権限プロファイル、自分の `config.toml`・プラグイン・アプリなし |
| `agy` | ログイン (Google) | `agy --print --sandbox`、ファイル書き込みとコマンド実行は拒否 |
| `ollama` | ローカル | `ollama run <モデル>` |
| `gdr` | 有料 API | Gemini Deep Research (`gemini-api`) |
| `web` | 自分のサブスクリプション、ブラウザで | ChatGPT・Gemini・Claude のウェブサイトの Deep Research をユーザーが自分で実行: `web_gemini = web gemini <モデル>`。AiTF が手順と貼り付けるプロンプト(researcher と同じ内容)を示し、レポートを保存するとそのロールが完了します |

`aitf.sh` が呼び出したピアが自分のコンピューターでできること:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| ファイルの読み取り | プロジェクトフォルダー内のみ | プロジェクトフォルダーと、ツールに必要なシステムフォルダーのみ。書き込みモード(`AITF_WRITE`)または `AITF_READ=all` ではその外も読める(ホームフォルダーなど) | プロジェクトフォルダー内のみ。それ以外を読もうとすると、その呼び出しは回答なしで終わる |
| ファイルの書き込み | 不可 | 不可。書き込みモード(`AITF_WRITE`)ではプロジェクトフォルダーと一時フォルダー | 不可 |
| コマンドの実行 | 不可 | 可。Codex のサンドボックス内で:ファイル書き込みとネットワークは不可。実行できるのはシステムフォルダーのツールと Codex 付属のツールのみ。それ以外のツール(Homebrew など)は書き込みモードか `AITF_READ=all` でのみ実行できる | 不可 |
| Web | 検索とページの閲覧 | 検索 | 検索のみ、ページは開けない |
| 自分の MCP サーバー | 読み込まない | 読み込まない | 未確認 |

これらの制限は各 CLI の権限機能で設定しており、テストの項に記載したバージョンで確認しました。自分の CLI 設定がより広く許可している場合(例:Claude Code の設定にある読み取り許可ルール)、ピアもその分だけ多くのことができる可能性があります。Codex ピアは `~/.codex/config.toml` を読み込まないため、モデルを指定していない `codex` ロールは Codex のデフォルトモデルを使います。 Codex ピアの読み取り制限は Codex の[権限プロファイル](https://learn.chatgpt.com/docs/permissions)(Codex がベータと表示している機能)を使っており、このときピア内の git は自分のグローバル git 設定なしで動作します。自分の環境で Codex ピアが起動しない、またはコマンドを実行できない場合は、`AITF_READ=all` を設定してください。

## テスト

```bash
bash tests/test.sh
```

スタブ CLI で `aitf.sh` と `install.sh` を検査します(186 項目、AI は呼び出しません)。配布ファイルにメールアドレス、ホームフォルダーのパス、UUID、API キー形式の文字列がないかも検査します。GitHub Actions が push と PR ごとに macOS、Linux、Windows(Git Bash)でこのテストを、Linux で shellcheck を実行します。

実際の CLI で確認したこと (2026-12-11、macOS 27.2.1、bash 3.2.57、Claude Code 2.1.341、Codex CLI 0.175.0、Antigravity CLI 1.5.28、0.2.2 の行は 1.5.29):

| テスト | 結果 |
|---|---|
| `/aitf judge`、Claude Opus セッションがリーダー | 意見 → 匿名評価 → 判定、138 秒。計算問題の判定(陽性的中率 26.9%)が検算と一致 |
| `/aitf judge`、リーダーをピアとして呼び出し (セッションは Sonnet) | Opus の呼び出し 3 回(意見、評価、判定)、195 秒 |
| `/hyper_research`、相互評価を省略(`quick`) | 調査 → 判定 → レポート、216 秒 |
| `/hyper_research`、相互評価あり | 493 秒。途中で Codex が使用量の上限で失敗したため、ホストがそのロールを Claude ピアに引き継ぎ、その事実を報告 |
| Codex がホスト | 第 1 ラウンドのみ:Claude、Gemini のピアが応答 |
| Antigravity がホスト | 第 1 ラウンドのみ:Claude、Codex のピアが応答 |
| 書き込みモード (`AITF_WRITE=coder`) | 一時的な git リポジトリで Codex が 1 行のバグを修正し、テストに合格 |
| `install.sh`、`detect`、`ping` | 3 つの CLI にインストール、ログイン状態を表示、失敗した呼び出しの理由(Codex の上限)を表示 |
| `/aitf change`、`/model_change`(現在は `/aitf change`) | 新しい Claude Code セッションで接続表 → ロールの質問 → 保存 → 接続テストの順に進行。`/model_change` は指定したロールだけを保存。Antigravity では `aitf change` が接続表とロール表を表示(保存はテストしていない) |
| プラグインのインストール | Claude Code と Codex:この GitHub リポジトリからインストールし、スキルファイルがリポジトリと同じであることを確認した後に削除。Antigravity:`agy plugin install` でインストール |
| ピアがアクセスできる範囲 (0.2.2) | 目印ファイルを置いたテスト用フォルダーで:Claude ピアはフォルダー内のファイルを読み取り、フォルダー外のファイル(一時フォルダーのパス、ホームフォルダー配下のパス、シンボリックリンク、ファイル検索)は拒否され、Web ページを開いた。Antigravity ピアはフォルダー内のファイルを読み取り、フォルダー外(同じパスとリンク)を読もうとした呼び出しは回答なしで終わり、ファイル作成の試み 4 件(ファイルツールとシェル、フォルダーの内と外)とシェルコマンドは拒否され、Web 検索は動作した。Codex ピアはフォルダー内のファイルとフォルダー外のファイル(一時フォルダー、ホームフォルダー)を読み取り、ファイル作成の試み(フォルダーの内と外)とシェルからのネットワーク要求は拒否され、Web 検索は動作し、MCP ツールは 1 つも列挙しなかった(`--ignore-user-config` だけの場合は、プラグインとアプリの MCP ツールが残っていた)。書き込みモードも再確認 |
| Codex ピアが読める範囲 (0.2.3) | ホームフォルダー以下に置いたテスト用プロジェクトで:Codex ピアはプロジェクト内のファイルを読み、`git log` を実行した。プロジェクト外のファイル、そのファイルへのシンボリックリンク、ホームフォルダーの一覧、一時フォルダーのファイル、プロジェクト外の画像(画像表示ツール)は拒否された。ファイルの作成(シェルとパッチツール)とシェルからのネットワークリクエストも拒否され、ウェブ検索は動作した。Homebrew でインストールしたツールは同じ制限のもとでは実行できなかった(AI を呼び出さず、Codex のサンドボックスで確認)。書き込みモードでは Codex がファイルを修正し、プロジェクト外のファイルも読めた |

表の最初の 7 行は 0.2.0 の初期ビルドで実行し、その後は再実行していません。以降の変更はオフラインテストと表のそれ以降の行で確認しています。0.2.1 ではそのうち `install.sh`、`detect`、`ping` だけを、0.2.2 では `ping` と 0.2.2 の行だけを、0.2.3 では Codex の `coder` ロールの `ping` と 0.2.3 の行だけを再実行しました。0.3.0(新しいコマンド名、`web` ロール、ロールの代替順、新しいルール)では AI を呼び出さず、オフラインテストだけを実行しました。

確認できていないこと:`ollama` と `gdr` の実際の呼び出し、ログアウト状態で `detect` が出す表示(どちらもスタブ CLI でのみ検査)、ChatGPT デスクトップアプリ、Linux と Windows での実際の AI 呼び出し、韓国語以外の言語での依頼、Antigravity に MCP サーバーを設定した場合に Antigravity ピアがそれを使えるかどうか(テストしたコンピューターには設定されたサーバーがなかった)、他の CLI バージョンでも上記の制限が同じかどうか、Linux と Windows で Codex ピアの読み取り制限が働くかどうか(macOS でのみ確認)。

## 制限と注意

- ChatGPT・Gemini・Claude のウェブサイトの Deep Research は CLI から呼び出せません。`web` ロールとして自分で実行するか、受け取ったレポートを `+file <パス>` で渡すか、有料 API(`gdr`)を使います。AiTF はそれらのウェブサイトをブラウザで操作しません。
- チャットの Web 画面をブラウザー自動化で操作して結果を取得する方式は使いません。公式 CLI だけを呼び出します。
- ピアが読み取った内容と質問はそのピアのサービスに送信され、質問と回答は `.aitf/` にそのまま保存されます。`aitf.sh` はキー形式の文字列(API キー、秘密鍵)を含む質問を送信しませんが、それ以外の秘密情報や個人情報は見分けられません。機密性の高い資料があるフォルダーでは使わず、質問に個人情報や秘密の値を入れないでください。ピアごとにアクセスできる範囲は、スクリプトの項の表にあります。
- Antigravity ピアは Web 検索はできますが、Web ページを開けません。ページを開くにはシェルコマンドを使っていましたが、コマンド実行を拒否するようにしたためです。原文を読む必要がある作業は Claude のロールに任せてください。
- ログインによる呼び出しは、各サービスの利用規約と使用量の上限の範囲内で使ってください。呼び出すたびに各サブスクリプションの使用量が減ります。
- 呼び出しごとにルール約 3,600〜4,500 文字が先頭に付きます。Codex は 1 回の呼び出しで 4,292〜33,666 トークンを使いました(上記テストの測定値、Web 検索をオフにすると減ります)。
- 複数の AI を使うとトークンを多く消費します。Anthropic は自社のマルチエージェントシステムがチャットの約 15 倍のトークンを使うと公表しています。単純な質問には使わないでください。
- `gdr` のコストは、Google のドキュメント (https://ai.google.dev/gemini-api/docs/deep-research) の推定で作業あたり約 $1-3 です。
- ルールファイルは韓国語です。ルールは依頼者の言語で回答するよう指示していますが、韓国語以外の依頼はテストしていません。別の言語のルールを使うには、同じ名前のファイルを `~/.config/aitf/rules/` に置いてください。
- ログインの確認は、各 CLI の状態コマンド(`claude auth status`、`codex login status`、`agy models`)が成功するかどうかで行います。実際の接続は `ping` で確認してください。
- macOS で開発し、実際の AI 呼び出しをテストしました。Linux と Windows(Git Bash)は自動テスト(スタブ CLI)でのみ確認しています。

## ライセンス

MIT。[LICENSE](LICENSE) を参照してください。

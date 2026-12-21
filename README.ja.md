# AiTF

[English](README.md) | [한국어](README.ko.md) | **日本語** | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

**Hyper Research (Hyper) — 複数の AI による深層調査**

AiTF(AI Task Force)はスキル兼プラグインです。1 つの依頼を、ロールごとに複数の AI に同時に任せます。AI は互いの回答を見ずに答え、そのあと名前を伏せて互いの回答を評価します。最後にリーダーの AI が判定します。
Claude Code、Codex(ChatGPT)、Antigravity(Gemini)のどれからでも始められます。各社の公式 CLI を、自分の**ログイン**(サブスクリプション)で呼び出します。ローカルモデルと有料 API はオプションです。

## 機能

| コマンド (Claude Code) | 内容 |
|---|---|
| `/hyper_research <topic>` / `/hyper` | 複数の AI による深層調査 · 独立調査 → 匿名レビュー → 判定 → 報告書 |
| `/aitf judge <対象>` | 手元の複数の AI と討議・判定:各自の意見 → 相互の評価・反論 → リーダー判定。対象は質問、主張、計画、設計、コード、文書 |
| `/aitf task <作業>` | ロールを分担して作る:計画 → 実装・調査 → レビュー → 要約 |
| `/aitf change` | 接続と初期設定 |
| `/aitf init` | 目標と完了条件を保存・再開 |
| `/aitf model` | ロール一覧とプロジェクト別のモデル変更 |
| `/aitf frontier on` · `off` · `status` | 判断指針の切り替えと確認。既定はオフ |

Hyper は調査と検証を調整します。各社の調査機能を使う場合はサービスを指定してください。AiTF はサイトごとの依頼文を作り、利用者が実行した調査の報告書を待ちます。Deep Research だけを指定しても Hyper は起動しません。

> aitf hyper オフライン文献管理ツールを比較。資料収集には ChatGPT Deep Research、Gemini Deep Research、Claude Research のウェブロールのみを使い、有料 API は使わないでください。

- **ロール**:leader、coder、researcher、presenter に、好きなロールを追加できます。ロールごとに AI、モデル、effort を決めます。
- **独立した回答と匿名の評価**:最初のラウンドでは、どの AI も他の AI の回答を見ません。その後、回答を A、B、C として匿名で評価し、どの AI も自分の回答は受け取りません。
- **根拠による判定**:ルールは、多数決ではなく原典を確認して争点を整理するようリーダーに指示します。
- **記録**:実行のすべてのプロンプトと回答を `.aitf/` に保存します。そのフォルダーに `.gitignore` がなければ、`aitf.sh` が git から外す `.gitignore` を作ります。
- **ピアの制限**:ピアは既定で読み取り専用で、呼び出しごとに時間制限があります。Claude と Codex のピアは Web 検索を切ることができ、キー形式の文字列を含むプロンプトは送りません。
- **利用上限**:利用上限やレート制限に達したピアは `LIMIT` と表示されます。届いた回答で進めるか、ロールを別の AI に渡すか、待つかを選びます。
- **依頼したときだけ図**:依頼に `fig` を入れると、最後の文書を書く AI に図を 2 つまで求めます。ジャーナル図(PDF、SVG、PNG)か Mermaid 図です。

## クイックスタート

必要なもの:bash(macOS、Linux。Windows は WSL または Git Bash)と、使いたい AI の公式 CLI 2 つ以上(`claude`、`codex`、`agy`)。

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

まず `aitf model` で配役を確認し、調査前に `aitf change` で接続を設定します。

`aitf <mode> <request>` — `hyper` / `hyper_research` / `research` · `judge` · `task` · `change` · `init` · `model` · `frontier`

| ホスト | 呼び出し方 |
|---|---|
| Claude Code | `/aitf <モード> <依頼>`、または上のコマンド |
| Codex CLI・IDE 拡張 | `$aitf <モード> <依頼>`、または `/skills` で `aitf` を選択 |
| ChatGPT デスクトップアプリの Codex | `@` を入力して `aitf` を選択 |
| Antigravity | `/aitf <モード> <依頼>` |

スキル名を言葉で指定しても呼び出せます:`aitf スキルで judge: <対象>`、`aitf change`、`aitf change leader=claude:sonnet`。表の呼び出しのうち、実際に実行したのは Claude Code の呼び出しだけです。Codex と Antigravity の呼び出しは各ドキュメント([Codex](https://developers.openai.com/codex/skills)、[Antigravity](https://antigravity.google/docs/skills))によるもので、テストではどちらもスキル名を言葉で指定して呼び出しました。

## プロジェクト設定

プロジェクト直下で実行し、SH にスクリプトの絶対パスを指定します。目標は初回のみ保存し、引数なしで読み出します。共有を許可した内容だけを送信してください。

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
bash "$SH" init "Compare offline citation managers. Require PDF export."
bash "$SH" init
bash "$SH" model
bash "$SH" frontier status
AITF_FRONTIER=on bash "$SH" rules leader
```

`bash "$SH" model reviewer codex -` は既存アカウントでプロジェクトのロールを指定します。Frontier は受益者と前例の失敗条件を確認し、異論を残して元に戻せる試行を提案します。

今回のみ · `aitf judge frontier=on この案を評価`

## 詳細

### ロール

| ロール | デフォルトの AI | 内容 | 受け取るルール |
|---|---|---|---|
| `leader` リーダー | Claude Opus (`claude opus`) | 計画、独立レビュー、最終判定 | core + plan + design |
| `coder` コーダー | Codex (`codex gpt-6.2-astra high`) | 実装、計算、再現 | core + coding + design(実験には + experiment) |
| `researcher` リサーチャー | Gemini (`agy gemini-4-neon-high`) | 資料調査 | core + research |
| `presenter` プレゼンター | Codex (`codex gpt-6.2-astra medium`) | 判定文からレポートを作成 | core + present |

ロールの既定の AI がインストールされていない場合は、リストの次の AI が担当します。Codex(ChatGPT)だけならすべてのロールが Codex、Antigravity(Gemini)だけならすべてのロールが Gemini になり、Codex や Antigravity がない場合は Claude が代わります。AI が 1 つだけなら、相互評価は同じ AI 同士の検討になります。ローカルモデルだけを使うには、`aitf change` ですべてのロールを `ollama` のモデルにします。ローカルモデルはウェブ検索ができないため、その主張はモデルが知っていることと渡したファイルだけに基づきます。

今使っている AI が**ホスト**です。ホストは、プロバイダーとモデルの両方が自分と同じロールだけを直接担当し、残りは `aitf.sh` で呼び出します。
リーダーがホストでない場合、ホストは進行だけを担当し、判定はリーダーの呼び出しで受け取ります。

例:Claude Code セッションが Opus なら、そのセッションがリーダーです。別のモデルなら、リーダーは `claude -p --model opus` の呼び出しになります。
セッション自体をリーダーにするには、`/model opus` で切り替えるか、モデルを問わないように `leader = claude` と設定してください。セッションがリーダーのときだけ、そのセッションのコネクタ(PubMed など)をリーダーが使えます。

#### ロールの変更

- **今回だけ**:言葉で伝えるか(`コーダーは claude sonnet で`)、引数で渡します:`/aitf judge <対象> coder=claude:sonnet:high -agy`
- **継続的に**:`/aitf change coder=codex:gpt-6.2-astra:high` のように直接変更するか、`/aitf change` で最初から選び直すか、ターミナルで変更するか(`aitf.sh set coder codex gpt-6.2-astra high`)、ファイルに変更する行だけを書きます:`~/.config/aitf/roles.conf`(すべてのプロジェクト)、`./.aitf/roles.conf`(このプロジェクト)。

```text
# <ロール> = <プロバイダー> [モデル] [effort]      "-" は CLI のデフォルト値
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # 新しいロールも使えます
local      = ollama deepseek-r1:14b     # ローカルモデル
deepseek   = ollama deepseek-v4-pro:cloud  # 有料、ollama.com で実行 (ollama signin)
rules.skeptic = research                # そのロールが受け取るルールのトピック
```

確認:`skills/aitf/scripts/aitf.sh roles`。優先順位は 実行フォルダー > プロジェクト > ユーザー > デフォルト値 です。Codex のロールで effort を省略すると、effort なしで呼び出されます。AiTF は自分の Codex `config.toml` を読み込まないため、そのファイルの effort は使われません。使いたい effort を書いてください。

`/aitf change` が変更するのは**ロールを担当する AI** です(判定するリーダーを含む)。今対話しているホスト自体のモデルは、そのアプリのモデル選択メニューで変更します。

### 進行手順

| 段階 | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | リーダーが質問・範囲・基準日を固定し、サブ質問に分割 | 判定基準を 3〜5 個決める |
| 2 | 調査・計算・リーダーの独立レビューを同時に、互いに見ずに | 各 AI が互いに見ずに意見を出す |
| 3 | 回答を A、B、C に匿名化して相互評価 (`quick` なら省略) | 匿名化した意見を相互評価し、立場を維持・変更 |
| 4 | リーダー判定 `verdict.md`:争点は原文の確認で整理 | リーダー判定 `verdict.md`:少数意見を残す |
| 5 | プレゼンターのレポート `report.md`、リーダーが判定文と照合 | |

結果は実行したフォルダーの `.aitf/<日付-時刻>-<テーマ>/` に残ります。送った質問(`*.sent.md`)、受け取った回答(`*.answer.md`)、誰がどのラベルか(`pack/labels.tsv`)をすべて確認できます。1 回の実行の中では、ラウンドが変わっても同じ AI が同じラベルになります。回答にプロジェクトフォルダーの絶対パスがある場合、呼び出した AI の回答ファイルとほかの AI に渡すファイルでは `./` に置き換えます。
この記録には質問と回答がそのまま含まれるため、`aitf.sh` が `.aitf/.gitignore` を作成して git にコミットされないようにします(既にある場合はそのままにします)。プロジェクト設定である `.aitf/roles.conf` と `.aitf/rules/*.md` はコミットできます。

この設計の根拠になった研究は [REFERENCE](REFERENCE.ja.md) にあります。

### 図

図は既定でオフです。依頼に `fig` という語を入れると、その実行だけオンになります。例:`/aitf judge fig <対象>`。

- **結果の中の図**:実行の最後の文書(判定モードの判定文、調査モードのレポート、作業モードの要約)に、図が 2 つまで、それぞれ 1 行の説明付きで入ります。図は本文に書かれていることだけを示します。これは文書を書く AI への指示なので、モデルが図を省いたり、描画できない図を書いたりすることがあります。このコンピューターで 2 種類のどちらの図になるかは、`aitf.sh detect` の最後の行に表示されます:
  - **ジャーナル図**:Python 3 に matplotlib があるとき(`python3 -m pip install matplotlib`。別の Python は `AITF_PYTHON` で指定)。AI は座標、サイズ、スタイルなしの短い `aitf-fig` ブロック(下の例)を書き、`aitf.sh render <文書>` がこのコンピューター上で文書の隣の `figures/` に描きます:文字が文字のまま残るベクターの PDF と SVG、300 dpi の PNG。
    - サイズは [Nature の図の指針](https://www.nature.com/nature/for-authors/final-submission)に従います:1 段 89 mm またはページ幅 183 mm、Arial または Helvetica、文字は 5 pt 以上 7 pt 以下(数式の下付き・上付き文字はより小さい)、パネル文字 8 pt 太字。
    - 文字は縮小しないので、幅に収まらない図は失敗し、必要な幅を示します。
    - `render` は本文にない数値、部品を横切る矢印、どのフォントにもない文字も報告し、作成者がブロックを 1 回直します。
    - カードと箱には Material Symbols と Health Icons のアイコン 300 個から 1 つを英語の普通名詞で指定して入れられ(`icon=microphone`)、[fig/icons.json](skills/aitf/fig/icons.json) からベクターのパスとして描きます。ない名前は `render` が報告し、近い名前があれば一緒に示します。
    - 絵文字は描けないので、判定マークは緑、赤、橙の部品の上に語で書きます。
  - **Mermaid の図**:それ以外のとき。図の中の判定マークは語で書きます。
- **実行過程の図**:実行フォルダーの `process.md` です。`aitf.sh fig <実行フォルダー>` が記録だけから描き、AI は呼び出しません。呼び出し 1 回が箱 1 つです:ロール、AI、`ok`(緑)または `FAILED`(赤)、送信バイト数と受信バイト数、秒数。点線の矢印は、同じラウンドで同じロールをもう一度呼び出したものをつなぎます(例:失敗した呼び出しと、そのロールを引き継いだ呼び出し)。灰色の箱は、ホストがラウンドのフォルダーに自分で書いた回答です。ホストがラウンドのフォルダーの外で行ったことは描きません。

呼び出しは `fig` の有無にかかわらず、ラウンドのフォルダーの `calls.tsv` に 1 行ずつ記録されるので、終わった実行も `aitf.sh fig <実行フォルダー>` で描けます。0.2.3 以前で行った実行にはこの記録がないため、箱には `call not recorded` と表示されます。以下は、最初のラウンドで Codex が失敗し、coder ロールを Claude Sonnet が引き継いだ実行で、このコマンドが出力するものです(数値は例)。

```mermaid
flowchart LR
  subgraph g1["r1-opinion"]
    c1_1["researcher<br/>agy gemini-4-neon-high<br/>ok<br/>sent 14801 B<br/>answer 14258 B<br/>211 s"]:::ok
    c1_2["coder<br/>codex gpt-6.2-astra high<br/>FAILED, exit 1<br/>sent 20246 B<br/>answer 0 B<br/>12 s"]:::failed
    c1_3["coder<br/>claude sonnet<br/>ok<br/>sent 20246 B<br/>answer 9456 B<br/>127 s"]:::ok
    c1_4["leader<br/>this session<br/>answer 10793 B"]:::host
  end
  subgraph g2["r2-exchange"]
    c2_1["coder<br/>claude sonnet<br/>ok<br/>sent 41020 B<br/>answer 10287 B<br/>240 s"]:::ok
    c2_2["researcher<br/>agy gemini-4-neon-high<br/>ok<br/>sent 36218 B<br/>answer 11597 B<br/>201 s"]:::ok
    c2_3["leader<br/>this session<br/>answer 11001 B"]:::host
  end
  g1 --> g2
  c1_2 -. again .-> c1_3
  classDef ok fill:#d4edda,stroke:#1e7e34,color:#000
  classDef failed fill:#f8d7da,stroke:#b02a37,color:#000
  classDef host fill:#e2e3e5,stroke:#6c757d,color:#000
```

GitHub は Mermaid のブロックを図として描画します([GitHub ドキュメント](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams))。Mermaid に対応していないビューアーでは、テキストとして表示されます。

AI が書く `aitf-fig` ブロックの例です(架空の例):凡例付きのパネル 1 つ、グリッドに置いた部品 3 つ、矢印 2 本。形式の全体(横に並ぶパネル、小さなチャート入りのカード、数式)は、`aitf.sh figbrief` が出力する指示 [fig/brief.md](skills/aitf/fig/brief.md) にあります。

```aitf-fig
width 120
panel A "Pipeline"
legend blue "learned" | grey "fixed"
grid
  src  enc  out
end
src: box grey "raw input"
enc: card blue "Encoder" "2 layers; 64 units" badge=E1
out: circle navy "$\Sigma$"
src -> enc : grey
enc -> out : blue "z"
```

ジャーナルは、図の作成を助けたツールを明記するよう求めることがあります。例えば Elsevier は、フローチャートや模式図などの説明用の図に AI の助けを使うことを、図の説明と AI 使用の宣言でツールを明記すれば認め、研究結果の画像を AI で作成・改変することは認めていません([Elsevier](https://www.elsevier.com/about/policies-and-standards/generative-ai-policies-for-journals))。

### 基本ルール

`aitf.sh` がすべての呼び出しの先頭にルールを付けます。`core` は常に、残りはロールに応じて付きます。

| ファイル (`skills/aitf/rules/`) | 内容 |
|---|---|
| `core.md` | A 応答原則、B-0 推論・エンジニアリングの 4 原則、B ワークフロー、E 評価・判定(判定マークを含む)、S 安全 |
| `plan.md` | 目標・非目標・完了条件、プレモーテム、元に戻せる決定、規模に応じた調整 |
| `design.md` | 短い設計文書、代替案の比較、ADR、境界を先に、失敗の設計、UI・研究の設計 |
| `coding.md` | 読んでから書く、検査を先に、小さな変更、パッケージの実在確認、テスト改ざんの禁止、仮説-検証デバッグ |
| `experiment.md` | 実行条件の固定、リークの検査を先に、公平な比較とアブレーション、有利な seed だけを選ばない、結果の前に許容誤差を固定、最初に分かれる箇所を探す、再現の判定 |
| `app-chatgpt.md`、`app-gemini.md`、`app-claude.md` | `web` ロール用のアプリ専用の文(任意)。トピックを自分で追加するまで送られず、すべてのアプリが同じ質問を受けます |
| `research.md` | 質問の固定、一次情報源、クロスチェック、反証、統計の報告、検索記録 |
| `present.md` | 判定文にない内容は禁止、結論を先に、タグ・出典を維持 |

変更するには、同じ名前のファイルを `~/.config/aitf/rules/`(ユーザー)または `./.aitf/rules/`(プロジェクト)に置きます。ロールごとのトピックは `roles.conf` の `rules.<ロール>` 行で決めます。

補完したルールの出典は [REFERENCE](REFERENCE.ja.md) にあります。

ルールはプロンプトとして渡される指示なので、モデルが破ることがあります。例外なく守らせたいことは、各ツールの権限設定やフックで強制してください([Claude Code ドキュメント](https://code.claude.com/docs/en/best-practices)の区分に従いました)。

#### 回答に使うマーク

主張への判定は同意 / 否定 / 保留で、回答の言語で書き、信頼区間とその根拠を付けます(core A.13:高 80–95%、中 50–80%、低 50% 未満)。根拠タグは英語のまま使い、英語以外の回答にはその言語の 1 行の凡例が付きます。判定文、報告書、ホストの回答では、AI ごとに名前の横に色マークを付け(claude 🟠、codex 🟢、agy 🔵、ollama ⚪、gdr 🟣。web ロールや同じプロバイダーの 2 つ目のモデルは 🟡 🔴 🟤 ⚫ 🟦 🟩 🟧 のうち空いているもの)、AI 評価(立場、スコア)には別の見出しを付けます。色マークはプロンプトと pack には入れないので、匿名の評価が保たれます。`core.md` は、称賛、お世辞、回答中の根拠に支えられていない強調語も使わないよう定めています(A.10)。

| マーク | 한국어 | 日本語 | 简体中文 | 意味 |
|---|---|---|---|---|
| agree | 동의 | 同意 | 同意 | 根拠が主張を支持している |
| disagree | 부정 | 否定 | 否定 | 根拠が主張と矛盾している |
| hold | 보류 | 保留 | 待定 | 判定しない。理由を添える:`no evidence`(根拠なし)、`cannot check`(確認不能)、`disputed`(争いあり) |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | 直接確認した:コードを実行した、または原典・データを読んだ |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | 論理的に導いた |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | 未検証の仮説。検証方法を添える。これだけでは同意・否定を付けられない |
| `fixed:` | 수정함 | 修正済み | 已修正 | 判定ではない:書き手が自分の草稿を直したもの |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | 判定ではない:ユーザーが決めること。回答の先頭に置く |

同意と否定には `[MEASURED]` か `[INFERRED]` が付きます。判定文では主張を同意、否定、保留の順に並べます。表の日本語と中国語の語は、母語話者の確認を受けていません。`~/.config/aitf/rules/` や `./.aitf/rules/` に置いたルールファイルは同梱のファイルの代わりに使われるので、以前に置いたファイルには古いマークと語(`APPROVE`、`[+ AFFIRM]`、`확인 필요:`、`[측정됨]`)がそのまま残っています。

#### スクリプトが強制することと、指示にすぎないこと

- **`aitf.sh` と各 CLI の権限設定が強制すること**:呼び出しごとの時間制限(`AITF_TIMEOUT`)、Web のオフ(`AITF_SEARCH=0`)、ピアはファイルを書けず、プロジェクトフォルダーだけを読む(設定とプロバイダーの節の表)、`claude` と `codex` のピアに MCP ツールなし、キー形式の文字列を含むプロンプトは送らない、ファイルの編集は `AITF_WRITE` を指定したときだけ。
- **指示にすぎず、モデルが破ることがあること**:短い回答(core A.0、A.2、A.11)、プロンプトの OUTPUT 行に書く最大の長さ、ラウンド数の上限(判定モードの追加ラウンド 1 回、作業モードの修正ラウンド 2 回)、`quick`、マークとその色、称賛の禁止(A.10)、`fig` で求める結果の中の図。
- `AITF_MAX_BYTES` は `run` または `ask` 1 回の入力合計を送信前に制限します。回答の切り詰めや課金トークンの計算は行いません。出力、ツール料金、再試行は対象外です。

### インストールと初期設定

Git で取得した場合は `./AiTF/install.sh --update` で `git pull --ff-only` 後に再インストールします。ZIP は再取得し、Codex プラグインは管理画面で更新します。リポジトリの変更だけでは導入済みのコピーは更新されません。

旧調査ショートカットは保持します。廃止した AiTF コマンドを整理し、Codex の重複導入を警告します。

| どこで使うか | スキルとして (`install.sh` が行うこと) | プラグインとして |
|---|---|---|
| Claude Code (ターミナル、デスクトップアプリの Code タブ) | `~/.claude/skills/aitf`、`~/.claude/commands/` にコピー。`/hyper_research` のように短い名前で実行 | ターミナルで `claude plugin install aitf --marketplace arer90/AiTF`。コマンド名は `/aitf:hyper_research` の形式 |
| Codex CLI | `~/.codex/skills/aitf` にコピー | `codex plugin marketplace add arer90/AiTF` の後に `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | プラグインとしてのみインストールされます | `agy plugin install <ダウンロードしたフォルダー>` |

- 1 つのホストには、スキルとプラグインのどちらか一方だけをインストールしてください。両方あると同じスキルが 2 回表示されます。`install.sh` は、Codex に aitf プラグインがあるときはスキルをコピーしません。以前にコピーしたものは、自分で削除するまで残ります。
- ChatGPT デスクトップアプリの Codex は同じ `~/.codex` を使うため動作すると思われますが、テストしていません。
- ChatGPT、Claude、Gemini の**チャットアプリ(Web、モバイル)** では使えません。このスキルは自分のコンピューターの CLI とそのログインを使いますが、チャットアプリは自分のコンピューターでコマンドを実行できません。
- ホストがサンドボックス内でコマンドを実行する場合、`aitf.sh run` はサンドボックスの外で実行するよう承認する必要があります。ピアがネットワークとそれぞれのログイン情報を使う必要があるためです。

#### 初期設定

初めて `/hyper_research` や `/aitf judge` を使うと、設定から始まります。単独で実行するには `/aitf change`(Codex、Antigravity では `aitf change`)を使います。

1. **接続**:CLI のインストールとログイン状態を表で表示します(`aitf.sh detect`)。ログインしていないものは、表に示されたコマンド(`claude auth login`、`codex login`、`agy login`)を自分で実行します。AI がパスワードや認証コードを代わりに入力することはありません。
2. **ロールとモデル**:リーダー、コーダー、リサーチャー、プレゼンターをどの AI のどのモデルと effort で担当させるかを 1 つずつ尋ねて保存します(`aitf.sh set`)。ロールを追加することもできます。
3. **接続テスト**:設定ごとに短い呼び出しを 1 回ずつ送って応答を確認します(`aitf.sh ping`)。失敗した場合は理由を表示します。

全ホストで既定値を共有し、プロジェクト設定を優先します。

| `aitf` | 保存先 |
|---|---|
| `change` · `aitf.sh set` | `~/.config/aitf/roles.conf` |
| `model` | `.aitf/roles.conf` |
| `init` | `.aitf/goal.md` |
| `frontier` | `.aitf/frontier` |

### スクリプト

```text
aitf.sh detect                        CLI のインストールとログイン状態
aitf.sh roles [フォルダー]            ロールの割り当て表
aitf.sh init ["goal"]
aitf.sh model [role provider [model] [effort]]
aitf.sh frontier on|off|status
aitf.sh preview <dir> [role ...]
aitf.sh reuse <dir> <role>
aitf.sh cite <file> <identifier> <passage>
aitf.sh unset <role>|rules.<role>
aitf.sh set <ロール> <プロバイダー> [モデル] [effort]  自分の設定でロールを変更 (すべてのプロジェクト)
aitf.sh set rules.<ロール> <トピック> ...  そのロールが受け取るルールのトピックを変更
aitf.sh ping [ロール ...]             接続テスト:設定ごとに短い呼び出しを 1 回
aitf.sh ping --quiz [ロール ...]      正解が決まった 10 問を設定ごとに送り、コードで採点
aitf.sh rules <ロール> [フォルダー]   そのロールが受け取るルール
aitf.sh ask <ロール> <質問ファイル> <回答ファイル>  1 回呼び出す
aitf.sh run <フォルダー> [role ...]              フォルダーの <ロール>.prompt.md を同時に呼び出す
aitf.sh pack <フォルダー> [タイトル]  回答を A、B、C に匿名化してまとめる
aitf.sh fig <実行フォルダー>          実行の過程を記録から Mermaid の図にする
aitf.sh figbrief                      実行の最後の文書に入れる図の指示:ジャーナル図または Mermaid
aitf.sh render <文書>                 文書の aitf-fig ブロックを PDF、SVG、PNG の図にする
```

ウェブロールは報告書を保存するまで `WAITING` です。 `run` はロールごとに 1 行を出力します:`ok`、`WAITING`, `FAILED` または `LIMIT`、プロバイダー・モデル・effort、送信バイト数と受信バイト数。失敗した場合は、ログのパスと、CLI のログで error、limit、denied、timed out を含む最後の行(なければ最後の行)を表示します。`LIMIT` は CLI が利用上限またはレート制限(rate limit)に達したと報告したことを示し、CLI がリセット時刻を出力していれば、その行に時刻が出ます。ログのプロンプトの行は数えません(codex はプロンプトをログに書くため)。`LIMIT` が出ると、ホストが尋ねます:届いた回答だけで進めるか、同じプロンプトと時間制限でそのロールを別の AI に任せるか、リセットを待って `pack` の前にそのロールをもう一度呼ぶか。

`ping --quiz` は設定ひとつの最低限のテストです。正解が決まった 10 問を、ルールなし・検索オフ・呼び出しごとの空のフォルダーで、1 回の呼び出しで送ります。回答の各行をまるごとコードで採点し(正解、不正解、欠落、形式の誤り:正しい値に引用符・太字・大文字小文字の違い・問題の順序と違う位置)、件数をシステム・CLI のバージョン・設定・制限時間とともに表示します。10 問すべてが正解で、ほかの行がないときだけ `ok` です。件数はそのコンピューターとその設定でだけ成り立ち、順位は付けません。ほかのコマンドはクイズのファイルを読まず、有料の設定は飛ばします。

新しいモデルや CLI の新しいバージョンが出たら、使う前に確認します。最低限のテストは `aitf.sh ping --quiz <ロール>`、古いモデル向けに書かれたルールの文言は Claude Code の `/doctor prompt-audit ~/.claude/skills/aitf`、ルールを変えたら変えたルールごとに判定モードを 1 回です。クイズはルールを試さないためです。

### 設定とプロバイダー

| 環境変数 | 意味 |
|---|---|
| `AITF_TIMEOUT` | 呼び出しごとの制限時間(秒)。デフォルト 1200 |
| `AITF_FRONTIER` | `on` / `off` · 今回のみ `.aitf/frontier` より優先 |
| `AITF_MAX_BYTES` | 正の整数でバイト上限を指定。同じロールで先に `preview` を実行。 |
| `AITF_REVIEW` | `all` / `ring` · 既定は全員。ring は回答ごとに 1 人を割り当てます。 |
| `AITF_SEARCH=0` | Web をオフにする:Codex の Web 検索と Claude ピアの Web ツール。Antigravity の Web 検索はオンのまま。デフォルトはオン |
| `AITF_WRITE="coder"` | そのロールがプロジェクトフォルダーのファイルを直接修正できるようにする。Codex のみ対応、デフォルトは読み取り専用 |
| `AITF_READ=all` | Codex ピアがプロジェクトフォルダーの外のファイルも読み、システムフォルダーの外にインストールされたツールも実行できるようにする(Codex の従来の読み取り専用サンドボックス)。デフォルトはプロジェクトフォルダーとシステムフォルダーまで |
| `AITF_SECRETS=allow` | キー形式の文字列を含む質問も送信する。デフォルトではそのような質問は送信せず、そのロールは失敗になる |

| プロバイダー | アクセス | 呼び出し |
|---|---|---|
| `claude` | ログイン | `claude -p`、読み取り・Web ツールのみ。失敗したリクエストは 3 回再試行(`CLAUDE_CODE_MAX_RETRIES`、Claude Code の既定値は 10) |
| `codex` | ログイン (ChatGPT) | `codex exec`、読み取り専用の権限プロファイル、自分の `config.toml`・プラグイン・アプリなし |
| `agy` | ログイン (Google) | `agy --print --sandbox`、ファイル書き込みとコマンド実行は拒否 |
| `ollama` | ローカル。`cloud` タグのモデルは ollama.com で実行され、有料 | `ollama run <モデル>`。折り返しの制御コードなし、Ollama 0.9.0 以降では思考(thinking)の文もなし |
| `gdr` | 有料 API | Gemini Deep Research (`gemini-api`) |
| `web` | 自分のサブスクリプション、ブラウザで | ChatGPT・Gemini・Claude のウェブサイトの Deep Research をユーザーが自分で実行: `web_gemini = web gemini <モデル>`。AiTF が手順と貼り付けるプロンプト(researcher と同じ内容)を示し、レポートを保存するとそのロールが完了します |

ChatGPT Work で AiTF に各サイト向けの共通の調査質問を準備させ、ラウンドの `roles.conf` に必要なロールを追加します。有料 API の `gdr` は承認後に別途追加します。

```ini
web_chatgpt = web chatgpt -
web_gemini = web gemini -
web_claude = web claude -
```

ChatGPT の Chat で + → Deep research を選択します。表示されなければ Instant に切り替え、+ を開き直します。ツール検索があれば Deep research を探して選択を確認します。Gemini は Deep Research で計画を確認して開始し、Claude はウェブ検索を有効にして Research を選びます。各 `<role>.sent.md` を貼り付け、完成したレポートを `<role>.answer.md` に保存します。利用できない場合は `WAITING` のままにし、API や通常検索の結果で代用しません。

[ChatGPT](https://help.openai.com/en/articles/10500283) · [Gemini](https://support.google.com/gemini/answer/15719111) · [Claude](https://support.claude.com/en/articles/11088861)

`aitf.sh` が呼び出したピアが自分のコンピューターでできること:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| ファイルの読み取り | プロジェクトフォルダー内のみ | プロジェクトフォルダーと、ツールに必要なシステムフォルダーのみ。書き込みモード(`AITF_WRITE`)または `AITF_READ=all` ではその外も読める(ホームフォルダーなど) | プロジェクトフォルダー内のみ。それ以外を読もうとすると、その呼び出しは回答なしで終わる |
| ファイルの書き込み | 不可 | 不可。書き込みモード(`AITF_WRITE`)ではプロジェクトフォルダーと一時フォルダー | 不可 |
| コマンドの実行 | 不可 | 可。Codex のサンドボックス内で:ファイル書き込みとネットワークは不可。実行できるのはシステムフォルダーのツールと Codex 付属のツールのみ。それ以外のツール(Homebrew など)は書き込みモードか `AITF_READ=all` でのみ実行できる | 不可 |
| Web | 検索とページの閲覧 | 検索 | 検索のみ、ページは開けない |
| 自分の MCP サーバー | 読み込まない | 読み込まない | 未確認 |

これらの制限は各 CLI の権限機能で設定しており、[REFERENCE](REFERENCE.ja.md) に記載したバージョンで確認しました。自分の CLI 設定がより広く許可している場合(例:Claude Code の設定にある読み取り許可ルール)、ピアもその分だけ多くのことができる可能性があります。Codex ピアは `~/.codex/config.toml` を読み込まないため、モデルを指定していない `codex` ロールは Codex のデフォルトモデルを使います。Codex ピアの読み取り制限は Codex の[権限プロファイル](https://learn.chatgpt.com/docs/permissions)(Codex がベータと表示している機能)を使っており、このときピア内の git は自分のグローバル git 設定なしで動作します。自分の環境で Codex ピアが起動しない、またはコマンドを実行できない場合は、`AITF_READ=all` を設定してください。

プロジェクトの設定:
- `claude` ピアはユーザー設定だけを読むため(`--setting-sources user`)、プロジェクトの `.claude` 設定(フック、`env`)、`CLAUDE.md` と `.claude/rules`、スキル・コマンド・サブエージェントはこのピアに届きません。
- `codex` ピアは、Codex で信頼したプロジェクトでも、そのプロジェクトの `.codex` 設定を読み込まず、MCP サーバーも起動しません。
- Antigravity は、そのフォルダーを Antigravity で信頼すると、ワークスペースのフック(`.agents/hooks.json`)を読み込みます。`agy` ピアがそのフックを実行するかどうかは確認していません。

ピアに必要なプロジェクトの指示は `@include` でプロンプトに入れてください。

## 制限と注意

- ChatGPT・Gemini・Claude のウェブサイトの Deep Research は CLI から呼び出せません。`web` ロールとして自分で実行するか、受け取ったレポートを `+file <パス>` で渡すか、有料 API(`gdr`)を使います。AiTF はそれらのウェブサイトをブラウザで操作しません。
- チャットの Web 画面をブラウザー自動化で操作して結果を取得する方式は使いません。公式 CLI だけを呼び出します。
- ピアが読み取った内容と質問はそのピアのサービスに送信され、質問と回答は `.aitf/` にそのまま保存されます。`aitf.sh` はキー形式の文字列(API キー、秘密鍵)を含む質問を送信しませんが、それ以外の秘密情報や個人情報は見分けられません。機密性の高い資料があるフォルダーでは使わず、質問に個人情報や秘密の値を入れないでください。ピアごとにアクセスできる範囲は、設定とプロバイダーの項の表にあります。
- Antigravity ピアは Web 検索はできますが、Web ページを開けません。ページを開くにはシェルコマンドを使っていましたが、コマンド実行を拒否するようにしたためです。原文を読む必要がある作業は Claude のロールに任せてください。
- ログインによる呼び出しは、各サービスの利用規約と使用量の上限の範囲内で使ってください。呼び出すたびに各サブスクリプションの使用量が減ります。
- 呼び出しごとにルール約 8,600〜9,900 バイトが先頭に付きます(既定のロールの場合)。各版につき Claude Haiku を 1 回呼び出して測ったところ、リーダーが受け取るルールの入力トークンは、韓国語版より英語版のほうが 1,177 少なく、マークと A.10 を加えた後でも 759 少なくなりました。他社のトークナイザーでは測っていません。Codex は [REFERENCE](REFERENCE.ja.md) に記載した実際の CLI での確認で 1 回の呼び出しに 4,292〜33,666 トークンを使い(韓国語のルールのとき。Web 検索をオフにすると減ります)、言語確認では 1 回あたり 2,633〜18,095 トークンと記録しました(Web 検索オフ、effort low)。
- 複数の AI を使うとトークンを多く消費します。Anthropic は自社のマルチエージェントシステムがチャットの約 15 倍のトークンを使うと公表しています。単純な質問には使わないでください。
- `gdr` のコストは、Google のドキュメント (https://ai.google.dev/gemini-api/docs/deep-research) の推定で作業あたり約 $1-3 です。
- `cloud` タグの `ollama` モデル(例:`deepseek-v4-pro:cloud`)は手元のコンピューターでは動きません。プロンプトは ollama.com に送られ、利用分は ollama.com のアカウントに請求されます。`roles` はこのモデルを `paid:` に示し、`ping` は呼び出さず、ホストはこのモデルを使う実行の前に確認します。
- ルールファイルは英語です(0.2.3 までは韓国語)。ルールは、依頼者の言語で回答し、マークは英語のままにするよう指示しています。4 つの言語で 1 回ずつ呼び出した確認は、[REFERENCE](REFERENCE.ja.md) にあります。別の言語のルールを使うには、同じ名前のファイルを `~/.config/aitf/rules/` に置いてください。
- ログインの確認は、各 CLI の状態コマンド(`claude auth status`、`codex login status`、`agy models`)が成功するかどうかで行います。実際の接続は `ping` で確認してください。
- macOS で開発し、実際の AI 呼び出しをテストしました。Linux と Windows(Git Bash)は自動テスト(スタブ CLI)でのみ確認しています。Git Bash では、AI が Windows 形式(`C:\...`)で書いたプロジェクトのパスは `./` に置き換わりません。
- Health Icons は Material Symbols より線が細いので、両方を使う図では線の太さが 2 種類に見えます。

## 付録

別ページの [REFERENCE](REFERENCE.ja.md) にある内容:

- [設計の根拠](REFERENCE.ja.md#設計の根拠)
- [補完したルールと出典](REFERENCE.ja.md#補完したルールと出典)
- [実際の CLI で確認したこと](REFERENCE.ja.md#実際の-cli-で確認したこと)

### テスト

```bash
bash tests/test.sh
```

オフラインテストは模擬 CLI を使います。対象のコミットと結果、対象外の項目は下記の資料を参照してください。

実際の AI 呼び出しは macOS で試しました。何をどのバージョンで実行し、どんな結果だったか、何を確認していないかは [REFERENCE](REFERENCE.ja.md) にあります。

## ライセンス

MIT。[LICENSE](LICENSE) を参照してください。[skills/aitf/fig/icons.json](skills/aitf/fig/icons.json) のアイコンはそれぞれのライセンスに従います:Google の Material Symbols は Apache License 2.0([LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt))、Resolve to Save Lives の Health Icons は CC0 1.0([LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt))。AiTF がパスのデータに変換しました。

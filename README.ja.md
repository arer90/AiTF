# AiTF

[English](README.md) | [한국어](README.ko.md) | **日本語** | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF(AI Task Force)は、複数の AI にロールを分担させて同時に作業させ、互いの回答を名前を伏せて評価させたうえで、リーダーが判定するスキル兼プラグインです。Claude Code、Codex(ChatGPT)、Antigravity(Gemini)のどれから始めても構いません。
中心となる経路は、各社公式 CLI の**ログイン(サブスクリプション)** による呼び出しです。ローカルモデルと有料 API はオプションです。

| コマンド (Claude Code) | 内容 |
|---|---|
| `/deep_research <テーマ>` | 深掘り調査:調査 → 相互評価 → リーダー判定 → プレゼンターのレポート。`/심층`、`/심층분석` も同じです |
| `/deep_judge <対象>` | 手元の複数の AI と討議・判定:各自の意見 → 相互の評価・反論 → リーダー判定。対象は質問、主張、計画、設計、コード、文書 |
| `/aitf task <作業>` | ロールを分担して作る:計画 → 実装・調査 → レビュー → 要約 |
| `/deep_setup` | 初期設定:接続済みの AI を確認 → ロールごとの AI・モデル・effort を選択 → 接続テスト。初回利用時は自動的に先に実行されます |
| `/model_change [ロール=プロバイダー:モデル:effort ...]` | ロールごとの AI・モデル・effort だけを変更します。引数なしで使うと表を表示して尋ねます |

呼び出しの形はどのホストでも同じです:`aitf <モード> <依頼>`。`<モード>` は `research`、`judge`、`task`、`setup` のいずれかです。スキルの起動方法だけが異なります。

| ホスト | 呼び出し方 | 確認 |
|---|---|---|
| Claude Code | `/aitf <モード> <依頼>`、または上のコマンド | 実行済み(`/aitf` に依頼を言葉で書いた場合と、上のコマンド) |
| Codex CLI・IDE 拡張 | `$aitf <モード> <依頼>`、または `/skills` で `aitf` を選択 | [Codex ドキュメント](https://developers.openai.com/codex/skills)による。未実行 |
| ChatGPT デスクトップアプリの Codex | `@` を入力して `aitf` を選択 | 同じドキュメントによる。未実行 |
| Antigravity | `/aitf <モード> <依頼>` | [Antigravity ドキュメント](https://antigravity.google/docs/skills)による。未実行 |

下記のテストでは、Codex と Antigravity はスキル名を言葉で指定して呼び出しました。この方法も使えます:`aitf スキルで deep_judge: <対象>`、`aitf setup`、`aitf model_change leader=claude:sonnet`。

## ロール

| ロール | デフォルトの AI | 内容 | 受け取るルール |
|---|---|---|---|
| `leader` リーダー | Claude Opus (`claude opus`) | 計画、独立レビュー、最終判定 | core + plan + design |
| `coder` コーダー | Codex (`codex gpt-6.2-astra high`) | 実装、計算、再現 | core + coding + design |
| `researcher` リサーチャー | Gemini (`agy gemini-4-neon-high`) | 資料調査 | core + research |
| `presenter` プレゼンター | Codex (`codex gpt-6.2-astra medium`) | 判定文からレポートを作成 | core + present |

今使っている AI が**ホスト**です。ホストは、プロバイダーとモデルの両方が自分と同じロールだけを直接担当し、残りは `aitf.sh` で呼び出します。
リーダーがホストでない場合、ホストは進行だけを担当し、判定はリーダーの呼び出しで受け取ります。

例:Claude Code セッションが Opus なら、そのセッションがリーダーです。別のモデルなら、リーダーは `claude -p --model opus` の呼び出しになります。
セッション自体をリーダーにするには、`/model opus` で切り替えるか、モデルを問わないように `leader = claude` と設定してください。セッションがリーダーのときだけ、そのセッションのコネクタ(PubMed など)をリーダーが使えます。

### ロールの変更

- **今回だけ**:言葉で伝えるか(`コーダーは claude sonnet で`)、引数で渡します:`/deep_judge <対象> coder=claude:sonnet:high -agy`
- **継続的に**:`/model_change coder=codex:gpt-6.2-astra:high` のように直接変更するか、`/deep_setup` で最初から選び直すか、ターミナルで変更するか(`aitf.sh set coder codex gpt-6.2-astra high`)、ファイルに変更する行だけを書きます:`~/.config/aitf/roles.conf`(すべてのプロジェクト)、`./.aitf/roles.conf`(このプロジェクト)。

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

`/model_change` が変更するのは**ロールを担当する AI** です(判定するリーダーを含む)。今対話しているホスト自体のモデルは、そのアプリのモデル選択メニューで変更します。

## 進行手順

| 段階 | `/deep_research` | `/deep_judge` |
|---|---|---|
| 1 | リーダーが質問・範囲・基準日を固定し、サブ質問に分割 | 判定基準を 3〜5 個決める |
| 2 | 調査・計算・リーダーの独立レビューを同時に、互いに見ずに | 各 AI が互いに見ずに意見を出す |
| 3 | 回答を A、B、C に匿名化して相互評価 (`quick` なら省略) | 匿名化した意見を相互評価し、立場を維持・変更 |
| 4 | リーダー判定 `verdict.md`:争点は原文の確認で整理 | リーダー判定 `verdict.md`:少数意見を残す |
| 5 | プレゼンターのレポート `report.md`、リーダーが判定文と照合 | |

結果は実行したフォルダーの `.aitf/<日付-時刻>-<テーマ>/` に残ります。送った質問(`*.sent.md`)、受け取った回答(`*.answer.md`)、誰がどのラベルか(`pack/labels.tsv`)をすべて確認できます。1 回の実行の中では、ラウンドが変わっても同じ AI が同じラベルになります。回答にプロジェクトフォルダーの絶対パスがある場合、呼び出した AI の回答ファイルとほかの AI に渡すファイルでは `./` に置き換えます。
この記録には質問と回答がそのまま含まれるため、`aitf.sh` が `.aitf/.gitignore` を作成して git にコミットされないようにします(既にある場合はそのままにします)。プロジェクト設定である `.aitf/roles.conf` と `.aitf/rules/*.md` はコミットできます。

設計の根拠:

| 設計 | 根拠 |
|---|---|
| 最初のラウンドは互いに見ずに回答する | 複数モデルの独立した回答と討論が事実性を高める (Du 2023, arXiv:2305.14325) |
| 評価時に名前を消し、自分の回答は除いて受け取る | LLM 評価者は順序・長さ・自分の回答に偏る (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076)。Karpathy の llm-council も同じ理由で匿名化 |
| 多数決ではなくリーダーが原文で確認する | 討論中に正しい回答が多数・同調に押されて誤った回答に変わる (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| 追加ラウンドは最大 1 回 | 討論は他の方法より安定して優れているわけではなく、コストが大きい (Smit 2023, arXiv:2311.17371) |

### 図

図は既定でオフです。依頼に `fig` という語を入れると、その実行だけオンになります。例:`/deep_judge fig <対象>`。

- **結果の中の図**:実行の最後の文書(判定モードの判定文、調査モードのレポート、作業モードの要約)に、図が 2 つまで、それぞれ 1 行の説明付きで入ります。図は本文に書かれていることだけを示します。これは文書を書く AI への指示なので、モデルが図を省いたり、描画できない図を書いたりすることがあります。このコンピューターで 2 種類のどちらの図になるかは、`aitf.sh detect` の最後の行に表示されます:
  - **ジャーナル図**:Python 3 に matplotlib があるとき(`python3 -m pip install matplotlib`。別の Python は `AITF_PYTHON` で指定)。AI は座標、サイズ、スタイルなしの短い `aitf-fig` ブロック(下の例)を書き、`aitf.sh render <文書>` がこのコンピューター上で、文書の隣の `figures/` に PDF と SVG(ベクター、文字は文字のまま)、PNG(300 dpi)として描きます。サイズは Nature の図の指針([Nature](https://www.nature.com/nature/for-authors/final-submission))に従います:1 段 89 mm またはページ幅 183 mm、Arial または Helvetica、文字は 5 pt 以上 7 pt 以下(数式の下付き・上付き文字はより小さい)、パネル文字 8 pt 太字。文字は縮小しないので、幅に収まらない図は失敗し、必要な幅を示します。`render` は本文にない数値、部品を横切る矢印、どのフォントにもない文字も報告し、作成者がブロックを 1 回直します。カードと箱には英語の普通名詞で名前を付けたアイコンを入れられます(`icon=microphone`):Material Symbols と Health Icons のアイコン 300 個を [fig/icons.json](skills/aitf/fig/icons.json) からベクターのパスとして描き、ない名前は `render` が報告し、近い名前があれば一緒に示します。絵文字は描けないので、判定マークは緑、赤、橙の部品の上に語で書きます。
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

## 基本ルール

`aitf.sh` がすべての呼び出しの先頭にルールを付けます。`core` は常に、残りはロールに応じて付きます。

| ファイル (`skills/aitf/rules/`) | 内容 |
|---|---|
| `core.md` | A 応答原則、B-0 推論・エンジニアリングの 4 原則、B ワークフロー、E 評価・判定(判定マークを含む)、S 安全 |
| `plan.md` | 目標・非目標・完了条件、プレモーテム、元に戻せる決定、規模に応じた調整 |
| `design.md` | 短い設計文書、代替案の比較、ADR、境界を先に、失敗の設計、UI・研究の設計 |
| `coding.md` | 読んでから書く、検査を先に、小さな変更、パッケージの実在確認、テスト改ざんの禁止、仮説-検証デバッグ |
| `research.md` | 質問の固定、一次情報源、クロスチェック、反証、統計の報告、検索記録 |
| `present.md` | 判定文にない内容は禁止、結論を先に、タグ・出典を維持 |

変更するには、同じ名前のファイルを `~/.config/aitf/rules/`(ユーザー)または `./.aitf/rules/`(プロジェクト)に置きます。ロールごとのトピックは `roles.conf` の `rules.<ロール>` 行で決めます。

ルールはプロンプトとして渡される指示なので、モデルが破ることがあります。例外なく守らせたいことは、各ツールの権限設定やフックで強制してください([Claude Code ドキュメント](https://code.claude.com/docs/en/best-practices)の区分に従いました)。

### 回答に使うマーク

すべての回答で同じマークを使い、マークは回答の言語にかかわらず英語で書きます。英語以外の回答には、その言語の 1 行の凡例が付きます。マークは語なので、色がなくても読めます。ホストはユーザーへの報告で、マークと、AI ごとの状態を行または表の行の先頭に角括弧で書き、そうした行が複数あれば表にまとめて、ターミナルのように後ろのテキストの位置がそろうようにします:`[APPROVE]`、`[REJECT]`、`[HOLD]`、`[SUCCESS]`、`[FAIL]`。Claude デスクトップアプリと claude.ai では等幅フォントで書いて色を付け(APPROVE と SUCCESS は緑、REJECT と FAIL は赤、HOLD は青)、それ以外の場所では角括弧付きの語をインラインコードで書きます。`core.md` は、称賛、お世辞、回答中の根拠に支えられていない強調語も使わないよう定めています(A.10)。

| マーク | 한국어 | 日本語 | 简体中文 | 意味 |
|---|---|---|---|---|
| `APPROVE` | 긍정 | 肯定 | 肯定 | 根拠が主張を支持している |
| `REJECT` | 부정 | 否定 | 否定 | 根拠が主張と矛盾している |
| `HOLD` | 보류 | 保留 | 待定 | 判定しない。理由を添える:`no evidence`(根拠なし)、`cannot check`(確認不能)、`disputed`(争いあり) |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | 直接確認した:コードを実行した、または原典・データを読んだ |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | 論理的に導いた |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | 未検証の仮説。検証方法を添える。これだけでは APPROVE・REJECT を付けられない |
| `fixed:` | 수정함 | 修正済み | 已修正 | 判定ではない:書き手が自分の草稿を直したもの |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | 判定ではない:ユーザーが決めること。回答の先頭に置く |

APPROVE と REJECT には `[MEASURED]` か `[INFERRED]` が付きます。判定文では主張を APPROVE、REJECT、HOLD の順に並べます。表の日本語と中国語の語は、母語話者の確認を受けていません。色はルールではなく `SKILL.md` の 4 節で決めます。`~/.config/aitf/rules/` や `./.aitf/rules/` に置いたルールファイルは同梱のファイルの代わりに使われるので、以前に置いたファイルには古いマークと語(`[+ AFFIRM]`、`확인 필요:`、`[측정됨]`)がそのまま残っています。

### スクリプトが強制することと、指示にすぎないこと

- **`aitf.sh` と各 CLI の権限設定が強制すること**:呼び出しごとの時間制限(`AITF_TIMEOUT`)、Web のオフ(`AITF_SEARCH=0`)、ピアはファイルを書けず、プロジェクトフォルダーだけを読む(スクリプトの節の表)、`claude` と `codex` のピアに MCP ツールなし、キー形式の文字列を含むプロンプトは送らない、ファイルの編集は `AITF_WRITE` を指定したときだけ。
- **指示にすぎず、モデルが破ることがあること**:短い回答(core A.0、A.2、A.11)、プロンプトの OUTPUT 行に書く最大の長さ、ラウンド数の上限(判定モードの追加ラウンド 1 回、作業モードの修正ラウンド 2 回)、`quick`、マークとその色、称賛の禁止(A.10)、`fig` で求める結果の中の図。
- **ないもの**:プロンプトや回答を自動で短くする、または要約する機能、バイト数やトークン数の上限。回答はそのまま渡します。スキルはホストに、回答をプロンプトに書き写したり要約して入れたりしないよう指示しています。 `aitf.sh run` はロールごとに送信バイト数と受信バイト数を表示します。トークン数は数えません。

### 補完したルールと出典

`core.md` の A.0〜7、B-0、B は作者の基準を 0.2.4 で韓国語から英語に訳したもので、その中のマークは上記のとおり変わりました。そのうち B-0 の 4 原則は、[andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)(README に MIT と記載)の 4 つの原則に由来します。作者が韓国語に訳して補完したものを、ここで改めて英語に訳しました。以下がこのリポジトリで追加した部分です。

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
0.2.4 で作者の依頼により、このスキルで自身のルールを判定したうえで追加したもの:core A.10(称賛と根拠のない強調語の禁止)、E.2 の 3 つの判定マーク(FEVER の Supported、Refuted、NotEnoughInfo と同じく 3 値。Thorne 2018, arXiv:1803.05355)とホストの報告でのその色、`fixed:`、`Decision needed:`。core A.11(ホストと次のラウンドが読む回答は簡潔な文体で。ホストの報告は除く)は、作者の依頼により caveman プロジェクト(github.com/JuliusBrussee/caveman、Apache-2.0。文言は AiTF 独自)と CAVEWOMAN の研究(Adeyemi ほか 2026、arXiv:2606.24083)をもとに追加しました。この研究では、回答を短くするとほとんどのモデルでコストが下がり、プロンプトを短くするとコストが上がって正確さが落ちました。そのため AiTF はルールもプロンプトも短くしません。

## インストールと初期設定

必要なもの:bash(macOS、Linux。Windows は WSL または Git Bash)と、使いたい AI の公式 CLI 2 つ以上(`claude`、`codex`、`agy`)。

### 1. インストール

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh` は、このコンピューターで見つけた CLI ごとにスキルを入れ、接続状態とロール表を表示します。何も削除せず、再実行すると更新されます。

| どこで使うか | スキルとして (`install.sh` が行うこと) | プラグインとして |
|---|---|---|
| Claude Code (ターミナル、デスクトップアプリの Code タブ) | `~/.claude/skills/aitf`、`~/.claude/commands/` にコピー。`/deep_research` のように短い名前で実行 | ターミナルで `claude plugin install aitf --marketplace arer90/AiTF`。コマンド名は `/aitf:deep_research` の形式 |
| Codex CLI | `~/.codex/skills/aitf` にコピー | `codex plugin marketplace add arer90/AiTF` の後に `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | プラグインとしてのみインストールされます | `agy plugin install <ダウンロードしたフォルダー>` |

- 1 つのホストには、スキルとプラグインのどちらか一方だけをインストールしてください。両方あると同じスキルが 2 回表示されます。`install.sh` は、Codex に aitf プラグインがあるときはスキルをコピーしません。以前にコピーしたものは、自分で削除するまで残ります。
- ChatGPT デスクトップアプリの Codex は同じ `~/.codex` を使うため動作すると思われますが、テストしていません。
- ChatGPT、Claude、Gemini の**チャットアプリ(Web、モバイル)** では使えません。このスキルは自分のコンピューターの CLI とそのログインを使いますが、チャットアプリは自分のコンピューターでコマンドを実行できません。
- ホストがサンドボックス内でコマンドを実行する場合、`aitf.sh run` はサンドボックスの外で実行するよう承認する必要があります。ピアがネットワークとそれぞれのログイン情報を使う必要があるためです。

### 2. 初期設定

初めて `/deep_research` や `/deep_judge` を使うと、設定から始まります。単独で実行するには `/deep_setup`(Codex、Antigravity では `aitf setup`)を使います。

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
aitf.sh ping --quiz [ロール ...]      正解が決まった 10 問を設定ごとに送り、コードで採点
aitf.sh rules <ロール> [フォルダー]   そのロールが受け取るルール
aitf.sh ask <ロール> <質問ファイル> <回答ファイル>  1 回呼び出す
aitf.sh run <フォルダー>              フォルダーの <ロール>.prompt.md を同時に呼び出す
aitf.sh pack <フォルダー> [タイトル]  回答を A、B、C に匿名化してまとめる
aitf.sh fig <実行フォルダー>          実行の過程を記録から Mermaid の図にする
aitf.sh figbrief                      実行の最後の文書に入れる図の指示:ジャーナル図または Mermaid
aitf.sh render <文書>                 文書の aitf-fig ブロックを PDF、SVG、PNG の図にする
```

`run` はロールごとに 1 行を出力します:`ok` または `FAILED`、プロバイダー・モデル・effort、送信バイト数と受信バイト数。失敗した場合は、CLI のログのうち error、limit、denied、timed out を含む最後の行(なければ最後の行)と、ログのパスを表示します。

`ping --quiz` は設定ひとつの最低限のテストです。正解が決まった 10 問を、ルールなし・検索オフ・呼び出しごとの空のフォルダーで、1 回の呼び出しで送ります。回答の各行をまるごとコードで採点し(正解、不正解、欠落、形式の誤り:正しい値に引用符・太字・大文字小文字の違い・問題の順序と違う位置)、件数をシステム・CLI のバージョン・設定・制限時間とともに表示します。10 問すべてが正解で、ほかの行がないときだけ `ok` です。件数はそのコンピューターとその設定でだけ成り立ち、順位は付けません。ほかのコマンドはクイズのファイルを読まず、有料の設定は飛ばします。

新しいモデルや CLI の新しいバージョンが出たら、使う前に確認します。最低限のテストは `aitf.sh ping --quiz <ロール>`、古いモデル向けに書かれたルールの文言は Claude Code の `/doctor prompt-audit ~/.claude/skills/aitf`、ルールを変えたら変えたルールごとに判定モードを 1 回です。クイズはルールを試さないためです。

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
| `ollama` | ローカル。`cloud` タグのモデルは ollama.com で実行され、有料 | `ollama run <モデル>`。折り返しの制御コードなし、Ollama 0.9.0 以降では思考(thinking)の文もなし |
| `gdr` | 有料 API | Gemini Deep Research (`gemini-api`) |

`aitf.sh` が呼び出したピアが自分のコンピューターでできること:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| ファイルの読み取り | プロジェクトフォルダー内のみ | プロジェクトフォルダーと、ツールに必要なシステムフォルダーのみ。書き込みモード(`AITF_WRITE`)または `AITF_READ=all` ではその外も読める(ホームフォルダーなど) | プロジェクトフォルダー内のみ。それ以外を読もうとすると、その呼び出しは回答なしで終わる |
| ファイルの書き込み | 不可 | 不可。書き込みモード(`AITF_WRITE`)ではプロジェクトフォルダーと一時フォルダー | 不可 |
| コマンドの実行 | 不可 | 可。Codex のサンドボックス内で:ファイル書き込みとネットワークは不可。実行できるのはシステムフォルダーのツールと Codex 付属のツールのみ。それ以外のツール(Homebrew など)は書き込みモードか `AITF_READ=all` でのみ実行できる | 不可 |
| Web | 検索とページの閲覧 | 検索 | 検索のみ、ページは開けない |
| 自分の MCP サーバー | 読み込まない | 読み込まない | 未確認 |

これらの制限は各 CLI の権限機能で設定しており、テストの項に記載したバージョンで確認しました。自分の CLI 設定がより広く許可している場合(例:Claude Code の設定にある読み取り許可ルール)、ピアもその分だけ多くのことができる可能性があります。Codex ピアは `~/.codex/config.toml` を読み込まないため、モデルを指定していない `codex` ロールは Codex のデフォルトモデルを使います。 Codex ピアの読み取り制限は Codex の[権限プロファイル](https://learn.chatgpt.com/docs/permissions)(Codex がベータと表示している機能)を使っており、このときピア内の git は自分のグローバル git 設定なしで動作します。自分の環境で Codex ピアが起動しない、またはコマンドを実行できない場合は、`AITF_READ=all` を設定してください。

プロジェクトの設定:`claude` ピアはユーザー設定だけを読むため(`--setting-sources user`)、プロジェクトの `.claude` 設定(フック、`env`)、`CLAUDE.md` と `.claude/rules`、スキル・コマンド・サブエージェントはこのピアに届きません。ピアに必要なプロジェクトの指示は `@include` でプロンプトに入れてください。`codex` ピアは、Codex で信頼したプロジェクトでも、そのプロジェクトの `.codex` 設定を読み込まず、MCP サーバーも起動しません。Antigravity は、そのフォルダーを Antigravity で信頼すると、ワークスペースのフック(`.agents/hooks.json`)を読み込みます。`agy` ピアがそのフックを実行するかどうかは確認していません。

## テスト

```bash
bash tests/test.sh
```

スタブ CLI で `aitf.sh` と `install.sh` を検査します(375 項目、AI は呼び出しません。matplotlib が必要な 41 項目は Python 3 に matplotlib があるときだけ実行され、GitHub Actions のワークフローは matplotlib をインストールしません)。配布ファイルにメールアドレス、ホームフォルダーのパス、UUID、API キー形式の文字列がないかも検査します。GitHub Actions が push と PR ごとに macOS、Linux、Windows(Git Bash)でこのテストを、Linux で shellcheck を実行します。

実際の CLI で確認したこと (2026-12-11、macOS 27.2.1、bash 3.2.57、Claude Code 2.1.341、Codex CLI 0.175.0、Antigravity CLI 1.5.28、0.2.2 の行以降は 1.5.29):

| テスト | 結果 |
|---|---|
| `/deep_judge`、Claude Opus セッションがリーダー | 意見 → 匿名評価 → 判定、138 秒。計算問題の判定(陽性的中率 26.9%)が検算と一致 |
| `/deep_judge`、リーダーをピアとして呼び出し (セッションは Sonnet) | Opus の呼び出し 3 回(意見、評価、判定)、195 秒 |
| `/deep_research`、相互評価を省略(`quick`) | 調査 → 判定 → レポート、216 秒 |
| `/deep_research`、相互評価あり | 493 秒。途中で Codex が使用量の上限で失敗したため、ホストがそのロールを Claude ピアに引き継ぎ、その事実を報告 |
| Codex がホスト | 第 1 ラウンドのみ:Claude、Gemini のピアが応答 |
| Antigravity がホスト | 第 1 ラウンドのみ:Claude、Codex のピアが応答 |
| 書き込みモード (`AITF_WRITE=coder`) | 一時的な git リポジトリで Codex が 1 行のバグを修正し、テストに合格 |
| `install.sh`、`detect`、`ping` | 3 つの CLI にインストール、ログイン状態を表示、失敗した呼び出しの理由(Codex の上限)を表示 |
| `/deep_setup`、`/model_change` | 新しい Claude Code セッションで接続表 → ロールの質問 → 保存 → 接続テストの順に進行。`/model_change` は指定したロールだけを保存。Antigravity では `aitf setup` が接続表とロール表を表示(保存はテストしていない) |
| プラグインのインストール | Claude Code と Codex:この GitHub リポジトリからインストールし、スキルファイルがリポジトリと同じであることを確認した後に削除。Antigravity:`agy plugin install` でインストール |
| ピアがアクセスできる範囲 (0.2.2) | 目印ファイルを置いたテスト用フォルダーで:Claude ピアはフォルダー内のファイルを読み取り、フォルダー外のファイル(一時フォルダーのパス、ホームフォルダー配下のパス、シンボリックリンク、ファイル検索)は拒否され、Web ページを開いた。Antigravity ピアはフォルダー内のファイルを読み取り、フォルダー外(同じパスとリンク)を読もうとした呼び出しは回答なしで終わり、ファイル作成の試み 4 件(ファイルツールとシェル、フォルダーの内と外)とシェルコマンドは拒否され、Web 検索は動作した。Codex ピアはフォルダー内のファイルとフォルダー外のファイル(一時フォルダー、ホームフォルダー)を読み取り、ファイル作成の試み(フォルダーの内と外)とシェルからのネットワーク要求は拒否され、Web 検索は動作し、MCP ツールは 1 つも列挙しなかった(`--ignore-user-config` だけの場合は、プラグインとアプリの MCP ツールが残っていた)。書き込みモードも再確認 |
| Codex ピアが読める範囲 (0.2.3) | ホームフォルダー以下に置いたテスト用プロジェクトで:Codex ピアはプロジェクト内のファイルを読み、`git log` を実行した。プロジェクト外のファイル、そのファイルへのシンボリックリンク、ホームフォルダーの一覧、一時フォルダーのファイル、プロジェクト外の画像(画像表示ツール)は拒否された。ファイルの作成(シェルとパッチツール)とシェルからのネットワークリクエストも拒否され、ウェブ検索は動作した。Homebrew でインストールしたツールは同じ制限のもとでは実行できなかった(AI を呼び出さず、Codex のサンドボックスで確認)。書き込みモードでは Codex がファイルを修正し、プロジェクト外のファイルも読めた |
| デフォルトのロールで `/deep_judge` を全体実行 (0.2.3) | 短い Python 関数についての主張を判定、Claude Opus をピアのリーダーとして呼び出し:AI 3 つ、呼び出し 7 回すべて応答、229 秒(意見 → 匿名評価 → 判定)。判定文の主張はホストが Python 3.9 と 3.14 で実行してすべて確認でき、スコア表は再計算と一致。0.2.3 の制限のもとで Codex ピアはファイルを読み、Python を実行し、Web 検索を行った |
| ラベル、パス、coder の effort (0.2.4) | 上の実行の記録を `aitf.sh pack` でまとめ直した:以前は 2 つのラウンドで渡したファイルにプロジェクトの絶対パスが 18 回と 15 回あり、同じ AI のラベルがラウンドごとに異なっていたが、以後は 0 回で、両ラウンドのラベルが同じ。Codex の `coder` ロールの `ping`:Codex の記録に effort `high` が残った(上の実行の Codex 呼び出し 2 回には effort がなかった) |
| マークと言語 (0.2.4) | 同じ 3 つの主張(正しいもの 1 つ、誤ったもの 1 つ、確認できないもの 1 つ)を英語、韓国語、日本語、中国語で書き、Claude Sonnet、Codex(effort low)、Antigravity にそれぞれ送信。core ルールのみ、Web 検索オフ:12 回の呼び出しすべてが応答、1 言語あたり 20〜22 秒。12 件の回答すべてで、3 つのマークは英語で色の丸が付き、順序は AFFIRM、REJECT、HOLD。AFFIRM と REJECT には `[INFERRED]`、HOLD には理由が付き、回答は依頼の言語でした。英語以外の 9 件の回答にはすべて凡例の行があり、その語は AI ごとに異なりました。送信 98,913 B、受信 5,343 B。以前のマーク(色の丸付きの `[+ AFFIRM]`、`[- REJECT]`、`[? HOLD]`)で測ったもので、語 APPROVE、REJECT、HOLD では測り直していません |
| 図 (0.2.4) | 上記の 3 つの主張を韓国語の依頼 1 件にまとめ、`fig` が加える `FIGURES` の行を入れて、Claude Opus、Codex(effort low)、Antigravity に送信。Web 検索オフ:3 回の呼び出しすべてが応答、10 秒・12 秒・44 秒。どの回答にも Mermaid の図が 1 つとその下に説明の行があり、ラベルはすべて二重引用符の中にあり、図の中の 3 つのマークには色の丸が付いていました。3 つの図と、その実行の記録から `aitf.sh fig` が作った `process.md` を、Mermaid のレンダラー(mermaid.ink)がすべて描画しました(HTTP 200。わざと壊した図は 400)。送信 32,883 B、受信 3,547 B。上の行と同じく以前のマークで測ったもの |
| ジャーナル図 (0.2.4) | macOS、Python 3.14.4、matplotlib 3.10.8 で、`render` がテスト用の図(幅 120 mm のパネル 1 つ、9 種類のグリフをすべて含む幅 183 mm のパネル 3 つ)を、フォントを埋め込みラスター画像のない PDF、文字 5 pt 以上 8 pt 以下の SVG、PNG として描き、`width` を超える図は必要な幅を示して拒否しました。matplotlib を隠すと、`detect` と `figbrief` は Mermaid の形になり、`render` はインストールするものを示し、matplotlib が必要な 41 項目を飛ばしてテストは通りました。2026-12-12 に、架空の韓国語の依頼 1 件を `figbrief` の出力と一緒に Codex(effort low)に送信。Web 検索オフ:1 回の呼び出しで応答、14 秒、送信 11,688 B、受信 1,423 B。その `aitf-fig` ブロックは最初の試みで描画され(89 x 65 mm、`check` の行なし)、5 つの段階ごとにカードが 1 枚ずつ、数値と単位付きでありました。太字のカードタイトルの中のハングルは標準の太さで描かれました:matplotlib は Apple SD Gothic Neo の標準の太さしか見つけませんでした |
| アイコン (0.2.4) | 300 個のアイコンはすべて自分のビューボックス内に描かれ(テスト)、全部をまとめたシートでは穴のあるものも元のセットどおりに見えました(目視)。ない名前は近い名前と一緒に `check` の行になりました。2026-12-12 に、同じ架空の依頼を新しい指示と一緒に Codex(effort low、Web 検索オフ)に再送信:1 回の呼び出しで応答、16 秒、送信 11,892 B(204 B 増)、受信 1,486 B。そのブロックは 5 つの段階に `badge=1` から `badge=5` を付けて 1 行に並べ、`width 183` を使い、最初の試みで描画されました(183 x 21 mm、`check` の行なし)が、アイコンは使いませんでした。指示でアイコンを独立した 1 行にした後の 2 回目の呼び出し(同じ依頼、16 秒、送信 11,958 B、受信 1,524 B)では、5 つの段階カードそれぞれにアイコンが 1 つ付き(microphone、filter、waveform、folder、document)、名前はすべて見つかり、ブロックは最初の試みで描画されました(183 x 33 mm、`check` の行なし)。その行を段階そのものから取った英語の普通名詞を使うよう変え、例に `icon=intent` と `icon=reply` を入れた後の 3 回目の呼び出し(同じ依頼、17 秒、送信 12,218 B、受信 1,512 B)は、意図分類と応答生成の段階に folder と document の代わりにこの 2 つの名前を使いましたが、段階 3 にはセットにない `encoder` を使ったため、アイコン 4 個と `check` の行 1 つになりました(183 x 33 mm)。2 つの例はテスト用の依頼の段階を指すため、この呼び出しは別の主題でその行がどう働くかを示しません |
| プロジェクトの設定と `ollama` の出力 (0.2.4) | 2026-12-12。マーカーファイルを書くフックを 2 つ `.claude/settings.json` に置いたテストプロジェクトで、`claude` ロールの `ping`(Claude Haiku、送信 31 B、受信 3 B)は、この変更の前は両方のフックを実行し、変更後はどちらも実行しませんでした。Codex ピアと同じく `--ignore-user-config` を付けて実行した `codex exec`(AI 呼び出しなし:モデルプロバイダーを使われていないローカルポートに向けた)は、プロジェクトを信頼済みにしても、そのプロジェクトの `.codex/config.toml` を読み込まず、MCP サーバーも起動しませんでした。`--ignore-user-config` なしではどちらも行いました。ローカルの `deepseek-r1:1.5b`(Ollama 0.21.0)に同じ 7,890 B のプロンプトを送ると、変更前は思考(thinking)の文とカーソル制御コード 10 行を含む 60 行、変更後はどちらもない 18 行でした(442 B、6 秒、正解) |
| クイズと Codex の検索オフ (0.2.4) | 2026-12-12、macOS arm64。`ping --quiz` で codex gpt-6.2-astra(Codex 0.175.0)と claude opus(Claude Code 2.1.341)は `correct 10`、agy は利用上限のエラーで止まりました。Codex のドキュメントによると `--search` がなくても Codex はキャッシュのウェブ検索を使うため、`AITF_SEARCH=0` は `web_search="disabled"` も送るようになりました。Codex 0.175.0 はこの設定を受け付け(上のクイズの呼び出しはこの設定で実行)、そのときツールが外れることはドキュメントに基づきます。 |

表の最初の 7 行は 0.2.0 の初期ビルドで実行し、その後は再実行していません。以降の変更はオフラインテストと表のそれ以降の行で確認しています。0.2.1 ではそのうち `install.sh`、`detect`、`ping` だけを、0.2.2 では `ping` と 0.2.2 の行だけを、0.2.3 では Codex の `coder` ロールの `ping`、0.2.3 の行、`/deep_judge` の全体実行の行だけを、0.2.4 では Codex の `coder` ロールの `ping` と 0.2.4 の各行だけを再実行しました。

確認できていないこと:`gdr` と、`cloud` タグの `ollama` モデルの実際の呼び出し、ログアウト状態で `detect` が出す表示(どちらもスタブ CLI でのみ検査)、ChatGPT デスクトップアプリ、Linux と Windows での実際の AI 呼び出し、韓国語以外の言語での全体実行(上記の言語確認は AI・言語ごとに 1 回の呼び出し)、Antigravity に MCP サーバーを設定した場合に Antigravity ピアがそれを使えるかどうか(テストしたコンピューターには設定されたサーバーがなかった)、他の CLI バージョンでも上記の制限が同じかどうか、Linux と Windows で Codex ピアの読み取り制限が働くかどうか(macOS でのみ確認)。`fig` を付けたモードごとの全体実行(上記の確認は AI ごとに 1 回の呼び出し)と、各ホストのチャット画面で図がどう表示されるかも確認できていません。ジャーナル図については、Linux と Windows のフォント(Arial、Helvetica、Liberation Sans、Arimo がなければ DejaVu Sans で描く)、Claude と Gemini のピアが `aitf-fig` 形式に従うかどうか、`FAILED` の行の後の修正呼び出しも確認できていません。

## 制限と注意

- ChatGPT アプリと Gemini アプリの Deep research 機能は CLI から呼び出せません。アプリで受け取ったレポートを `+file <パス>` で渡すか、有料 API(`gdr`)を使います。
- チャットの Web 画面をブラウザー自動化で操作して結果を取得する方式は使いません。公式 CLI だけを呼び出します。
- ピアが読み取った内容と質問はそのピアのサービスに送信され、質問と回答は `.aitf/` にそのまま保存されます。`aitf.sh` はキー形式の文字列(API キー、秘密鍵)を含む質問を送信しませんが、それ以外の秘密情報や個人情報は見分けられません。機密性の高い資料があるフォルダーでは使わず、質問に個人情報や秘密の値を入れないでください。ピアごとにアクセスできる範囲は、スクリプトの項の表にあります。
- Antigravity ピアは Web 検索はできますが、Web ページを開けません。ページを開くにはシェルコマンドを使っていましたが、コマンド実行を拒否するようにしたためです。原文を読む必要がある作業は Claude のロールに任せてください。
- ログインによる呼び出しは、各サービスの利用規約と使用量の上限の範囲内で使ってください。呼び出すたびに各サブスクリプションの使用量が減ります。
- 呼び出しごとにルール約 9,100〜10,700 バイトが先頭に付きます(既定のロールの場合)。各版につき Claude Haiku を 1 回呼び出して測ったところ、リーダーが受け取るルールの入力トークンは、韓国語版より英語版のほうが 1,177 少なく、マークと A.10 を加えた後でも 759 少なくなりました。他社のトークナイザーでは測っていません。Codex は 1 回の呼び出しで 4,292〜33,666 トークンを使い(上記テストの測定値、韓国語のルールのとき。Web 検索をオフにすると減ります)、言語確認では 1 回あたり 2,633〜18,095 トークンと記録しました(Web 検索オフ、effort low)。
- 複数の AI を使うとトークンを多く消費します。Anthropic は自社のマルチエージェントシステムがチャットの約 15 倍のトークンを使うと公表しています。単純な質問には使わないでください。
- `gdr` のコストは、Google のドキュメント (https://ai.google.dev/gemini-api/docs/deep-research) の推定で作業あたり約 $1-3 です。
- `cloud` タグの `ollama` モデル(例:`deepseek-v4-pro:cloud`)は手元のコンピューターでは動きません。プロンプトは ollama.com に送られ、利用分は ollama.com のアカウントに請求されます。`roles` はこのモデルを `paid:` に示し、`ping` は呼び出さず、ホストはこのモデルを使う実行の前に確認します。
- ルールファイルは英語です(0.2.3 までは韓国語)。ルールは、依頼者の言語で回答し、マークは英語のままにするよう指示しています。4 つの言語で 1 回ずつ呼び出した確認は、テストの表にあります。別の言語のルールを使うには、同じ名前のファイルを `~/.config/aitf/rules/` に置いてください。
- ログインの確認は、各 CLI の状態コマンド(`claude auth status`、`codex login status`、`agy models`)が成功するかどうかで行います。実際の接続は `ping` で確認してください。
- macOS で開発し、実際の AI 呼び出しをテストしました。Linux と Windows(Git Bash)は自動テスト(スタブ CLI)でのみ確認しています。Git Bash では、AI が Windows 形式(`C:\...`)で書いたプロジェクトのパスは `./` に置き換わりません。
- Health Icons は Material Symbols より線が細いので、両方を使う図では線の太さが 2 種類に見えます。

## ライセンス

MIT。[LICENSE](LICENSE) を参照してください。[skills/aitf/fig/icons.json](skills/aitf/fig/icons.json) のアイコンはそれぞれのライセンスに従います:Google の Material Symbols は Apache License 2.0([LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt))、Resolve to Save Lives の Health Icons は CC0 1.0([LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt))。AiTF がパスのデータに変換しました。

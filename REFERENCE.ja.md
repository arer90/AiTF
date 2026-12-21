# AiTF 参考資料

[English](REFERENCE.md) | [한국어](REFERENCE.ko.md) | **日本語** | [简体中文](REFERENCE.zh-CN.md)

[README](README.ja.md) の出典と実測の記録です。

## 複数の AI による深層調査 · 現在の動作

[main · 8f703b3](https://github.com/arer90/AiTF/commit/8f703b3921e457b741979aba0e4c90049e047bb6) · [CI](https://github.com/arer90/AiTF/actions/runs/50798208251) · [Hyper Research](skills/aitf/modes/research.md) · [Frontier](skills/aitf/modes/frontier.md) · [init / model](skills/aitf/modes/controls.md)

ローカルの macOS では 444 件が合格し、matplotlib がないため描画 41 件を除外しました。macOS、Ubuntu、Windows の CI は合格。ウェブは WAITING まで確認し、実際の調査品質や料金は測定していません。

既存ラウンドで送信前に入力を確認し、run または ask にも同じ上限を指定します。全員がレビュー可能な場合のみ ring を使います。リーダーには全回答が残りますが、検証回数が減るため重要な判断では全員で確認してください。

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
AITF_MAX_BYTES=40000 bash "$SH" preview .aitf/demo/r1
AITF_REVIEW=ring bash "$SH" pack .aitf/demo/r1
bash "$SH" reuse .aitf/demo/r1 reviewer
bash "$SH" cite source.txt "10.1234/example" "exact passage"
```

完了したラウンドと例示用テキストを想定しています。pack はレビュー資料を再生成します。reuse は過去の入力を再構築して保存版と比較します。今回の目標、モデル、日付、根拠は別途確認します。cite は識別子と一節の存在だけを調べます。原典と主張の対応が未確認なら保留します。

## 設計の根拠

| 設計 | 根拠 |
|---|---|
| 最初のラウンドは互いに見ずに回答する | 複数モデルの独立した回答と討論が事実性を高める (Du 2023, arXiv:2305.14325) |
| 評価時に名前を消し、自分の回答は除いて受け取る | LLM 評価者は順序・長さ・自分の回答に偏る (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076)。Karpathy の llm-council も同じ理由で匿名化 |
| 多数決ではなくリーダーが原文で確認する | 討論中に正しい回答が多数・同調に押されて誤った回答に変わる (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| 追加ラウンドは最大 1 回 | 討論は他の方法より安定して優れているわけではなく、コストが大きい (Smit 2023, arXiv:2311.17371) |

## 補完したルールと出典

`core.md` の A.0〜7、B-0、B は作者の基準を 0.2.4 で韓国語から英語に訳したもので、その中のマークは README の「回答に使うマーク」のとおり変わりました。そのうち B-0 の 4 原則は、[andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)(README に MIT と記載)の 4 つの原則に由来します。作者が韓国語に訳して補完したものを、ここで改めて英語に訳しました。以下がこのリポジトリで追加した部分です。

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

0.3.0 で作者のリサーチキットから取り入れたもの:core A.12(結果の状態)、A.13(根拠付きの信頼区間。言葉で述べた信頼度は高めに出やすい、Xiong 2023、arXiv:2306.13063)、E.8 と E.9(影響の順に並べた指摘と、指摘ごとの修正案・代替案・決め手となる検査・切り替え条件)、research 14〜16(アクセスの水準、独立した検証の問い、止める条件)、`experiment` トピック。0.4.0 では 0.2.4 の 3 つのマーク(APPROVE、REJECT、HOLD)が 0.3.0 の判定、同意・否定・保留に変わり、回答の言語で書き、AI の名前の横に色マークを付けます。

## 実際の CLI で確認したこと

日付とバージョン: 2026-12-11、macOS 27.2.1、bash 3.2.57、Claude Code 2.1.341、Codex CLI 0.175.0、Antigravity CLI 1.5.28、0.2.2 の行以降は 1.5.29。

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

表の最初の 7 行は 0.2.0 の初期ビルドで実行し、その後は再実行していません。以降の変更はオフラインテストと表のそれ以降の行で確認しています。0.2.1 ではそのうち `install.sh`、`detect`、`ping` だけを、0.2.2 では `ping` と 0.2.2 の行だけを、0.2.3 では Codex の `coder` ロールの `ping`、0.2.3 の行、`/deep_judge` の全体実行の行だけを、0.2.4 では Codex の `coder` ロールの `ping` と 0.2.4 の各行だけを再実行しました。 表のコマンド名は実行した版のものです。0.3.0 で `/deep_research` は `/hyper_research` に、`/deep_judge` は `/aitf judge` に、`/deep_setup` と `/model_change` は `/aitf change` に変わりました。0.3.0 と 0.4.0 では AI を呼び出さず、オフラインテストだけを実行しました。

確認できていないこと:`gdr` と、`cloud` タグの `ollama` モデルの実際の呼び出し、ログアウト状態で `detect` が出す表示(どちらもスタブ CLI でのみ検査)、ChatGPT デスクトップアプリ、Linux と Windows での実際の AI 呼び出し、韓国語以外の言語での全体実行(上記の言語確認は AI・言語ごとに 1 回の呼び出し)、Antigravity に MCP サーバーを設定した場合に Antigravity ピアがそれを使えるかどうか(テストしたコンピューターには設定されたサーバーがなかった)、他の CLI バージョンでも README のピアの制限が同じかどうか、Linux と Windows で Codex ピアの読み取り制限が働くかどうか(macOS でのみ確認)、実際の利用上限・レート制限で codex と claude が出力する文言(スタブ CLI でのみ検査。agy の文言は実際のログから)。`fig` を付けたモードごとの全体実行(上記の確認は AI ごとに 1 回の呼び出し)と、各ホストのチャット画面で図がどう表示されるかも確認できていません。ジャーナル図については、Linux と Windows のフォント(Arial、Helvetica、Liberation Sans、Arimo がなければ DejaVu Sans で描く)、Claude と Gemini のピアが `aitf-fig` 形式に従うかどうか、`FAILED` の行の後の修正呼び出しも確認できていません。

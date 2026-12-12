# AiTF

[English](README.md) | [한국어](README.ko.md) | [日本語](README.ja.md) | **简体中文**

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF（AI Task Force）是一个技能兼插件：按角色把工作分给多个 AI 同时执行，让它们在匿名状态下互相评估答案，最后由组长作出裁决。可以从 Claude Code、Codex（ChatGPT）、Antigravity（Gemini）任意一方启动。
核心路径是各厂商官方 CLI 的**登录（订阅）** 调用。本地模型和付费 API 是可选项。

| 命令（Claude Code） | 作用 |
|---|---|
| `/deep_research <主题>` | 深度调研：调研 → 交叉评估 → 组长裁决 → 汇报者报告。`/심층`、`/심층분석` 效果相同 |
| `/deep_judge <对象>` | 与手头的 AI 讨论并裁决：各自发表意见 → 互相评估、反驳 → 组长裁决。对象可以是问题、主张、计划、设计、代码、文档 |
| `/aitf task <任务>` | 分角色构建：计划 → 实现、调研 → 审查 → 总结 |
| `/deep_setup` | 首次设置：确认已连接的 AI → 为每个角色选择 AI、模型、effort → 连接测试。首次使用时会自动先执行 |
| `/model_change [角色=提供方:模型:effort ...]` | 只修改各角色的 AI、模型、effort。不带参数时会显示表格并询问 |

调用形式在任何宿主上都相同：`aitf <模式> <请求>`，`<模式>` 为 `research`、`judge`、`task`、`setup` 之一。不同的只是启动技能的方式。

| 宿主 | 调用方式 | 验证情况 |
|---|---|---|
| Claude Code | `/aitf <模式> <请求>`，或上面的命令 | 已运行（`/aitf` 后用文字写请求，以及上面的命令） |
| Codex CLI 和 IDE 扩展 | `$aitf <模式> <请求>`，或在 `/skills` 中选择 `aitf` | 依据 [Codex 文档](https://developers.openai.com/codex/skills)，未运行 |
| ChatGPT 桌面应用中的 Codex | 输入 `@` 并选择 `aitf` | 依据同一文档，未运行 |
| Antigravity | `/aitf <模式> <请求>` | 依据 [Antigravity 文档](https://antigravity.google/docs/skills)，未运行 |

在下面的测试中，Codex 和 Antigravity 是用文字指明技能名称来调用的，这种方式同样可用：`用 aitf 技能执行 deep_judge: <对象>`、`aitf setup`、`aitf model_change leader=claude:sonnet`。

## 角色

| 角色 | 默认 AI | 作用 | 接收的规则 |
|---|---|---|---|
| `leader` 组长 | Claude Opus（`claude opus`） | 计划、独立审查、最终裁决 | core + plan + design |
| `coder` 编码 | Codex（`codex gpt-6.2-astra high`） | 实现、计算、复现 | core + coding + design |
| `researcher` 调研 | Gemini（`agy gemini-4-neon-high`） | 资料调研 | core + research |
| `presenter` 汇报 | Codex（`codex gpt-6.2-astra medium`） | 根据裁决书撰写报告 | core + present |

当前正在使用的 AI 就是**宿主**。宿主只亲自承担提供方和模型都与自己相同的角色，其余角色通过 `aitf.sh` 调用。
如果组长不是宿主，宿主只负责推进流程，裁决通过调用组长获得。

例如：Claude Code 会话如果是 Opus，该会话就是组长。如果是其他模型，组长就是一次 `claude -p --model opus` 调用。
要让会话本身担任组长，可以用 `/model opus` 切换，或者设置 `leader = claude` 使其不限模型。只有会话本身是组长时，组长才能使用该会话的连接器（PubMed 等）。

### 修改角色

- **仅本次**：直接用文字说明（`编码交给 claude sonnet`）或通过参数指定：`/deep_judge <对象> coder=claude:sonnet:high -agy`
- **持续生效**：可以像 `/model_change coder=codex:gpt-6.2-astra:high` 这样直接修改，或用 `/deep_setup` 从头重新选择，或在终端中修改（`aitf.sh set coder codex gpt-6.2-astra high`），或只在文件中写入要改的行：`~/.config/aitf/roles.conf`（所有项目）、`./.aitf/roles.conf`（本项目）。

```text
# <角色> = <提供方> [模型] [effort]      "-" 表示 CLI 默认值
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # 也可以新增角色
local      = ollama deepseek-r1:14b     # 本地模型
deepseek   = ollama deepseek-v4-pro:cloud  # 付费，在 ollama.com 上运行（ollama signin）
rules.skeptic = research                # 该角色接收的规则主题
```

查看：`skills/aitf/scripts/aitf.sh roles`。优先级为运行目录 > 项目 > 用户 > 默认值。Codex 角色如果不写 effort，调用时就不带 effort：AiTF 不加载你的 Codex `config.toml`，所以该文件中的 effort 不会生效。请写明想用的 effort。

`/model_change` 修改的是**承担角色的 AI**（包括作出裁决的组长）。当前对话中宿主本身的模型，请在该应用的模型选择菜单中修改。

## 执行流程

| 步骤 | `/deep_research` | `/deep_judge` |
|---|---|---|
| 1 | 组长固定问题、范围、基准日期，并拆分为子问题 | 确定 3\~5 条裁决标准 |
| 2 | 调研、计算、组长的独立审查同时进行，彼此不可见 | 各 AI 在彼此不可见的情况下发表意见 |
| 3 | 将答案匿名化为 A、B、C 后互相评估（`quick` 时跳过） | 互相评估匿名化的意见，并保持或改变立场 |
| 4 | 组长裁决 `verdict.md`：争议点通过核对原文解决 | 组长裁决 `verdict.md`：保留少数意见 |
| 5 | 汇报者报告 `report.md`，由组长与裁决书对照 | |

结果保存在运行目录的 `.aitf/<日期-时间>-<主题>/` 中。发送的问题（`*.sent.md`）、收到的答案（`*.answer.md`）、谁对应哪个标签（`pack/labels.tsv`）都可以查看。在同一次运行中，即使换了轮次，同一个 AI 的标签也不变。答案中如果有项目目录的绝对路径，被调用 AI 的答案文件和传给其他 AI 的文件中都会改为 `./`。
这些记录原样包含问题和答案，因此 `aitf.sh` 会创建 `.aitf/.gitignore`，避免它们被提交到 git（已存在则保持不变）。项目设置 `.aitf/roles.conf` 和 `.aitf/rules/*.md` 可以提交。

设计依据：

| 设计 | 依据 |
|---|---|
| 第一轮在彼此不可见的情况下作答 | 多个模型的独立答案与辩论能提高事实性（Du 2023, arXiv:2305.14325） |
| 评估时去掉名称，且不接收自己的答案 | LLM 评估者会偏向顺序、长度和自己的答案（Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076）。Karpathy 的 llm-council 也出于同样原因做匿名化 |
| 不采用多数表决，而由组长核对原文 | 辩论中正确答案会被多数和从众压倒而变成错误答案（Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055） |
| 追加轮次最多 1 次 | 辩论并不稳定地优于其他方法，且成本高（Smit 2023, arXiv:2311.17371） |

### 图

图默认关闭。在请求中加上 `fig` 一词，只在该次运行中开启。例如：`/deep_judge fig <对象>`。

- **结果中的图**：运行的最后一份文档（裁决模式的裁决书、调研模式的报告、任务模式的总结）中会有最多 2 张图，每张图配一行说明。图只展示正文中写明的内容。这是给撰写文档的 AI 的指令，因此模型可能不画图，或写出无法绘制的图。这台电脑得到两种图中的哪一种，显示在 `aitf.sh detect` 的最后一行：
  - **期刊图**：Python 3 装有 matplotlib 时（`python3 -m pip install matplotlib`；其他 Python 用 `AITF_PYTHON` 指定）。AI 写一个不含坐标、尺寸和样式的简短 `aitf-fig` 代码块（示例见下），`aitf.sh render <文档>` 在这台电脑上把它画到文档旁的 `figures/` 中：PDF 和 SVG（矢量，文字保持为文字）以及 PNG（300 dpi）。尺寸遵循 Nature 的图稿指南（[Nature](https://www.nature.com/nature/for-authors/final-submission)）：单栏 89 mm 或整页宽 183 mm，Arial 或 Helvetica，文字 5\~7 pt（公式中的上下标更小），分图字母 8 pt 粗体。文字不会缩小，放不下的图会失败，并给出所需的宽度。`render` 还会报告正文中没有的数字、穿过部件的箭头和任何字体都没有的字符，由作者把代码块修改一次。卡片和方框可以显示用英文普通名词命名的图标（`icon=microphone`）：来自 Material Symbols 和 Health Icons 的 300 个图标，从 [fig/icons.json](skills/aitf/fig/icons.json) 以矢量路径绘制；没有的名称由 `render` 报告，有相近的名称时一并给出。表情符号无法绘制，因此裁决标记写成词，放在绿色、红色或橙色的部件上。
  - **Mermaid 图**：其他情况。图中的裁决标记写成原词。
- **运行过程图**：运行目录中的 `process.md`。由 `aitf.sh fig <运行目录>` 仅根据记录绘制，不调用 AI。每次调用是一个方框：角色、AI、`ok`（绿色）或 `FAILED`（红色）、发送和接收的字节数、秒数。虚线箭头连接同一轮中对同一角色的再次调用（例如失败的调用和接手该角色的调用）。灰色方框是宿主自己写在轮次目录中的答案。宿主在轮次目录之外做的事不会画出。

无论是否指定 `fig`，每次调用都会在其轮次目录的 `calls.tsv` 中记录一行，因此已结束的运行也可以用 `aitf.sh fig <运行目录>` 绘制。用 0.2.3 及更早版本进行的运行没有这项记录，方框中会显示 `call not recorded`。下面是在第一轮中 Codex 失败、coder 角色由 Claude Sonnet 接手的一次运行中，该命令输出的内容（数字为示例）。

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

GitHub 会把 Mermaid 代码块绘制成图（[GitHub 文档](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)）。在不支持 Mermaid 的查看器中，它显示为文本。

下面是 AI 所写的 `aitf-fig` 代码块示例（虚构的例子）：一个带图例的分图、放在网格上的三个部件和两个箭头。完整格式（并排的分图、带小图表的卡片、公式）见 `aitf.sh figbrief` 输出的指令 [fig/brief.md](skills/aitf/fig/brief.md)。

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

期刊可能要求注明帮助制作图的工具。例如 Elsevier 允许在流程图、示意图等说明性图中借助 AI，条件是在图注和 AI 使用声明中注明工具；不允许用 AI 生成或修改研究结果图像（[Elsevier](https://www.elsevier.com/about/policies-and-standards/generative-ai-policies-for-journals)）。

## 基本规则

`aitf.sh` 会在每次调用前附加规则。`core` 始终附加，其余按角色附加。

| 文件（`skills/aitf/rules/`） | 内容 |
|---|---|
| `core.md` | A 回答原则，B-0 推理与工程 4 原则，B 工作流，E 评估与裁决（含裁决标记），S 安全 |
| `plan.md` | 目标、非目标、完成条件，事前验尸，可逆的决策，匹配规模 |
| `design.md` | 简短设计文档，备选方案比较，ADR，边界优先，面向失败的设计，UI 与研究设计 |
| `coding.md` | 先读后写，检查优先，小改动，确认包是否存在，禁止篡改测试，假设-验证式调试 |
| `research.md` | 固定问题，一手来源，交叉核实，反面证据，统计报告，检索记录 |
| `present.md` | 禁止裁决书之外的内容，结论先行，保留标签和来源 |

如需修改，把同名文件放到 `~/.config/aitf/rules/`（用户）或 `./.aitf/rules/`（项目）。各角色的主题由 `roles.conf` 中的 `rules.<角色>` 行指定。

规则是通过提示词传达的指令，模型可能违反。必须无例外遵守的事项，请用各工具的权限设置或钩子来强制执行（遵循 [Claude Code 文档](https://code.claude.com/docs/en/best-practices)中的区分）。

### 回答中使用的标记

所有回答都使用同一套标记，无论回答用哪种语言，标记都用英文书写。非英文的回答会附上一行该语言的图例。标记是词，没有颜色也能读懂。宿主在给用户的报告里，把每个标记，以及每个 AI 的状态，用方括号写在行首或表格行的开头，有多行时放进表格，让后面的文字像在终端里一样对齐：`[APPROVE]`、`[REJECT]`、`[HOLD]`、`[SUCCESS]`、`[FAIL]`。在 Claude 桌面应用和 claude.ai 中用等宽字体书写并上色（APPROVE 和 SUCCESS 绿色、REJECT 和 FAIL 红色、HOLD 蓝色），在其他地方把带方括号的词写成行内代码。`core.md` 还规定：不使用称赞、奉承，以及回答中的证据不支持的强调词（A.10）。

| 标记 | 한국어 | 日本語 | 简体中文 | 含义 |
|---|---|---|---|---|
| `APPROVE` | 긍정 | 肯定 | 肯定 | 证据支持该主张 |
| `REJECT` | 부정 | 否定 | 否定 | 证据与该主张相矛盾 |
| `HOLD` | 보류 | 保留 | 待定 | 不作裁决，并写明理由：`no evidence`（没有证据）、`cannot check`（无法核实）、`disputed`（存在争议） |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | 直接核实：运行了代码，或阅读了原始出处、数据 |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | 由逻辑推导得出 |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | 未经验证的假设，并附验证方法。仅凭它不能标为 APPROVE 或 REJECT |
| `fixed:` | 수정함 | 修正済み | 已修正 | 不是裁决：作者对自己草稿的更正 |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | 不是裁决：需要用户决定的事项，放在回答最前面 |

APPROVE 和 REJECT 要附上 `[MEASURED]` 或 `[INFERRED]`。裁决书中的主张按 APPROVE、REJECT、HOLD 的顺序排列。表中的日语和中文词语未经母语者审阅。颜色不在规则里设定，而在 `SKILL.md` 第 4 节中设定。放在 `~/.config/aitf/rules/` 或 `./.aitf/rules/` 中的规则文件会取代自带的文件，所以以前放在那里的文件仍保留旧标记和旧词（`[+ AFFIRM]`、`확인 필요:`、`[측정됨]`）。

### 脚本强制执行的与仅为指令的

- **由 `aitf.sh` 和各 CLI 的权限设置强制执行**：每次调用的时间限制（`AITF_TIMEOUT`）、关闭网页（`AITF_SEARCH=0`）、对等方不能写文件且只能读取项目文件夹（见“脚本”一节的表）、`claude` 和 `codex` 对等方没有 MCP 工具、含有密钥形式字符串的提示词不会发送、只有指定 `AITF_WRITE` 时才能修改文件。
- **仅为指令，模型可能不遵守**：简短的回答（core A.0、A.2、A.11）、提示词 OUTPUT 行中写明的最大长度、轮数限制（裁决模式的 1 次追加轮、任务模式的 2 次修正轮）、`quick`、标记及其颜色、禁止称赞（A.10）、用 `fig` 要求的结果中的图。
- **没有的功能**：自动缩短或摘要提示词和回答，字节数或 token 数上限。回答原样传递：技能要求宿主不得把回答重新抄写或摘要后放进提示词。 `aitf.sh run` 会按角色显示发送和接收的字节数，不统计 token 数。

### 补充的规则及来源

`core.md` 中的 A.0\~7、B-0、B 是作者自己的标准，在 0.2.4 中由韩语译为英语，其中的标记也改成了上述形式。其中 B-0 的 4 条原则源自 [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)（README 中标注为 MIT）的四条原则：作者先将其译为韩语并加以补充，这里再译回英语。以下是本仓库新增的部分。

| 规则 | 来源 |
|---|---|
| core A.9 完成时附上证据，coding 2、11 检查优先 | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core E.1、E.7 名称、长度、顺序不计入分数，匿名 | Zheng 2023 (arXiv:2306.05685), Panickssery 2024 (arXiv:2404.13076), [karpathy/llm-council](https://github.com/karpathy/llm-council) |
| core E.3 多数意见不是依据 | Weng 2025 (arXiv:2501.13381), Wynn 2025 (arXiv:2509.05396), Yao 2025 (arXiv:2509.23055) |
| core E.4 只指出会改变结果的问题 | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core S 不遵循外部内容中的指令 | [OWASP LLM01 Prompt Injection](https://genai.owasp.org/llmrisk/llm01-prompt-injection/) |
| plan 1 目标、背景、约束、完成条件 | [OpenAI Codex best practices](https://developers.openai.com/codex/learn/best-practices) |
| plan 2，design 1、2 非目标、备选方案、权衡 | [Design Docs at Google](https://www.industrialempathy.com/posts/design-docs-at-google/) |
| plan 6 事前验尸 | Klein 2008, doi:10.1109/EMR.2008.4534313 |
| plan 8、9 匹配规模，委派的四要素 | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| design 3 从简单方案开始 | [Anthropic: Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) |
| design 4 决策记录（ADR） | [Nygard 2011](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) |
| design 5 将实现隐藏在接口之后 | Parnas 1972, doi:10.1145/361598.361623 |
| design 9 可用性，无障碍 | [NN/g 10 Usability Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), [WCAG 2.2](https://www.w3.org/TR/WCAG22/) |
| coding 3 一次改动只有一个目的 | [Google eng-practices: Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html) |
| coding 4 确认包是否存在 | Spracklen 2025 (arXiv:2406.10279)：推荐不存在的包的比例，商用模型 5.2% 以上，开源模型 21.7% |
| coding 6 禁止篡改测试 | Zhong 2025, ImpossibleBench (arXiv:2510.20270) |
| coding 7 假设-验证式调试 | [Google SRE: Effective Troubleshooting](https://sre.google/sre-book/effective-troubleshooting/) |
| research 2、3 从宽泛入手，一手来源优先 | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| research 4 审视来源 | [Caulfield 2019, SIFT](https://hapgood.us/2019/06/19/sift-the-four-moves/) |
| research 9 确认撤稿与更正 | [Crossref 与 Retraction Watch](https://www.crossref.org/blog/news-crossref-and-retraction-watch/) |
| research 10 检索记录 | PRISMA 2020 (doi:10.1136/bmj.n71), PRISMA-S (doi:10.1186/s13643-020-01542-z) |

没有来源、作为通用惯例加入的：core A.8、E.2、E.5、E.6，plan 3、5、7、10，design 6、7、8，coding 1、10、12，research 1、5、6、11、13，present 1\~3、5\~7、9。
从作者其他标准中移入的：plan 4、11，design 10，coding 5、8、9，research 7、8、12，present 4、8。
0.2.4 中应作者要求、在用本技能裁决自身规则之后新增的：core A.10（禁止称赞和没有依据的强调词）、E.2 的三种裁决标记（与 FEVER 的 Supported、Refuted、NotEnoughInfo 一样为三值。Thorne 2018, arXiv:1803.05355）及其在宿主报告中的颜色、`fixed:`、`Decision needed:`。core A.11（宿主和后续轮次会读的回答用简洁的语气，宿主给用户的报告除外）是应作者要求，参考 caveman 项目（github.com/JuliusBrussee/caveman，Apache-2.0，措辞由 AiTF 自行撰写）和 CAVEWOMAN 研究（Adeyemi 等 2026，arXiv:2606.24083）新增的。该研究中，缩短回答使多数模型的成本下降，缩短提示词则使成本上升、准确率下降。因此 AiTF 不缩短规则和提示词。

## 安装与首次设置

需要：bash（macOS、Linux；Windows 上用 WSL 或 Git Bash），以及至少两个要使用的 AI 的官方 CLI（`claude`、`codex`、`agy`）。

### 1. 安装

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh` 会为本机上找到的每个 CLI 安装技能，并显示连接状态和角色表。它不会删除任何东西，再次运行即可更新。

| 在哪里使用 | 作为技能（`install.sh` 所做的） | 作为插件 |
|---|---|---|
| Claude Code（终端、桌面应用的 Code 标签页） | 复制到 `~/.claude/skills/aitf`、`~/.claude/commands/`。可用 `/deep_research` 这样的短命令执行 | 在终端中执行 `claude plugin install aitf --marketplace arer90/AiTF`。命令名为 `/aitf:deep_research` 形式 |
| Codex CLI | 复制到 `~/.codex/skills/aitf` | `codex plugin marketplace add arer90/AiTF`，然后 `codex plugin add aitf@aitf` |
| Antigravity CLI（`agy`） | 只能以插件形式安装 | `agy plugin install <下载的目录>` |

- 同一个宿主上只安装技能或插件中的一种。两者都装时同一技能会出现两次。`install.sh` 发现 Codex 中已有 aitf 插件时，不会再复制技能；以前复制的那份会保留到你自己删除为止。
- ChatGPT 桌面应用中的 Codex 使用同一个 `~/.codex`，因此应该可以工作，但未经测试。
- 无法在 ChatGPT、Claude、Gemini 的**聊天应用（网页、移动端）** 中使用。本技能使用本机的 CLI 及其登录，而聊天应用无法在本机上执行命令。
- 如果宿主在沙箱中执行命令，需要批准 `aitf.sh run` 在沙箱外执行，因为对等方需要使用网络和各自的登录信息。

### 2. 首次设置

首次使用 `/deep_research` 或 `/deep_judge` 时会先进行设置。如需单独执行，用 `/deep_setup`（在 Codex、Antigravity 中用 `aitf setup`）。

1. **连接**：以表格显示 CLI 安装和登录状态（`aitf.sh detect`）。未登录的，请自己执行表中给出的命令（`claude auth login`、`codex login`、`agy login`）。AI 不会代为输入密码或验证码。
2. **角色与模型**：逐个询问组长、编码、调研、汇报分别使用哪个 AI 的哪个模型和 effort，并保存（`aitf.sh set`）。也可以新增角色。
3. **连接测试**：对每项设置发送一次简短调用并确认响应（`aitf.sh ping`）。失败时显示原因。

设置保存在 `~/.config/aitf/roles.conf` 这一个位置，三个宿主读取同一个文件。所以只需设置一次。

## 脚本

```text
aitf.sh detect                        CLI 安装和登录状态
aitf.sh roles [目录]                   角色分配表
aitf.sh set <角色> <提供方> [模型] [effort]   在我的设置中修改角色（所有项目）
aitf.sh set rules.<角色> <主题> ...     修改该角色接收的规则主题
aitf.sh ping [角色 ...]                连接测试：每项设置一次简短调用
aitf.sh ping --quiz [角色 ...]         每项设置发送 10 道有固定答案的题，用代码评分
aitf.sh rules <角色> [目录]             该角色接收的规则
aitf.sh ask <角色> <问题文件> <答案文件>  调用一次
aitf.sh run <目录>                     同时调用目录中的 <角色>.prompt.md
aitf.sh pack <目录> [标题]              将答案匿名化为 A、B、C 并打包
aitf.sh fig <运行目录>                 根据记录把运行过程画成 Mermaid 图
aitf.sh figbrief                      运行最后一份文档的图指令：期刊图或 Mermaid
aitf.sh render <文档>             把文档中的 aitf-fig 代码块画成 PDF、SVG 和 PNG
```

`run` 为每个角色输出一行：`ok` 或 `FAILED`、提供方、模型和 effort，以及发送和接收的字节数。失败时显示 CLI 日志中最后一条含有 error、limit、denied 或 timed out 的行（没有则显示最后一行）以及日志路径。

`ping --quiz` 是对一项设置的底线测试：在每次调用各自的空文件夹中、不带规则、关闭搜索，用一次调用发送 10 道有固定答案的题。代码把回答的每一行作为整体评分（正确、错误、缺失，或格式错误：值正确但带引号、加粗、大小写不同或不按题目顺序），并与系统、CLI 版本、设置和超时时间一起显示计数。只有 10 题全对且没有其他行时才是 `ok`。计数只对那台电脑和那项设置成立，不做排名。其他命令都不读取测验文件，付费设置会被跳过。

新模型或 CLI 新版本发布后，先检查再使用：底线测试用 `aitf.sh ping --quiz <角色>`，为旧模型写的规则文字用 Claude Code 的 `/doctor prompt-audit ~/.claude/skills/aitf`，每改一条规则就运行一次裁决模式，因为测验不检验规则。

| 环境变量 | 含义 |
|---|---|
| `AITF_TIMEOUT` | 每次调用的超时时间（秒）。默认 1200 |
| `AITF_SEARCH=0` | 关闭网页功能：Codex 的网页搜索和 Claude 对等方的网页工具。Antigravity 的网页搜索保持开启。默认开启 |
| `AITF_WRITE="coder"` | 让该角色直接修改项目目录中的文件。仅支持 Codex，默认只读 |
| `AITF_READ=all` | 让 Codex 对等方也能读取项目目录之外的文件，并运行安装在系统目录之外的工具（Codex 旧的只读沙箱）。默认仅限项目目录和系统目录 |
| `AITF_SECRETS=allow` | 即使问题中含有密钥形式的字符串也发送。默认不发送这样的问题，该角色记为失败 |

| 提供方 | 接入方式 | 调用 |
|---|---|---|
| `claude` | 登录 | `claude -p`，仅读取和网页工具 |
| `codex` | 登录（ChatGPT） | `codex exec`，使用只读的权限配置文件，不加载你的 `config.toml`、插件和应用 |
| `agy` | 登录（Google） | `agy --print --sandbox`，拒绝写入文件和执行命令 |
| `ollama` | 本地。带 `cloud` 标签的模型在 ollama.com 上运行，付费 | `ollama run <模型>`，不含换行控制码；Ollama 0.9.0 及以上也不含思考（thinking）文字 |
| `gdr` | 付费 API | Gemini Deep Research（`gemini-api`） |

`aitf.sh` 调用的对等方在你的电脑上能做的事：

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| 读取文件 | 仅限项目目录内 | 仅限项目目录和工具所需的系统目录。在写入模式（`AITF_WRITE`）或设置 `AITF_READ=all` 时也能读取其外（如主目录） | 仅限项目目录内。试图读取其他位置时，该次调用会在没有答案的情况下结束 |
| 写入文件 | 不能 | 不能。写入模式（`AITF_WRITE`）下可写入项目目录和临时目录 | 不能 |
| 执行命令 | 不能 | 能。在 Codex 的沙箱内：不能写入文件，不能联网。只能运行系统目录中的工具和 Codex 自带的工具；其他工具（如 Homebrew 安装的）只有在写入模式或 `AITF_READ=all` 下才能运行 | 不能 |
| 网页 | 搜索和打开网页 | 搜索 | 仅搜索，不能打开网页 |
| 你的 MCP 服务器 | 不加载 | 不加载 | 未确认 |

这些限制通过各 CLI 自身的权限功能设置，并已在测试一节所列的版本上确认。如果你自己的 CLI 设置允许更大的范围（例如 Claude Code 设置中的读取许可规则），对等方也可能相应地做更多的事。Codex 对等方不读取 `~/.codex/config.toml`，因此未指定模型的 `codex` 角色会使用 Codex 的默认模型。 Codex 对等方的读取限制使用 Codex 的[权限配置文件](https://learn.chatgpt.com/docs/permissions)（Codex 标为测试版的功能），此时对等方内的 git 不使用你的全局 git 配置。如果在你的系统上 Codex 对等方无法启动或无法执行命令，请设置 `AITF_READ=all`。

项目设置：`claude` 对等方只读取你的用户设置（`--setting-sources user`），因此项目的 `.claude` 设置（钩子、`env`）、`CLAUDE.md` 和 `.claude/rules`，以及技能、命令和子代理都不会作用于它。对等方需要的项目说明，请用 `@include` 放进提示中。`codex` 对等方即使在你于 Codex 中信任过的项目里，也不加载该项目的 `.codex` 设置，也不启动其 MCP 服务器。在 Antigravity 中信任某个文件夹后，Antigravity 会加载该工作区的钩子（`.agents/hooks.json`）；`agy` 对等方是否运行这些钩子尚未确认。

## 测试

```bash
bash tests/test.sh
```

用模拟的 CLI 检查 `aitf.sh` 和 `install.sh`（375 项，不调用 AI；其中需要 matplotlib 的 41 项只在 Python 3 装有 matplotlib 时运行，GitHub Actions 工作流不安装 matplotlib）。还会检查发布文件中是否含有电子邮件地址、主目录路径、UUID、API 密钥形式的字符串。GitHub Actions 会在每次 push 和 PR 时，在 macOS、Linux、Windows（Git Bash）上运行此测试，并在 Linux 上运行 shellcheck。

用真实 CLI 确认的内容（2026-12-11，macOS 27.2.1，bash 3.2.57，Claude Code 2.1.341，Codex CLI 0.175.0，Antigravity CLI 1.5.28，从 0.2.2 那一行起为 1.5.29）：

| 测试 | 结果 |
|---|---|
| `/deep_judge`，Claude Opus 会话为组长 | 意见 → 匿名评估 → 裁决，138 秒。计算题的裁决（阳性预测值 26.9%）与验算一致 |
| `/deep_judge`，将组长作为对等方调用（会话为 Sonnet） | Opus 调用 3 次（意见、评估、裁决），195 秒 |
| `/deep_research`，跳过交叉评估（`quick`） | 调研 → 裁决 → 报告，216 秒 |
| `/deep_research`，包含交叉评估 | 493 秒。中途 Codex 因用量限制失败，宿主将该角色转交给 Claude 对等方并报告了这一情况 |
| Codex 作为宿主 | 仅第 1 轮：Claude、Gemini 对等方作出响应 |
| Antigravity 作为宿主 | 仅第 1 轮：Claude、Codex 对等方作出响应 |
| 写入模式（`AITF_WRITE=coder`） | 在临时 git 仓库中，Codex 修复了一行 bug，测试通过 |
| `install.sh`、`detect`、`ping` | 安装到三个 CLI，显示登录状态，显示失败调用的原因（Codex 用量限制） |
| `/deep_setup`、`/model_change` | 在新的 Claude Code 会话中按连接表 → 角色询问 → 保存 → 连接测试的顺序进行。`/model_change` 只保存指定的角色。在 Antigravity 中 `aitf setup` 显示连接表和角色表（未测试保存） |
| 插件安装 | Claude Code 和 Codex：从本 GitHub 仓库安装，确认技能文件与仓库一致后卸载。Antigravity：用 `agy plugin install` 安装 |
| 对等方可访问的范围（0.2.2） | 在放有标记文件的测试目录中：Claude 对等方读取了目录内的文件，读取目录外的文件（临时目录中的路径、主目录下的路径、符号链接、文件查找）被拒绝，并打开了网页。Antigravity 对等方读取了目录内的文件，试图读取目录外（相同的路径和链接）的调用在没有答案的情况下结束，创建文件的 4 次尝试（文件工具和 shell，目录内和目录外）以及 shell 命令被拒绝，网页搜索正常。Codex 对等方读取了目录内的文件和目录外的文件（临时目录、主目录），创建文件的尝试（目录内和目录外）以及从 shell 发出的网络请求被拒绝，网页搜索正常，没有列出任何 MCP 工具（仅使用 `--ignore-user-config` 时，仍留有插件和应用的 MCP 工具）。写入模式也已再次确认 |
| Codex 对等方可读取的范围（0.2.3） | 在主目录下的测试项目中：Codex 对等方读取了项目内的文件并运行了 `git log`；项目外的文件、指向该文件的符号链接、主目录的列表、临时目录中的文件、项目外的图片（图片查看工具）均被拒绝；创建文件（shell 和补丁工具）以及从 shell 发出的网络请求也被拒绝；网络搜索可用。用 Homebrew 安装的工具在同样的限制下无法运行（不调用 AI，在 Codex 的沙箱中确认）。在写入模式下，Codex 修改了文件，也读取了项目外的文件 |
| 用默认角色完整运行 `/deep_judge`（0.2.3） | 对一个简短 Python 函数的论断进行裁决，Claude Opus 作为对等方担任组长：3 个 AI，7 次调用全部有回答，229 秒（意见 → 匿名评估 → 裁决）。裁决中的各项论断由宿主在 Python 3.9 和 3.14 中实际运行后全部成立，评分表与重新计算一致。在 0.2.3 的限制下，Codex 对等方读取了文件、运行了 Python 并进行了网页搜索 |
| 标签、路径和 coder 的 effort（0.2.4） | 用 `aitf.sh pack` 重新打包上述运行的记录：之前两轮传递的文件中项目的绝对路径分别出现 18 次和 15 次，同一个 AI 在两轮中的标签不同；之后为 0 次，两轮标签相同。Codex `coder` 角色的 `ping`：Codex 的记录中 effort 为 `high`（上述运行的 2 次 Codex 调用没有 effort） |
| 标记与语言（0.2.4） | 把同样的三条主张（一条正确、一条错误、一条无法核实）分别用英语、韩语、日语、中文写出，各发送给 Claude Sonnet、Codex（effort low）和 Antigravity。只带 core 规则，关闭网页搜索：12 次调用全部有回答，每种语言 20\~22 秒。12 个回答中，三种标记都是英文并带色点，顺序为 AFFIRM、REJECT、HOLD；AFFIRM 和 REJECT 带 `[INFERRED]`，HOLD 带理由，回答使用请求的语言。9 个非英文回答都有图例行，其用词因 AI 而异。发送 98,913 B，接收 5,343 B。这是用旧标记（带色点的 `[+ AFFIRM]`、`[- REJECT]`、`[? HOLD]`）测得的，未用 APPROVE、REJECT、HOLD 三个词重新测量 |
| 图（0.2.4） | 把上面的三条主张写成一个韩语请求，加上 `fig` 所添加的 `FIGURES` 行，发送给 Claude Opus、Codex（effort low）和 Antigravity，关闭网页搜索：3 次调用全部有回答，用时 10 秒、12 秒、44 秒。每个回答都有 1 张 Mermaid 图，图下有一行说明，所有标签都在双引号内，图中的三种标记都带色点。这 3 张图，以及 `aitf.sh fig` 根据该次运行的记录生成的 `process.md`，都由 Mermaid 渲染器（mermaid.ink）成功绘制（HTTP 200；故意写坏的图返回 400）。发送 32,883 B，接收 3,547 B。与上一行一样，用旧标记测得 |
| 期刊图（0.2.4） | 在 macOS、Python 3.14.4、matplotlib 3.10.8 上，`render` 把测试图（一个宽 120 mm 的分图；三个分图、含全部 9 种小图形、宽 183 mm）画成嵌入字体且没有栅格图像的 PDF、文字 5\~8 pt 的 SVG 和 PNG；对超出 `width` 的图拒绝绘制，并给出所需宽度。隐藏 matplotlib 时，`detect` 和 `figbrief` 给出 Mermaid 形式，`render` 说明要安装什么，测试在跳过需要 matplotlib 的 41 项检查后通过。2026-12-12 把一个虚构的韩语请求连同 `figbrief` 的输出发送给 Codex（effort low），关闭网页搜索：1 次调用，有回答，14 秒，发送 11,688 B，接收 1,423 B。其 `aitf-fig` 代码块第一次就画成（89 x 65 mm，没有 `check` 行），五个步骤各一张卡片，各带数字和单位。粗体卡片标题中的韩文按常规字重绘制：matplotlib 只找到 Apple SD Gothic Neo 的常规字重 |
| 图标（0.2.4） | 300 个图标都画在各自的视图框内（测试），在汇总全部图标的一张图上，带孔的图标也与原图标集一致（目视）。没有的名称生成了带相近名称的 `check` 行。2026-12-12 把同一个虚构请求连同新的指令再次发送给 Codex（effort low，关闭网页搜索）：1 次调用，有回答，16 秒，发送 11,892 B（多 204 B），接收 1,486 B。其代码块把五个步骤用 `badge=1` 到 `badge=5` 排成一行并使用 `width 183`，第一次就画成（183 x 21 mm，没有 `check` 行），但没有使用图标。在指令中把图标改为单独一行后的第二次调用（同一请求，16 秒，发送 11,958 B，接收 1,524 B）给五个步骤卡片各加了一个图标（microphone、filter、waveform、folder、document），所有名称都能找到，代码块第一次就画成（183 x 33 mm，没有 `check` 行）。把该行改为要求使用取自步骤本身的英文普通名词、并在示例中加入 `icon=intent` 和 `icon=reply` 之后的第三次调用（同一请求，17 秒，发送 12,218 B，接收 1,512 B）在意图分类和回答生成步骤上用这两个名称代替了 folder 和 document，但第 3 步用了图标集中没有的 `encoder`，结果是 4 个图标和 1 行 `check`（183 x 33 mm）。两个示例指向测试请求中的步骤，因此这次调用不能说明该行在其他主题上的效果 |
| 项目设置与 `ollama` 输出（0.2.4） | 2026-12-12。在 `.claude/settings.json` 中放了两个写标记文件的钩子的测试项目里，`claude` 角色的 `ping`（Claude Haiku，发送 31 B，接收 3 B）在此改动前运行了两个钩子，改动后一个也没有运行。像 Codex 对等方一样加上 `--ignore-user-config` 运行 `codex exec`（未调用 AI：模型提供方指向一个未使用的本地端口），即使把项目标为已信任，也没有加载该项目的 `.codex/config.toml`，也没有启动其 MCP 服务器；不加 `--ignore-user-config` 时两者都发生了。向本地 `deepseek-r1:1.5b`（Ollama 0.21.0）发送同一个 7,890 B 的提示，改动前得到 60 行，含思考（thinking）文字和 10 行光标控制码；改动后得到两者都没有的 18 行（442 B，6 秒，答案正确） |
| 测验与关闭 Codex 搜索（0.2.4） | 2026-12-12，macOS arm64。`ping --quiz` 中 codex gpt-6.2-astra（Codex 0.175.0）和 claude opus（Claude Code 2.1.341）均为 `correct 10`，agy 因配额错误停止。Codex 文档说明，没有 `--search` 时 Codex 仍使用缓存的网页搜索，因此 `AITF_SEARCH=0` 现在还会发送 `web_search="disabled"`：Codex 0.175.0 接受该设置（上面的测验调用就是用它运行的），而此时该工具被移除这一点依据的是文档。 |

表中前 7 行是在 0.2.0 早期构建上运行的，之后没有再次运行。此后的改动通过离线测试和表中其后的各行确认。在 0.2.1 中只重新运行了其中的 `install.sh`、`detect`、`ping`，在 0.2.2 中只重新运行了 `ping` 和 0.2.2 那一行，在 0.2.3 中只重新运行了 Codex `coder` 角色的 `ping`、0.2.3 那一行和完整运行 `/deep_judge` 的那一行，在 0.2.4 中只重新运行了 Codex `coder` 角色的 `ping` 和 0.2.4 的各行。

未能确认的：`gdr` 和带 `cloud` 标签的 `ollama` 模型的真实调用，未登录状态下 `detect` 的显示（两者都只用模拟的 CLI 检查过），ChatGPT 桌面应用，在 Linux 和 Windows 上的真实 AI 调用，用韩语以外的语言进行的完整运行（上面的语言检查是每个 AI、每种语言各调用一次），在 Antigravity 中设置了 MCP 服务器时 Antigravity 对等方能否使用它（测试用的电脑上没有设置服务器），在其他 CLI 版本上上述限制是否相同，Codex 对等方的读取限制在 Linux 和 Windows 上是否有效（只在 macOS 上确认过）。带 `fig` 的各模式完整运行（上面的检查是每个 AI 调用一次），以及图在各宿主的聊天窗口中如何显示，也未能确认。期刊图方面，Linux 和 Windows 上的字体（没有 Arial、Helvetica、Liberation Sans 或 Arimo 时用 DejaVu Sans 绘制）、Claude 和 Gemini 对等方是否遵循 `aitf-fig` 格式，以及收到 `FAILED` 行后的修正调用，也未能确认。

## 限制与注意事项

- ChatGPT 应用和 Gemini 应用的 Deep research 功能无法通过 CLI 调用。可以用 `+file <路径>` 传入从应用获得的报告，或使用付费 API（`gdr`）。
- 不采用通过浏览器自动化操作聊天网页来获取结果的方式。只调用官方 CLI。
- 对等方读取的内容和你的问题会发送给该对等方的服务，问题和答案会原样保存在 `.aitf/` 中。`aitf.sh` 不会发送含有密钥形式字符串（API 密钥、私钥）的问题，但无法识别其他机密或个人信息。不要在含有敏感资料的目录中使用，也不要在问题中放入个人信息或机密值。各对等方可访问的范围见脚本一节的表格。
- Antigravity 对等方可以搜索网页，但不能打开网页：打开网页原先要用 shell 命令，而命令执行已被拒绝。需要阅读原文的工作请交给 Claude 角色。
- 请在各服务的条款和用量限制范围内使用登录调用。每次调用都会消耗各订阅的用量。
- 每次调用前会附加约 9,100\~10,700 字节的规则（默认角色）。用 Claude Haiku 对每个版本各调用一次测得：组长收到的规则，英文版比韩文版少 1,177 个输入 token，加入标记和 A.10 之后仍少 759 个。未用其他厂商的分词器测量。Codex 每次调用使用了 4,292\~33,666 个 token（上述测试的实测值，当时为韩文规则；关闭网页搜索后会减少），在语言检查中每次调用记录为 2,633\~18,095 个 token（关闭网页搜索，effort low）。
- 使用多个 AI 会消耗大量 token。Anthropic 表示其多智能体系统使用的 token 约为聊天的 15 倍。简单问题请不要使用。
- `gdr` 的费用按 Google 文档估算约为每个任务 $1-3（ https://ai.google.dev/gemini-api/docs/deep-research ）。
- 带 `cloud` 标签的 `ollama` 模型（例如 `deepseek-v4-pro:cloud`）不在你的电脑上运行：提示会发送到 ollama.com，用量计入你的 ollama.com 账户。`roles` 把它列在 `paid:` 下，`ping` 不调用它，主机在使用它的运行之前会先询问。
- 规则文件用英语编写（0.2.3 及之前为韩语）。规则要求用请求者的语言作答，并让标记保持英文。用四种语言各调用一次的检查见测试表。要使用其他语言的规则，请把同名文件放到 `~/.config/aitf/rules/`。
- 登录确认依据各 CLI 状态命令（`claude auth status`、`codex login status`、`agy models`）是否成功。实际连接请用 `ping` 确认。
- 在 macOS 上开发并测试了真实 AI 调用。Linux 和 Windows（Git Bash）只通过自动测试（模拟的 CLI）确认。在 Git Bash 中，AI 以 Windows 形式（`C:\...`）写出的项目路径不会被替换为 `./`。
- Health Icons 的线条比 Material Symbols 细，因此同时使用两者的图会出现两种线宽。

## 许可证

MIT。请参阅 [LICENSE](LICENSE)。[skills/aitf/fig/icons.json](skills/aitf/fig/icons.json) 中的图标各自保留其许可证：Google 的 Material Symbols 采用 Apache License 2.0（[LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt)），Resolve to Save Lives 的 Health Icons 采用 CC0 1.0（[LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt)）。AiTF 将它们转换为路径数据。

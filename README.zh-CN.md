# AiTF

[English](README.md) | [한국어](README.ko.md) | [日本語](README.ja.md) | **简体中文**

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

**Hyper Research (Hyper) — 多 AI 深度研究**

AiTF（AI Task Force）是一个技能兼插件。它把一个请求按角色同时交给多个 AI。各 AI 先在看不到彼此回答的情况下作答，再匿名互相评估回答，最后由组长 AI 作出裁决。
可以从 Claude Code、Codex（ChatGPT）、Antigravity（Gemini）任意一方启动。它用你自己的**登录**（订阅）调用各厂商的官方 CLI。本地模型和付费 API 是可选项。

## 功能

| 命令（Claude Code） | 作用 |
|---|---|
| `/hyper_research <topic>` / `/hyper` | 多 AI 深度研究 · 独立调查 → 匿名互评 → 裁决 → 报告 |
| `/aitf judge <对象>` | 与手头的 AI 讨论并裁决：各自发表意见 → 互相评估、反驳 → 组长裁决。对象可以是问题、主张、计划、设计、代码、文档 |
| `/aitf task <任务>` | 分角色构建：计划 → 实现、调研 → 审查 → 总结 |
| `/aitf change` | 配置连接和默认值 |
| `/aitf init` | 保存或继续项目目标和完成标准 |
| `/aitf model` | 列出角色或更改项目模型 |
| `/aitf frontier on` · `off` · `status` | 切换或查看决策指引，默认关闭 |

Hyper 协调调查与核查。要使用各平台的原生研究功能，请明确指定服务。AiTF 生成各网站的提示词，等待用户手动运行并保存报告。单独请求 Deep Research 不会启动 Hyper。

> aitf hyper 比较离线文献管理工具。仅使用 ChatGPT Deep Research、Gemini Deep Research 和 Claude Research 网页角色收集资料，禁用付费 API。

- **角色**：leader、coder、researcher、presenter，还可以添加任意角色。每个角色都可以指定 AI、模型和 effort。
- **独立回答与匿名评估**：第一轮中，任何 AI 都看不到其他 AI 的回答。之后回答以 A、B、C 匿名互评，任何 AI 都不会收到自己的回答。
- **依据证据裁决**：规则要求组长通过核对原始来源来解决争议点，而不是按多数表决。
- **记录**：每次运行的所有提示词和回答都保存在 `.aitf/` 中。如果该文件夹没有 `.gitignore`，`aitf.sh` 会写一个，把它们排除在 git 之外。
- **受限的对等方**：对等方默认只读，每次调用都有时间限制。Claude 和 Codex 对等方可以关闭网页搜索，含有密钥形式字符串的提示词不会发送。
- **用量上限**：报告用量上限或速率限制的对等方显示为 `LIMIT`。你可以选择用已收到的回答继续、把它的角色交给另一个 AI，或者等待。
- **按需配图**：在请求中加入 `fig`，会要求撰写最后一份文档的 AI 画最多 2 张图：期刊图（PDF、SVG、PNG）或 Mermaid 图。

## 快速开始

需要：bash（macOS、Linux；Windows 上用 WSL 或 Git Bash），以及至少两个要使用的 AI 的官方 CLI（`claude`、`codex`、`agy`）。

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

先用 `aitf model` 查看角色，再用 `aitf change` 配置连接。

`aitf <mode> <request>` — `hyper` / `hyper_research` / `research` · `judge` · `task` · `change` · `init` · `model` · `frontier`

| 宿主 | 调用方式 |
|---|---|
| Claude Code | `/aitf <模式> <请求>`，或上面的命令 |
| Codex CLI 和 IDE 扩展 | `$aitf <模式> <请求>`，或在 `/skills` 中选择 `aitf` |
| ChatGPT 桌面应用中的 Codex | 输入 `@` 并选择 `aitf` |
| Antigravity | `/aitf <模式> <请求>` |

也可以用文字指明技能名称来调用：`用 aitf 技能执行 judge: <对象>`、`aitf change`、`aitf change leader=claude:sonnet`。表中的调用只有 Claude Code 的实际运行过。Codex 和 Antigravity 的调用依据各自的文档（[Codex](https://developers.openai.com/codex/skills)、[Antigravity](https://antigravity.google/docs/skills)），测试中这两个宿主都是用文字指明技能名称来调用的。

## 项目设置

请在项目根目录运行，将 SH 设为脚本的绝对路径。目标仅首次写入，不带参数时读取。只发送已获准共享的内容。

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
bash "$SH" init "Compare offline citation managers. Require PDF export."
bash "$SH" init
bash "$SH" model
bash "$SH" frontier status
AITF_FRONTIER=on bash "$SH" rules leader
```

`bash "$SH" model reviewer codex -` 使用已有账户设置项目角色。Frontier 核查受益者与先例的失败条件，保留异议并提出可逆试验。

仅本次请求 · `aitf judge frontier=on 评估此计划`

## 详细说明

### 角色

| 角色 | 默认 AI | 作用 | 接收的规则 |
|---|---|---|---|
| `leader` 组长 | Claude Opus（`claude opus`） | 计划、独立审查、最终裁决 | core + plan + design |
| `coder` 编码 | Codex（`codex gpt-6.2-astra high`） | 实现、计算、复现 | core + coding + design（实验时加 experiment） |
| `researcher` 调研 | Gemini（`agy gemini-4-neon-high`） | 资料调研 | core + research |
| `presenter` 汇报 | Codex（`codex gpt-6.2-astra medium`） | 根据裁决书撰写报告 | core + present |

如果某个角色的默认 AI 未安装，则由列表中的下一个 AI 担任：只有 Codex（ChatGPT）时所有角色都是 Codex，只有 Antigravity（Gemini）时所有角色都是 Gemini，缺少 Codex 或 Antigravity 时由 Claude 代替。只有一个 AI 时，交叉评估就成了同一个 AI 之间的检查。只用本地模型时，用 `aitf change` 把所有角色改为 `ollama` 模型。本地模型不能联网搜索，因此其结论只基于模型自身的知识和你提供的文件。

当前正在使用的 AI 就是**宿主**。宿主只亲自承担提供方和模型都与自己相同的角色，其余角色通过 `aitf.sh` 调用。
如果组长不是宿主，宿主只负责推进流程，裁决通过调用组长获得。

例如：Claude Code 会话如果是 Opus，该会话就是组长。如果是其他模型，组长就是一次 `claude -p --model opus` 调用。
要让会话本身担任组长，可以用 `/model opus` 切换，或者设置 `leader = claude` 使其不限模型。只有会话本身是组长时，组长才能使用该会话的连接器（PubMed 等）。

#### 修改角色

- **仅本次**：直接用文字说明（`编码交给 claude sonnet`）或通过参数指定：`/aitf judge <对象> coder=claude:sonnet:high -agy`
- **持续生效**：可以像 `/aitf change coder=codex:gpt-6.2-astra:high` 这样直接修改，或用 `/aitf change` 从头重新选择，或在终端中修改（`aitf.sh set coder codex gpt-6.2-astra high`），或只在文件中写入要改的行：`~/.config/aitf/roles.conf`（所有项目）、`./.aitf/roles.conf`（本项目）。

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

`/aitf change` 修改的是**承担角色的 AI**（包括作出裁决的组长）。当前对话中宿主本身的模型，请在该应用的模型选择菜单中修改。

### 执行流程

| 步骤 | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | 组长固定问题、范围、基准日期，并拆分为子问题 | 确定 3\~5 条裁决标准 |
| 2 | 调研、计算、组长的独立审查同时进行，彼此不可见 | 各 AI 在彼此不可见的情况下发表意见 |
| 3 | 将答案匿名化为 A、B、C 后互相评估（`quick` 时跳过） | 互相评估匿名化的意见，并保持或改变立场 |
| 4 | 组长裁决 `verdict.md`：争议点通过核对原文解决 | 组长裁决 `verdict.md`：保留少数意见 |
| 5 | 汇报者报告 `report.md`，由组长与裁决书对照 | |

结果保存在运行目录的 `.aitf/<日期-时间>-<主题>/` 中。发送的问题（`*.sent.md`）、收到的答案（`*.answer.md`）、谁对应哪个标签（`pack/labels.tsv`）都可以查看。在同一次运行中，即使换了轮次，同一个 AI 的标签也不变。答案中如果有项目目录的绝对路径，被调用 AI 的答案文件和传给其他 AI 的文件中都会改为 `./`。
这些记录原样包含问题和答案，因此 `aitf.sh` 会创建 `.aitf/.gitignore`，避免它们被提交到 git（已存在则保持不变）。项目设置 `.aitf/roles.conf` 和 `.aitf/rules/*.md` 可以提交。

这一设计所依据的研究见 [REFERENCE](REFERENCE.zh-CN.md)。

### 图

图默认关闭。在请求中加上 `fig` 一词，只在该次运行中开启。例如：`/aitf judge fig <对象>`。

- **结果中的图**：运行的最后一份文档（裁决模式的裁决书、调研模式的报告、任务模式的总结）中会有最多 2 张图，每张图配一行说明。图只展示正文中写明的内容。这是给撰写文档的 AI 的指令，因此模型可能不画图，或写出无法绘制的图。这台电脑得到两种图中的哪一种，显示在 `aitf.sh detect` 的最后一行：
  - **期刊图**：Python 3 装有 matplotlib 时（`python3 -m pip install matplotlib`；其他 Python 用 `AITF_PYTHON` 指定）。AI 写一个不含坐标、尺寸和样式的简短 `aitf-fig` 代码块（示例见下）。`aitf.sh render <文档>` 在这台电脑上把它画到文档旁的 `figures/` 中：文字保持为文字的矢量 PDF 和 SVG，以及 300 dpi 的 PNG。
    - 尺寸遵循 [Nature 的图稿指南](https://www.nature.com/nature/for-authors/final-submission)：单栏 89 mm 或整页宽 183 mm，Arial 或 Helvetica，文字 5\~7 pt（公式中的上下标更小），分图字母 8 pt 粗体。
    - 文字不会缩小，放不下的图会失败，并给出所需的宽度。
    - `render` 还会报告正文中没有的数字、穿过部件的箭头和任何字体都没有的字符，由作者把代码块修改一次。
    - 卡片和方框可以显示 Material Symbols 和 Health Icons 的 300 个图标之一，用英文普通名词指定（`icon=microphone`），从 [fig/icons.json](skills/aitf/fig/icons.json) 以矢量路径绘制。没有的名称由 `render` 报告，有相近的名称时一并给出。
    - 表情符号无法绘制，因此裁决标记写成词，放在绿色、红色或橙色的部件上。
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

### 基本规则

`aitf.sh` 会在每次调用前附加规则。`core` 始终附加，其余按角色附加。

| 文件（`skills/aitf/rules/`） | 内容 |
|---|---|
| `core.md` | A 回答原则，B-0 推理与工程 4 原则，B 工作流，E 评估与裁决（含裁决标记），S 安全 |
| `plan.md` | 目标、非目标、完成条件，事前验尸，可逆的决策，匹配规模 |
| `design.md` | 简短设计文档，备选方案比较，ADR，边界优先，面向失败的设计，UI 与研究设计 |
| `coding.md` | 先读后写，检查优先，小改动，确认包是否存在，禁止篡改测试，假设-验证式调试 |
| `experiment.md` | 固定运行条件，先检查泄漏，公平比较与消融实验，不挑选有利的 seed，在看结果前固定容差，找出最先出现分歧的环节，复现判定 |
| `app-chatgpt.md`、`app-gemini.md`、`app-claude.md` | 供 `web` 角色使用的应用专用语句（可选）。在你自己加入该主题之前不会发送，因此所有应用收到相同的问题 |
| `research.md` | 固定问题，一手来源，交叉核实，反面证据，统计报告，检索记录 |
| `present.md` | 禁止裁决书之外的内容，结论先行，保留标签和来源 |

如需修改，把同名文件放到 `~/.config/aitf/rules/`（用户）或 `./.aitf/rules/`（项目）。各角色的主题由 `roles.conf` 中的 `rules.<角色>` 行指定。

补充规则的来源见 [REFERENCE](REFERENCE.zh-CN.md)。

规则是通过提示词传达的指令，模型可能违反。必须无例外遵守的事项，请用各工具的权限设置或钩子来强制执行（遵循 [Claude Code 文档](https://code.claude.com/docs/en/best-practices)中的区分）。

#### 回答中使用的标记

对主张的裁决是同意 / 否定 / 待定，用回答的语言书写，并附上置信区间及其依据（core A.13：高 80–95%、中 50–80%、低 低于 50%）。证据标签保持英文，非英文的回答附一行该语言的图例。在裁决书、报告和宿主的回答中，每个 AI 的名字旁边都有一个颜色标记（claude 🟠、codex 🟢、agy 🔵、ollama ⚪、gdr 🟣；web 角色或同一提供方的第二个模型使用 🟡 🔴 🟤 ⚫ 🟦 🟩 🟧 中尚未使用的一个），AI 评价（立场、评分）放在单独的标题下。颜色标记不会出现在提示词和 pack 中，因此评价保持匿名。`core.md` 还规定不使用称赞、奉承，以及回答中的证据不支持的强调词（A.10）。

| 标记 | 한국어 | 日本語 | 简体中文 | 含义 |
|---|---|---|---|---|
| agree | 동의 | 同意 | 同意 | 证据支持该主张 |
| disagree | 부정 | 否定 | 否定 | 证据与该主张相矛盾 |
| hold | 보류 | 保留 | 待定 | 不作裁决，并写明理由：`no evidence`（没有证据）、`cannot check`（无法核实）、`disputed`（存在争议） |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | 直接核实：运行了代码，或阅读了原始出处、数据 |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | 由逻辑推导得出 |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | 未经验证的假设，并附验证方法。仅凭它不能标为同意或否定 |
| `fixed:` | 수정함 | 修正済み | 已修正 | 不是裁决：作者对自己草稿的更正 |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | 不是裁决：需要用户决定的事项，放在回答最前面 |

同意和否定要附上 `[MEASURED]` 或 `[INFERRED]`。裁决书中的主张按同意、否定、待定的顺序排列。表中的日语和中文词语未经母语者审阅。放在 `~/.config/aitf/rules/` 或 `./.aitf/rules/` 中的规则文件会取代自带的文件，所以以前放在那里的文件仍保留旧标记和旧词（`APPROVE`、`[+ AFFIRM]`、`확인 필요:`、`[측정됨]`）。

#### 脚本强制执行的与仅为指令的

- **由 `aitf.sh` 和各 CLI 的权限设置强制执行**：每次调用的时间限制（`AITF_TIMEOUT`）、关闭网页（`AITF_SEARCH=0`）、对等方不能写文件且只能读取项目文件夹（见“设置与提供方”一节的表）、`claude` 和 `codex` 对等方没有 MCP 工具、含有密钥形式字符串的提示词不会发送、只有指定 `AITF_WRITE` 时才能修改文件。
- **仅为指令，模型可能不遵守**：简短的回答（core A.0、A.2、A.11）、提示词 OUTPUT 行中写明的最大长度、轮数限制（裁决模式的 1 次追加轮、任务模式的 2 次修正轮）、`quick`、标记及其颜色、禁止称赞（A.10）、用 `fig` 要求的结果中的图。
- `AITF_MAX_BYTES` 在发送前限制单次 `run` 或 `ask` 的输入总量。不截断回答，也不统计计费 token。输出、工具费用和重试不在限制内。

### 安装与首次设置

Git 克隆可运行 `./AiTF/install.sh --update` 执行 `git pull --ff-only` 后重新安装。ZIP 需重新下载。Codex 插件由插件管理器单独更新。仓库更新不会自动改变安装副本。

保留旧研究快捷命令，可能清理已停用的 AiTF 命令，并提示 Codex 重复安装。

| 在哪里使用 | 作为技能（`install.sh` 所做的） | 作为插件 |
|---|---|---|
| Claude Code（终端、桌面应用的 Code 标签页） | 复制到 `~/.claude/skills/aitf`、`~/.claude/commands/`。可用 `/hyper_research` 这样的短命令执行 | 在终端中执行 `claude plugin install aitf --marketplace arer90/AiTF`。命令名为 `/aitf:hyper_research` 形式 |
| Codex CLI | 复制到 `~/.codex/skills/aitf` | `codex plugin marketplace add arer90/AiTF`，然后 `codex plugin add aitf@aitf` |
| Antigravity CLI（`agy`） | 只能以插件形式安装 | `agy plugin install <下载的目录>` |

- 同一个宿主上只安装技能或插件中的一种。两者都装时同一技能会出现两次。`install.sh` 发现 Codex 中已有 aitf 插件时，不会再复制技能；以前复制的那份会保留到你自己删除为止。
- ChatGPT 桌面应用中的 Codex 使用同一个 `~/.codex`，因此应该可以工作，但未经测试。
- 无法在 ChatGPT、Claude、Gemini 的**聊天应用（网页、移动端）** 中使用。本技能使用本机的 CLI 及其登录，而聊天应用无法在本机上执行命令。
- 如果宿主在沙箱中执行命令，需要批准 `aitf.sh run` 在沙箱外执行，因为对等方需要使用网络和各自的登录信息。

#### 首次设置

首次使用 `/hyper_research` 或 `/aitf judge` 时会先进行设置。如需单独执行，用 `/aitf change`（在 Codex、Antigravity 中用 `aitf change`）。

1. **连接**：以表格显示 CLI 安装和登录状态（`aitf.sh detect`）。未登录的，请自己执行表中给出的命令（`claude auth login`、`codex login`、`agy login`）。AI 不会代为输入密码或验证码。
2. **角色与模型**：逐个询问组长、编码、调研、汇报分别使用哪个 AI 的哪个模型和 effort，并保存（`aitf.sh set`）。也可以新增角色。
3. **连接测试**：对每项设置发送一次简短调用并确认响应（`aitf.sh ping`）。失败时显示原因。

所有宿主共享用户默认值，项目设置优先。

| `aitf` | 保存位置 |
|---|---|
| `change` · `aitf.sh set` | `~/.config/aitf/roles.conf` |
| `model` | `.aitf/roles.conf` |
| `init` | `.aitf/goal.md` |
| `frontier` | `.aitf/frontier` |

### 脚本

```text
aitf.sh detect                        CLI 安装和登录状态
aitf.sh roles [目录]                   角色分配表
aitf.sh init ["goal"]
aitf.sh model [role provider [model] [effort]]
aitf.sh frontier on|off|status
aitf.sh preview <dir> [role ...]
aitf.sh reuse <dir> <role>
aitf.sh cite <file> <identifier> <passage>
aitf.sh unset <role>|rules.<role>
aitf.sh set <角色> <提供方> [模型] [effort]   在我的设置中修改角色（所有项目）
aitf.sh set rules.<角色> <主题> ...     修改该角色接收的规则主题
aitf.sh ping [角色 ...]                连接测试：每项设置一次简短调用
aitf.sh ping --quiz [角色 ...]         每项设置发送 10 道有固定答案的题，用代码评分
aitf.sh rules <角色> [目录]             该角色接收的规则
aitf.sh ask <角色> <问题文件> <答案文件>  调用一次
aitf.sh run <目录> [role ...]                     同时调用目录中的 <角色>.prompt.md
aitf.sh pack <目录> [标题]              将答案匿名化为 A、B、C 并打包
aitf.sh fig <运行目录>                 根据记录把运行过程画成 Mermaid 图
aitf.sh figbrief                      运行最后一份文档的图指令：期刊图或 Mermaid
aitf.sh render <文档>             把文档中的 aitf-fig 代码块画成 PDF、SVG 和 PNG
```

网页角色在保存报告前显示 `WAITING`。 `run` 为每个角色输出一行：`ok`、`WAITING`, `FAILED` 或 `LIMIT`、提供方、模型和 effort，以及发送和接收的字节数。失败时还显示日志路径，以及 CLI 日志中最后一条含有 error、limit、denied 或 timed out 的行（没有则显示最后一行）。`LIMIT` 表示 CLI 报告达到了用量上限或速率限制（rate limit）；如果 CLI 输出了重置时间，那一行里就有该时间。日志中的提示词行不计入（codex 会把提示词写进日志）。出现 `LIMIT` 时，宿主会询问：只用已收到的回答继续，用相同的提示词和时间限制把该角色交给另一个 AI，还是等到重置后在 `pack` 之前再调用该角色一次。

`ping --quiz` 是对一项设置的底线测试：在每次调用各自的空文件夹中、不带规则、关闭搜索，用一次调用发送 10 道有固定答案的题。代码把回答的每一行作为整体评分（正确、错误、缺失，或格式错误：值正确但带引号、加粗、大小写不同或不按题目顺序），并与系统、CLI 版本、设置和超时时间一起显示计数。只有 10 题全对且没有其他行时才是 `ok`。计数只对那台电脑和那项设置成立，不做排名。其他命令都不读取测验文件，付费设置会被跳过。

新模型或 CLI 新版本发布后，先检查再使用：底线测试用 `aitf.sh ping --quiz <角色>`，为旧模型写的规则文字用 Claude Code 的 `/doctor prompt-audit ~/.claude/skills/aitf`，每改一条规则就运行一次裁决模式，因为测验不检验规则。

### 设置与提供方

| 环境变量 | 含义 |
|---|---|
| `AITF_TIMEOUT` | 每次调用的超时时间（秒）。默认 1200 |
| `AITF_FRONTIER` | `on` / `off` · 仅本次覆盖 `.aitf/frontier` |
| `AITF_MAX_BYTES` | 字节上限为正整数。先用相同角色运行 `preview`。 |
| `AITF_REVIEW` | `all` / `ring` · 默认全员。ring 为每份回答分配一位评审。 |
| `AITF_SEARCH=0` | 关闭网页功能：Codex 的网页搜索和 Claude 对等方的网页工具。Antigravity 的网页搜索保持开启。默认开启 |
| `AITF_WRITE="coder"` | 让该角色直接修改项目目录中的文件。仅支持 Codex，默认只读 |
| `AITF_READ=all` | 让 Codex 对等方也能读取项目目录之外的文件，并运行安装在系统目录之外的工具（Codex 旧的只读沙箱）。默认仅限项目目录和系统目录 |
| `AITF_SECRETS=allow` | 即使问题中含有密钥形式的字符串也发送。默认不发送这样的问题，该角色记为失败 |

| 提供方 | 接入方式 | 调用 |
|---|---|---|
| `claude` | 登录 | `claude -p`，仅读取和网页工具；失败的请求重试 3 次（`CLAUDE_CODE_MAX_RETRIES`，Claude Code 默认 10 次） |
| `codex` | 登录（ChatGPT） | `codex exec`，使用只读的权限配置文件，不加载你的 `config.toml`、插件和应用 |
| `agy` | 登录（Google） | `agy --print --sandbox`，拒绝写入文件和执行命令 |
| `ollama` | 本地。带 `cloud` 标签的模型在 ollama.com 上运行，付费 | `ollama run <模型>`，不含换行控制码；Ollama 0.9.0 及以上也不含思考（thinking）文字 |
| `gdr` | 付费 API | Gemini Deep Research（`gemini-api`） |
| `web` | 自己的订阅，在浏览器中 | 由用户亲自运行 ChatGPT、Gemini 或 Claude 网站的 Deep Research：`web_gemini = web gemini <模型>`。AiTF 给出步骤和要粘贴的提示词（与 researcher 相同），保存报告后该角色即完成 |

在 ChatGPT Work 中让 AiTF 为三个网站准备相同的研究问题。在本轮的 `roles.conf` 中添加所需角色。付费 API 角色 `gdr` 需单独获批后添加。

```ini
web_chatgpt = web chatgpt -
web_gemini = web gemini -
web_claude = web claude -
```

在 ChatGPT 的 Chat 中选择 + → Deep research。如果找不到，切换到 Instant 后重新打开 +。若可搜索工具，搜索 Deep research 并确认选中。Gemini 选择 Deep Research，审阅计划后启动。Claude 开启网页搜索后选择 Research。粘贴各自的 `<role>.sent.md`，将完整报告保存为 `<role>.answer.md`。工具不可用时保持 `WAITING`，不要用 API 或普通搜索的结果替代。

[ChatGPT](https://help.openai.com/en/articles/10500283) · [Gemini](https://support.google.com/gemini/answer/15719111) · [Claude](https://support.claude.com/en/articles/11088861)

`aitf.sh` 调用的对等方在你的电脑上能做的事：

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| 读取文件 | 仅限项目目录内 | 仅限项目目录和工具所需的系统目录。在写入模式（`AITF_WRITE`）或设置 `AITF_READ=all` 时也能读取其外（如主目录） | 仅限项目目录内。试图读取其他位置时，该次调用会在没有答案的情况下结束 |
| 写入文件 | 不能 | 不能。写入模式（`AITF_WRITE`）下可写入项目目录和临时目录 | 不能 |
| 执行命令 | 不能 | 能。在 Codex 的沙箱内：不能写入文件，不能联网。只能运行系统目录中的工具和 Codex 自带的工具；其他工具（如 Homebrew 安装的）只有在写入模式或 `AITF_READ=all` 下才能运行 | 不能 |
| 网页 | 搜索和打开网页 | 搜索 | 仅搜索，不能打开网页 |
| 你的 MCP 服务器 | 不加载 | 不加载 | 未确认 |

这些限制通过各 CLI 自身的权限功能设置，并已在 [REFERENCE](REFERENCE.zh-CN.md) 所列的版本上确认。如果你自己的 CLI 设置允许更大的范围（例如 Claude Code 设置中的读取许可规则），对等方也可能相应地做更多的事。Codex 对等方不读取 `~/.codex/config.toml`，因此未指定模型的 `codex` 角色会使用 Codex 的默认模型。Codex 对等方的读取限制使用 Codex 的[权限配置文件](https://learn.chatgpt.com/docs/permissions)（Codex 标为测试版的功能），此时对等方内的 git 不使用你的全局 git 配置。如果在你的系统上 Codex 对等方无法启动或无法执行命令，请设置 `AITF_READ=all`。

项目设置：
- `claude` 对等方只读取你的用户设置（`--setting-sources user`），因此项目的 `.claude` 设置（钩子、`env`）、`CLAUDE.md` 和 `.claude/rules`，以及技能、命令和子代理都不会作用于它。
- `codex` 对等方即使在你于 Codex 中信任过的项目里，也不加载该项目的 `.codex` 设置，也不启动其 MCP 服务器。
- 在 Antigravity 中信任某个文件夹后，Antigravity 会加载该工作区的钩子（`.agents/hooks.json`）。`agy` 对等方是否运行这些钩子尚未确认。

对等方需要的项目说明，请用 `@include` 放进它的提示词中。

## 限制与注意事项

- ChatGPT、Gemini 和 Claude 网站的 Deep Research 无法通过 CLI 调用。可以作为 `web` 角色自己运行，用 `+file <路径>` 传入已有的报告，或使用付费 API（`gdr`）。AiTF 不会通过浏览器操作这些网站。
- 不采用通过浏览器自动化操作聊天网页来获取结果的方式。只调用官方 CLI。
- 对等方读取的内容和你的问题会发送给该对等方的服务，问题和答案会原样保存在 `.aitf/` 中。`aitf.sh` 不会发送含有密钥形式字符串（API 密钥、私钥）的问题，但无法识别其他机密或个人信息。不要在含有敏感资料的目录中使用，也不要在问题中放入个人信息或机密值。各对等方可访问的范围见“设置与提供方”一节的表格。
- Antigravity 对等方可以搜索网页，但不能打开网页：打开网页原先要用 shell 命令，而命令执行已被拒绝。需要阅读原文的工作请交给 Claude 角色。
- 请在各服务的条款和用量限制范围内使用登录调用。每次调用都会消耗各订阅的用量。
- 每次调用前会附加约 8,600\~9,900 字节的规则（默认角色）。用 Claude Haiku 对每个版本各调用一次测得：组长收到的规则，英文版比韩文版少 1,177 个输入 token，加入标记和 A.10 之后仍少 759 个。未用其他厂商的分词器测量。Codex 在 [REFERENCE](REFERENCE.zh-CN.md) 所列的真实 CLI 检查中每次调用使用了 4,292\~33,666 个 token（当时为韩文规则；关闭网页搜索后会减少）。在语言检查中，Codex 每次调用记录为 2,633\~18,095 个 token（关闭网页搜索，effort low）。
- 使用多个 AI 会消耗大量 token。Anthropic 表示其多智能体系统使用的 token 约为聊天的 15 倍。简单问题请不要使用。
- `gdr` 的费用按 Google 文档估算约为每个任务 $1-3（ https://ai.google.dev/gemini-api/docs/deep-research ）。
- 带 `cloud` 标签的 `ollama` 模型（例如 `deepseek-v4-pro:cloud`）不在你的电脑上运行：提示会发送到 ollama.com，用量计入你的 ollama.com 账户。`roles` 把它列在 `paid:` 下，`ping` 不调用它，主机在使用它的运行之前会先询问。
- 规则文件用英语编写（0.2.3 及之前为韩语）。规则要求用请求者的语言作答，并让标记保持英文。用四种语言各调用一次的检查见 [REFERENCE](REFERENCE.zh-CN.md)。要使用其他语言的规则，请把同名文件放到 `~/.config/aitf/rules/`。
- 登录确认依据各 CLI 状态命令（`claude auth status`、`codex login status`、`agy models`）是否成功。实际连接请用 `ping` 确认。
- 在 macOS 上开发并测试了真实 AI 调用。Linux 和 Windows（Git Bash）只通过自动测试（模拟的 CLI）确认。在 Git Bash 中，AI 以 Windows 形式（`C:\...`）写出的项目路径不会被替换为 `./`。
- Health Icons 的线条比 Material Symbols 细，因此同时使用两者的图会出现两种线宽。

## 附录

单独的页面 [REFERENCE](REFERENCE.zh-CN.md) 包含：

- [设计依据](REFERENCE.zh-CN.md#设计依据)
- [补充的规则及来源](REFERENCE.zh-CN.md#补充的规则及来源)
- [用真实 CLI 确认的内容](REFERENCE.zh-CN.md#用真实-cli-确认的内容)

### 测试

```bash
bash tests/test.sh
```

离线测试使用模拟 CLI。测试版本、结果和跳过的检查见下方参考文档。

真实的 AI 调用在 macOS 上测试。运行了什么、用的哪个版本、结果如何，以及哪些没有确认，见 [REFERENCE](REFERENCE.zh-CN.md)。

## 许可证

MIT。请参阅 [LICENSE](LICENSE)。[skills/aitf/fig/icons.json](skills/aitf/fig/icons.json) 中的图标各自保留其许可证：Google 的 Material Symbols 采用 Apache License 2.0（[LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt)），Resolve to Save Lives 的 Health Icons 采用 CC0 1.0（[LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt)）。AiTF 将它们转换为路径数据。

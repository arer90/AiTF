# AiTF

[English](README.md) | [한국어](README.ko.md) | [日本語](README.ja.md) | **简体中文**

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF（AI Task Force）是一个技能兼插件：按角色把工作分给多个 AI 同时执行，让它们在匿名状态下互相评估答案，最后由组长作出裁决。可以从 Claude Code、Codex（ChatGPT）、Antigravity（Gemini）任意一方启动。
核心路径是各厂商官方 CLI 的**登录（订阅）** 调用。本地模型和付费 API 是可选项。

| 命令（Claude Code） | 作用 |
|---|---|
| `/hyper_research <主题>` | 深度调研：调研 → 交叉评估 → 组长裁决 → 汇报者报告 |
| `/aitf judge <对象>` | 与手头的 AI 讨论并裁决：各自发表意见 → 互相评估、反驳 → 组长裁决。对象可以是问题、主张、计划、设计、代码、文档 |
| `/aitf task <任务>` | 分角色构建：计划 → 实现、调研 → 审查 → 总结 |
| `/aitf change [要改的内容]` | 修改设置：角色的 AI、模型、effort，新角色（本地模型、网页 Deep Research），角色的规则主题，或删除某项设置。不带参数时为完整设置：确认已连接的 AI → 为每个角色选择 AI、模型、effort → 连接测试。首次使用时会自动先执行 |

在 Codex 和 Antigravity 中按名称调用 `aitf` 技能。例如：`aitf judge <对象>`、`aitf change`、`aitf change leader=claude:sonnet`。

## 角色

| 角色 | 默认 AI | 作用 | 接收的规则 |
|---|---|---|---|
| `leader` 组长 | Claude Opus（`claude opus`） | 计划、独立审查、最终裁决 | core + plan + design |
| `coder` 编码 | Codex（`codex gpt-6.2-astra`） | 实现、计算、复现 | core + coding + design + experiment |
| `researcher` 调研 | Gemini（`agy gemini-4-neon-high`） | 资料调研 | core + research |
| `presenter` 汇报 | Codex（`codex gpt-6.2-astra medium`） | 根据裁决书撰写报告 | core + present |

如果某个角色的默认 AI 未安装，则由列表中的下一个 AI 担任：只有 Codex（ChatGPT）时所有角色都是 Codex，只有 Antigravity（Gemini）时所有角色都是 Gemini，缺少 Codex 或 Antigravity 时由 Claude 代替。只有一个 AI 时，交叉评估就成了同一个 AI 之间的检查。只用本地模型时，用 `aitf change` 把所有角色改为 `ollama` 模型。本地模型不能联网搜索，因此其结论只基于模型自身的知识和你提供的文件。

当前正在使用的 AI 就是**宿主**。宿主只亲自承担提供方和模型都与自己相同的角色，其余角色通过 `aitf.sh` 调用。
如果组长不是宿主，宿主只负责推进流程，裁决通过调用组长获得。

例如：Claude Code 会话如果是 Opus，该会话就是组长。如果是其他模型，组长就是一次 `claude -p --model opus` 调用。
要让会话本身担任组长，可以用 `/model opus` 切换，或者设置 `leader = claude` 使其不限模型。只有会话本身是组长时，组长才能使用该会话的连接器（PubMed 等）。

### 修改角色

- **仅本次**：直接用文字说明（`编码交给 claude sonnet`）或通过参数指定：`/aitf judge <对象> coder=claude:sonnet:high -agy`
- **持续生效**：可以像 `/aitf change coder=codex:gpt-6.2-astra:high` 这样直接修改，或用 `/aitf change` 从头重新选择，或在终端中修改（`aitf.sh set coder codex gpt-6.2-astra high`），或只在文件中写入要改的行：`~/.config/aitf/roles.conf`（所有项目）、`./.aitf/roles.conf`（本项目）。

```text
# <角色> = <提供方> [模型] [effort]      "-" 表示 CLI 默认值
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # 也可以新增角色
local      = ollama deepseek-r1:14b     # 本地模型
rules.skeptic = research                # 该角色接收的规则主题
```

查看：`skills/aitf/scripts/aitf.sh roles`。优先级为运行目录 > 项目 > 用户 > 默认值。

`/aitf change` 修改的是**承担角色的 AI**（包括作出裁决的组长）。当前对话中宿主本身的模型，请在该应用的模型选择菜单中修改。

## 执行流程

| 步骤 | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | 组长固定问题、范围、基准日期，并拆分为子问题 | 确定 3\~5 条裁决标准 |
| 2 | 调研、计算、组长的独立审查同时进行，彼此不可见 | 各 AI 在彼此不可见的情况下发表意见 |
| 3 | 将答案匿名化为 A、B、C 后互相评估（`quick` 时跳过） | 互相评估匿名化的意见，并保持或改变立场 |
| 4 | 组长裁决 `verdict.md`：争议点通过核对原文解决 | 组长裁决 `verdict.md`：保留少数意见 |
| 5 | 汇报者报告 `report.md`，由组长与裁决书对照 | |

结果保存在运行目录的 `.aitf/<日期-时间>-<主题>/` 中。发送的问题（`*.sent.md`）、收到的答案（`*.answer.md`）、谁对应哪个标签（`pack/labels.tsv`）都可以查看。
这些记录原样包含问题和答案，因此 `aitf.sh` 会创建 `.aitf/.gitignore`，避免它们被提交到 git（已存在则保持不变）。项目设置 `.aitf/roles.conf` 和 `.aitf/rules/*.md` 可以提交。

设计依据：

| 设计 | 依据 |
|---|---|
| 第一轮在彼此不可见的情况下作答 | 多个模型的独立答案与辩论能提高事实性（Du 2023, arXiv:2305.14325） |
| 评估时去掉名称，且不接收自己的答案 | LLM 评估者会偏向顺序、长度和自己的答案（Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076）。Karpathy 的 llm-council 也出于同样原因做匿名化 |
| 不采用多数表决，而由组长核对原文 | 辩论中正确答案会被多数和从众压倒而变成错误答案（Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055） |
| 追加轮次最多 1 次 | 辩论并不稳定地优于其他方法，且成本高（Smit 2023, arXiv:2311.17371） |

## 基本规则

`aitf.sh` 会在每次调用前附加规则。`core` 始终附加，其余按角色附加。

| 文件（`skills/aitf/rules/`） | 内容 |
|---|---|
| `core.md` | A 回答原则，B-0 推理与工程 4 原则，B 工作流，E 评估与裁决，S 安全 |
| `plan.md` | 目标、非目标、完成条件，事前验尸，可逆的决策，匹配规模 |
| `design.md` | 简短设计文档，备选方案比较，ADR，边界优先，面向失败的设计，UI 与研究设计 |
| `coding.md` | 先读后写，检查优先，小改动，确认包是否存在，禁止篡改测试，假设-验证式调试 |
| `experiment.md` | 固定运行条件，先检查泄漏，公平比较与消融实验，不挑选有利的 seed，在看结果前固定容差，找出最先出现分歧的环节，复现判定 |
| `app-chatgpt.md`、`app-gemini.md`、`app-claude.md` | 供 `web` 角色使用的应用专用语句（可选）。在你自己加入该主题之前不会发送，因此所有应用收到相同的问题 |
| `research.md` | 固定问题，一手来源，交叉核实，反面证据，统计报告，检索记录 |
| `present.md` | 禁止裁决书之外的内容，结论先行，保留标签和来源 |

如需修改，把同名文件放到 `~/.config/aitf/rules/`（用户）或 `./.aitf/rules/`（项目）。各角色的主题由 `roles.conf` 中的 `rules.<角色>` 行指定。

规则是通过提示词传达的指令，模型可能违反。必须无例外遵守的事项，请用各工具的权限设置或钩子来强制执行（遵循 [Claude Code 文档](https://code.claude.com/docs/en/best-practices)中的区分）。

### 补充的规则及来源

`core.md` 中的 A.0\~7、B-0、B 原样沿用作者自己的标准。其中 B-0 的 4 条原则是将 [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)（README 中标注为 MIT）的四条原则译为韩语并加以补充而成。以下是本仓库新增的部分。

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

## 安装与首次设置

需要：bash（macOS、Linux；Windows 上用 WSL 或 Git Bash），以及至少两个要使用的 AI 的官方 CLI（`claude`、`codex`、`agy`）。

### 1. 安装

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh` 会为本机上找到的每个 CLI 安装技能，并显示连接状态和角色表。要更新，请运行 `./AiTF/install.sh --update`：它用 `git pull` 获取最新版本并安装。它只删除旧版 AiTF 的命令文件（同名但由你自己创建的文件会保留），不会改动你的设置。以插件方式安装的，请用该 CLI 的插件管理器更新。

| 在哪里使用 | 作为技能（`install.sh` 所做的） | 作为插件 |
|---|---|---|
| Claude Code（终端、桌面应用的 Code 标签页） | 复制到 `~/.claude/skills/aitf`、`~/.claude/commands/`。可用 `/hyper_research` 这样的短命令执行 | 在终端中执行 `claude plugin install aitf --marketplace arer90/AiTF`。命令名为 `/aitf:hyper_research` 形式 |
| Codex CLI | 复制到 `~/.codex/skills/aitf` | `codex plugin marketplace add arer90/AiTF`，然后 `codex plugin add aitf@aitf` |
| Antigravity CLI（`agy`） | 只能以插件形式安装 | `agy plugin install <下载的目录>` |

- 同一个宿主上只安装技能或插件中的一种。两者都装时同一技能会出现两次。
- ChatGPT 桌面应用中的 Codex 使用同一个 `~/.codex`，因此应该可以工作，但未经测试。
- 无法在 ChatGPT、Claude、Gemini 的**聊天应用（网页、移动端）** 中使用。本技能使用本机的 CLI 及其登录，而聊天应用无法在本机上执行命令。
- 如果宿主在沙箱中执行命令，需要批准 `aitf.sh run` 在沙箱外执行，因为对等方需要使用网络和各自的登录信息。

### 2. 首次设置

首次使用 `/hyper_research` 或 `/aitf judge` 时会先进行设置。如需单独执行，用 `/aitf change`（在 Codex、Antigravity 中用 `aitf change`）。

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
aitf.sh rules <角色> [目录]             该角色接收的规则
aitf.sh ask <角色> <问题文件> <答案文件>  调用一次
aitf.sh run <目录>                     同时调用目录中的 <角色>.prompt.md
aitf.sh pack <目录> [标题]              将答案匿名化为 A、B、C 并打包
```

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
| `ollama` | 本地 | `ollama run <模型>` |
| `gdr` | 付费 API | Gemini Deep Research（`gemini-api`） |
| `web` | 自己的订阅，在浏览器中 | 由用户亲自运行 ChatGPT、Gemini 或 Claude 网站的 Deep Research：`web_gemini = web gemini <模型>`。AiTF 给出步骤和要粘贴的提示词（与 researcher 相同），保存报告后该角色即完成 |

`aitf.sh` 调用的对等方在你的电脑上能做的事：

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| 读取文件 | 仅限项目目录内 | 仅限项目目录和工具所需的系统目录。在写入模式（`AITF_WRITE`）或设置 `AITF_READ=all` 时也能读取其外（如主目录） | 仅限项目目录内。试图读取其他位置时，该次调用会在没有答案的情况下结束 |
| 写入文件 | 不能 | 不能。写入模式（`AITF_WRITE`）下可写入项目目录和临时目录 | 不能 |
| 执行命令 | 不能 | 能。在 Codex 的沙箱内：不能写入文件，不能联网。只能运行系统目录中的工具和 Codex 自带的工具；其他工具（如 Homebrew 安装的）只有在写入模式或 `AITF_READ=all` 下才能运行 | 不能 |
| 网页 | 搜索和打开网页 | 搜索 | 仅搜索，不能打开网页 |
| 你的 MCP 服务器 | 不加载 | 不加载 | 未确认 |

这些限制通过各 CLI 自身的权限功能设置，并已在测试一节所列的版本上确认。如果你自己的 CLI 设置允许更大的范围（例如 Claude Code 设置中的读取许可规则），对等方也可能相应地做更多的事。Codex 对等方不读取 `~/.codex/config.toml`，因此未指定模型的 `codex` 角色会使用 Codex 的默认模型。 Codex 对等方的读取限制使用 Codex 的[权限配置文件](https://learn.chatgpt.com/docs/permissions)（Codex 标为测试版的功能），此时对等方内的 git 不使用你的全局 git 配置。如果在你的系统上 Codex 对等方无法启动或无法执行命令，请设置 `AITF_READ=all`。

## 测试

```bash
bash tests/test.sh
```

用模拟的 CLI 检查 `aitf.sh` 和 `install.sh`（186 项，不调用 AI）。还会检查发布文件中是否含有电子邮件地址、主目录路径、UUID、API 密钥形式的字符串。GitHub Actions 会在每次 push 和 PR 时，在 macOS、Linux、Windows（Git Bash）上运行此测试，并在 Linux 上运行 shellcheck。

用真实 CLI 确认的内容（2026-12-11，macOS 27.2.1，bash 3.2.57，Claude Code 2.1.341，Codex CLI 0.175.0，Antigravity CLI 1.5.28，0.2.2 那一行为 1.5.29）：

| 测试 | 结果 |
|---|---|
| `/aitf judge`，Claude Opus 会话为组长 | 意见 → 匿名评估 → 裁决，138 秒。计算题的裁决（阳性预测值 26.9%）与验算一致 |
| `/aitf judge`，将组长作为对等方调用（会话为 Sonnet） | Opus 调用 3 次（意见、评估、裁决），195 秒 |
| `/hyper_research`，跳过交叉评估（`quick`） | 调研 → 裁决 → 报告，216 秒 |
| `/hyper_research`，包含交叉评估 | 493 秒。中途 Codex 因用量限制失败，宿主将该角色转交给 Claude 对等方并报告了这一情况 |
| Codex 作为宿主 | 仅第 1 轮：Claude、Gemini 对等方作出响应 |
| Antigravity 作为宿主 | 仅第 1 轮：Claude、Codex 对等方作出响应 |
| 写入模式（`AITF_WRITE=coder`） | 在临时 git 仓库中，Codex 修复了一行 bug，测试通过 |
| `install.sh`、`detect`、`ping` | 安装到三个 CLI，显示登录状态，显示失败调用的原因（Codex 用量限制） |
| `/aitf change`、`/model_change`（现为 `/aitf change`） | 在新的 Claude Code 会话中按连接表 → 角色询问 → 保存 → 连接测试的顺序进行。`/model_change` 只保存指定的角色。在 Antigravity 中 `aitf change` 显示连接表和角色表（未测试保存） |
| 插件安装 | Claude Code 和 Codex：从本 GitHub 仓库安装，确认技能文件与仓库一致后卸载。Antigravity：用 `agy plugin install` 安装 |
| 对等方可访问的范围（0.2.2） | 在放有标记文件的测试目录中：Claude 对等方读取了目录内的文件，读取目录外的文件（临时目录中的路径、主目录下的路径、符号链接、文件查找）被拒绝，并打开了网页。Antigravity 对等方读取了目录内的文件，试图读取目录外（相同的路径和链接）的调用在没有答案的情况下结束，创建文件的 4 次尝试（文件工具和 shell，目录内和目录外）以及 shell 命令被拒绝，网页搜索正常。Codex 对等方读取了目录内的文件和目录外的文件（临时目录、主目录），创建文件的尝试（目录内和目录外）以及从 shell 发出的网络请求被拒绝，网页搜索正常，没有列出任何 MCP 工具（仅使用 `--ignore-user-config` 时，仍留有插件和应用的 MCP 工具）。写入模式也已再次确认 |
| Codex 对等方可读取的范围（0.2.3） | 在主目录下的测试项目中：Codex 对等方读取了项目内的文件并运行了 `git log`；项目外的文件、指向该文件的符号链接、主目录的列表、临时目录中的文件、项目外的图片（图片查看工具）均被拒绝；创建文件（shell 和补丁工具）以及从 shell 发出的网络请求也被拒绝；网络搜索可用。用 Homebrew 安装的工具在同样的限制下无法运行（不调用 AI，在 Codex 的沙箱中确认）。在写入模式下，Codex 修改了文件，也读取了项目外的文件 |

表中前 7 行是在 0.2.0 早期构建上运行的，之后没有再次运行。此后的改动通过离线测试和表中其后的各行确认。在 0.2.1 中只重新运行了其中的 `install.sh`、`detect`、`ping`，在 0.2.2 中只重新运行了 `ping` 和 0.2.2 那一行，在 0.2.3 中只重新运行了 Codex `coder` 角色的 `ping` 和 0.2.3 那一行。0.3.0（新的命令名、`web` 角色、角色替代顺序、新规则）没有调用 AI，只运行了离线测试。

未能确认的：`ollama` 和 `gdr` 的真实调用，未登录状态下 `detect` 的显示（两者都只用模拟的 CLI 检查过），ChatGPT 桌面应用，在 Linux 和 Windows 上的真实 AI 调用，用韩语以外的语言发出的请求，在 Antigravity 中设置了 MCP 服务器时 Antigravity 对等方能否使用它（测试用的电脑上没有设置服务器），在其他 CLI 版本上上述限制是否相同，Codex 对等方的读取限制在 Linux 和 Windows 上是否有效（只在 macOS 上确认过）。

## 限制与注意事项

- ChatGPT、Gemini 和 Claude 网站的 Deep Research 无法通过 CLI 调用。可以作为 `web` 角色自己运行，用 `+file <路径>` 传入已有的报告，或使用付费 API（`gdr`）。AiTF 不会通过浏览器操作这些网站。
- 不采用通过浏览器自动化操作聊天网页来获取结果的方式。只调用官方 CLI。
- 对等方读取的内容和你的问题会发送给该对等方的服务，问题和答案会原样保存在 `.aitf/` 中。`aitf.sh` 不会发送含有密钥形式字符串（API 密钥、私钥）的问题，但无法识别其他机密或个人信息。不要在含有敏感资料的目录中使用，也不要在问题中放入个人信息或机密值。各对等方可访问的范围见脚本一节的表格。
- Antigravity 对等方可以搜索网页，但不能打开网页：打开网页原先要用 shell 命令，而命令执行已被拒绝。需要阅读原文的工作请交给 Claude 角色。
- 请在各服务的条款和用量限制范围内使用登录调用。每次调用都会消耗各订阅的用量。
- 每次调用前会附加约 3,600\~4,500 个字符的规则。Codex 每次调用使用了 4,292\~33,666 个 token（上述测试的实测值，关闭网页搜索后会减少）。
- 使用多个 AI 会消耗大量 token。Anthropic 表示其多智能体系统使用的 token 约为聊天的 15 倍。简单问题请不要使用。
- `gdr` 的费用按 Google 文档估算约为每个任务 $1-3（ https://ai.google.dev/gemini-api/docs/deep-research ）。
- 规则文件用韩语编写。规则要求用请求者的语言作答，但韩语以外的请求未经测试。要使用其他语言的规则，请把同名文件放到 `~/.config/aitf/rules/`。
- 登录确认依据各 CLI 状态命令（`claude auth status`、`codex login status`、`agy models`）是否成功。实际连接请用 `ping` 确认。
- 在 macOS 上开发并测试了真实 AI 调用。Linux 和 Windows（Git Bash）只通过自动测试（模拟的 CLI）确认。

## 许可证

MIT。请参阅 [LICENSE](LICENSE)。

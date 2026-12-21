# AiTF 参考资料

[English](REFERENCE.md) | [한국어](REFERENCE.ko.md) | [日本語](REFERENCE.ja.md) | **简体中文**

[README](README.zh-CN.md) 的来源与实测记录。

## 多 AI 深度研究 · 当前行为

[main · 8f703b3](https://github.com/arer90/AiTF/commit/8f703b3921e457b741979aba0e4c90049e047bb6) · [CI](https://github.com/arer90/AiTF/actions/runs/50798208251) · [Hyper Research](skills/aitf/modes/research.md) · [Frontier](skills/aitf/modes/frontier.md) · [init / model](skills/aitf/modes/controls.md)

本地 macOS 通过 444 项，因缺少 matplotlib 跳过 41 项渲染测试。macOS、Ubuntu 和 Windows 的 CI 均通过。网页流程验证至 WAITING，未测量真实研究质量或费用。

先预览现有轮次的输入，再为 run 或 ask 设置相同上限。仅在所有作者均能评审时使用 ring。组长仍能看到所有回答，但独立核查次数减少，重要决策请保留全员评审。

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
AITF_MAX_BYTES=40000 bash "$SH" preview .aitf/demo/r1
AITF_REVIEW=ring bash "$SH" pack .aitf/demo/r1
bash "$SH" reuse .aitf/demo/r1 reviewer
bash "$SH" cite source.txt "10.1234/example" "exact passage"
```

示例需要已完成的轮次和本地测试文本。pack 会重新生成评审文件。reuse 将重建的旧输入与保存的版本对比，当前目标、模型、日期和证据需另行核实。cite 仅检查标识符和原文片段是否存在。若无法确认原文支持该主张，请保留判断。

## 设计依据

| 设计 | 依据 |
|---|---|
| 第一轮在彼此不可见的情况下作答 | 多个模型的独立答案与辩论能提高事实性（Du 2023, arXiv:2305.14325） |
| 评估时去掉名称，且不接收自己的答案 | LLM 评估者会偏向顺序、长度和自己的答案（Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076）。Karpathy 的 llm-council 也出于同样原因做匿名化 |
| 不采用多数表决，而由组长核对原文 | 辩论中正确答案会被多数和从众压倒而变成错误答案（Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055） |
| 追加轮次最多 1 次 | 辩论并不稳定地优于其他方法，且成本高（Smit 2023, arXiv:2311.17371） |

## 补充的规则及来源

`core.md` 中的 A.0\~7、B-0、B 是作者自己的标准，在 0.2.4 中由韩语译为英语，其中的标记也改成了 README「回答中使用的标记」中所述的形式。其中 B-0 的 4 条原则源自 [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills)（README 中标注为 MIT）的四条原则：作者先将其译为韩语并加以补充，这里再译回英语。以下是本仓库新增的部分。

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

0.3.0 中从作者的研究工具包引入的：core A.12（结果状态）、A.13（附依据的置信区间；口头陈述的置信度往往偏高，Xiong 2023，arXiv:2306.13063）、E.8 和 E.9（按影响排序的意见，每条附修正方案、替代方案、可判定二者的检查和切换条件）、research 14 至 16（访问层级、独立的核验问题、停止条件），以及 `experiment` 主题。0.4.0 中 0.2.4 的三个标记（APPROVE、REJECT、HOLD）改为 0.3.0 的裁决：同意、否定、待定，用回答的语言书写，并在每个 AI 的名字旁加颜色标记。

## 用真实 CLI 确认的内容

日期与版本：2026-12-11，macOS 27.2.1，bash 3.2.57，Claude Code 2.1.341，Codex CLI 0.175.0，Antigravity CLI 1.5.28，从 0.2.2 那一行起为 1.5.29。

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

表中前 7 行是在 0.2.0 早期构建上运行的，之后没有再次运行。此后的改动通过离线测试和表中其后的各行确认。在 0.2.1 中只重新运行了其中的 `install.sh`、`detect`、`ping`，在 0.2.2 中只重新运行了 `ping` 和 0.2.2 那一行，在 0.2.3 中只重新运行了 Codex `coder` 角色的 `ping`、0.2.3 那一行和完整运行 `/deep_judge` 的那一行，在 0.2.4 中只重新运行了 Codex `coder` 角色的 `ping` 和 0.2.4 的各行。 表中的命令名称是运行时那个版本的名称：0.3.0 把 `/deep_research` 改为 `/hyper_research`，把 `/deep_judge` 改为 `/aitf judge`，把 `/deep_setup` 和 `/model_change` 改为 `/aitf change`。0.3.0 和 0.4.0 没有调用 AI，只运行了离线测试。

未能确认的：`gdr` 和带 `cloud` 标签的 `ollama` 模型的真实调用，未登录状态下 `detect` 的显示（两者都只用模拟的 CLI 检查过），ChatGPT 桌面应用，在 Linux 和 Windows 上的真实 AI 调用，用韩语以外的语言进行的完整运行（上面的语言检查是每个 AI、每种语言各调用一次），在 Antigravity 中设置了 MCP 服务器时 Antigravity 对等方能否使用它（测试用的电脑上没有设置服务器），在其他 CLI 版本上 README 中的对等方限制是否相同，Codex 对等方的读取限制在 Linux 和 Windows 上是否有效（只在 macOS 上确认过），codex 和 claude 在真实的用量上限或速率限制下输出的文字（只用模拟的 CLI 检查过；agy 的文字来自真实日志）。带 `fig` 的各模式完整运行（上面的检查是每个 AI 调用一次），以及图在各宿主的聊天窗口中如何显示，也未能确认。期刊图方面，Linux 和 Windows 上的字体（没有 Arial、Helvetica、Liberation Sans 或 Arimo 时用 DejaVu Sans 绘制）、Claude 和 Gemini 对等方是否遵循 `aitf-fig` 格式，以及收到 `FAILED` 行后的修正调用，也未能确认。

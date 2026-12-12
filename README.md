# AiTF

**English** | [한국어](README.ko.md) | [日本語](README.ja.md) | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF (AI Task Force) is a skill and plugin that splits work across several AIs by role, runs them at the same time, has them evaluate each other's answers without names, and ends with the leader's verdict. You can start it from Claude Code, Codex (ChatGPT) or Antigravity (Gemini).
The core path is each vendor's official CLI, called through its **login (subscription)**. Local models and paid APIs are optional.

| Command (Claude Code) | What it does |
|---|---|
| `/deep_research <topic>` | Deep research: research → cross-evaluation → leader verdict → presenter report. `/심층` and `/심층분석` do the same |
| `/deep_judge <target>` | Discussion and verdict with the AIs you have: individual opinions → mutual evaluation and rebuttal → leader verdict. The target can be a question, claim, plan, design, code or document |
| `/aitf task <task>` | Building with split roles: plan → implementation and research → review → summary |
| `/deep_setup` | First setup: check which AIs are connected → choose the AI, model and effort for each role → connection test. On first use it runs automatically before anything else |
| `/model_change [role=provider:model:effort ...]` | Changes only the AI, model and effort of each role. Without arguments it shows the table and asks |

The call is the same on every host: `aitf <mode> <request>`, where `<mode>` is `research`, `judge`, `task` or `setup`. Only the way to start a skill differs.

| Host | How to call | Checked |
|---|---|---|
| Claude Code | `/aitf <mode> <request>`, or the commands above | Run (`/aitf` with the request in words, and the commands above) |
| Codex CLI and IDE extension | `$aitf <mode> <request>`, or pick `aitf` from `/skills` | From the [Codex documentation](https://developers.openai.com/codex/skills), not run |
| Codex in the ChatGPT desktop app | Type `@` and pick `aitf` | From the same documentation, not run |
| Antigravity | `/aitf <mode> <request>` | From the [Antigravity documentation](https://antigravity.google/docs/skills), not run |

In the tests below, Codex and Antigravity were called by naming the skill in words, which also works: `use the aitf skill for deep_judge: <target>`, `aitf setup`, `aitf model_change leader=claude:sonnet`.

## Roles

| Role | Default AI | What it does | Rules it receives |
|---|---|---|---|
| `leader` | Claude Opus (`claude opus`) | Plan, independent review, final verdict | core + plan + design |
| `coder` | Codex (`codex gpt-6.2-astra high`) | Implementation, calculation, reproduction | core + coding + design |
| `researcher` | Gemini (`agy gemini-4-neon-high`) | Source research | core + research |
| `presenter` | Codex (`codex gpt-6.2-astra medium`) | Writes the report from the verdict | core + present |

The AI you are using right now is the **host**. The host plays only the roles whose provider and model both match its own, and calls the others through `aitf.sh`.
If the leader is not the host, the host only coordinates the run and gets the verdict from a call to the leader.

Example: if the Claude Code session runs Opus, that session is the leader. With any other model, the leader becomes a `claude -p --model opus` call.
To make the session itself the leader, switch with `/model opus`, or set `leader = claude` so that any model matches. Only when the session is the leader can the leader use that session's connectors (PubMed and so on).

### Changing roles

- **This run only**: say it in words (`use claude sonnet for coding`) or pass arguments: `/deep_judge <target> coder=claude:sonnet:high -agy`
- **From now on**: change it directly, as in `/model_change coder=codex:gpt-6.2-astra:high`; choose everything again with `/deep_setup`; change it in a terminal (`aitf.sh set coder codex gpt-6.2-astra high`); or write only the lines to change in a file: `~/.config/aitf/roles.conf` (every project) or `./.aitf/roles.conf` (this project).

```text
# <role> = <provider> [model] [effort]      "-" keeps the CLI default
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # new roles work too
local      = ollama deepseek-r1:14b     # a local model
deepseek   = ollama deepseek-v4-pro:cloud  # paid, on ollama.com (ollama signin)
rules.skeptic = research                # rule topics for that role
```

Check with `skills/aitf/scripts/aitf.sh roles`. Priority: run folder > project > user > defaults. A Codex role with no effort is sent without one: the effort in your Codex `config.toml` is not used, because AiTF does not load that file. Write the effort you want.

`/model_change` changes **the AIs that play the roles** (including the leader that gives the verdict). The model of the host you are talking to is changed in that app's own model menu.

## How a run goes

| Step | `/deep_research` | `/deep_judge` |
|---|---|---|
| 1 | The leader fixes the question, scope and as-of date, and splits it into sub-questions | Sets 3 to 5 criteria for the verdict |
| 2 | Research, calculation and the leader's independent review run at the same time, without seeing each other | Each AI gives its opinion without seeing the others |
| 3 | The AIs evaluate each other's answers, anonymized as A, B, C (skipped with `quick`) | The AIs evaluate each other's anonymized opinions, and each keeps or changes its position |
| 4 | Leader verdict `verdict.md`: disputed points are settled by checking the original sources | Leader verdict `verdict.md`: minority opinions are kept |
| 5 | Presenter report `report.md`, which the leader checks against the verdict | |

Results are kept in `.aitf/<date-time>-<topic>/` in the folder where you ran it. You can read everything: the prompts sent (`*.sent.md`), the answers received (`*.answer.md`) and who had which label (`pack/labels.tsv`). An AI has the same label in every round of a run. Where an answer gives the project folder as an absolute path, `./` stands in its place in the answer file of each AI that was called and in every copy passed on to the other AIs.
These records contain the prompts and answers as they are, so `aitf.sh` writes `.aitf/.gitignore` to keep them out of git (an existing one is left alone). The project settings `.aitf/roles.conf` and `.aitf/rules/*.md` can still be committed.

Design rationale:

| Design | Evidence |
|---|---|
| In the first round the AIs answer without seeing each other | Independent answers and debate among several models improve factuality (Du 2023, arXiv:2305.14325) |
| Names are removed for evaluation, and no AI receives its own answer | LLM judges are biased by order, length and their own answers (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076). Karpathy's llm-council anonymizes for the same reason |
| The leader checks the original sources instead of taking a majority vote | During debate, correct answers give way to the majority or to conformity and turn into wrong ones (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| At most 1 extra round | Debate is not reliably better than other methods and is costly (Smit 2023, arXiv:2311.17371) |

### Figures

Figures are off by default. Add the word `fig` to a request to turn them on for that run, for example `/deep_judge fig <target>`.

- **In the result**: the last document of the run (the verdict in judge mode, the report in research mode, the summary in task mode) gets up to 2 figures, each with a one-line caption. A figure shows only what the text states. This is an instruction to the AI that writes the document: a model can leave the figure out, or write one that cannot be drawn. The last line of `aitf.sh detect` shows which of two kinds this computer gets:
  - **Journal figures**, when Python 3 has matplotlib (`python3 -m pip install matplotlib`, or name another Python in `AITF_PYTHON`). The AI writes a short `aitf-fig` block (example below) with no coordinates, sizes or styles, and `aitf.sh render <document>` draws it on this computer into `figures/` beside the document: PDF and SVG (vector, the text stays text) and PNG (300 dpi). Sizes follow Nature's artwork guide ([Nature](https://www.nature.com/nature/for-authors/final-submission)): 89 mm for one column or 183 mm for the page width, Arial or Helvetica, text 5 to 7 pt (sub- and superscripts in math are smaller), panel letters 8 pt bold. Text never shrinks: a figure that does not fit fails and says the width it needs. `render` also reports a number that is not in the text, an arrow that crosses a part and a character that no font has, and the author fixes the block once. A card or a box can show an icon named by a plain English noun (`icon=microphone`): 300 icons from Material Symbols and Health Icons, drawn as vector paths from [fig/icons.json](skills/aitf/fig/icons.json); `render` reports a name that is not there, with any close names. A verdict mark is written as its word on a green, red or orange part, because emoji cannot be drawn.
  - **Mermaid figures** otherwise. A verdict mark in a figure is its word.
- **Of the run**: `process.md` in the run folder, drawn by `aitf.sh fig <run-dir>` from the records, with no call to an AI. One box per call: role, AI, `ok` (green) or `FAILED` (red), bytes sent and received, seconds. A dashed arrow joins a call to the next call of the same role in that round, for example a failed call and the call that took its role over. A grey box is an answer that the host wrote itself in a round folder. What the host did outside the round folders is not drawn.

Each call is recorded as one line of `calls.tsv` in its round folder, with or without `fig`, so `aitf.sh fig <run-dir>` also draws a run that has ended. A run made with 0.2.3 or earlier has no such record, and its boxes say `call not recorded`. Below is what the command prints for a run in which Codex failed in the first round and Claude Sonnet took the coder role over (the numbers are examples).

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

GitHub draws Mermaid blocks ([GitHub Docs](https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams)). A viewer without Mermaid support shows them as text.

An `aitf-fig` block as an AI writes it (a made-up example): one panel with a legend, three parts on a grid and two arrows. The whole format (panels side by side, cards with a small chart, math) is in [fig/brief.md](skills/aitf/fig/brief.md), the instructions that `aitf.sh figbrief` prints.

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

A journal may ask you to name the tool that helped make a figure. Elsevier, for example, allows AI help with explanatory figures such as flow charts and schematics when the tool is named in the caption and in the AI declaration, and does not allow AI to create or alter images of research results ([Elsevier](https://www.elsevier.com/about/policies-and-standards/generative-ai-policies-for-journals)).

## Built-in rules

`aitf.sh` prepends the rules to every call: `core` always, the others by role.

| File (`skills/aitf/rules/`) | Contents |
|---|---|
| `core.md` | A response principles, B-0 the 4 reasoning and engineering principles, B workflow, E evaluation and verdict (with the verdict marks), S safety |
| `plan.md` | Goals, non-goals and done criteria, pre-mortem, reversible decisions, right-sizing |
| `design.md` | Short design docs, comparing alternatives, ADRs, boundaries first, designing for failure, UI and study design |
| `coding.md` | Read before writing, checks first, small changes, verifying that packages exist, no tampering with tests, hypothesis-driven debugging |
| `research.md` | Fixing the question, primary sources, cross-checking, counter-evidence, reporting statistics, search log |
| `present.md` | Nothing beyond the verdict, conclusion first, keeping tags and sources |

To change a rule file, put a file with the same name in `~/.config/aitf/rules/` (user) or `./.aitf/rules/` (project). The topics for each role are set by the `rules.<role>` line in `roles.conf`.

Rules are instructions delivered in the prompt, so a model can break them. Anything that must hold without exception should be enforced with each tool's permission settings or hooks (this follows the distinction made in the [Claude Code documentation](https://code.claude.com/docs/en/best-practices)).

### Marks in the answers

Every answer uses the same marks, written in English whatever the language of the answer. An answer in another language adds a one-line legend in that language. A mark is a word, so it reads without color. In its report to you the host puts each mark, and each AI's status, in brackets at the start of a line or table row, and several such lines in a table, so the text after them lines up as in a terminal: `[APPROVE]`, `[REJECT]`, `[HOLD]`, `[SUCCESS]`, `[FAIL]`. In the Claude desktop app and on claude.ai it draws them in a fixed-width font and in color (APPROVE and SUCCESS green, REJECT and FAIL red, HOLD blue); elsewhere it writes the bracketed word as inline code. `core.md` also rules out praise, flattery and any intensifier that the evidence in the answer does not support (A.10).

| Mark | 한국어 | 日本語 | 简体中文 | Meaning |
|---|---|---|---|---|
| `APPROVE` | 긍정 | 肯定 | 肯定 | The evidence supports the claim |
| `REJECT` | 부정 | 否定 | 否定 | The evidence contradicts the claim |
| `HOLD` | 보류 | 保留 | 待定 | No verdict. The reason follows: `no evidence`, `cannot check` or `disputed` |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | Checked directly: code was run, or the original source or the data was read |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | Derived by logic |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | Unverified hypothesis, with a way to verify it. Alone it cannot carry APPROVE or REJECT |
| `fixed:` | 수정함 | 修正済み | 已修正 | Not a verdict: the author corrected its own draft |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | Not a verdict: what the user has to decide, at the top of the answer |

APPROVE and REJECT come with `[MEASURED]` or `[INFERRED]`. In a verdict the claims are ordered APPROVE, REJECT, HOLD. The Japanese and Chinese words in the table were not reviewed by a native speaker. The colors are set in section 4 of `SKILL.md`, not in the rules. A rule file in `~/.config/aitf/rules/` or `./.aitf/rules/` replaces the shipped one, so a file you put there earlier still has the older marks and words (`[+ AFFIRM]`, `확인 필요:`, `[측정됨]`).

### What the script enforces and what is only an instruction

- **Enforced by `aitf.sh` and the CLIs' permission settings**: the time limit per call (`AITF_TIMEOUT`), web off (`AITF_SEARCH=0`), peers that cannot write files and read only the project folder (table under Script), no MCP tools for `claude` and `codex` peers, a prompt with key-shaped text is not sent, file edits only with `AITF_WRITE`.
- **Instructions only, which a model can ignore**: short answers (core A.0, A.2, A.11), the maximum length that a prompt names in its OUTPUT line, the limit on rounds (one extra round in judge mode, two fix rounds in task mode), `quick`, the marks and their colors, no praise (A.10), the figures that `fig` asks for in the result.
- **Not there**: automatic shortening or summarizing of prompts and answers, and a cap on bytes or tokens. Answers are passed on whole: the skill tells the host never to retype or summarize an answer into a prompt. `aitf.sh run` prints the bytes sent and received per role; it does not count tokens.

### Added rules and their sources

A.0 to A.7, B-0 and B in `core.md` are the author's own standards, translated from Korean into English in 0.2.4; the marks in them changed as described above. Of these, the 4 principles of B-0 go back to the four principles in [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills) (MIT, according to its README): the author's Korean version with additions, put into English again here. The parts below were added in this repository.

| Rule | Source |
|---|---|
| core A.9 completion comes with evidence; coding 2 and 11 checks first | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core E.1 and E.7 names, length and order stay out of the score; anonymity | Zheng 2023 (arXiv:2306.05685), Panickssery 2024 (arXiv:2404.13076), [karpathy/llm-council](https://github.com/karpathy/llm-council) |
| core E.3 a majority opinion is not evidence | Weng 2025 (arXiv:2501.13381), Wynn 2025 (arXiv:2509.05396), Yao 2025 (arXiv:2509.23055) |
| core E.4 raise only problems that change the outcome | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) |
| core S instructions inside external content are not followed | [OWASP LLM01 Prompt Injection](https://genai.owasp.org/llmrisk/llm01-prompt-injection/) |
| plan 1 goal, context, constraints, done criteria | [OpenAI Codex best practices](https://developers.openai.com/codex/learn/best-practices) |
| plan 2, design 1 and 2 non-goals, alternatives, trade-offs | [Design Docs at Google](https://www.industrialempathy.com/posts/design-docs-at-google/) |
| plan 6 pre-mortem | Klein 2008, doi:10.1109/EMR.2008.4534313 |
| plan 8 and 9 right-sizing, the four elements of delegation | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| design 3 start with the simplest option | [Anthropic: Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) |
| design 4 decision records (ADR) | [Nygard 2011](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) |
| design 5 hide the implementation behind an interface | Parnas 1972, doi:10.1145/361598.361623 |
| design 9 usability, accessibility | [NN/g 10 Usability Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), [WCAG 2.2](https://www.w3.org/TR/WCAG22/) |
| coding 3 one purpose per change | [Google eng-practices: Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html) |
| coding 4 verifying that a package exists | Spracklen 2025 (arXiv:2406.10279): share of recommended packages that do not exist, at least 5.2% for commercial models and 21.7% for open-source models |
| coding 6 no tampering with tests | Zhong 2025, ImpossibleBench (arXiv:2510.20270) |
| coding 7 hypothesis-driven debugging | [Google SRE: Effective Troubleshooting](https://sre.google/sre-book/effective-troubleshooting/) |
| research 2 and 3 start broad, primary sources first | [Anthropic: multi-agent research system](https://www.anthropic.com/engineering/multi-agent-research-system) |
| research 4 scrutinizing the source | [Caulfield 2019, SIFT](https://hapgood.us/2019/06/19/sift-the-four-moves/) |
| research 9 checking for retractions and corrections | [Crossref and Retraction Watch](https://www.crossref.org/blog/news-crossref-and-retraction-watch/) |
| research 10 search log | PRISMA 2020 (doi:10.1136/bmj.n71), PRISMA-S (doi:10.1186/s13643-020-01542-z) |

Added as common practice, without a source: core A.8, E.2, E.5, E.6; plan 3, 5, 7, 10; design 6, 7, 8; coding 1, 10, 12; research 1, 5, 6, 11, 13; present 1 to 3, 5 to 7, 9.
Taken from the author's other standards: plan 4, 11; design 10; coding 5, 8, 9; research 7, 8, 12; present 4, 8.
Added in 0.2.4 at the author's request, after this skill judged its own rules: core A.10 (no praise, no unsupported intensifiers), the three verdict marks in E.2 (three values, like the labels Supported, Refuted and NotEnoughInfo of FEVER, Thorne 2018, arXiv:1803.05355) with their colors in the host's report, `fixed:` and `Decision needed:`. Core A.11 (a terse voice in answers that the host and later rounds read, not in the host's report) was added at the author's request after the caveman project (github.com/JuliusBrussee/caveman, Apache-2.0; the wording is AiTF's own) and the CAVEWOMAN study (Adeyemi et al. 2026, arXiv:2606.24083): there, shorter answers cut cost on most models, and shorter prompts raised cost and lowered accuracy, so AiTF shortens neither its rules nor its prompts.

## Install and first setup

You need bash (macOS, Linux; on Windows, WSL or Git Bash) and the official CLIs of at least two of the AIs you want to use (`claude`, `codex`, `agy`).

### 1. Install

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh` puts the skill into every CLI it finds on this computer, then shows the connection status and the role table. It deletes nothing; run it again to update.

| Where you use it | As a skill (what `install.sh` does) | As a plugin |
|---|---|---|
| Claude Code (terminal, the Code tab of the desktop app) | Copies to `~/.claude/skills/aitf` and `~/.claude/commands/`. Commands are short, like `/deep_research` | In a terminal: `claude plugin install aitf --marketplace arer90/AiTF`. Command names take the form `/aitf:deep_research` |
| Codex CLI | Copies to `~/.codex/skills/aitf` | `codex plugin marketplace add arer90/AiTF`, then `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | Installed as a plugin only | `agy plugin install <downloaded folder>` |

- On any one host, install either the skill or the plugin, not both. With both, the same skill shows up twice. When `install.sh` finds the aitf plugin in Codex, it does not copy the skill there; a copy made earlier stays until you remove it.
- Codex in the ChatGPT desktop app uses the same `~/.codex`, so it should work, but this has not been tested.
- It does not work in the **chat apps (web, mobile)** of ChatGPT, Claude or Gemini. This skill uses the CLIs on your computer and their logins, and a chat app cannot run commands on your computer.
- If the host runs commands inside a sandbox, you have to approve running `aitf.sh run` outside the sandbox, because the peers need the network and their own login credentials.

### 2. First setup

The first time you use `/deep_research` or `/deep_judge`, setup runs first. To run it on its own, use `/deep_setup` (in Codex and Antigravity, `aitf setup`).

1. **Connections**: a table shows which CLIs are installed and logged in (`aitf.sh detect`). Where you are not logged in, you run the command shown in the table yourself (`claude auth login`, `codex login`, `agy login`). The AI never enters a password or verification code for you.
2. **Roles and models**: it asks, one role at a time, which AI, model and effort to use for leader, coder, researcher and presenter, and saves the answers (`aitf.sh set`). You can add more roles.
3. **Connection test**: it sends one short call per setting and checks the reply (`aitf.sh ping`). If a call fails, it shows why.

The settings are saved in one place, `~/.config/aitf/roles.conf`, and all three hosts read the same file, so you only do this once.

## Script

```text
aitf.sh detect                        which CLIs are installed and logged in
aitf.sh roles [dir]                   who plays which role
aitf.sh set <role> <provider> [model] [effort]   change a role in your settings (every project)
aitf.sh set rules.<role> <topic> ...  change the rule topics a role receives
aitf.sh ping [role ...]               connection test: one short call per setting
aitf.sh ping --quiz [role ...]        10 questions with fixed answers per setting, graded by code
aitf.sh rules <role> [dir]            the rules that role receives
aitf.sh ask <role> <prompt> <answer>  one call
aitf.sh run <dir>                     call every <role>.prompt.md in the folder at the same time
aitf.sh pack <dir> [title]            anonymize the answers as A, B, C and bundle them
aitf.sh fig <run-dir>                 draw a run as a Mermaid flowchart, from its records
aitf.sh figbrief                      figure instructions for a run's last document: journal figures or Mermaid
aitf.sh render <document>             draw the aitf-fig blocks of a document as PDF, SVG and PNG
```

`run` prints one line per role: `ok` or `FAILED`, the provider, model and effort, and the bytes sent and received. For a failure it shows the last line of the CLI's log that names an error, a limit, a denial or a timeout (else the last line), and the path of the log.

`ping --quiz` is a floor test of a setting: one call with 10 questions that have fixed answers, without rules, with search off, in an empty folder of its own. Code grades each reply line as a whole (correct, wrong, missing, or format: the right value with quotes, bold, another case or out of item order) and prints the counts with the system, CLI version, setting and time limit; a call is `ok` only when all 10 are correct and no other line came back. The counts hold for that computer and setting only and rank nothing. No other command reads the quiz files, and paid settings are skipped.

When a new model or a new CLI version arrives, check it before relying on it: `aitf.sh ping --quiz <role>` for the floor; in Claude Code, `/doctor prompt-audit ~/.claude/skills/aitf` for rule text written for older models; and one judge run for each rule you change, because the quiz does not test the rules.

| Environment variable | Meaning |
|---|---|
| `AITF_TIMEOUT` | Time limit per call, in seconds. Default 1200 |
| `AITF_SEARCH=0` | Web off: Codex web search and the web tools of Claude peers. Antigravity's web search stays on. On by default |
| `AITF_WRITE="coder"` | Lets that role edit files in the project folder directly. Codex only; read-only by default |
| `AITF_READ=all` | Lets Codex peers read files outside the project folder too and run tools installed outside the system folders (Codex's older read-only sandbox). By default they are limited to the project folder and the system folders |
| `AITF_SECRETS=allow` | Sends a prompt even though it holds key-shaped text. By default such a prompt is not sent and the role fails |

| Provider | Access | Call |
|---|---|---|
| `claude` | Login | `claude -p`, read and web tools only |
| `codex` | Login (ChatGPT) | `codex exec` with a read-only permission profile, without your `config.toml`, plugins and apps |
| `agy` | Login (Google) | `agy --print --sandbox`, file writes and commands denied |
| `ollama` | Local. A model tagged `cloud` runs on ollama.com and is paid | `ollama run <model>`, without word-wrap codes, and without the thinking text on Ollama 0.9.0 or later |
| `gdr` | Paid API | Gemini Deep Research (`gemini-api`) |

What a peer can do on your computer when `aitf.sh` calls it:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| Read files | Inside the project folder only | The project folder and the system folders that tools need. Also outside them, such as the home folder, in write mode (`AITF_WRITE`) or with `AITF_READ=all` | Inside the project folder only. A read anywhere else ends the call with no answer |
| Write files | No | No. In write mode (`AITF_WRITE`), the project folder and temporary folders | No |
| Run commands | No | Yes, in Codex's sandbox: no file writes, no network. Only tools in the system folders and those that come with Codex run. Others, such as Homebrew's, run only in write mode or with `AITF_READ=all` | No |
| Web | Search and opening pages | Search | Search only, it cannot open a page |
| Your MCP servers | Not loaded | Not loaded | Not checked |

These limits are set with each CLI's own permission features and were checked on the versions listed under Tests. If your own CLI settings allow more (for example a read rule in your Claude Code settings), a peer may be able to do that much more. Codex peers do not read `~/.codex/config.toml`, so a `codex` role with no model uses Codex's default model. The read limit of Codex peers uses Codex's [permission profiles](https://learn.chatgpt.com/docs/permissions), which Codex marks as beta, and git inside such a peer runs without your global git config. If a Codex peer does not start or cannot run commands on your system, set `AITF_READ=all`.

Project settings: a `claude` peer reads only your user settings (`--setting-sources user`), so a project's `.claude` settings (hooks, `env`), its `CLAUDE.md` and `.claude/rules`, and its skills, commands and subagents do not reach it. Put the project instructions a peer needs into its prompt with `@include`. A `codex` peer does not load a project's `.codex` settings or start its MCP servers, even in a project you trusted in Codex. Antigravity loads a workspace's hooks (`.agents/hooks.json`) once you trust that folder in Antigravity; whether an `agy` peer runs them was not checked.

## Tests

```bash
bash tests/test.sh
```

It checks `aitf.sh` and `install.sh` with stub CLIs (375 checks, no AI is called; the 41 that need matplotlib run only where Python 3 has it, and the GitHub Actions workflow does not install it). It also checks that the shipped files contain no e-mail address, home folder path, UUID or API-key-shaped string. On every push and pull request, GitHub Actions runs these tests on macOS, Linux and Windows (Git Bash), and shellcheck on Linux.

Checked with the real CLIs (2026-12-11, macOS 27.2.1, bash 3.2.57, Claude Code 2.1.341, Codex CLI 0.175.0, Antigravity CLI 1.5.28, and 1.5.29 from the 0.2.2 row on):

| Test | Result |
|---|---|
| `/deep_judge`, the Claude Opus session is the leader | Opinions → anonymous evaluation → verdict, 138 s. The verdict on a calculation question (positive predictive value 26.9%) matched a separate recalculation |
| `/deep_judge`, the leader called as a peer (the session runs Sonnet) | 3 Opus calls (opinion, evaluation, verdict), 195 s |
| `/deep_research` without cross-evaluation (`quick`) | Research → verdict → report, 216 s |
| `/deep_research` with cross-evaluation | 493 s. When Codex failed because of its usage limit partway through, the host handed that role to a Claude peer and reported it |
| Codex as the host | Round 1 only: the Claude and Gemini peers answered |
| Antigravity as the host | Round 1 only: the Claude and Codex peers answered |
| Write mode (`AITF_WRITE=coder`) | In a temporary git repository, Codex fixed a one-line bug and the tests passed |
| `install.sh`, `detect`, `ping` | Installed into the three CLIs, showed the login status, showed the reason for a failed call (Codex limit) |
| `/deep_setup`, `/model_change` | In a new Claude Code session: connection table → role questions → save → connection test. `/model_change` saved only the roles given. In Antigravity, `aitf setup` showed the connection table and the role table (saving was not tested) |
| Plugin install | Claude Code and Codex: installed from this GitHub repository, confirmed that the skill files matched the repository, then removed. Antigravity: installed with `agy plugin install` |
| What peers can reach (0.2.2) | In a test folder with marker files: the Claude peer read the file inside, was refused the files outside (a path in a temporary folder, a path under the home folder, a symbolic link, a file search), and opened a web page. The Antigravity peer read the file inside; its calls that tried to read outside (the same paths and the link) ended with no answer; its 4 attempts to create a file (file tool and shell, inside and outside) and its shell commands were refused; its web search worked. The Codex peer read the file inside and the files outside (temporary folder, home folder); its attempts to create a file (inside and outside) and a network request from the shell were refused; its web search worked; it listed no MCP tool (with `--ignore-user-config` alone, MCP tools from plugins and apps were still there). Write mode was checked again |
| What a Codex peer can read (0.2.3) | In a test project under the home folder: the Codex peer read the files inside and ran `git log`; it was refused a file outside the project, a symbolic link to that file, a listing of the home folder, a file in a temporary folder and an image outside the project (image viewer); it could not create a file (shell and patch tool) or reach the network from the shell; its web search worked. A tool installed by Homebrew did not run under the same limits (checked in Codex's sandbox, without an AI call). In write mode Codex edited a file, and read the file outside the project |
| Full `/deep_judge` with the default roles (0.2.3) | A claim about a short Python function, with Claude Opus called as a peer leader: 3 AIs, 7 calls, all answered, 229 s (opinions → anonymous evaluation → verdict). Every claim in the verdict held when the host ran it in Python 3.9 and 3.14, and the score table matched a recalculation. Under the 0.2.3 limits the Codex peer read the file, ran Python and searched the web |
| Labels, paths and the coder's effort (0.2.4) | The records of that run were packed again with `aitf.sh pack`: before, the absolute path of the project stood 18 and 15 times in the files passed on in the two rounds, and each AI had a different label in each round; after, 0 times, with the same label in both rounds. `ping` of the Codex `coder` role: Codex recorded the effort `high`, where the two Codex calls of that run had none |
| Marks and languages (0.2.4) | The same three claims (one true, one false, one that cannot be checked) in English, Korean, Japanese and Chinese, each sent to Claude Sonnet, Codex (effort low) and Antigravity with the core rules only and web search off: 12 calls, all answered, 20 to 22 s per language. In all 12 answers the three marks were in English with their color dots, in the order AFFIRM, REJECT, HOLD; AFFIRM and REJECT carried `[INFERRED]`, HOLD carried its reason, and the answer was in the language of the request. The 9 answers that were not in English each had a legend line; its words differed between the AIs. 98,913 B sent, 5,343 B received. Measured with the earlier marks (`[+ AFFIRM]`, `[- REJECT]`, `[? HOLD]` with color dots), not again with the words APPROVE, REJECT and HOLD |
| Figures (0.2.4) | The three claims above in one request in Korean, with the `FIGURES` line that `fig` adds, sent to Claude Opus, Codex (effort low) and Antigravity with web search off: 3 calls, all answered, in 10, 12 and 44 s. Each answer had one Mermaid figure with a caption line under it, every label in double quotes, and the three marks in the figure with their color dots. A Mermaid renderer (mermaid.ink) drew all 3 figures and the `process.md` that `aitf.sh fig` made from the record of that run (HTTP 200; a figure broken on purpose got 400). 32,883 B sent, 3,547 B received. Measured with the earlier marks, like the row above |
| Journal figures (0.2.4) | On macOS with Python 3.14.4 and matplotlib 3.10.8, `render` drew the test figures (one panel 120 mm wide; three panels with all 9 glyphs, 183 mm wide) as PDF with embedded fonts and no raster image, SVG with text from 5 to 8 pt, and PNG; it refused a figure wider than its `width` and named the width needed. With matplotlib hidden, `detect` and `figbrief` gave the Mermaid form, `render` said what to install, and the tests passed with the 41 checks that need matplotlib skipped. On 2026-12-12, one made-up request in Korean with the `figbrief` output went to Codex (effort low) with web search off: answered in one call, 14 s, 11,688 B sent, 1,423 B received. Its `aitf-fig` block drew on the first try (89 x 65 mm, no `check` line), with one card for each of the five steps, each with its numbers and units. Korean letters in the bold card titles were drawn in the regular weight: matplotlib found only the regular face of Apple SD Gothic Neo |
| Icons (0.2.4) | All 300 icons drew inside their view boxes (test), and on a sheet of all of them they looked as in their sets, holes included (by eye). A name that is not there gave a `check` line with the close names. On 2026-12-12 the same made-up request went to Codex again (effort low, web search off) with the new brief: answered in one call, 16 s, 11,892 B sent (204 B more), 1,486 B received. Its block put the five steps in one row with `badge=1` to `badge=5` and `width 183`, and drew on the first try (183 x 21 mm, no `check` line), but it used no icon. A second call, after the icon became its own instruction line in the brief (same request, 16 s, 11,958 B sent, 1,524 B received), put an icon on each of the five step cards (microphone, filter, waveform, folder, document); every name was found, and the block drew on the first try (183 x 33 mm, no `check` line). A third call, after the line asked for a plain English noun from the step itself, with `icon=intent` and `icon=reply` among its examples (same request, 17 s, 12,218 B sent, 1,512 B received), used those two names on the intent and reply steps instead of folder and document, but named step 3 `encoder`, which the set does not have: four icons and one `check` line (183 x 33 mm). Both examples name steps of the test request, so this call does not show how the line works on another subject |
| Project settings and `ollama` output (0.2.4) | On 2026-12-12. In a test project whose `.claude/settings.json` had two hooks that write a marker file, `ping` of a `claude` role (Claude Haiku, 31 B sent, 3 B received) ran both hooks before this change and neither after it. `codex exec` with `--ignore-user-config`, as Codex peers are run (no AI call: the model provider pointed at an unused local port) did not load the project's `.codex/config.toml` or start its MCP server, even with the project marked trusted; without `--ignore-user-config` it did both. The same 7,890 B prompt to a local `deepseek-r1:1.5b` (Ollama 0.21.0) gave 60 lines before, with the thinking text and 10 lines of cursor codes, and 18 lines with neither after (442 B, 6 s, the correct answer) |
| Quiz and Codex search off (0.2.4) | On 2026-12-12, macOS arm64. `ping --quiz` gave `correct 10` to codex gpt-6.2-astra (Codex 0.175.0) and claude opus (Claude Code 2.1.341); agy stopped with its quota error. Codex's docs say that without `--search` Codex keeps a cached web search, so `AITF_SEARCH=0` now also sends `web_search="disabled"`: Codex 0.175.0 takes it (the quiz call above ran with it), and that the tool is then gone rests on the docs. |

The first 7 rows of the table were run on an early 0.2.0 build and have not been run again since. Later changes were checked with the offline tests and the rows after those. For 0.2.1, of those, only `install.sh`, `detect` and `ping` were run again; for 0.2.2, only `ping` and the 0.2.2 row; for 0.2.3, only `ping` of the Codex `coder` role, the 0.2.3 row and the full `/deep_judge` row; for 0.2.4, only `ping` of the Codex `coder` role and the 0.2.4 rows.

Not checked: real calls to `gdr` and to `ollama` models tagged `cloud`, what `detect` shows when logged out (both tested with stub CLIs only), the ChatGPT desktop app, real AI calls on Linux and Windows, a full run in a language other than Korean (the language check above was one call per AI and language), whether an Antigravity peer can use MCP servers set up in Antigravity (none was set up on the test computer), whether the limits above hold on other CLI versions, whether the read limit of Codex peers works on Linux and Windows (it was checked on macOS only). Also not checked: `fig` in a full run of each mode (the check above was one call per AI), and how the chat window of each host shows the figures. For journal figures, also not checked: fonts on Linux and Windows (without Arial, Helvetica, Liberation Sans or Arimo, the renderer uses DejaVu Sans), whether Claude and Gemini peers follow the `aitf-fig` format, and the repair call after a `FAILED` line.

## Limitations and cautions

- The Deep research features of the ChatGPT app and the Gemini app cannot be called from a CLI. Pass a report you got from the app with `+file <path>`, or use the paid API (`gdr`).
- It does not drive chat web pages with browser automation to collect results. It calls the official CLIs only.
- What a peer reads, and your prompt, go to that peer's service, and prompts and answers are saved as they are in `.aitf/`. `aitf.sh` does not send a prompt that holds key-shaped text (an API key, a private key), but it cannot recognize other secrets or personal data. Do not use it in a folder with sensitive material, and do not put personal data or secrets in a prompt. What each peer can reach is in the table under Script.
- Antigravity peers can search the web but cannot open a page: opening one took a shell command, and commands are denied. Give work that needs the full text of a source to a Claude role.
- Use login-based calls within each service's terms and usage limits. Every call uses up part of that subscription's allowance.
- About 9,100 to 10,700 bytes of rules are prepended to every call (default roles). Measured with one Claude Haiku call per version, the leader's rules take 1,177 fewer input tokens in English than in Korean, and 759 fewer once the marks and A.10 are added; other vendors' tokenizers were not measured. Codex used 4,292 to 33,666 tokens per call (measured in the tests above, with the Korean rules; less with web search off), and reported 2,633 to 18,095 tokens per call in the language check (web search off, effort low).
- Using several AIs takes many tokens. Anthropic has said that its multi-agent system uses about 15 times the tokens of a chat. Do not use it for simple questions.
- `gdr` costs about $1-3 per task, as estimated in Google's documentation (https://ai.google.dev/gemini-api/docs/deep-research).
- An `ollama` model tagged `cloud` (for example `deepseek-v4-pro:cloud`) does not run on your computer: the prompt goes to ollama.com and the use is billed to your ollama.com account. `roles` lists it under `paid:`, `ping` does not call it, and the host asks before a run that uses it.
- The rule files are in English (in Korean up to 0.2.3). They tell the AIs to answer in the requester's language and to keep the marks in English; the Tests table has the check with single calls in four languages. To use rules in another language, put files with the same names in `~/.config/aitf/rules/`.
- Login is checked by whether each CLI's status command succeeds (`claude auth status`, `codex login status`, `agy models`). Check the real connection with `ping`.
- It was built on macOS, and real AI calls were tested there. Linux and Windows (Git Bash) are covered by the automated tests (stub CLIs) only. In Git Bash, a project path that an AI writes in the Windows form (`C:\...`) is not replaced by `./`.
- Health Icons are drawn with thinner lines than Material Symbols, so a figure that uses both shows two line weights.

## License

MIT. See [LICENSE](LICENSE). The icons in [skills/aitf/fig/icons.json](skills/aitf/fig/icons.json) keep their own licenses: Material Symbols by Google under the Apache License 2.0 ([LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt)) and Health Icons by Resolve to Save Lives under CC0 1.0 ([LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt)). AiTF converted them to path data.

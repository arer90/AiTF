# AiTF

**English** | [한국어](README.ko.md) | [日本語](README.ja.md) | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF (AI Task Force) is a skill and plugin. It gives one request to several AIs at the same time, each in its own role. They answer without seeing each other, evaluate each other's answers without names, and a leader AI gives the verdict.
You can start it from Claude Code, Codex (ChatGPT) or Antigravity (Gemini). It calls each vendor's official CLI with your **login (subscription)**. Local models and paid APIs are optional.

## Features

| Command (Claude Code) | What it does |
|---|---|
| `/hyper_research <topic>` / `/hyper` | Hyper Research → cross-evaluation → leader verdict → presenter report |
| `/aitf judge <target>` | Discussion and verdict with the AIs you have: individual opinions → mutual evaluation and rebuttal → leader verdict. The target can be a question, claim, plan, design, code or document |
| `/aitf task <task>` | Building with split roles: plan → implementation and research → review → summary |
| `/aitf change [what to change]` | Changes any setting: the AI, model and effort of a role, new roles (local models, web deep research), the rule topics of a role, or takes a setting out. Without arguments it is the full setup: connected AIs → AI, model and effort per role → connection test. On first use it runs before anything else |

Hyper Research (Hyper) is AiTF’s multi-AI workflow. Deep Research in ChatGPT or Gemini and Research in Claude are native tools. Asking for one of those tools alone does not start Hyper.

- **Roles**: leader, coder, researcher and presenter, plus any role you add. Each role can be any AI, model and effort.
- **Independent answers, anonymous review**: in the first round no AI sees another's answer. The answers are then evaluated as A, B, C, and no AI receives its own.
- **Verdict by evidence**: the rules tell the leader to settle disputed points by checking the original sources, not by majority vote.
- **Records**: every prompt and answer of a run is saved in `.aitf/`. If that folder has no `.gitignore`, `aitf.sh` writes one that keeps them out of git.
- **Limited peers**: peers are read-only by default, and each call has a time limit. Web search can be turned off for Claude and Codex peers, and a prompt that holds key-shaped text is not sent.
- **Usage limits**: a peer that reports a usage or rate limit shows `LIMIT`. You choose whether to go on with the answers that came in, give its role to another AI, or wait.
- **Figures on request**: the word `fig` asks the AI that writes the last document for up to 2 figures: journal figures (PDF, SVG, PNG) or Mermaid figures.

## Quick start

You need bash (macOS, Linux; on Windows, WSL or Git Bash) and the official CLIs of at least two of the AIs you want to use (`claude`, `codex`, `agy`).

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

Then run a command, for example `/aitf judge <question>`. On first use, setup runs first.

The call is the same on every host: `aitf <mode> <request>`, where `<mode>` is `research`, `judge`, `task` or `change`.

| Host | How to call |
|---|---|
| Claude Code | `/aitf <mode> <request>`, or the commands above |
| Codex CLI and IDE extension | `$aitf <mode> <request>`, or pick `aitf` from `/skills` |
| Codex in the ChatGPT desktop app | Type `@` and pick `aitf` |
| Antigravity | `/aitf <mode> <request>` |

Naming the skill in words also works: `use the aitf skill for judge: <target>`, `aitf change`, `aitf change leader=claude:sonnet`. Of the calls in the table, only those for Claude Code were run. The calls for Codex and Antigravity are from their documentation ([Codex](https://developers.openai.com/codex/skills), [Antigravity](https://antigravity.google/docs/skills)); in the tests, both were called by naming the skill in words.

## Frontier (optional)

In Claude Code, Codex or Antigravity, use `aitf frontier on`, `aitf frontier off` or `aitf frontier status` from the project root. The default is off. The project choice lives in `.aitf/frontier`. A request such as `aitf judge frontier=on Review this plan` overrides it once.

Frontier asks for user benefit, precedent and failure conditions, independent objections and a reversible trial. It adds prompt text within existing roles and permissions. It does not launch a native research service. Preview without calling providers (set SH to the script path).

```bash
SH="/absolute/path/to/AiTF-Frontier/skills/aitf/scripts/aitf.sh"
bash "$SH" frontier status
bash "$SH" frontier on
AITF_FRONTIER=off bash "$SH" rules leader
bash "$SH" frontier off
AITF_FRONTIER=on bash "$SH" rules leader
```

## Project controls and input costs

In chat use `aitf init` to record or resume a goal and `aitf model` to inspect project roles. For terminal use set SH as above and run from the project root. These examples use an existing round.

```bash
bash "$SH" init "Compare options under the stated budget. Include evidence and remaining risks."
bash "$SH" init
bash "$SH" model
bash "$SH" model reviewer codex -
bash "$SH" preview .aitf/demo/r1
AITF_MAX_BYTES=40000 bash "$SH" preview .aitf/demo/r1
AITF_REVIEW=ring bash "$SH" pack .aitf/demo/r1
bash "$SH" reuse .aitf/demo/r1 reviewer
bash "$SH" cite source.txt "DOI or PMID" "exact passage"
```

- Init creates .aitf/goal.md once. Keep private details out of shared prompts. A project model override uses the existing CLI account.
- Preview counts assembled input bytes including rules and files without contacting a provider. Apply the same AITF_MAX_BYTES to run or ask to block oversized inputs before dispatch. Each command has its own limit. Output, tools, retries, service wrappers and billing are outside this limit. Bytes are not tokens.
- Full review is the default. Ring assigns one peer per answer and keeps the full leader packet. Use it only when every author can review. Retain full review for high-stakes work.
- Reuse checks input equality only. Revalidate dates, sources and model changes. Cite checks an identifier and single-line passage in a local text file. Read the original before attributing support.

## Details

### Roles

| Role | Default AI | What it does | Rules it receives |
|---|---|---|---|
| `leader` | Claude Opus (`claude opus`) | Plan, independent review, final verdict | core + plan + design |
| `coder` | Codex (`codex gpt-6.2-astra high`) | Implementation, calculation, reproduction | core + coding + design (+ experiment for experiments) |
| `researcher` | Gemini (`agy gemini-4-neon-high`) | Source research | core + research |
| `presenter` | Codex (`codex gpt-6.2-astra medium`) | Writes the report from the verdict | core + present |

When the default AI of a role is not installed, the next one in its list plays it: with only Codex (ChatGPT) every role is Codex, with only Antigravity (Gemini) every role is Gemini, and Claude fills in for a missing Codex or Antigravity. With one AI only, the cross-evaluation checks that AI against itself. For local models only, `aitf change` sets every role to an `ollama` model; local models have no web search, so their claims rest on what they know and on the files you give.

The AI you are using right now is the **host**. The host plays only the roles whose provider and model both match its own, and calls the others through `aitf.sh`.
If the leader is not the host, the host only coordinates the run and gets the verdict from a call to the leader.

Example: if the Claude Code session runs Opus, that session is the leader. With any other model, the leader becomes a `claude -p --model opus` call.
To make the session itself the leader, switch with `/model opus`, or set `leader = claude` so that any model matches. Only when the session is the leader can the leader use that session's connectors (PubMed and so on).

#### Changing roles

- **This run only**: say it in words (`use claude sonnet for coding`) or pass arguments: `/aitf judge <target> coder=claude:sonnet:high -agy`
- **From now on**: change it directly, as in `/aitf change coder=codex:gpt-6.2-astra:high`; choose everything again with `/aitf change`; change it in a terminal (`aitf.sh set coder codex gpt-6.2-astra high`); or write only the lines to change in a file: `~/.config/aitf/roles.conf` (every project) or `./.aitf/roles.conf` (this project).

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

`/aitf change` changes **the AIs that play the roles** (including the leader that gives the verdict). The model of the host you are talking to is changed in that app's own model menu.

### How a run goes

| Step | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | The leader fixes the question, scope and as-of date, and splits it into sub-questions | Sets 3 to 5 criteria for the verdict |
| 2 | Research, calculation and the leader's independent review run at the same time, without seeing each other | Each AI gives its opinion without seeing the others |
| 3 | The AIs evaluate each other's answers, anonymized as A, B, C (skipped with `quick`) | The AIs evaluate each other's anonymized opinions, and each keeps or changes its position |
| 4 | Leader verdict `verdict.md`: disputed points are settled by checking the original sources | Leader verdict `verdict.md`: minority opinions are kept |
| 5 | Presenter report `report.md`, which the leader checks against the verdict | |

Results are kept in `.aitf/<date-time>-<topic>/` in the folder where you ran it. You can read everything: the prompts sent (`*.sent.md`), the answers received (`*.answer.md`) and who had which label (`pack/labels.tsv`). An AI has the same label in every round of a run. Where an answer gives the project folder as an absolute path, `./` stands in its place in the answer file of each AI that was called and in every copy passed on to the other AIs.
These records contain the prompts and answers as they are, so `aitf.sh` writes `.aitf/.gitignore` to keep them out of git (an existing one is left alone). The project settings `.aitf/roles.conf` and `.aitf/rules/*.md` can still be committed.

The research behind this design is in [REFERENCE](REFERENCE.md).

### Figures

Figures are off by default. Add the word `fig` to a request to turn them on for that run, for example `/aitf judge fig <target>`.

- **In the result**: the last document of the run (the verdict in judge mode, the report in research mode, the summary in task mode) gets up to 2 figures, each with a one-line caption. A figure shows only what the text states. This is an instruction to the AI that writes the document, so a model can leave a figure out or write one that cannot be drawn. The last line of `aitf.sh detect` shows which of two kinds this computer gets:
  - **Journal figures**, when Python 3 has matplotlib (`python3 -m pip install matplotlib`; `AITF_PYTHON` names another Python). The AI writes a short `aitf-fig` block with no coordinates, sizes or styles (example below), and `aitf.sh render <document>` draws it locally into `figures/` beside the document: vector PDF and SVG with text kept as text, and 300 dpi PNG.
    - Sizes follow [Nature's artwork guide](https://www.nature.com/nature/for-authors/final-submission): 89 mm (one column) or 183 mm (page width), Arial or Helvetica, text 5 to 7 pt (smaller sub- and superscripts in math), panel letters 8 pt bold.
    - Text never shrinks: a figure that does not fit fails and names the width it needs.
    - `render` also flags a number not in the text, an arrow crossing a part and a character no font has; the author fixes the block once.
    - Cards and boxes can show one of 300 icons from Material Symbols and Health Icons, named by a plain English noun (`icon=microphone`) and drawn as vector paths from [fig/icons.json](skills/aitf/fig/icons.json). `render` flags an unknown name and lists any close ones.
    - Emoji cannot be drawn, so a verdict mark is its word on a green, red or orange part.
  - **Mermaid figures** otherwise. A verdict mark in a figure is its word.
- **Of the run**: `process.md` in the run folder, drawn from the records by `aitf.sh fig <run-dir>` without calling an AI. One box per call: role, AI, `ok` (green) or `FAILED` (red), bytes sent and received, seconds. A dashed arrow joins consecutive calls of one role in a round, such as a failed call and its replacement. A grey box is an answer the host wrote itself in a round folder. What the host did outside the round folders is not drawn.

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

### Built-in rules

`aitf.sh` prepends the rules to every call: `core` always, the others by role.

| File (`skills/aitf/rules/`) | Contents |
|---|---|
| `core.md` | A response principles, B-0 the 4 reasoning and engineering principles, B workflow, E evaluation and verdict (with the verdict marks), S safety |
| `plan.md` | Goals, non-goals and done criteria, pre-mortem, reversible decisions, right-sizing |
| `design.md` | Short design docs, comparing alternatives, ADRs, boundaries first, designing for failure, UI and study design |
| `coding.md` | Read before writing, checks first, small changes, verifying that packages exist, no tampering with tests, hypothesis-driven debugging |
| `experiment.md` | Fixed run conditions, leakage checks first, fair comparisons and ablations, no picking favourable seeds, tolerances set before results, finding the first divergence, reproduction verdicts |
| `app-chatgpt.md`, `app-gemini.md`, `app-claude.md` | Optional app-only sentences for `web` roles. Not sent unless you add the topic, so that every app answers the same question |
| `research.md` | Fixing the question, primary sources, cross-checking, counter-evidence, reporting statistics, search log |
| `present.md` | Nothing beyond the verdict, conclusion first, keeping tags and sources |

To change a rule file, put a file with the same name in `~/.config/aitf/rules/` (user) or `./.aitf/rules/` (project). The topics for each role are set by the `rules.<role>` line in `roles.conf`.

Where each added rule comes from is in [REFERENCE](REFERENCE.md).

Rules are instructions delivered in the prompt, so a model can break them. Anything that must hold without exception should be enforced with each tool's permission settings or hooks (this follows the distinction made in the [Claude Code documentation](https://code.claude.com/docs/en/best-practices)).

#### Marks in the answers

A verdict on a claim is agree, disagree or hold, written in the answer's language, with a confidence band and its basis (core A.13: high 80-95%, medium 50-80%, low below 50%). The evidence tags stay in English, with a one-line legend in the answer's language. In the verdict, the report and the host's answer, each AI has a color mark next to its name (claude 🟠, codex 🟢, agy 🔵, ollama ⚪, gdr 🟣; a web role or a second model takes the next free one of 🟡 🔴 🟤 ⚫ 🟦 🟩 🟧), and the AI evaluation (positions, scores) has its own heading. Marks are never in prompts or packs, so the evaluation stays anonymous. `core.md` also rules out praise, flattery and any intensifier that the answer's evidence does not support (A.10).

| Mark | 한국어 | 日本語 | 简体中文 | Meaning |
|---|---|---|---|---|
| agree | 동의 | 同意 | 同意 | The evidence supports the claim |
| disagree | 부정 | 否定 | 否定 | The evidence contradicts the claim |
| hold | 보류 | 保留 | 待定 | No verdict. The reason follows: `no evidence`, `cannot check` or `disputed` |
| `[MEASURED]` | 측정됨 | 実測 | 实测 | Checked directly: code was run, or the original source or the data was read |
| `[INFERRED]` | 추론됨 | 推論 | 推理得出 | Derived by logic |
| `[SPECULATED]` | 추측됨 | 推測 | 猜测 | Unverified hypothesis, with a way to verify it. Alone it cannot carry agree or disagree |
| `fixed:` | 수정함 | 修正済み | 已修正 | Not a verdict: the author corrected its own draft |
| `Decision needed:` | 확인 필요: | 要確認: | 需确认: | Not a verdict: what the user has to decide, at the top of the answer |

Agree and disagree come with `[MEASURED]` or `[INFERRED]`. In a verdict the claims are ordered agree, disagree, hold. The Japanese and Chinese words in the table were not reviewed by a native speaker. A rule file in `~/.config/aitf/rules/` or `./.aitf/rules/` replaces the shipped one, so a file you put there earlier still has the older marks and words (`APPROVE`, `[+ AFFIRM]`, `확인 필요:`, `[측정됨]`).

#### What the script enforces and what is only an instruction

- **Enforced by `aitf.sh` and the CLIs' permission settings**: the time limit per call (`AITF_TIMEOUT`), web off (`AITF_SEARCH=0`), peers that cannot write files and read only the project folder (table under Settings and providers), no MCP tools for `claude` and `codex` peers, a prompt with key-shaped text is not sent, file edits only with `AITF_WRITE`.
- **Instructions only, which a model can ignore**: short answers (core A.0, A.2, A.11), the maximum length that a prompt names in its OUTPUT line, the limit on rounds (one extra round in judge mode, two fix rounds in task mode), `quick`, the marks and their colors, no praise (A.10), the figures that `fig` asks for in the result.
- **Not there**: automatic shortening or summarizing of prompts and answers, and a cap on bytes or tokens. Answers are passed on whole: the skill tells the host never to retype or summarize an answer into a prompt. `aitf.sh run` prints the bytes sent and received per role; it does not count tokens.

### Install and first setup

`install.sh` puts the skill into every CLI it finds on this computer, then shows the connection status and the role table. To update, run `./AiTF/install.sh --update`: it gets the latest version with `git pull` and installs it. It removes only the command files of older AiTF versions (a file of your own with the same name stays) and never touches your settings. A plugin install is updated through that CLI's plugin manager.

The installer keeps legacy research shortcuts and existing commands, and warns if the Codex skill and plugin cache coexist.

| Where you use it | As a skill (what `install.sh` does) | As a plugin |
|---|---|---|
| Claude Code (terminal, the Code tab of the desktop app) | Copies to `~/.claude/skills/aitf` and `~/.claude/commands/`. Commands are short, like `/hyper_research` | In a terminal: `claude plugin install aitf --marketplace arer90/AiTF`. Command names take the form `/aitf:hyper_research` |
| Codex CLI | Copies to `~/.codex/skills/aitf` | `codex plugin marketplace add arer90/AiTF`, then `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | Installed as a plugin only | `agy plugin install <downloaded folder>` |

- On any one host, install either the skill or the plugin, not both. With both, the same skill shows up twice. When `install.sh` finds the aitf plugin in Codex, it does not copy the skill there; a copy made earlier stays until you remove it.
- Codex in the ChatGPT desktop app uses the same `~/.codex`, so it should work, but this has not been tested.
- It does not work in the **chat apps (web, mobile)** of ChatGPT, Claude or Gemini. This skill uses the CLIs on your computer and their logins, and a chat app cannot run commands on your computer.
- If the host runs commands inside a sandbox, you have to approve running `aitf.sh run` outside the sandbox, because the peers need the network and their own login credentials.

#### First setup

The first time you use `/hyper_research` or `/aitf judge`, setup runs first. To run it on its own, use `/aitf change` (in Codex and Antigravity, `aitf change`).

1. **Connections**: a table shows which CLIs are installed and logged in (`aitf.sh detect`). Where you are not logged in, you run the command shown in the table yourself (`claude auth login`, `codex login`, `agy login`). The AI never enters a password or verification code for you.
2. **Roles and models**: it asks, one role at a time, which AI, model and effort to use for leader, coder, researcher and presenter, and saves the answers (`aitf.sh set`). You can add more roles.
3. **Connection test**: it sends one short call per setting and checks the reply (`aitf.sh ping`). If a call fails, it shows why.

The settings are saved in one place, `~/.config/aitf/roles.conf`, and all three hosts read the same file, so you only do this once.

### Script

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

`run` prints one line per role: `ok`, `FAILED` or `LIMIT`, the provider, model and effort, and the bytes sent and received. A failure adds the CLI log's path and its last line that names an error, a limit, a denial or a timeout (else its last line). `LIMIT` means the CLI reported a usage or rate limit; its line shows the reset time if the CLI printed one. Prompt lines in the log do not count (codex logs the prompt). After a `LIMIT`, the host asks whether to go on with the answers in hand, give the role to another AI with the same prompt and time limit, or wait for the reset and call the role again before `pack`.

`ping --quiz` is a floor test of one setting: one call with 10 fixed-answer questions, no rules, search off, in its own empty folder. Code grades each reply line as a whole: correct, wrong, missing, or format (the right value with quotes, bold, another case or out of item order). It prints the counts with the system, CLI version, setting and time limit; a call is `ok` only when all 10 are correct and nothing else came back. The counts hold for that computer and setting only and rank nothing. No other command reads the quiz files, and paid settings are skipped.

When a new model or a new CLI version arrives, check it before relying on it: `aitf.sh ping --quiz <role>` for the floor; in Claude Code, `/doctor prompt-audit ~/.claude/skills/aitf` for rule text written for older models; and one judge run for each rule you change, because the quiz does not test the rules.

### Settings and providers

| Environment variable | Meaning |
|---|---|
| `AITF_TIMEOUT` | Time limit per call, in seconds. Default 1200 |
| `AITF_SEARCH=0` | Web off: Codex web search and the web tools of Claude peers. Antigravity's web search stays on. On by default |
| `AITF_WRITE="coder"` | Lets that role edit files in the project folder directly. Codex only; read-only by default |
| `AITF_READ=all` | Lets Codex peers read files outside the project folder too and run tools installed outside the system folders (Codex's older read-only sandbox). By default they are limited to the project folder and the system folders |
| `AITF_SECRETS=allow` | Sends a prompt even though it holds key-shaped text. By default such a prompt is not sent and the role fails |

| Provider | Access | Call |
|---|---|---|
| `claude` | Login | `claude -p`, read and web tools only; retries a failed request 3 times (`CLAUDE_CODE_MAX_RETRIES`, Claude Code's default 10) |
| `codex` | Login (ChatGPT) | `codex exec` with a read-only permission profile, without your `config.toml`, plugins and apps |
| `agy` | Login (Google) | `agy --print --sandbox`, file writes and commands denied |
| `ollama` | Local. A model tagged `cloud` runs on ollama.com and is paid | `ollama run <model>`, without word-wrap codes, and without the thinking text on Ollama 0.9.0 or later |
| `gdr` | Paid API | Gemini Deep Research (`gemini-api`) |
| `web` | Your subscription, in a browser | The deep research of the ChatGPT, Gemini or Claude website, run by you: `web_gemini = web gemini <model>`. AiTF prints the steps and the prompt to paste, the same one the researcher gets, and the role counts once you save the report |

In ChatGPT Work, ask AiTF to prepare the same question for all three sites. Enable the roles you want in the round’s `roles.conf`. Add a paid `gdr` role separately only with approval.

```ini
web_chatgpt = web chatgpt -
web_gemini = web gemini -
web_claude = web claude -
```

Open ChatGPT in Chat and choose + → Deep research. If missing, try Instant and reopen +. If tool search is available, search for “Deep research” and confirm the selection. In Gemini select Deep Research and start after reviewing the plan. In Claude enable web search and select Research. Paste each `<role>.sent.md` and save the finished report as `<role>.answer.md`. Missing tools stay `WAITING`. Never substitute an API or ordinary search result.

[ChatGPT](https://help.openai.com/en/articles/10500283) · [Gemini](https://support.google.com/gemini/answer/15719111) · [Claude](https://support.claude.com/en/articles/11088861)

What a peer can do on your computer when `aitf.sh` calls it:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| Read files | Inside the project folder only | The project folder and the system folders that tools need. Also outside them, such as the home folder, in write mode (`AITF_WRITE`) or with `AITF_READ=all` | Inside the project folder only. A read anywhere else ends the call with no answer |
| Write files | No | No. In write mode (`AITF_WRITE`), the project folder and temporary folders | No |
| Run commands | No | Yes, in Codex's sandbox: no file writes, no network. Only tools in the system folders and those that come with Codex run. Others, such as Homebrew's, run only in write mode or with `AITF_READ=all` | No |
| Web | Search and opening pages | Search | Search only, it cannot open a page |
| Your MCP servers | Not loaded | Not loaded | Not checked |

These limits use each CLI's own permission features and were checked on the versions listed in [REFERENCE](REFERENCE.md). If your CLI settings allow more (for example a read rule in your Claude Code settings), a peer may be able to do that much more. Codex peers do not read `~/.codex/config.toml`, so a `codex` role with no model gets Codex's default model. Their read limit uses Codex's [permission profiles](https://learn.chatgpt.com/docs/permissions), marked beta by Codex, and git in such a peer runs without your global git config. If a Codex peer does not start or cannot run commands on your system, set `AITF_READ=all`.

Project settings:
- A `claude` peer reads only your user settings (`--setting-sources user`): a project's `.claude` settings (hooks, `env`) and its `CLAUDE.md`, `.claude/rules`, skills, commands and subagents do not reach it.
- A `codex` peer does not load a project's `.codex` settings or start its MCP servers, even in a project you trusted in Codex.
- Antigravity loads a workspace's hooks (`.agents/hooks.json`) once you trust that folder in Antigravity; whether an `agy` peer runs them was not checked.

Put the project instructions a peer needs into its prompt with `@include`.

## Limitations and cautions

- The deep research features of the ChatGPT, Gemini and Claude websites cannot be called from a CLI. Run them yourself as `web` roles, pass a report you already have with `+file <path>`, or use the paid API (`gdr`). AiTF never drives those websites through a browser.
- It does not drive chat web pages with browser automation to collect results. It calls the official CLIs only.
- Your prompt and what a peer reads go to that peer's service; prompts and answers are saved unchanged in `.aitf/`. `aitf.sh` does not send a prompt with key-shaped text (an API key, a private key) but cannot recognize other secrets or personal data. Do not use it in a folder with sensitive material, and keep personal data and secrets out of prompts. The table under Settings and providers shows what each peer can reach.
- Antigravity peers can search the web but cannot open a page: opening one took a shell command, and commands are denied. Give work that needs the full text of a source to a Claude role.
- Use login-based calls within each service's terms and usage limits. Every call uses up part of that subscription's allowance.
- Every call starts with about 8,600 to 9,900 bytes of rules (default roles). Measured with one Claude Haiku call per version, the leader's rules took 1,177 fewer input tokens in English than in Korean, and 759 fewer after the marks and A.10 were added; other vendors' tokenizers were not measured. Codex used 4,292 to 33,666 tokens per call in the real-CLI checks listed in [REFERENCE](REFERENCE.md) (with the Korean rules; less with web search off) and reported 2,633 to 18,095 tokens per call in the language check (web search off, effort low).
- Using several AIs takes many tokens. Anthropic has said that its multi-agent system uses about 15 times the tokens of a chat. Do not use it for simple questions.
- `gdr` costs about $1-3 per task, as estimated in Google's documentation (https://ai.google.dev/gemini-api/docs/deep-research).
- An `ollama` model tagged `cloud` (for example `deepseek-v4-pro:cloud`) does not run on your computer: the prompt goes to ollama.com and the use is billed to your ollama.com account. `roles` lists it under `paid:`, `ping` does not call it, and the host asks before a run that uses it.
- The rule files are in English (in Korean up to 0.2.3). They tell the AIs to answer in the requester's language and to keep the marks in English; [REFERENCE](REFERENCE.md) has the check with single calls in four languages. To use rules in another language, put files with the same names in `~/.config/aitf/rules/`.
- Login is checked by whether each CLI's status command succeeds (`claude auth status`, `codex login status`, `agy models`). Check the real connection with `ping`.
- It was built on macOS, and real AI calls were tested there. Linux and Windows (Git Bash) are covered by the automated tests (stub CLIs) only. In Git Bash, a project path that an AI writes in the Windows form (`C:\...`) is not replaced by `./`.
- Health Icons are drawn with thinner lines than Material Symbols, so a figure that uses both shows two line weights.

## Appendix

A separate page, [REFERENCE](REFERENCE.md), holds:

- [Design rationale](REFERENCE.md#design-rationale)
- [Added rules and their sources](REFERENCE.md#added-rules-and-their-sources)
- [Checked with the real CLIs](REFERENCE.md#checked-with-the-real-clis)

### Tests

```bash
bash tests/test.sh
```

It checks `aitf.sh` and `install.sh` with stub CLIs (416 checks, no AI is called; the 41 that need matplotlib run only where Python 3 has it, and the GitHub Actions workflow does not install it). It also checks that the shipped files contain no e-mail address, home folder path, UUID or API-key-shaped string. On every push and pull request, GitHub Actions runs these tests on macOS, Linux and Windows (Git Bash), and shellcheck on Linux.

Real AI calls were tested on macOS. What was run, on which versions and with which results, and what was not checked, is in [REFERENCE](REFERENCE.md).

## License

MIT. See [LICENSE](LICENSE). The icons in [skills/aitf/fig/icons.json](skills/aitf/fig/icons.json) keep their own licenses: Material Symbols by Google under the Apache License 2.0 ([LICENSE-material-symbols.txt](skills/aitf/fig/LICENSE-material-symbols.txt)) and Health Icons by Resolve to Save Lives under CC0 1.0 ([LICENSE-healthicons.txt](skills/aitf/fig/LICENSE-healthicons.txt)). AiTF converted them to path data.

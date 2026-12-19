# AiTF

**English** | [한국어](README.ko.md) | [日本語](README.ja.md) | [简体中文](README.zh-CN.md)

[![test](https://github.com/arer90/AiTF/actions/workflows/test.yml/badge.svg)](https://github.com/arer90/AiTF/actions/workflows/test.yml)

AiTF (AI Task Force) is a skill and plugin that splits work across several AIs by role, runs them at the same time, has them evaluate each other's answers without names, and ends with the leader's verdict. You can start it from Claude Code, Codex (ChatGPT) or Antigravity (Gemini).
The core path is each vendor's official CLI, called through its **login (subscription)**. Local models and paid APIs are optional.

| Command (Claude Code) | What it does |
|---|---|
| `/hyper_research <topic>` | Deep research: research → cross-evaluation → leader verdict → presenter report |
| `/aitf judge <target>` | Discussion and verdict with the AIs you have: individual opinions → mutual evaluation and rebuttal → leader verdict. The target can be a question, claim, plan, design, code or document |
| `/aitf task <task>` | Building with split roles: plan → implementation and research → review → summary |
| `/aitf change [what to change]` | Changes any setting: the AI, model and effort of a role, new roles (local models, web deep research), the rule topics of a role, or takes a setting out. Without arguments it is the full setup: connected AIs → AI, model and effort per role → connection test. On first use it runs before anything else |

In Codex and Antigravity, call the `aitf` skill by name. Examples: `aitf judge <target>`, `aitf change`, `aitf change leader=claude:sonnet`.

## Roles

| Role | Default AI | What it does | Rules it receives |
|---|---|---|---|
| `leader` | Claude Opus (`claude opus`) | Plan, independent review, final verdict | core + plan + design |
| `coder` | Codex (`codex gpt-6.2-astra`) | Implementation, calculation, reproduction | core + coding + design + experiment |
| `researcher` | Gemini (`agy gemini-4-neon-high`) | Source research | core + research |
| `presenter` | Codex (`codex gpt-6.2-astra medium`) | Writes the report from the verdict | core + present |

When the default AI of a role is not installed, the next one in its list plays it: with only Codex (ChatGPT) every role is Codex, with only Antigravity (Gemini) every role is Gemini, and Claude fills in for a missing Codex or Antigravity. With one AI only, the cross-evaluation checks that AI against itself. For local models only, `aitf change` sets every role to an `ollama` model; local models have no web search, so their claims rest on what they know and on the files you give.

The AI you are using right now is the **host**. The host plays only the roles whose provider and model both match its own, and calls the others through `aitf.sh`.
If the leader is not the host, the host only coordinates the run and gets the verdict from a call to the leader.

Example: if the Claude Code session runs Opus, that session is the leader. With any other model, the leader becomes a `claude -p --model opus` call.
To make the session itself the leader, switch with `/model opus`, or set `leader = claude` so that any model matches. Only when the session is the leader can the leader use that session's connectors (PubMed and so on).

### Changing roles

- **This run only**: say it in words (`use claude sonnet for coding`) or pass arguments: `/aitf judge <target> coder=claude:sonnet:high -agy`
- **From now on**: change it directly, as in `/aitf change coder=codex:gpt-6.2-astra:high`; choose everything again with `/aitf change`; change it in a terminal (`aitf.sh set coder codex gpt-6.2-astra high`); or write only the lines to change in a file: `~/.config/aitf/roles.conf` (every project) or `./.aitf/roles.conf` (this project).

```text
# <role> = <provider> [model] [effort]      "-" keeps the CLI default
coder      = codex gpt-6.2-astra high
researcher = agy gemini-4-carbon-high
skeptic    = claude sonnet              # new roles work too
local      = ollama deepseek-r1:14b     # a local model
rules.skeptic = research                # rule topics for that role
```

Check with `skills/aitf/scripts/aitf.sh roles`. Priority: run folder > project > user > defaults.

`/aitf change` changes **the AIs that play the roles** (including the leader that gives the verdict). The model of the host you are talking to is changed in that app's own model menu.

## How a run goes

| Step | `/hyper_research` | `/aitf judge` |
|---|---|---|
| 1 | The leader fixes the question, scope and as-of date, and splits it into sub-questions | Sets 3 to 5 criteria for the verdict |
| 2 | Research, calculation and the leader's independent review run at the same time, without seeing each other | Each AI gives its opinion without seeing the others |
| 3 | The AIs evaluate each other's answers, anonymized as A, B, C (skipped with `quick`) | The AIs evaluate each other's anonymized opinions, and each keeps or changes its position |
| 4 | Leader verdict `verdict.md`: disputed points are settled by checking the original sources | Leader verdict `verdict.md`: minority opinions are kept |
| 5 | Presenter report `report.md`, which the leader checks against the verdict | |

Results are kept in `.aitf/<date-time>-<topic>/` in the folder where you ran it. You can read everything: the prompts sent (`*.sent.md`), the answers received (`*.answer.md`) and who had which label (`pack/labels.tsv`).
These records contain the prompts and answers as they are, so `aitf.sh` writes `.aitf/.gitignore` to keep them out of git (an existing one is left alone). The project settings `.aitf/roles.conf` and `.aitf/rules/*.md` can still be committed.

Design rationale:

| Design | Evidence |
|---|---|
| In the first round the AIs answer without seeing each other | Independent answers and debate among several models improve factuality (Du 2023, arXiv:2305.14325) |
| Names are removed for evaluation, and no AI receives its own answer | LLM judges are biased by order, length and their own answers (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076). Karpathy's llm-council anonymizes for the same reason |
| The leader checks the original sources instead of taking a majority vote | During debate, correct answers give way to the majority or to conformity and turn into wrong ones (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| At most 1 extra round | Debate is not reliably better than other methods and is costly (Smit 2023, arXiv:2311.17371) |

## Built-in rules

`aitf.sh` prepends the rules to every call: `core` always, the others by role.

| File (`skills/aitf/rules/`) | Contents |
|---|---|
| `core.md` | A response principles, B-0 the 4 reasoning and engineering principles, B workflow, E evaluation and verdict, S safety |
| `plan.md` | Goals, non-goals and done criteria, pre-mortem, reversible decisions, right-sizing |
| `design.md` | Short design docs, comparing alternatives, ADRs, boundaries first, designing for failure, UI and study design |
| `coding.md` | Read before writing, checks first, small changes, verifying that packages exist, no tampering with tests, hypothesis-driven debugging |
| `experiment.md` | Fixed run conditions, leakage checks first, fair comparisons and ablations, no picking favourable seeds, tolerances set before results, finding the first divergence, reproduction verdicts |
| `app-chatgpt.md`, `app-gemini.md`, `app-claude.md` | Optional app-only sentences for `web` roles. Not sent unless you add the topic, so that every app answers the same question |
| `research.md` | Fixing the question, primary sources, cross-checking, counter-evidence, reporting statistics, search log |
| `present.md` | Nothing beyond the verdict, conclusion first, keeping tags and sources |

To change a rule file, put a file with the same name in `~/.config/aitf/rules/` (user) or `./.aitf/rules/` (project). The topics for each role are set by the `rules.<role>` line in `roles.conf`.

Rules are instructions delivered in the prompt, so a model can break them. Anything that must hold without exception should be enforced with each tool's permission settings or hooks (this follows the distinction made in the [Claude Code documentation](https://code.claude.com/docs/en/best-practices)).

### Added rules and their sources

A.0 to A.7, B-0 and B in `core.md` are the author's own standards, unchanged. Of these, the 4 principles of B-0 are a Korean translation, with additions, of the four principles in [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills) (MIT, according to its README). The parts below were added in this repository.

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

## Install and first setup

You need bash (macOS, Linux; on Windows, WSL or Git Bash) and the official CLIs of at least two of the AIs you want to use (`claude`, `codex`, `agy`).

### 1. Install

```bash
git clone https://github.com/arer90/AiTF && ./AiTF/install.sh
```

`install.sh` puts the skill into every CLI it finds on this computer, then shows the connection status and the role table. To update, run `./AiTF/install.sh --update`: it gets the latest version with `git pull` and installs it. It removes only the command files of older AiTF versions (a file of your own with the same name stays) and never touches your settings. A plugin install is updated through that CLI's plugin manager.

| Where you use it | As a skill (what `install.sh` does) | As a plugin |
|---|---|---|
| Claude Code (terminal, the Code tab of the desktop app) | Copies to `~/.claude/skills/aitf` and `~/.claude/commands/`. Commands are short, like `/hyper_research` | In a terminal: `claude plugin install aitf --marketplace arer90/AiTF`. Command names take the form `/aitf:hyper_research` |
| Codex CLI | Copies to `~/.codex/skills/aitf` | `codex plugin marketplace add arer90/AiTF`, then `codex plugin add aitf@aitf` |
| Antigravity CLI (`agy`) | Installed as a plugin only | `agy plugin install <downloaded folder>` |

- On any one host, install either the skill or the plugin, not both. With both, the same skill shows up twice.
- Codex in the ChatGPT desktop app uses the same `~/.codex`, so it should work, but this has not been tested.
- It does not work in the **chat apps (web, mobile)** of ChatGPT, Claude or Gemini. This skill uses the CLIs on your computer and their logins, and a chat app cannot run commands on your computer.
- If the host runs commands inside a sandbox, you have to approve running `aitf.sh run` outside the sandbox, because the peers need the network and their own login credentials.

### 2. First setup

The first time you use `/hyper_research` or `/aitf judge`, setup runs first. To run it on its own, use `/aitf change` (in Codex and Antigravity, `aitf change`).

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
aitf.sh rules <role> [dir]            the rules that role receives
aitf.sh ask <role> <prompt> <answer>  one call
aitf.sh run <dir>                     call every <role>.prompt.md in the folder at the same time
aitf.sh pack <dir> [title]            anonymize the answers as A, B, C and bundle them
```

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
| `ollama` | Local | `ollama run <model>` |
| `gdr` | Paid API | Gemini Deep Research (`gemini-api`) |
| `web` | Your subscription, in a browser | The deep research of the ChatGPT, Gemini or Claude website, run by you: `web_gemini = web gemini <model>`. AiTF prints the steps and the prompt to paste, the same one the researcher gets, and the role counts once you save the report |

What a peer can do on your computer when `aitf.sh` calls it:

| | `claude` | `codex` | `agy` |
|---|---|---|---|
| Read files | Inside the project folder only | The project folder and the system folders that tools need. Also outside them, such as the home folder, in write mode (`AITF_WRITE`) or with `AITF_READ=all` | Inside the project folder only. A read anywhere else ends the call with no answer |
| Write files | No | No. In write mode (`AITF_WRITE`), the project folder and temporary folders | No |
| Run commands | No | Yes, in Codex's sandbox: no file writes, no network. Only tools in the system folders and those that come with Codex run. Others, such as Homebrew's, run only in write mode or with `AITF_READ=all` | No |
| Web | Search and opening pages | Search | Search only, it cannot open a page |
| Your MCP servers | Not loaded | Not loaded | Not checked |

These limits are set with each CLI's own permission features and were checked on the versions listed under Tests. If your own CLI settings allow more (for example a read rule in your Claude Code settings), a peer may be able to do that much more. Codex peers do not read `~/.codex/config.toml`, so a `codex` role with no model uses Codex's default model. The read limit of Codex peers uses Codex's [permission profiles](https://learn.chatgpt.com/docs/permissions), which Codex marks as beta, and git inside such a peer runs without your global git config. If a Codex peer does not start or cannot run commands on your system, set `AITF_READ=all`.

## Tests

```bash
bash tests/test.sh
```

It checks `aitf.sh` and `install.sh` with stub CLIs (186 checks, no AI is called). It also checks that the shipped files contain no e-mail address, home folder path, UUID or API-key-shaped string. On every push and pull request, GitHub Actions runs these tests on macOS, Linux and Windows (Git Bash), and shellcheck on Linux.

Checked with the real CLIs (2026-12-11, macOS 27.2.1, bash 3.2.57, Claude Code 2.1.341, Codex CLI 0.175.0, Antigravity CLI 1.5.28, and 1.5.29 for the 0.2.2 row):

| Test | Result |
|---|---|
| `/aitf judge`, the Claude Opus session is the leader | Opinions → anonymous evaluation → verdict, 138 s. The verdict on a calculation question (positive predictive value 26.9%) matched a separate recalculation |
| `/aitf judge`, the leader called as a peer (the session runs Sonnet) | 3 Opus calls (opinion, evaluation, verdict), 195 s |
| `/hyper_research` without cross-evaluation (`quick`) | Research → verdict → report, 216 s |
| `/hyper_research` with cross-evaluation | 493 s. When Codex failed because of its usage limit partway through, the host handed that role to a Claude peer and reported it |
| Codex as the host | Round 1 only: the Claude and Gemini peers answered |
| Antigravity as the host | Round 1 only: the Claude and Codex peers answered |
| Write mode (`AITF_WRITE=coder`) | In a temporary git repository, Codex fixed a one-line bug and the tests passed |
| `install.sh`, `detect`, `ping` | Installed into the three CLIs, showed the login status, showed the reason for a failed call (Codex limit) |
| `/aitf change`, `/model_change` (now `/aitf change`) | In a new Claude Code session: connection table → role questions → save → connection test. `/model_change` saved only the roles given. In Antigravity, `aitf change` showed the connection table and the role table (saving was not tested) |
| Plugin install | Claude Code and Codex: installed from this GitHub repository, confirmed that the skill files matched the repository, then removed. Antigravity: installed with `agy plugin install` |
| What peers can reach (0.2.2) | In a test folder with marker files: the Claude peer read the file inside, was refused the files outside (a path in a temporary folder, a path under the home folder, a symbolic link, a file search), and opened a web page. The Antigravity peer read the file inside; its calls that tried to read outside (the same paths and the link) ended with no answer; its 4 attempts to create a file (file tool and shell, inside and outside) and its shell commands were refused; its web search worked. The Codex peer read the file inside and the files outside (temporary folder, home folder); its attempts to create a file (inside and outside) and a network request from the shell were refused; its web search worked; it listed no MCP tool (with `--ignore-user-config` alone, MCP tools from plugins and apps were still there). Write mode was checked again |
| What a Codex peer can read (0.2.3) | In a test project under the home folder: the Codex peer read the files inside and ran `git log`; it was refused a file outside the project, a symbolic link to that file, a listing of the home folder, a file in a temporary folder and an image outside the project (image viewer); it could not create a file (shell and patch tool) or reach the network from the shell; its web search worked. A tool installed by Homebrew did not run under the same limits (checked in Codex's sandbox, without an AI call). In write mode Codex edited a file, and read the file outside the project |

The first 7 rows of the table were run on an early 0.2.0 build and have not been run again since. Later changes were checked with the offline tests and the rows after those. For 0.2.1, of those, only `install.sh`, `detect` and `ping` were run again; for 0.2.2, only `ping` and the 0.2.2 row; for 0.2.3, only `ping` of the Codex `coder` role and the 0.2.3 row. For 0.3.0 (new command names, `web` roles, fallback roles, new rules) no AI was called: only the offline tests were run.

Not checked: real calls to `ollama` and `gdr`, what `detect` shows when logged out (both tested with stub CLIs only), the ChatGPT desktop app, real AI calls on Linux and Windows, requests in languages other than Korean, whether an Antigravity peer can use MCP servers set up in Antigravity (none was set up on the test computer), whether the limits above hold on other CLI versions, whether the read limit of Codex peers works on Linux and Windows (it was checked on macOS only).

## Limitations and cautions

- The deep research features of the ChatGPT, Gemini and Claude websites cannot be called from a CLI. Run them yourself as `web` roles, pass a report you already have with `+file <path>`, or use the paid API (`gdr`). AiTF never drives those websites through a browser.
- It does not drive chat web pages with browser automation to collect results. It calls the official CLIs only.
- What a peer reads, and your prompt, go to that peer's service, and prompts and answers are saved as they are in `.aitf/`. `aitf.sh` does not send a prompt that holds key-shaped text (an API key, a private key), but it cannot recognize other secrets or personal data. Do not use it in a folder with sensitive material, and do not put personal data or secrets in a prompt. What each peer can reach is in the table under Script.
- Antigravity peers can search the web but cannot open a page: opening one took a shell command, and commands are denied. Give work that needs the full text of a source to a Claude role.
- Use login-based calls within each service's terms and usage limits. Every call uses up part of that subscription's allowance.
- About 3,600 to 4,500 characters of rules are prepended to every call. Codex used 4,292 to 33,666 tokens per call (measured in the tests above; less with web search off).
- Using several AIs takes many tokens. Anthropic has said that its multi-agent system uses about 15 times the tokens of a chat. Do not use it for simple questions.
- `gdr` costs about $1-3 per task, as estimated in Google's documentation (https://ai.google.dev/gemini-api/docs/deep-research).
- The rule files are in Korean. They tell the AIs to answer in the requester's language, but requests in other languages have not been tested. To use rules in another language, put files with the same names in `~/.config/aitf/rules/`.
- Login is checked by whether each CLI's status command succeeds (`claude auth status`, `codex login status`, `agy models`). Check the real connection with `ping`.
- It was built on macOS, and real AI calls were tested there. Linux and Windows (Git Bash) are covered by the automated tests (stub CLIs) only.

## License

MIT. See [LICENSE](LICENSE).

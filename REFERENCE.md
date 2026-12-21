# AiTF reference

**English** | [한국어](REFERENCE.ko.md) | [日本語](REFERENCE.ja.md) | [简体中文](REFERENCE.zh-CN.md)

Sources and test records for the [README](README.md).

## Multi-AI Deep Research · Current behavior

[main · 8f703b3](https://github.com/arer90/AiTF/commit/8f703b3921e457b741979aba0e4c90049e047bb6) · [CI](https://github.com/arer90/AiTF/actions/runs/50798208251) · [Hyper Research](skills/aitf/modes/research.md) · [Frontier](skills/aitf/modes/frontier.md) · [init / model](skills/aitf/modes/controls.md)

Local macOS tests passed 444 checks and skipped 41 rendering checks without matplotlib. CI passed on macOS, Ubuntu and Windows. Web handoffs were tested through WAITING. Live research quality and billing were not measured.

For an existing round, preview the assembled input before dispatch. Set the same limit on run or ask. Use ring only when every author can review. It keeps all answers for the leader but reduces independent checks. For high-stakes work keep full review.

```bash
SH="/absolute/path/to/AiTF/skills/aitf/scripts/aitf.sh"
AITF_MAX_BYTES=40000 bash "$SH" preview .aitf/demo/r1
AITF_REVIEW=ring bash "$SH" pack .aitf/demo/r1
bash "$SH" reuse .aitf/demo/r1 reviewer
bash "$SH" cite source.txt "10.1234/example" "exact passage"
```

Examples assume a completed demo round and a local text fixture. Pack regenerates review files. Reuse compares the rebuilt old input with its saved copy. Recheck the current goal, model, dates and evidence. Cite checks literal identifier and passage presence only. Verify identity and claim support against the original or hold the claim.

## Design rationale

| Design | Evidence |
|---|---|
| In the first round the AIs answer without seeing each other | Independent answers and debate among several models improve factuality (Du 2023, arXiv:2305.14325) |
| Names are removed for evaluation, and no AI receives its own answer | LLM judges are biased by order, length and their own answers (Zheng 2023, arXiv:2306.05685; Panickssery 2024, arXiv:2404.13076). Karpathy's llm-council anonymizes for the same reason |
| The leader checks the original sources instead of taking a majority vote | During debate, correct answers give way to the majority or to conformity and turn into wrong ones (Weng 2025, arXiv:2501.13381; Wynn 2025, arXiv:2509.05396; Yao 2025, arXiv:2509.23055) |
| At most 1 extra round | Debate is not reliably better than other methods and is costly (Smit 2023, arXiv:2311.17371) |

## Added rules and their sources

A.0 to A.7, B-0 and B in `core.md` are the author's own standards, translated from Korean into English in 0.2.4; the marks in them changed as described in the README (Marks in the answers). Of these, the 4 principles of B-0 go back to the four principles in [andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills) (MIT, according to its README): the author's Korean version with additions, put into English again here. The parts below were added in this repository.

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

Added in 0.3.0 from the author's research kit: core A.12 (result states), A.13 (confidence bands with a basis; stated confidence runs high, Xiong 2023, arXiv:2306.13063), E.8 and E.9 (concerns ranked by effect, each with a fix, an alternative, a deciding check and a switching rule); research 14 to 16 (access level, independent verification questions, a stopping rule); the `experiment` topic. In 0.4.0 the three marks of 0.2.4 (APPROVE, REJECT, HOLD) became the verdicts agree, disagree and hold of 0.3.0, written in the answer's language, with a color mark next to each AI's name.

## Checked with the real CLIs

Date and versions: 2026-12-11, macOS 27.2.1, bash 3.2.57, Claude Code 2.1.341, Codex CLI 0.175.0, Antigravity CLI 1.5.28, and 1.5.29 from the 0.2.2 row on.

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

The first 7 rows of the table were run on an early 0.2.0 build and have not been run again since. Later changes were checked with the offline tests and the rows after those. For 0.2.1, of those, only `install.sh`, `detect` and `ping` were run again; for 0.2.2, only `ping` and the 0.2.2 row; for 0.2.3, only `ping` of the Codex `coder` role, the 0.2.3 row and the full `/deep_judge` row; for 0.2.4, only `ping` of the Codex `coder` role and the 0.2.4 rows. The command names in the table are those of the version that was run: 0.3.0 renamed `/deep_research` to `/hyper_research`, `/deep_judge` to `/aitf judge`, and `/deep_setup` and `/model_change` to `/aitf change`. For 0.3.0 and 0.4.0 no AI was called: only the offline tests were run.

Not checked: real calls to `gdr` and to `ollama` models tagged `cloud`, what `detect` shows when logged out (both tested with stub CLIs only), the ChatGPT desktop app, real AI calls on Linux and Windows, a full run in a language other than Korean (the language check above was one call per AI and language), whether an Antigravity peer can use MCP servers set up in Antigravity (none was set up on the test computer), whether the peer limits in the README hold on other CLI versions, whether the read limit of Codex peers works on Linux and Windows (it was checked on macOS only), what codex and claude print at a real usage or rate limit (tested with stub CLIs; the agy lines are from a real log). Also not checked: `fig` in a full run of each mode (the check above was one call per AI), and how the chat window of each host shows the figures. For journal figures, also not checked: fonts on Linux and Windows (without Arial, Helvetica, Liberation Sans or Arimo, the renderer uses DejaVu Sans), whether Claude and Gemini peers follow the `aitf-fig` format, and the repair call after a `FAILED` line.

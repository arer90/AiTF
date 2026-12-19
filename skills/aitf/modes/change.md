# Change mode (aitf change, and the first run)

Done when: the AIs the user wants are connected, every role has the AI, model and effort the user chose, and one test call per setting has answered.

1. **Connections.** Run `aitf.sh detect` and show its table. For each provider the user wants that is missing or not logged in, give the command from the NEXT column for the user to run in their own terminal. Do not type a password, a key or a sign-in code yourself, and do not open a credentials file: what you type or read stays in this conversation and its logs. Run `detect` again when they say it is done. A task force needs at least two AIs. The table's last line, `figures`, says whether journal figures can be drawn for `fig`; they need Python 3 with matplotlib, which is optional, so give its install command only if the user wants them.
2. **Roles and models.** Run `aitf.sh roles` and show the table. Ask one question at a time, with the current value first as the recommended answer: leader, coder, researcher, presenter, then any extra role the user wants. Where to find model names: `agy models` for Antigravity, `ollama list` for local models, an alias (`opus`, `sonnet`, `haiku`) or a full model id for Claude, the name in Codex's `/model` picker for Codex. `-` keeps the CLI's own default. Effort is optional. Then ask whether to add the deep research of the ChatGPT, Gemini or Claude website (a web role, run by the user, see `roles.conf`), and for each, the model the user picks in that app: `aitf.sh set web_gemini web gemini <model>`. That model is what the run reports for the role.
3. **Save.** One command per role, changed or not, so that the settings file holds the whole cast: `aitf.sh set <role> <provider> [model] [effort]`. For a new role also `aitf.sh set rules.<role> <topic> ...` (plan, design, coding, research, present; core is always sent). This writes `~/.config/aitf/roles.conf`, which every project and every host on this machine reads. For one project only, write the same lines to `./.aitf/roles.conf` instead.
4. **Test.** Tell the user that the test sends one short call per distinct setting and uses each subscription's quota, then run `aitf.sh ping`. For a `FAILED` line, show the reason and fix it: a wrong model name, a login that is missing, or a role to move to another AI. The paid `gdr` is never called by `ping`.
5. **Report.** The table from `aitf.sh roles`, the ping result, the path of the settings file, and the three ways to change it later: this mode again, `aitf.sh set`, or editing the file.

**Change (`aitf change`, `/aitf change`).** Any lasting change to the settings, without the rest of setup:

| What | Command |
|---|---|
| who plays a role: provider, model, effort | `aitf.sh set <role> <provider> [model] [effort]` |
| a new role, a local model, a web deep research | `aitf.sh set skeptic claude sonnet`, `aitf.sh set local ollama deepseek-r1:14b`, `aitf.sh set web_gemini web gemini <model>` |
| the rule topics of a role, app-only sentences included | `aitf.sh set rules.<role> <topic> ...` |
| take a setting out (an added role goes, a shipped role returns to its default) | `aitf.sh unset <role>` or `aitf.sh unset rules.<role>` |
| one project only | the same lines in `./.aitf/roles.conf` |

The options that live in the environment (`AITF_SEARCH`, `AITF_TIMEOUT`, `AITF_WRITE`, `AITF_READ`, `AITF_SECRETS`) are not saved here: say how to set them for one run. If the request already names the change (`role=provider:model:effort`, or words such as "leader to sonnet", "add Gemini deep research", "give the coder the research rules"), ask nothing: run the commands and leave everything else as it is. Then say that a test costs one short call per changed role, and run `aitf.sh ping <changed roles>` unless the user said not to. With no change named, do the full setup above. The leader is the AI that rules; the host is the AI the user is talking to, and its model is changed in that app's own model picker, not here.

**Which AIs the shipped roles get.** Each shipped role lists choices in order, and the first whose CLI is installed plays it (`aitf.sh roles` shows the result):

| Role | Claude installed | Only Codex (ChatGPT) | Only Antigravity (Gemini) |
|---|---|---|---|
| leader | Claude Opus | Codex, effort high | Gemini |
| coder | Codex, else Claude Sonnet | Codex | Gemini |
| researcher | Antigravity, else Claude Sonnet | Codex | Gemini |
| presenter | Codex, else Claude Sonnet | Codex | Gemini |

With one CLI only, every role is the same AI: say that the cross-evaluation then checks one AI against itself and is not independent, and recommend adding a second AI (another CLI, a local model or a web role). Judge mode needs two.

**Local only** (no cloud CLI, or the user wants nothing sent out): run `ollama list` and set every role to a local model, `aitf.sh set <role> ollama <model>`, with the strongest model as leader and at least two different models in the cast. Say what changes: local peers have no web search and no file tools, so research rests on the models' own knowledge and on files brought in with `+file` or `@include`; every claim without a checked source is a [추측됨] claim with the verdict 보류. The host is still the AI the user talks to: the run is fully local only if the host runs a local model too.

When no one is there to answer (a non-interactive run), skip the questions: show the tables from steps 1 and 2, keep what is set, and say how to run this mode later.

# Providers

| Name | Access | Runs | Notes |
|---|---|---|---|
| `claude` | login | `claude -p` | file tools (project directory only) and web tools; `AITF_SEARCH=0` removes the web tools. Reads only the user's settings: a project's `.claude` settings and hooks, `CLAUDE.md`, rules, skills and subagents do not reach it, so bring the project instructions it needs in with `@include` |
| `codex` | login | `codex exec` (read-only permission profile) | web search on; `AITF_SEARCH=0` turns it off. Runs without the user's `config.toml`, plugins and apps, so it has no MCP tools; a role with no model gets Codex's default model, and a role with no effort is sent without one (the effort in `config.toml` is not used). Its commands read the project directory and system folders only, and run only system tools and Codex's own |
| `agy` | login | `agy --print --sandbox` | Antigravity CLI (Gemini): web search but no page fetch, no commands, no file writes |
| `ollama` | local, or paid (`cloud` tag) | `ollama run <model>` | any local model, for example `local = ollama deepseek-r1:14b`. A model tagged `cloud` (`deepseek-v4-pro:cloud`, `gpt-oss:120b-cloud`) runs on ollama.com after `ollama signin`: the prompt goes there and the use is billed to that account. `aitf.sh roles` lists it under `paid:` and `ping` does not call it |
| `gdr` | paid API | Gemini Deep Research through `gemini-api` | Google estimates about USD 1-3 per task: state the cost and get a yes every time |
| `web` | the user's subscription, in a browser | nothing: the user runs it | `<role> = web chatgpt\|gemini\|claude <model>`: the deep research of the app's website. `aitf.sh run` prints `WAITING` and the steps; the role is `ok` once the user saves the report as `<role>.answer.md` (see `modes/research.md`) |

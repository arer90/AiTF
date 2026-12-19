#!/usr/bin/env bash
# Offline tests for aitf.sh. Stub CLIs record how they were called; no AI is contacted.
#   bash tests/test.sh
set -u
SH="$(cd "$(dirname "$0")" && pwd)/../skills/aitf/scripts/aitf.sh"
T=$(mktemp -d "${TMPDIR:-/tmp}/aitf test.XXXXXX") # the space in the path is deliberate
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/home" "$T/proj" "$T/calls"

cat >"$T/bin/claude" <<'EOF'
#!/usr/bin/env bash
# Stub for every provider CLI: saves its arguments and prompt under $CALLS/<MARK>.*, then answers.
name=$(basename "$0"); out=""; prompt=""; prev=""
case " $* " in
  *" auth status "* | *" login status "* | *" models "* | *" list "*)
    case " ${STUB_LOGOUT:-} " in *" $name "*) exit 1 ;; esac
    exit 0 ;;
esac
for a in "$@"; do
  [ "$prev" = "-o" ] && out=$a
  [ "$prev" = "--print" ] && prompt=$a
  prev=$a
done
case $name in
  claude | codex | ollama) prompt=$(cat) ;;
  gemini-api) prompt=$3 ;;
esac
mark=$(printf '%s' "$prompt" | grep -o 'MARK-[a-z0-9]*' | head -1)
mark=${mark:-nomark}
printf '%s\n' "$@" >"$CALLS/$mark.args"
printf '%s\n' "$prompt" >"$CALLS/$mark.prompt"
pwd -P >"$CALLS/$mark.cwd"
printf 'GIT_CONFIG_GLOBAL=%s\n' "${GIT_CONFIG_GLOBAL-}" >"$CALLS/$mark.env"
case $prompt in *STUB-SLEEP*) exec sleep 20 ;; esac
case $prompt in *STUB-FAIL*) echo "boom" >&2; exit 3 ;; esac
case $prompt in *STUB-EMPTY*) exit 0 ;; esac
case $prompt in *STUB-DENIED*) echo "tool denied" >&2; exit 0 ;; esac
if [ -n "$out" ]; then echo "answer from $name for $mark" >"$out"; else echo "answer from $name for $mark"; fi
EOF
chmod +x "$T/bin/claude"
for n in codex agy ollama gemini-api; do cp "$T/bin/claude" "$T/bin/$n"; done

export PATH="$T/bin:$PATH" HOME="$T/home" CALLS="$T/calls"
unset XDG_CONFIG_HOME AITF_WRITE AITF_READ AITF_SEARCH AITF_TIMEOUT AITF_SECRETS CLAUDE_CONFIG_DIR CODEX_HOME GIT_CONFIG_GLOBAL
cd "$T/proj" || exit 1

pass=0
fail=0
ok() { # ok <description> <command...>
  local d=$1
  shift
  if "$@" >/dev/null 2>&1; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $d"; fi
}
no() { ! "$@"; }
has() { grep -qF -- "$2" "$1"; }            # has <file> <text>
arg() { grep -qxF -- "$2" "$CALLS/$1.args"; } # arg <mark> <exact argument>
row() { printf '%s\n' "$1" | grep -Eq -- "$2"; } # row <text> <regex>
prompts() { # prompts <dir> <role>... : one prompt file per role, marked MARK-<role>
  local d=$1 r
  shift
  mkdir -p "$d"
  for r in "$@"; do printf 'ROLE: %s\nMARK-%s\n' "$r" "$r" >"$d/$r.prompt.md"; done
}

# 1. default roles
out=$("$SH" roles)
ok "roles: leader is claude opus" row "$out" '^leader +claude +opus '
ok "roles: coder is codex gpt-6.2-astra" row "$out" '^coder +codex +gpt-6.2-astra +- '
ok "roles: researcher is agy gemini-4-neon-high" row "$out" '^researcher +agy +gemini-4-neon-high '
ok "roles: presenter is codex gpt-6.2-astra medium" row "$out" '^presenter +codex +gpt-6.2-astra +medium '
ok "roles: rule topics listed" row "$out" '^coder .*core coding design experiment'

# 2. run: every role reaches its CLI with its model, effort and rules
R="runs/r 1"
prompts "$R" leader coder researcher presenter
out=$("$SH" run "$R")
rc=$?
ok "run: exit 0" [ $rc -eq 0 ]
ok "run: four ok lines" [ "$(printf '%s\n' "$out" | grep -c '^ok ')" -eq 4 ]
ok "run: leader answered by claude" has "$R/leader.answer.md" "answer from claude for MARK-leader"
ok "run: coder answered by codex" has "$R/coder.answer.md" "answer from codex for MARK-coder"
ok "run: researcher answered by agy" has "$R/researcher.answer.md" "answer from agy for MARK-researcher"
ok "claude: --model opus" arg MARK-leader opus
ok "codex: -m gpt-6.2-astra" arg MARK-coder gpt-6.2-astra
ok "codex: no effort override for coder" no grep -q model_reasoning_effort "$CALLS/MARK-coder.args"
ok "codex: presenter effort medium" arg MARK-presenter 'model_reasoning_effort="medium"'
ok "codex: a permission profile is selected" arg MARK-coder 'default_permissions="aitf"'
ok "codex: the profile lets commands read the project directory and system paths only, and write nothing" arg MARK-coder 'permissions.aitf.filesystem={":minimal"="read",":slash_tmp"="deny",":tmpdir"="deny",":workspace_roots"={"."="read"}}'
ok "codex: the older sandbox flag is not passed along with the profile" no arg MARK-coder -s
ok "codex: git gets an empty global config, because the profile hides ~/.gitconfig" has "$CALLS/MARK-coder.env" "GIT_CONFIG_GLOBAL=/dev/null"
ok "codex: web search on by default" arg MARK-coder --search
ok "codex: prompt comes from stdin" arg MARK-coder -
ok "agy: --model gemini-4-neon-high" arg MARK-researcher gemini-4-neon-high
ok "agy: --sandbox" arg MARK-researcher --sandbox
ok "claude: no MCP servers" arg MARK-leader --strict-mcp-config
ok "claude: file tools and web tools are offered" arg MARK-leader 'Read,Grep,Glob,WebSearch,WebFetch'
ok "claude: only the web tools are pre-approved, so file reads stay in the project directory" arg MARK-leader 'WebSearch,WebFetch'
ok "codex: the user's config.toml and the MCP servers in it are not loaded" arg MARK-coder --ignore-user-config
ok "codex: plugins are off, so their MCP tools do not reach the peer" arg MARK-coder plugins
ok "codex: apps (connectors) are off" arg MARK-coder apps
ok "agy: Default mode, no file writes, no commands" arg MARK-researcher '{"agentMode":"","permissions":{"deny":["write_file(*)","command(*)"]}}'
for r in leader coder researcher presenter; do ok "rules: core sent to $r" has "$CALLS/MARK-$r.prompt" "(core)"; done
ok "rules: leader gets plan" has "$CALLS/MARK-leader.prompt" "(plan)"
ok "rules: leader gets design" has "$CALLS/MARK-leader.prompt" "(design)"
ok "rules: coder gets coding" has "$CALLS/MARK-coder.prompt" "(coding)"
ok "rules: coder gets design" has "$CALLS/MARK-coder.prompt" "(design)"
ok "rules: coder gets experiment" has "$CALLS/MARK-coder.prompt" "(experiment)"
ok "rules: researcher does not get experiment" no has "$CALLS/MARK-researcher.prompt" "(experiment)"
ok "rules: coder does not get research" no has "$CALLS/MARK-coder.prompt" "(research)"
ok "rules: researcher gets research" has "$CALLS/MARK-researcher.prompt" "(research)"
ok "rules: presenter gets present" has "$CALLS/MARK-presenter.prompt" "(present)"
ok "rules: come before the task" [ "$(grep -n '(core)' "$CALLS/MARK-coder.prompt" | head -1 | cut -d: -f1)" -lt "$(grep -n 'MARK-coder' "$CALLS/MARK-coder.prompt" | cut -d: -f1)" ]
ok "run: assembled prompt is kept" has "$R/coder.sent.md" "MARK-coder"

# 3. overrides: run dir > parent of a round dir > project > user > shipped
mkdir -p "$HOME/.config/aitf/rules" .aitf/rules
printf 'coder = claude sonnet high\nrules.coder = research\n' >"$HOME/.config/aitf/roles.conf"
echo "researcher = codex - low   # keep the CLI model" >.aitf/roles.conf
echo "USER-CORE" >"$HOME/.config/aitf/rules/core.md"
echo "PROJECT-RESEARCH" >.aitf/rules/research.md
R=runs/r2/r1-work
prompts "$R" leader coder researcher presenter
echo "leader = agy gemini-4-carbon-high" >runs/r2/roles.conf
echo "presenter = claude haiku" >"$R/roles.conf"
"$SH" run "$R" >/dev/null
ok "override: run-level leader goes to agy" has "$R/leader.answer.md" "answer from agy"
ok "override: run-level model" arg MARK-leader gemini-4-carbon-high
ok "override: round-level presenter goes to claude" has "$R/presenter.answer.md" "answer from claude"
ok "override: user-level coder goes to claude" has "$R/coder.answer.md" "answer from claude"
ok "override: claude --model sonnet" arg MARK-coder sonnet
ok "override: claude --effort high" arg MARK-coder high
ok "override: project-level researcher goes to codex" has "$R/researcher.answer.md" "answer from codex"
ok "override: '-' keeps the CLI model" no arg MARK-researcher -m
ok "override: codex effort low" arg MARK-researcher 'model_reasoning_effort="low"'
ok "override: user-level core rules replace the shipped ones" has "$CALLS/MARK-coder.prompt" "USER-CORE"
ok "override: shipped core no longer sent" no has "$CALLS/MARK-coder.prompt" "(core)"
ok "override: rules.coder remapped to research" has "$CALLS/MARK-coder.prompt" "PROJECT-RESEARCH"
ok "override: coder lost coding rules" no has "$CALLS/MARK-coder.prompt" "(coding)"
out=$("$SH" roles "$R")
ok "override: roles table shows them" row "$out" '^leader +agy +gemini-4-carbon-high '
out=$("$SH" rules coder "$R")
ok "rules command prints what the role receives" row "$out" 'USER-CORE'
rm -rf "$HOME/.config/aitf" .aitf

# 4. @include, provider-name roles, extra roles, ask
R=runs/r4
mkdir -p "$R"
echo "INCLUDED-TEXT" >"$R/inc.txt"
printf 'MARK-inc\n@include inc.txt\nafter the include\n' >"$R/agy.prompt.md"
printf 'local = ollama deepseek-r1:14b\ndr = gdr\nbare = ollama\n' >"$R/roles.conf"
prompts "$R" local dr
"$SH" run "$R" >/dev/null
ok "include: file content is inlined" has "$CALLS/MARK-inc.prompt" "INCLUDED-TEXT"
ok "include: directive line is removed" no has "$CALLS/MARK-inc.prompt" "@include"
ok "provider name works as a role" has "$R/agy.answer.md" "answer from agy"
ok "provider-name role uses the CLI model" no arg MARK-inc --model
ok "ollama: model with a colon" arg MARK-local deepseek-r1:14b
ok "gdr: default agent" arg MARK-dr deep-research-preview-04-2026
printf 'MARK-ask\n' >"$R/q.md"
"$SH" ask coder "$R/q.md" "$R/q.out.md"
ok "ask: single call by role" has "$R/q.out.md" "answer from codex for MARK-ask"

# 5. failures are reported, never hidden
R=runs/r5
mkdir -p "$R"
printf 'MARK-miss\n@include nothere.txt\n' >"$R/coder.prompt.md"
printf 'MARK-ghost\n' >"$R/ghost.prompt.md"
printf 'MARK-empty STUB-EMPTY\n' >"$R/leader.prompt.md"
printf 'MARK-boom STUB-FAIL\n' >"$R/researcher.prompt.md"
printf 'MARK-bare\n' >"$R/bare.prompt.md"
printf 'MARK-denied STUB-DENIED\n' >"$R/agy.prompt.md"
cp runs/r4/roles.conf "$R/roles.conf"
out=$("$SH" run "$R" 2>&1)
rc=$?
ok "fail: run exits non-zero" [ $rc -ne 0 ]
ok "fail: missing include" row "$out" '^FAILED +coder'
ok "fail: missing include never reaches the CLI" [ ! -e "$CALLS/MARK-miss.args" ]
ok "fail: unknown role" row "$out" '^FAILED +ghost'
ok "fail: empty answer" row "$out" '^FAILED +leader'
ok "fail: an empty answer shows the CLI's own last message" row "$out" '^FAILED +agy .*empty answer: tool denied'
ok "fail: CLI error" row "$out" '^FAILED +researcher'
ok "fail: CLI error text is in the log" has "$R/researcher.answer.md.log" "boom"
ok "fail: ollama without a model" row "$out" '^FAILED +bare'
R=runs/r6
mkdir -p "$R"
printf 'MARK-slow STUB-SLEEP\n' >"$R/leader.prompt.md"
start=$(date +%s)
out=$(AITF_TIMEOUT=2 "$SH" run "$R" 2>&1)
ok "timeout: reported as failed" row "$out" '^FAILED +leader'
ok "timeout: reason in the log" has "$R/leader.answer.md.log" "timed out"
ok "timeout: peer is killed early" [ $(($(date +%s) - start)) -lt 15 ]

# 5b. web: the deep research of an app's website, run by the user
R=runs/rw
mkdir -p "$R"
printf 'web_g = web gemini pro-x\nweb_c = web chatgpt -\nweb_n = web\n' >"$R/roles.conf"
prompts "$R" web_g web_c web_n
out=$("$SH" run "$R" 2>&1)
rc=$?
ok "web: a failed role outranks waiting" [ $rc -eq 1 ]
ok "web: waiting is reported" row "$out" '^WAITING +web_g'
ok "web: an app is required" row "$out" '^FAILED +web_n'
ok "web: nothing is called" [ ! -e "$CALLS/MARK-web_g.args" ]
ok "web: the prompt to paste is written" has "$R/web_g.sent.md" "MARK-web_g"
ok "web: it gets the researcher's rules" has "$R/web_g.sent.md" "(research)"
ok "web: the steps name the address" has "$R/web_g.answer.md.log" "https://gemini.google.com/"
ok "web: the steps name the model" has "$R/web_g.answer.md.log" "pro-x"
ok "web: no answer file is invented" [ ! -s "$R/web_g.answer.md" ]
rm -f "$R/web_n.prompt.md"
out=$("$SH" run "$R" 2>&1)
ok "web: only waiting gives exit 3" [ $? -eq 3 ]
echo "REPORT-G" >"$R/web_g.answer.md"
out=$("$SH" run "$R" web_g 2>&1)
ok "web: saved report counts as ok" row "$out" '^ok +web_g'
ok "web: run with roles runs only those" no row "$out" 'web_c'
ok "web: saved report is kept" has "$R/web_g.answer.md" "REPORT-G"
mkdir -p .aitf && cp "$R/roles.conf" .aitf/roles.conf
out=$("$SH" ping web_g 2>&1)
rm -f .aitf/roles.conf
ok "web: ping skips it" row "$out" '^skipped web_g'
out=$("$SH" roles "$R")
ok "web: roles shows the inherited rule topics" row "$out" '^web_g .*core research'

# 5c. unset: take a setting out again
"$SH" set extra claude sonnet >/dev/null
"$SH" set coder claude haiku >/dev/null
"$SH" unset extra >/dev/null 2>&1
ok "unset: an added role goes" no row "$("$SH" roles)" '^extra '
out=$("$SH" unset coder 2>&1)
ok "unset: a shipped role returns to its default" row "$out" 'now: coder = codex'
"$SH" unset nosuch >/dev/null 2>&1
ok "unset: a missing key fails" [ $? -ne 0 ]
rm -rf "$HOME/.config/aitf"

# 5d. fallback: a shipped role goes to the next installed CLI
mkdir -p "$T/only-codex" "$T/only-agy"
cp "$T/bin/codex" "$T/only-codex/codex"
cp "$T/bin/agy" "$T/only-agy/agy"
out=$(PATH="$T/only-codex:/usr/bin:/bin" "$SH" roles)
ok "fallback: only codex, leader is codex high" row "$out" '^leader +codex +gpt-6.2-astra +high '
ok "fallback: only codex, researcher is codex" row "$out" '^researcher +codex '
out=$(PATH="$T/only-agy:/usr/bin:/bin" "$SH" roles)
ok "fallback: only agy, leader is agy" row "$out" '^leader +agy '
ok "fallback: only agy, coder is agy" row "$out" '^coder +agy '
out=$(PATH="/usr/bin:/bin" "$SH" roles)
ok "fallback: nothing installed, the first choice stays" row "$out" '^leader +claude +opus '

# 6. options
R=runs/r7
prompts "$R" coder
printf 'MARK-noweb\n' >"$R/claude.prompt.md"
AITF_WRITE="coder" AITF_SEARCH=0 "$SH" run "$R" >/dev/null
ok "write: codex gets workspace-write" arg MARK-coder workspace-write
ok "write: the older sandbox is used, without the profile" no arg MARK-coder 'default_permissions="aitf"'
ok "search: AITF_SEARCH=0 turns it off" no arg MARK-coder --search
ok "search: AITF_SEARCH=0 leaves claude the file tools only" arg MARK-noweb 'Read,Grep,Glob'
ok "search: AITF_SEARCH=0 pre-approves nothing for claude" no arg MARK-noweb --allowedTools
R=runs/r9
prompts "$R" coder
AITF_READ=all "$SH" run "$R" >/dev/null
ok "read: AITF_READ=all gives codex its older read-only sandbox" arg MARK-coder read-only
ok "read: AITF_READ=all drops the profile" no arg MARK-coder 'default_permissions="aitf"'
R=runs/r8
prompts "$R" leader
out=$(AITF_WRITE="leader" "$SH" run "$R" 2>&1)
ok "write: refused for providers other than codex" row "$out" '^FAILED +leader'

# 7. pack: anonymized bundles for cross-evaluation
P="runs/p 1"
mkdir -p "$P"
echo "alpha text" >"$P/leader.answer.md"
echo "beta text" >"$P/coder.answer.md"
echo "gamma text" >"$P/researcher.answer.md"
: >"$P/presenter.answer.md"
"$SH" pack "$P" >/dev/null
ok "pack: one label per non-empty answer" [ "$(wc -l <"$P/pack/labels.tsv" | tr -d ' ')" -eq 3 ]
ok "pack: labels are A B C" [ "$(cut -f1 "$P/pack/labels.tsv" | sort | tr -d '\n')" = ABC ]
ok "pack: all.md has three answers" [ "$(grep -c '^## Answer ' "$P/pack/all.md")" -eq 3 ]
ok "pack: for-leader hides the leader's own answer" no has "$P/pack/for-leader.md" "alpha text"
ok "pack: for-leader has the others" has "$P/pack/for-leader.md" "beta text"
ok "pack: for-leader has the others (2)" has "$P/pack/for-leader.md" "gamma text"
L=$(awk -F'\t' '$2=="coder"{print $1}' "$P/pack/labels.tsv")
ok "pack: labels stay the same across bundles" [ "$(grep -A2 "^## Answer $L\$" "$P/pack/for-leader.md" | tail -1)" = "beta text" ]
ok "pack: bundles carry no role or provider names" no grep -Eqi 'leader|coder|researcher|claude|codex|agy' "$P/pack/all.md"
ok "pack: labels.tsv records who is who" row "$(cat "$P/pack/labels.tsv")" "^$L	coder	codex"
"$SH" pack "$P" Evaluation >/dev/null
ok "pack: custom title" [ "$(grep -c '^## Evaluation ' "$P/pack/all.md")" -eq 3 ]
mkdir -p runs/empty
"$SH" pack runs/empty >/dev/null 2>&1
ok "pack: no answers is an error" [ $? -ne 0 ]

# 8. settings and working directory follow the run directory, not the caller's current directory
mkdir -p "$T/proj2/.aitf/rules" "$T/proj2/.aitf/run1/r1" "$T/elsewhere"
echo "coder = claude haiku" >"$T/proj2/.aitf/roles.conf"
echo "PROJ2-CORE" >"$T/proj2/.aitf/rules/core.md"
printf 'MARK-far\n' >"$T/proj2/.aitf/run1/r1/coder.prompt.md"
(cd "$T/elsewhere" && "$SH" run "$T/proj2/.aitf/run1/r1" >/dev/null)
ok "anchor: project roles.conf found from another directory" has "$T/proj2/.aitf/run1/r1/coder.answer.md" "answer from claude"
ok "anchor: project rules found from another directory" has "$CALLS/MARK-far.prompt" "PROJ2-CORE"
ok "anchor: peers run in the project root" [ "$(cat "$CALLS/MARK-far.cwd")" = "$(cd "$T/proj2" && pwd -P)" ]
(cd "$T/elsewhere" && "$SH" pack "$T/proj2/.aitf/run1/r1" >/dev/null)
ok "anchor: pack labels use the project roles" row "$(cat "$T/proj2/.aitf/run1/r1/pack/labels.tsv")" 'coder	claude haiku'
out=$(cd "$T/elsewhere" && "$SH" roles "$T/proj2/.aitf/run1/r1")
ok "anchor: roles table uses the project roles" row "$out" '^coder +claude +haiku '
out=$(cd "$T/elsewhere" && "$SH" rules coder "$T/proj2/.aitf/run1/r1")
ok "anchor: rules command uses the project rules" row "$out" 'PROJ2-CORE'

# 9. detect: which CLIs are there and logged in
out=$("$SH" detect)
ok "detect: found and logged in" row "$out" '^codex +found +ok'
out=$(STUB_LOGOUT="codex ollama" "$SH" detect)
ok "detect: not logged in, with the command to run" row "$out" '^codex +found +not logged in +run: codex login'
ok "detect: ollama not running" row "$out" '^ollama +found +not running'
ok "detect: the others stay ok" row "$out" '^agy +found +ok'
out=$(PATH="/usr/bin:/bin" "$SH" detect)
ok "detect: missing CLI" row "$out" '^agy +missing'

# 10. set: the user's own settings, and the first-run notice
H2="$T/home2"
mkdir -p "$H2" "$T/empty"
cd "$T/empty" || exit 1
export HOME="$H2"
out=$("$SH" roles)
ok "first run: said while there are no settings" row "$out" 'first run'
"$SH" set coder claude sonnet high >/dev/null
out=$("$SH" roles)
ok "set: role changed" row "$out" '^coder +claude +sonnet +high '
ok "set: other roles keep the defaults" row "$out" '^leader +claude +opus '
ok "set: no longer the first run" no row "$out" 'first run'
"$SH" set coder codex - low >/dev/null
ok "set: the line is replaced, not repeated" [ "$(grep -c '^coder' "$H2/.config/aitf/roles.conf")" = 1 ]
out=$("$SH" roles)
ok "set: second change applied" row "$out" '^coder +codex +- +low '
"$SH" set skeptic claude haiku >/dev/null
"$SH" set rules.skeptic research >/dev/null
out=$("$SH" roles)
ok "set: new role with rule topics" row "$out" '^skeptic +claude +haiku .*core research'
ok "set: unknown provider refused" no "$SH" set coder gpt4
ok "set: unknown rule topic refused" no "$SH" set rules.coder nosuchtopic
ok "set: bad role name refused" no "$SH" set 'a b' claude

# 11. ping: one bare call per distinct setting
out=$("$SH" ping coder 2>&1)
ok "ping: the role answers" row "$out" '^ok +coder'
ok "ping: no rules are sent" no has "$CALLS/nomark.prompt" "(core)"
ok "ping: web search is off" no arg nomark --search
"$SH" set twin codex - low >/dev/null
"$SH" set deep gdr >/dev/null
"$SH" set bad ollama >/dev/null
out=$("$SH" ping 2>&1)
rc=$?
ok "ping: every role by default" row "$out" '^ok +leader'
ok "ping: the same setting is called once" row "$out" '^same +twin'
ok "ping: the paid gdr is never called" row "$out" '^skipped +deep'
ok "ping: a failure is reported" row "$out" '^FAILED +bad'
ok "ping: the reason is shown" row "$out" 'ollama needs a model'
ok "ping: names no log file, because it keeps none" no row "$out" 'log:'
ok "ping: exits non-zero on a failure" [ $rc -ne 0 ]
ok "ping: leaves no files behind" [ -z "$(ls "$T/empty")" ]

# 12. a rule topic without a file stops the call
R="$T/empty/r12"
mkdir -p "$R"
printf 'MARK-topic\n' >"$R/leader.prompt.md"
printf 'rules.leader = nosuchtopic\n' >"$R/roles.conf"
out=$("$SH" run "$R" 2>&1)
ok "rules: unknown topic fails the call" row "$out" '^FAILED +leader'
ok "rules: unknown topic never reaches the CLI" [ ! -e "$CALLS/MARK-topic.args" ]
rm -rf "$R"

# 13. install.sh: skill into every CLI found, then the status
H3="$T/home3"
mkdir -p "$H3/.claude/commands" "$H3/.claude/skills/aitf/modes"
printf "Run the \`aitf\` skill in **judge** mode\n" >"$H3/.claude/commands/deep_judge.md"
printf "Run the \`aitf\` skill in **research** mode\n" >"$H3/.claude/commands/심층.md"
echo "MY-OWN command" >"$H3/.claude/commands/deep_setup.md"
echo "old setup mode" >"$H3/.claude/skills/aitf/modes/setup.md"
export HOME="$H3"
out=$(bash "$(dirname "$SH")/../../../install.sh" 2>&1)
ok "install: Claude Code skill" [ -f "$H3/.claude/skills/aitf/scripts/aitf.sh" ]
ok "install: Claude Code commands" [ -f "$H3/.claude/commands/hyper_research.md" ]
ok "install: an old aitf command is removed" [ ! -e "$H3/.claude/commands/deep_judge.md" ]
ok "install: an old Korean alias is removed" [ ! -e "$H3/.claude/commands/심층.md" ]
ok "install: a file of your own with an old name stays" has "$H3/.claude/commands/deep_setup.md" "MY-OWN"
ok "install: an old skill file is removed" [ ! -e "$H3/.claude/skills/aitf/modes/setup.md" ]
ok "install: removals are reported" row "$out" "removed +old command .*deep_judge.md"
ok "install: Codex skill" [ -f "$H3/.codex/skills/aitf/SKILL.md" ]
ok "install: Antigravity plugin" arg nomark install
ok "install: shows the connections" row "$out" '^claude +found +ok'
ok "install: points to setup" row "$out" 'aitf change'

# 13b. install.sh --update: pulls the latest version of the clone, then installs it
R="$(cd "$(dirname "$SH")/../../.." && pwd)"
UP="$T/up-origin"
mkdir -p "$UP"
cp -R "$R/install.sh" "$R/skills" "$R/commands" "$UP/"
git -C "$UP" init -q && git -C "$UP" -c user.name=t -c user.email=t@t add -A &&
  git -C "$UP" -c user.name=t -c user.email=t@t commit -qm v1
git clone -q "$UP" "$T/up-clone"
echo "# new in v2" >"$UP/commands/zz_new.md"
git -C "$UP" -c user.name=t -c user.email=t@t add -A && git -C "$UP" -c user.name=t -c user.email=t@t commit -qm v2
H4="$T/home4"
mkdir -p "$H4"
export HOME="$H4"
out=$(bash "$T/up-clone/install.sh" --update 2>&1)
ok "update: pulls the new version" [ -f "$T/up-clone/commands/zz_new.md" ]
ok "update: installs the new version" [ -f "$H4/.claude/commands/zz_new.md" ]
mkdir -p "$T/nogit" && cp "$R/install.sh" "$T/nogit/"
out=$(bash "$T/nogit/install.sh" --update 2>&1)
ok "update: refuses a folder that is not a git clone" row "$out" 'not a git clone'

# 14. run output inside a project's .aitf stays out of git; its settings can still be committed
G="$T/proj3"
mkdir -p "$G/.aitf/rules"
git -C "$G" init -q 2>/dev/null
echo "coder = claude haiku" >"$G/.aitf/roles.conf"
echo "PROJ3-CORE" >"$G/.aitf/rules/core.md"
prompts "$G/.aitf/run1/r1" coder
"$SH" run "$G/.aitf/run1/r1" >/dev/null
"$SH" pack "$G/.aitf/run1/r1" >/dev/null
st=$(git -C "$G" status --porcelain --untracked-files=all)
ok "private: .aitf gets a .gitignore" [ -f "$G/.aitf/.gitignore" ]
ok "private: prompts and answers are ignored by git" no row "$st" 'run1'
ok "private: roles.conf can still be committed" row "$st" '\.aitf/roles\.conf$'
ok "private: rule files can still be committed" row "$st" '\.aitf/rules/core\.md$'
echo "mine" >"$G/.aitf/.gitignore"
"$SH" run "$G/.aitf/run1/r1" >/dev/null
ok "private: an existing .gitignore is left alone" [ "$(cat "$G/.aitf/.gitignore")" = mine ]
rm -f "$G/.aitf/.gitignore"
"$SH" pack "$G/.aitf/run1/r1" >/dev/null
ok "private: pack alone writes it too" [ -f "$G/.aitf/.gitignore" ]
rm -f "$G/.aitf/.gitignore"
"$SH" ask coder "$G/.aitf/run1/r1/coder.prompt.md" "$G/.aitf/run1/r1/again.answer.md"
ok "private: ask alone writes it too" [ -f "$G/.aitf/.gitignore" ]
ok "private: no .gitignore outside a .aitf directory" [ -z "$(find "$T/proj" "$T/empty" "$T/elsewhere" -name .gitignore)" ]

# 15. nothing personal in the shipped files: e-mail addresses, home directories, session ids, keys
REPO=$(cd "$(dirname "$SH")/../../.." && pwd)
pat='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}'
pat="$pat"'|/(Users|home)/[A-Za-z0-9._-]+/|/private/(tmp|var)/[A-Za-z0-9]|[A-Z]:\\Users\\'
pat="$pat"'|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
pat="$pat"'|(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}'
pat="$pat"'|AIza[0-9A-Za-z_-]{30,}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY'
hits=$(cd "$REPO" && grep -rIlE --exclude-dir=.git --exclude-dir=.aitf -- "$pat" . | tr '\n' ' ')
ok "privacy: no e-mail address, home directory, session id or key in the shipped files: $hits" [ -z "$hits" ]

# 16. key-shaped text is never sent: the call stops and names the line, not the key
R=runs/r16
mkdir -p "$R"
key="sk-" # built in two steps so that this file holds no key-shaped text itself
key="${key}abcdefghij0123456789ABCD"
printf 'MARK-key\nline two\ntoken: %s\n' "$key" >"$R/coder.prompt.md"
printf 'safe line\n-----BEGIN OPENSSH %s KEY-----\n' PRIVATE >"$R/id.txt"
printf 'MARK-pem\n@include id.txt\n' >"$R/leader.prompt.md"
prompts "$R" researcher
out=$("$SH" run "$R" 2>&1)
rc=$?
n=$(grep -nF -- "$key" "$R/coder.sent.md" | cut -d: -f1)
ok "keys: run exits non-zero" [ $rc -ne 0 ]
ok "keys: the role is reported as failed" row "$out" '^FAILED +coder .*key-shaped'
ok "keys: the prompt never reaches the CLI" [ ! -e "$CALLS/MARK-key.args" ]
ok "keys: the line is named" row "$out" "^FAILED +coder .*line ${n}[^0-9]"
ok "keys: the key itself is not printed" no row "$out" "$key"
ok "keys: the reason is in the log" has "$R/coder.answer.md.log" "key-shaped"
ok "keys: an included file is checked too" [ ! -e "$CALLS/MARK-pem.args" ]
ok "keys: other roles still run" has "$R/researcher.answer.md" "answer from agy"
AITF_SECRETS=allow "$SH" run "$R" >/dev/null 2>&1
ok "keys: AITF_SECRETS=allow sends it anyway" has "$CALLS/MARK-key.prompt" "$key"

echo "passed $pass, failed $fail"
[ "$fail" -eq 0 ]

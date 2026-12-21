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
case "$*" in # a status command is the whole command line; a prompt passed as an argument may hold the same words
  "auth status" | "login status" | models | list)
    case " ${STUB_LOGOUT:-} " in *" $name "*) exit 1 ;; esac
    exit 0 ;;
  "run --help") # ollama's flags; --hidethinking came in Ollama 0.9.0
    echo "      --nowordwrap               Don't wrap words to the next line automatically"
    [ -n "${STUB_OLD_OLLAMA:-}" ] || echo "      --hidethinking             Hide thinking output (if provided)"
    exit 0 ;;
  --version) echo "$name 9.8.7"; exit 0 ;;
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
mark=$(printf '%s' "$prompt" | grep -o 'MARK-[a-z0-9_]*' | head -1)
mark=${mark:-nomark}
printf '%s\n' "$@" >"$CALLS/$mark.args"
printf '%s\n' "$prompt" >"$CALLS/$mark.prompt"
pwd -P >"$CALLS/$mark.cwd"
if [ -n "${STUB_FIND:-}" ]; then # what the call could read in its folder
  find . -type f | sort >"$CALLS/$mark.files"
  grep -rlF -- "$STUB_FIND" . >"$CALLS/$mark.found" 2>/dev/null
fi
printf 'GIT_CONFIG_GLOBAL=%s\nCLAUDE_CODE_MAX_RETRIES=%s\n' "${GIT_CONFIG_GLOBAL-}" "${CLAUDE_CODE_MAX_RETRIES-}" >"$CALLS/$mark.env"
case " ${STUB_LIMITED:-} " in *" $name "*) echo "ERROR: You have hit your usage limit." >&2; exit 1 ;; esac
case $prompt in *STUB-ECHO*) printf '%s\n' "$prompt" >&2 ;; esac # as codex does, the prompt goes to the log too
case $prompt in *STUB-SLEEP*) exec sleep 20 ;; esac
case $prompt in *STUB-FAIL*) echo "boom" >&2; exit 3 ;; esac
case $prompt in *STUB-LIMIT*) printf '%s\n' "ERROR: You have hit your usage limit." "tokens used" "10,453" >&2; exit 1 ;; esac
case $prompt in *STUB-ERROR*) printf '%s\n' "ERROR: stream disconnected before completion" "tokens used" "10,453" >&2; exit 1 ;; esac
case $prompt in *STUB-QUOTA*) printf '%s\n' >&2 \
  "error: Individual quota reached. Please upgrade your subscription to increase your limits. Resets in 23h30m59s." \
  'AGY_ERROR: {"short_error":"RESOURCE_EXHAUSTED (code 429): Individual quota reached. Resets in 23h30m59s.","error_code":429}'
  exit 3 ;; esac # agy's two lines at its quota, from a real log
case $prompt in *STUB-EMPTY*) exit 0 ;; esac
case $prompt in *STUB-DENIED*) echo "tool denied" >&2; exit 0 ;; esac
case $prompt in *STUB-PATH*) mark="$mark at $(pwd -P)/src/a.py" ;; esac
case $prompt in *"AiTF quiz"*) if [ -n "${STUB_QUIZ:-}" ]; then # the canned answer; @CWD@ becomes the call's folder
  a=$(sed "s#@CWD@#$(pwd -P)#g" "$STUB_QUIZ")
  if [ -n "$out" ]; then printf '%s\n' "$a" >"$out"; else printf '%s\n' "$a"; fi
  exit 0
fi ;; esac
if [ -n "$out" ]; then echo "answer from $name for $mark" >"$out"; else echo "answer from $name for $mark"; fi
EOF
chmod +x "$T/bin/claude"
for n in codex agy ollama gemini-api; do cp "$T/bin/claude" "$T/bin/$n"; done

# matplotlib keeps its font cache in the user's config folder: keep the real one, or the fake HOME rebuilds it every run
MPLCONFIGDIR=$(python3 -c 'import matplotlib; print(matplotlib.get_configdir())' 2>/dev/null) && export MPLCONFIGDIR
export PATH="$T/bin:$PATH" HOME="$T/home" CALLS="$T/calls"
unset XDG_CONFIG_HOME AITF_WRITE AITF_READ AITF_SEARCH AITF_TIMEOUT AITF_SECRETS CLAUDE_CONFIG_DIR CODEX_HOME GIT_CONFIG_GLOBAL AITF_PYTHON CLAUDE_CODE_MAX_RETRIES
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

# Frontier start
unset AITF_FRONTIER
mkdir "$T/frontier"
cd "$T/frontier" || exit 1
ok "Frontier defaults off" row "$("$SH" frontier status)" '^off$'
ok "status is read-only" no test -e .aitf
"$SH" rules leader >baseline
ok "one run on" row "$(AITF_FRONTIER=on "$SH" rules leader)" '^## Frontier'
ok "override is read-only" no test -e .aitf
mkdir .aitf
echo "leader = claude opus" >.aitf/roles.conf
cp .aitf/roles.conf before
ok "enable project" "$SH" frontier on
ok "retain roles" cmp before .aitf/roles.conf
ok "reject invalid command" no "$SH" frontier yes
ok "stored on" row "$("$SH" frontier status)" '^on$'
ok "reject invalid override" no env AITF_FRONTIER=yes "$SH" rules leader
AITF_FRONTIER=off "$SH" rules leader >temporary
ok "one run off" cmp baseline temporary
prompts .aitf/demo sj_a sj_b sj_c sj_web
printf 'sj_a = claude opus\nsj_b = codex -\nsj_c = agy -\nsj_web = web chatgpt -\n' >.aitf/demo/roles.conf
cd "$T/proj" || exit 1
ok "isolated project" row "$("$SH" frontier status)" '^off$'
"$SH" run "$T/frontier/.aitf/demo" >/dev/null 2>&1
for mark in sj_a sj_b sj_c; do
  ok "Frontier reaches $mark" has "$CALLS/MARK-$mark.prompt" "## Frontier"
done
ok "Frontier reaches web handoff" has "$T/frontier/.aitf/demo/sj_web.sent.md" "## Frontier"
cd "$T/frontier" || exit 1
ok "disable project" "$SH" frontier off
"$SH" rules leader >disabled
ok "restore original rules" cmp baseline disabled
cd "$T/proj" || exit 1
# Frontier end

# Efficiency
unset AITF_MAX_BYTES AITF_REVIEW
mkdir "$T/efficient"
cd "$T/efficient" || exit 1
ok "init saves objective" "$SH" init "compare cost under a fixed deadline"
ok "init refuses overwrite" no "$SH" init "different"
ok "init resumes" row "$("$SH" init)" 'fixed deadline'
ok "model lists roles" row "$("$SH" model)" '^leader '
ok "model project override" "$SH" model proof codex -
ok "model stays local" has .aitf/roles.conf 'proof = codex -'
prompts .aitf/round proof judge2
echo 'judge2 = claude opus' >.aitf/round/roles.conf
echo '@include ../goal.md' >>.aitf/round/proof.prompt.md
before=$("$SH" preview .aitf/round | awk '/^total / {print $2}')
ok "preview counts without calls" row "$before" '^[1-9][0-9]*$'
ok "preview never dispatches" no test -e "$CALLS/MARK-proof.prompt"
ok "budget blocks entire round" no env AITF_MAX_BYTES=$((before-1)) "$SH" run .aitf/round
ok "no partial dispatch" no test -e "$CALLS/MARK-judge2.prompt"
ok "exact budget works" env AITF_MAX_BYTES="$before" "$SH" run .aitf/round
ok "explicit goal reaches peer" has "$CALLS/MARK-proof.prompt" 'fixed deadline'
ok "no implicit sharing" no has "$CALLS/MARK-judge2.prompt" 'fixed deadline'
ok "ask cap fails closed" no env AITF_MAX_BYTES=1 "$SH" ask proof .aitf/round/proof.prompt.md .aitf/round/proof.answer.md
ok "cap preserves answer" has .aitf/round/proof.answer.md "answer from codex"
ok "unchanged input can be reviewed for reuse" "$SH" reuse .aitf/round proof
echo revised >>.aitf/goal.md
ok "changed include invalidates reuse" no "$SH" reuse .aitf/round proof
echo "doi:10.1234/example" >source.txt
echo "An example passage." >>source.txt
ok "local source check" "$SH" cite source.txt 10.1234/example "example passage"
ok "reject invented passage" no "$SH" cite source.txt 10.1234/example "invented"
ok "reject wrong ID" no "$SH" cite source.txt 10.1234/other "example passage"
echo "third view" >.aitf/round/leader.answer.md
ok "ring pack" env AITF_REVIEW=ring "$SH" pack .aitf/round
for r in proof judge2 leader; do
  ok "ring one peer for $r" test "$(grep -c '^## Answer ' ".aitf/round/pack/for-$r.md")" = 1
done
ok "ring retains all for verdict" test "$(grep -c '^## Answer ' .aitf/round/pack/all.md)" = 3
cd "$T/proj" || exit 1
# End efficiency

# 1. default roles
out=$("$SH" roles)
ok "roles: leader is claude opus" row "$out" '^leader +claude +opus '
ok "roles: coder is codex gpt-6.2-astra high" row "$out" '^coder +codex +gpt-6.2-astra +high '
ok "roles: researcher is agy gemini-4-neon-high" row "$out" '^researcher +agy +gemini-4-neon-high '
ok "roles: presenter is codex gpt-6.2-astra medium" row "$out" '^presenter +codex +gpt-6.2-astra +medium '
ok "roles: rule topics listed" row "$out" '^coder .*core coding design$'

# 2. run: every role reaches its CLI with its model, effort and rules
R="runs/r 1"
prompts "$R" leader coder researcher presenter
out=$("$SH" run "$R")
rc=$?
ok "run: exit 0" [ $rc -eq 0 ]
ok "run: four ok lines" [ "$(printf '%s\n' "$out" | grep -c '^ok ')" -eq 4 ]
ok "run: each line reports the bytes sent and received" row "$out" "^ok +coder .*sent $(wc -c <"$R/coder.sent.md" | tr -d ' ') B, answer $(wc -c <"$R/coder.answer.md" | tr -d ' ') B\$"
ok "run: leader answered by claude" has "$R/leader.answer.md" "answer from claude for MARK-leader"
ok "run: coder answered by codex" has "$R/coder.answer.md" "answer from codex for MARK-coder"
ok "run: researcher answered by agy" has "$R/researcher.answer.md" "answer from agy for MARK-researcher"
ok "claude: --model opus" arg MARK-leader opus
ok "codex: -m gpt-6.2-astra" arg MARK-coder gpt-6.2-astra
ok "codex: coder effort high, named because peers do not read the effort in config.toml" arg MARK-coder 'model_reasoning_effort="high"'
ok "codex: presenter effort medium" arg MARK-presenter 'model_reasoning_effort="medium"'
ok "codex: a permission profile is selected" arg MARK-coder 'default_permissions="aitf"'
ok "codex: the profile lets commands read the project directory and system paths only, and write nothing" arg MARK-coder 'permissions.aitf.filesystem={":minimal"="read",":slash_tmp"="deny",":tmpdir"="deny",":workspace_roots"={"."="read"}}'
ok "codex: the older sandbox flag is not passed along with the profile" no arg MARK-coder -s
ok "codex: git gets an empty global config, because the profile hides ~/.gitconfig" has "$CALLS/MARK-coder.env" "GIT_CONFIG_GLOBAL=/dev/null"
ok "codex: web search on by default" arg MARK-coder --search
ok "codex: while search is on, Codex's search setting is left alone" no arg MARK-coder 'web_search="disabled"'
ok "codex: prompt comes from stdin" arg MARK-coder -
ok "agy: --model gemini-4-neon-high" arg MARK-researcher gemini-4-neon-high
ok "agy: --sandbox" arg MARK-researcher --sandbox
ok "claude: no MCP servers" arg MARK-leader --strict-mcp-config
ok "claude: only the user's settings are read, so a project's .claude hooks and env do not apply" sh -c 'grep -xF -A1 -- --setting-sources "$1" | tail -n 1 | grep -qxF user' _ "$CALLS/MARK-leader.args"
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
ok "rules: coder gets coding" has "$CALLS/MARK-coder.prompt" "(coding)"
ok "rules: no role gets experiment by default" no has "$CALLS/MARK-coder.prompt" "(experiment)"
ok "rules: coder does not get research" no has "$CALLS/MARK-coder.prompt" "(research)"
ok "rules: researcher gets research" has "$CALLS/MARK-researcher.prompt" "(research)"
ok "rules: presenter gets present" has "$CALLS/MARK-presenter.prompt" "(present)"
ok "rules: come before the task" [ "$(grep -n '(core)' "$CALLS/MARK-coder.prompt" | head -1 | cut -d: -f1)" -lt "$(grep -n 'MARK-coder' "$CALLS/MARK-coder.prompt" | cut -d: -f1)" ]
ok "run: assembled prompt is kept" has "$R/coder.sent.md" "MARK-coder"
ok "calls: run records one line per call" [ "$(wc -l <"$R/calls.tsv" | tr -d ' ')" -eq 4 ]
ok "calls: a line holds the role, the AI, the exit code, the bytes and the seconds" row "$(cat "$R/calls.tsv")" "^coder	codex gpt-6.2-astra high	0	$(wc -c <"$R/coder.sent.md" | tr -d ' ')	$(wc -c <"$R/coder.answer.md" | tr -d ' ')	[0-9]+\$"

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
printf 'MARK-plain\n' >"$R/codex.prompt.md"
printf 'local = ollama deepseek-r1:14b\ndr = gdr\nbare = ollama\n' >"$R/roles.conf"
prompts "$R" local dr
"$SH" run "$R" >/dev/null
ok "codex: a role without an effort is called" has "$R/codex.answer.md" "answer from codex for MARK-plain"
ok "codex: a role without an effort sends no effort override" no grep -q model_reasoning_effort "$CALLS/MARK-plain.args"
ok "include: file content is inlined" has "$CALLS/MARK-inc.prompt" "INCLUDED-TEXT"
ok "include: directive line is removed" no has "$CALLS/MARK-inc.prompt" "@include"
ok "provider name works as a role" has "$R/agy.answer.md" "answer from agy"
ok "provider-name role uses the CLI model" no arg MARK-inc --model
ok "ollama: model with a colon" arg MARK-local deepseek-r1:14b
ok "ollama: no word-wrap codes in the answer" arg MARK-local --nowordwrap
ok "ollama: thinking text is left out of the answer" arg MARK-local --hidethinking
ok "gdr: default agent" arg MARK-dr deep-research-preview-04-2026
printf 'MARK-ask\n' >"$R/q.md"
"$SH" ask coder "$R/q.md" "$R/q.out.md"
ok "ask: single call by role" has "$R/q.out.md" "answer from codex for MARK-ask"
R=runs/r4old
mkdir -p "$R"
printf 'old = ollama llama3.2:1b\n' >"$R/roles.conf"
prompts "$R" old
STUB_OLD_OLLAMA=1 "$SH" run "$R" >/dev/null
ok "ollama: an ollama older than 0.9.0, without --hidethinking, still answers" has "$R/old.answer.md" "answer from ollama for MARK-old"
ok "ollama: --hidethinking is not passed to an ollama that does not have it" no arg MARK-old --hidethinking
ok "ollama: --nowordwrap is passed to it" arg MARK-old --nowordwrap

# 5. failures are reported, never hidden
R=runs/r5
mkdir -p "$R"
printf 'MARK-miss\n@include nothere.txt\n' >"$R/coder.prompt.md"
printf 'MARK-ghost\n' >"$R/ghost.prompt.md"
printf 'MARK-empty STUB-EMPTY\n' >"$R/leader.prompt.md"
printf 'MARK-boom STUB-FAIL\n' >"$R/researcher.prompt.md"
printf 'MARK-bare\n' >"$R/bare.prompt.md"
printf 'MARK-denied STUB-DENIED\n' >"$R/agy.prompt.md"
printf 'MARK-limit STUB-LIMIT\n' >"$R/codex.prompt.md"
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
ok "limit: a usage limit is LIMIT, with the CLI's line" row "$out" '^LIMIT +codex .*usage limit'
ok "limit: a line of numbers at the end of the log is not taken for that line" no row "$out" '^LIMIT +codex .*: 10,453'
ok "fail: without such a line, the last log line is the reason" row "$out" '^FAILED +researcher .*: boom '
ok "fail: a failed role reports its bytes too" row "$out" '^FAILED +researcher .*sent [1-9][0-9]* B, answer 0 B$'
R=runs/r6
mkdir -p "$R"
printf 'MARK-slow STUB-SLEEP\n' >"$R/leader.prompt.md"
start=$(date +%s)
out=$(AITF_TIMEOUT=2 "$SH" run "$R" 2>&1)
ok "timeout: reported as failed" row "$out" '^FAILED +leader'
ok "timeout: reason in the log" has "$R/leader.answer.md.log" "timed out"
ok "timeout: the reason shown is the timeout" row "$out" '^FAILED +leader .*timed out after 2s'
ok "timeout: peer is killed early" [ $(($(date +%s) - start)) -lt 15 ]

# 5b. web: the deep research of an app's website, run by the user
R=runs/rw
mkdir -p "$R"
printf 'web_g = web gemini pro-x\nweb_c = web chatgpt -\nweb_a = web claude -\napi = gdr\nweb_n = web\n' >"$R/roles.conf"
prompts "$R" web_g web_c web_a web_n
out=$("$SH" run "$R" 2>&1)
rc=$?
ok "web: a failed role outranks waiting" [ $rc -eq 1 ]
ok "web: waiting is reported" row "$out" '^WAITING +web_g'
ok "web: an app is required" row "$out" '^FAILED +web_n'
ok "web: the prompt to paste is written" has "$R/web_g.sent.md" "MARK-web_g"
ok "web: it gets the researcher's rules" has "$R/web_g.sent.md" "(research)"
ok "web: ChatGPT can start without a slash command" no has "$R/web_c.answer.md.log" "/Deepresearch"
ok "web: ChatGPT explains Instant" has "$R/web_c.answer.md.log" "Instant"
ok "web: Claude requires web search" has "$R/web_a.answer.md.log" "web search"
ok "web: Gemini starts after plan review" has "$R/web_g.answer.md.log" "Start research"
for role in web_a web_c web_g; do
  ok "web: $role stays pending" row "$out" "^WAITING +$role "
  ok "web: $role does not invoke a provider" [ ! -e "$CALLS/MARK-$role.args" ]
  ok "web: $role requires an actual report" has "$R/$role.answer.md.log" "WAITING"
done
prompts "$R" api
mixed=$("$SH" run "$R" api web_c web_g web_a 2>&1)
ok "web: pending even with a completed API role" [ $? -eq 3 ]
ok "web: Claude still waits alongside API" row "$mixed" '^WAITING +web_a '
ok "web: separate API answer" has "$R/api.answer.md" "answer from gemini-api"
ok "web: no API result copied into ChatGPT" [ ! -s "$R/web_c.answer.md" ]
ok "web: the steps name the address" has "$R/web_g.answer.md.log" "https://gemini.google.com/"
ok "web: the steps name the model" has "$R/web_g.answer.md.log" "pro-x"
ok "web: no answer file is invented" [ ! -s "$R/web_g.answer.md" ]
rm -f "$R/web_n.prompt.md"
out=$("$SH" run "$R" web_g web_c web_a 2>&1)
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

# usage and rate limits: LIMIT with the CLI's own line; the prompt that codex writes to its log does not count
R=runs/r6l
mkdir -p "$R"
printf '%s\n' 'leader = claude' 'coder = codex' 'presenter = codex' 'other = codex' 'researcher = agy' >"$R/roles.conf"
printf 'MARK-quota STUB-QUOTA\n' >"$R/researcher.prompt.md"
printf 'MARK-echo STUB-ECHO\nERROR: You have hit your usage limit.\nA rate limit, a quota, 429 Too Many Requests.\n' >"$R/coder.prompt.md"
printf 'MARK-echofail STUB-ECHO STUB-FAIL\nERROR: You have hit your usage limit.\n' >"$R/presenter.prompt.md"
printf 'MARK-error STUB-ERROR\n' >"$R/other.prompt.md"
printf 'MARK-retries\n' >"$R/leader.prompt.md"
out=$("$SH" run "$R" 2>&1)
rc=$?
ok "limit: a quota error is LIMIT" row "$out" '^LIMIT +researcher '
ok "limit: its line shows the reset time that the CLI printed, then the bytes" row "$out" '^LIMIT +researcher .*Resets in 23h30m59s.* sent [1-9][0-9]* B, answer 0 B$'
ok "limit: a call whose prompt names limits is still ok" row "$out" '^ok +coder '
ok "limit: a failed call whose prompt holds a limit line is FAILED, and that line is not the reason" row "$out" '^FAILED +presenter .*: boom '
ok "limit: the reason is the last line that names an error, not a later line of numbers" row "$out" '^FAILED +other .*: ERROR: stream disconnected'
ok "limit: run exits non-zero" [ $rc -ne 0 ]
ok "limit: claude peers retry 3 times, not Claude Code's default 10" has "$CALLS/MARK-retries.env" "CLAUDE_CODE_MAX_RETRIES=3"
CLAUDE_CODE_MAX_RETRIES=7 "$SH" ask leader "$R/leader.prompt.md" "$R/leader.answer.md" >/dev/null 2>&1
ok "limit: a retry count that the user set wins" has "$CALLS/MARK-retries.env" "CLAUDE_CODE_MAX_RETRIES=7"

# 6. options
R=runs/r7
prompts "$R" coder
printf 'MARK-noweb\n' >"$R/claude.prompt.md"
AITF_WRITE="coder" AITF_SEARCH=0 "$SH" run "$R" >/dev/null
ok "write: codex gets workspace-write" arg MARK-coder workspace-write
ok "write: the older sandbox is used, without the profile" no arg MARK-coder 'default_permissions="aitf"'
ok "search: AITF_SEARCH=0 turns it off" no arg MARK-coder --search
ok "search: and turns off Codex's default cached search too" arg MARK-coder 'web_search="disabled"'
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
Q=runs/lab # the rounds of one run: a role has the same label in each of them
mkdir -p "$Q/r1" "$Q/r2"
for r in leader coder researcher presenter claude agy; do echo "one $r" >"$Q/r1/$r.answer.md"; done
echo "at $PWD/x.py" >"$Q/r1/presenter.answer.md"
"$SH" pack "$Q/r1" >/dev/null
first=$(cut -f1,2 "$Q/r1/pack/labels.tsv" | sort)
"$SH" pack "$Q/r1" >/dev/null
ok "labels: packing a round again keeps them" [ "$(cut -f1,2 "$Q/r1/pack/labels.tsv" | sort)" = "$first" ]
for r in leader coder researcher claude agy ollama; do echo "two $r" >"$Q/r2/$r.answer.md"; done # presenter is silent, ollama is new
"$SH" pack "$Q/r2" Evaluation >/dev/null
ok "labels: a role keeps its label in the next round" [ "$(cut -f1,2 "$Q/r2/pack/labels.tsv" | grep -v ollama | sort)" = "$(printf '%s\n' "$first" | grep -v presenter)" ]
ok "labels: a role that joins later gets a letter that no role had" [ "$(awk -F'\t' '$2 == "ollama" { print $1 }' "$Q/r2/pack/labels.tsv")" = G ]
L=$(awk -F'\t' '$2 == "coder" { print $1 }' "$Q/r1/pack/labels.tsv")
ok "labels: the next round is packed under the kept labels" [ "$(grep -A2 "^## Evaluation $L\$" "$Q/r2/pack/all.md" | tail -1)" = "two coder" ]
ok "paths: outside a .aitf directory the answers are packed as they are" has "$Q/r1/pack/all.md" "at $PWD/x.py"
O=runs/own # own-<role>.md: the start of the role's own answer, where round 1 asks for the position
mkdir -p "$O"
printf '**1. Position**\n\nKeep the plan as it is: its measured cost is small.\nSecond line of the position.\n\n**2. Reasons**\nreason one\n' >"$O/coder.answer.md"
printf 'One long first line that states the whole position of this answer.\n\nAll sizes refer to the saved run.\n' >"$O/leader.answer.md"
printf '1) Position\n' >"$O/researcher.answer.md"
for i in one two three four; do echo "line $i of the position, long enough to count as text" >>"$O/researcher.answer.md"; done
printf '## 1. Position\nThe position, in one line that is long enough to count.\n## 2. Reasons\nreason two\n' >"$O/presenter.answer.md"
"$SH" pack "$O" >/dev/null
ok "own: pack writes the start of each answer for the same role" has "$O/pack/own-coder.md" "Keep the plan as it is"
ok "own: a heading before the position stays with it" has "$O/pack/own-coder.md" "**1. Position**"
ok "own: a blank line after the position ends the excerpt" sh -c 'grep -q "Second line of the position" "$1" && ! grep -q "reason one" "$1"' _ "$O/pack/own-coder.md"
ok "own: an answer that starts with its position gives one paragraph" sh -c 'grep -q "One long first line" "$1" && ! grep -q "All sizes" "$1"' _ "$O/pack/own-leader.md"
ok "own: at most three lines of text" sh -c 'grep -q "line three" "$1" && ! grep -q "line four" "$1"' _ "$O/pack/own-researcher.md"
ok "own: a heading after the position ends the excerpt" sh -c 'grep -q "The position, in one line" "$1" && ! grep -q "Reasons" "$1"' _ "$O/pack/own-presenter.md"
ok "own: a role gets no other answer" sh -c '[ -s "$1" ] && ! grep -q "One long first line" "$1"' _ "$O/pack/own-coder.md"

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
ok "ping: and Codex's default cached search too" arg nomark 'web_search="disabled"'
"$SH" set twin codex - low >/dev/null
"$SH" set deep gdr >/dev/null
"$SH" set bad ollama >/dev/null
"$SH" set cloudy ollama deepseek-v4-pro:cloud >/dev/null
"$SH" set cloudy2 ollama gpt-oss:120b-cloud >/dev/null
out=$("$SH" ping 2>&1)
rc=$?
ok "ping: every role by default" row "$out" '^ok +leader'
ok "ping: the same setting is called once" row "$out" '^same +twin'
ok "ping: the paid gdr is never called" row "$out" '^skipped +deep'
ok "ping: an ollama model tagged cloud is paid and never called" row "$out" '^skipped +cloudy '
ok "ping: the -cloud form of the tag too" row "$out" '^skipped +cloudy2 '
ok "ping: a failure is reported" row "$out" '^FAILED +bad'
ok "ping: the reason is shown" row "$out" 'ollama needs a model'
ok "ping: names no log file, because it keeps none" no row "$out" 'log:'
ok "ping: exits non-zero on a failure" [ $rc -ne 0 ]
ok "ping: leaves no files behind" [ -z "$(ls "$T/empty")" ]
out=$("$SH" roles)
ok "roles: an ollama model tagged cloud is listed as paid" row "$out" '^paid:.* cloudy( |$)'
ok "roles: the -cloud form too" row "$out" '^paid:.* cloudy2( |$)'
ok "roles: gdr is listed as paid" row "$out" '^paid:.* deep( |$)'
ok "roles: an ollama model without a cloud tag is not" no row "$out" '^paid:.* bad( |$)'
mkdir -p "$T/ptmp"
printf 'coder = gdr\n' >"$T/ptmp/roles.conf"
out=$(TMPDIR="$T/ptmp" "$SH" ping coder 2>&1)
ok "ping: a roles.conf above its temp folder does not change the setting it calls" row "$out" '^ok +coder +\(codex'
ok "ping: so the paid gdr is not called that way" no arg nomark deep-research-preview-04-2026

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
echo 'Run the `aitf` skill in **research** mode' >"$H3/.claude/commands/deep_research.md"
echo 'custom research' >"$H3/.claude/commands/hyper_research.md"
export HOME="$H3"
out=$(bash "$(dirname "$SH")/../../../install.sh" 2>&1)
ok "install: Claude Code skill" [ -f "$H3/.claude/skills/aitf/scripts/aitf.sh" ]
ok "install: Claude Code commands" [ -f "$H3/.claude/commands/hyper_research.md" ]
ok "install: legacy research command stays" has "$H3/.claude/commands/deep_research.md" 'the `aitf` skill'
ok "install: custom research command stays" has "$H3/.claude/commands/hyper_research.md" "custom research"
ok "install: an old aitf command is removed" [ ! -e "$H3/.claude/commands/deep_judge.md" ]
ok "install: an old Korean research alias stays" [ -e "$H3/.claude/commands/심층.md" ]
ok "install: a file of your own with an old name stays" has "$H3/.claude/commands/deep_setup.md" "MY-OWN"
ok "install: an old skill file is removed" [ ! -e "$H3/.claude/skills/aitf/modes/setup.md" ]
ok "install: removals are reported" row "$out" "removed +old command .*deep_judge.md"
ok "install: warns about a conflicting command" row "$out" "kept .*hyper_research.md"
ok "install: Codex skill" [ -f "$H3/.codex/skills/aitf/SKILL.md" ]
ok "install: Antigravity plugin" arg nomark install
ok "install: shows the connections" row "$out" '^claude +found +ok'
ok "install: points to setup" row "$out" 'aitf change'
ok "install: names the setup call on Codex and Antigravity" row "$out" 'Codex: \$aitf change +Antigravity: /aitf change'
H5="$T/home4" # Codex already has the aitf plugin: a copy of the skill would show up as a second skill
mkdir -p "$H5/.codex/plugins/cache/aitf/aitf/0.2.3"
export HOME="$H5"
out=$(bash "$(dirname "$SH")/../../../install.sh" 2>&1)
ok "install: with the aitf plugin in Codex, the skill is not copied there" [ ! -e "$H5/.codex/skills/aitf" ]
ok "install: the skipped copy is reported" row "$out" '^skipped +Codex'
ok "install: the other hosts are installed as before" [ -f "$H5/.claude/skills/aitf/SKILL.md" ]

mkdir -p "$H5/.codex/skills/aitf"
echo old >"$H5/.codex/skills/aitf/SKILL.md"
out=$(bash "$(dirname "$SH")/../../../install.sh" 2>&1)
ok "install: warns about duplicate skill" row "$out" "duplicate.*skills/aitf"
ok "install: duplicate stays unchanged" has "$H5/.codex/skills/aitf/SKILL.md" old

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

# 17. the project directory's absolute path becomes ./ in the bundles and in an answer that a call brings back
W="$T/proj4/.aitf/run1/r1"
mkdir -p "$W"
PW=$(cd "$T/proj4" && pwd -P)
enc=${PW// /%20}
enc=${enc/proj4/%70roj4} # any %XX byte is decoded, not only the space
{
  echo "plain $PW/src/a.py:3 here"
  echo "link [a.py](file://$enc/src/a.py#L3) here"
  echo "root $PW here"
  echo "sibling $PW-old/b.py and file://example.com/x%20y stay"
} >"$W/coder.answer.md"
echo "nothing to change" >"$W/leader.answer.md"
"$SH" pack "$W" >/dev/null
ok "paths: a file below the project directory gets a relative path" has "$W/pack/all.md" "plain ./src/a.py:3 here"
ok "paths: a file:// link into the project becomes a relative path" has "$W/pack/all.md" "link [a.py](./src/a.py#L3) here"
ok "paths: the project directory itself becomes ./" has "$W/pack/all.md" "root ./ here"
ok "paths: another directory and another link are left alone" has "$W/pack/all.md" "sibling $PW-old/b.py and file://example.com/x%20y stay"
ok "paths: the bundle for one role is cleaned too" has "$W/pack/for-leader.md" "plain ./src/a.py:3 here"
ok "paths: pack does not change the answer file" has "$W/coder.answer.md" "plain $PW/src/a.py:3 here"
W3="$T/proj4/.aitf/run1/r3" # bash 3.2: an empty printf -v unsets its variable, or gives it the result of the printf -v before it
mkdir -p "$W3"
printf 'a bare file:// here\nlink [a.py](file://%s/src/a.py) and a bare <file://> there\n' "$enc" >"$W3/researcher.answer.md"
echo "no links" >"$W3/leader.answer.md"
ok "paths: a file:// with no path does not stop pack" "$SH" pack "$W3"
ok "paths: a file:// with no path stays as it is" has "$W3/pack/all.md" "a bare file:// here"
ok "paths: and does not take the path of the link before it" has "$W3/pack/all.md" "link [a.py](./src/a.py) and a bare <file://> there"
W2="$T/proj4/.aitf/run1/r2"
prompts "$W2" coder
echo STUB-PATH >>"$W2/coder.prompt.md"
"$SH" run "$W2" >/dev/null
ok "paths: an answer that a call brings back has ./ for the project directory" has "$W2/coder.answer.md" "at ./src/a.py"
ok "paths: and no absolute path of it" no has "$W2/coder.answer.md" "$PW"

# 18. the shipped rule files: English text, and the rule numbers that the README cites
RULES="$REPO/skills/aitf/rules"
hangul=$(printf '[\352-\355][\200-\277][\200-\277]') # the UTF-8 bytes of a Hangul syllable
numbered() { grep -cE '^[0-9]+\. ' "$RULES/$1.md"; }
ok "rules: the shipped rule files hold no Korean text" no env LC_ALL=C grep -q -- "$hangul" "$RULES"/core.md "$RULES"/plan.md "$RULES"/design.md "$RULES"/coding.md "$RULES"/research.md "$RULES"/present.md "$RULES"/experiment.md "$RULES"/app-chatgpt.md "$RULES"/app-gemini.md "$RULES"/app-claude.md
ok "rules: core keeps A.0 to A.13, B-0 1 to 4 and E.1 to E.9" [ "$(numbered core)" -eq 27 ]
ok "rules: A.11 asks for a terse voice in answers to the host or another AI, not in the host's report" has "$RULES/core.md" "11. Terse voice in answers to the host or another AI (not in the host's report to the user)"
ok "rules: A.11 leaves A.1 and A.10 in force" has "$RULES/core.md" "A.1 and A.10 still hold."
ok "rules: A.11 keeps full sentences where a fragment could mislead or is kept" has "$RULES/core.md" "Full sentences for questions, warnings, irreversible steps, step order and text kept as a document, comment or commit."
ok "rules: coding shows a change as its changed lines with context" has "$RULES/coding.md" "changed lines with 1-2 lines of context"
ok "rules: core.md stays within 7,000 bytes (9,997 before it was tightened in 0.4.0)" [ "$(wc -c <"$RULES/core.md")" -le 7000 ]
ok "rules: coding.md grows by at most 150 bytes (1,592 before)" [ "$(wc -c <"$RULES/coding.md")" -le 1742 ]
ok "rules: the topic files keep their rule numbers" [ "$(numbered plan) $(numbered design) $(numbered coding) $(numbered research) $(numbered present) $(numbered experiment)" = "11 10 12 16 10 10" ]

# 19. verdict marks and evidence tags: one fixed English spelling, color only in the host's report, and the older marks are gone
MODES="$REPO/skills/aitf/modes"
ok "marks: core gives each claim one verdict: agree, disagree or hold" has "$RULES/core.md" "Give each judged claim one verdict: supported (agree), wrong (disagree), or unsupported / cannot check (hold)"
ok "marks: the host writes the verdicts in the user's language" has "$REPO/skills/aitf/SKILL.md" "Korean 동의 / 부정 / 보류"
ok "marks: the host keeps the AI evaluation under its own heading" has "$REPO/skills/aitf/SKILL.md" "Keep the AI evaluation (positions, scores) under its own heading"
ok "marks: the table of AIs starts with the status and gives the provider, model and effort that run printed" has "$REPO/skills/aitf/SKILL.md" "a table per AI (status, role, provider, model and effort as \`aitf.sh run\` printed them"
ok "marks: no colored mark or status without brackets is left in SKILL.md" no grep -qE '\\color[{][a-z]+[}][{](\\text[a-z]+[{])?[A-Z]' "$REPO/skills/aitf/SKILL.md"
ok "marks: every README shows the color mark of each AI" sh -c 'for f; do grep -qF -- "🟠" "$f" || exit 1; done' _ "$REPO"/README.md "$REPO"/README.ko.md "$REPO"/README.ja.md "$REPO"/README.zh-CN.md
ok "marks: the bracketed marks and statuses are only in the host's report: none in the rules, the modes or the figure briefs" no grep -rqE -- '\[(APPROVE|REJECT|HOLD|SUCCESS|FAIL)]' "$RULES" "$MODES" "$REPO/skills/aitf/fig/brief.md" "$REPO/skills/aitf/fig/brief-mermaid.md"
ok "marks: none of the older marks (APPROVE, REJECT, AFFIRM, [- REJECT], [? HOLD]) is left in the rules, the modes, the figure briefs or SKILL.md" no grep -rqE -- "APPROVE|REJECT|AFFIRM|\\[- REJECT]|\\[\\? HOLD]|color dot" "$RULES" "$MODES" "$REPO/skills/aitf/fig/brief.md" "$REPO/skills/aitf/fig/brief-mermaid.md" "$REPO/skills/aitf/SKILL.md"
ok "marks: SKILL.md gives each AI a color mark next to its name" has "$REPO/skills/aitf/SKILL.md" "claude 🟠, codex 🟢, agy 🔵"
for m in '[MEASURED]' '[INFERRED]' '[SPECULATED]' 'fixed: <what changed>' 'Decision needed:' 'no evidence' 'cannot check' 'disputed'; do
  ok "marks: core has $m" has "$RULES/core.md" "$m"
done
ok "marks: the marks stay in English in every language, with a legend" has "$RULES/core.md" "add a one-line legend in that language"
ok "marks: no praise and no unsupported intensifiers (A.10)" has "$RULES/core.md" "10. No praise, flattery or unsupported intensifiers"
ok "marks: the modes ask for the verdicts" [ "$(grep -lF -- 'agree, disagree or hold' "$MODES"/judge.md "$MODES"/research.md | wc -l | tr -d ' ')" -eq 2 ]
ok "marks: the older words are gone from the rules and the modes" no grep -rqE 'supported, wrong|supported / wrong|Check needed:|\[measured\]|contradiction fixed|stays "?unresolved' "$RULES" "$MODES"

# 20. fig: a run as a Mermaid flowchart, drawn from what each round directory holds (calls.tsv and the answers)
cd "$T/proj" || exit 1
export HOME="$T/home"
F=runs/fig
prompts "$F/r1-work" leader coder
printf 'MARK-figfail STUB-FAIL\n' >"$F/r1-work/researcher.prompt.md"
"$SH" run "$F/r1-work" >/dev/null 2>&1
echo "researcher = claude sonnet" >"$F/roles.conf" # the role that failed goes to another AI and is asked again
printf 'MARK-figredo\n' >"$F/r1-work/researcher.prompt.md"
"$SH" ask researcher "$F/r1-work/researcher.prompt.md" "$F/r1-work/researcher.answer.md"
prompts "$F/r2-eval" leader
"$SH" run "$F/r2-eval" >/dev/null
printf 'written by the host\n' >"$F/r2-eval/presenter.answer.md" # an answer with no call: the host wrote it in its own session
mkdir -p "$F/r3-verdict" "$F/material"                            # a round of the host alone, and a directory that is no round
printf 'the verdict\n' >"$F/r3-verdict/leader.answer.md"
out=$("$SH" fig "$F")
rc=$?
ok "fig: exit 0" [ $rc -eq 0 ]
ok "fig: a Mermaid flowchart in a fenced block" [ "$(printf '%s\n' "$out" | sed -n '1p;2p;$p' | tr '\n' '|')" = '```mermaid|flowchart LR|```|' ]
ok "fig: one group per round directory" [ "$(printf '%s\n' "$out" | grep -c '^  subgraph g[123]\["r[123]-')" -eq 3 ]
ok "fig: a directory that is no round gets no group" no row "$out" 'material'
ok "fig: the rounds are joined in order" [ "$(printf '%s\n' "$out" | grep -cE '^  g(1 --> g2|2 --> g3)$')" -eq 2 ]
ok "fig: one node per call, 4 in round 1 and 1 in round 2" [ "$(printf '%s\n' "$out" | grep -cE '^    c[12]_[0-9]+\[".*:::(ok|failed)$')" -eq 5 ]
ok "fig: an answer with no call is the host's own" row "$out" "^    c2_[0-9]+\\[\"presenter<br/>this session<br/>answer $(wc -c <"$F/r2-eval/presenter.answer.md" | tr -d ' ') B\"\\]:::host\$"
ok "fig: an answer that came from a call is not drawn a second time" [ "$(printf '%s\n' "$out" | grep -c ':::host$')" -eq 2 ]
ok "fig: a failed call is red and says FAILED with the exit code" row "$out" 'researcher<br/>agy gemini-4-neon-high<br/>FAILED, exit 3<br/>sent [0-9]+ B<br/>answer 0 B<br/>[0-9]+ s"\]:::failed$'
ok "fig: the call that answered is green and says ok, with the AI that answered" row "$out" 'researcher<br/>claude sonnet<br/>ok<br/>sent [0-9]+ B<br/>answer [0-9]+ B<br/>[0-9]+ s"\]:::ok$'
ok "fig: the second call of a role is tied to its first" row "$out" '^  c1_[0-9]+ -\. again \.-> c1_[0-9]+$'
ok "fig: the colors are defined once each" [ "$(printf '%s\n' "$out" | grep -cE '^  classDef (ok|failed|host) fill:#[0-9a-f]{6},stroke:#[0-9a-f]{6},color:#000$')" -eq 3 ]
mkdir -p runs/oldfig/r1 # a round that an older aitf.sh ran: a prompt was sent, an answer came, and no call was recorded
printf 'sent\n' >runs/oldfig/r1/coder.sent.md
printf 'answer\n' >runs/oldfig/r1/coder.answer.md
ok "fig: an answer to a sent prompt with no record is not taken for the host's" row "$("$SH" fig runs/oldfig)" '^    c1_1\["coder<br/>call not recorded<br/>sent 5 B<br/>answer 7 B"\]$'
mkdir -p 'runs/qfig/r1-a&b#c' # a label keeps no character that would end or change a quoted Mermaid label
printf 'x\n' >'runs/qfig/r1-a&b#c/leader.answer.md'
ok "fig: a label is cleaned" row "$("$SH" fig runs/qfig)" '^  subgraph g1\["r1-abc"\]$'
mkdir -p runs/nofig/r1
: >runs/nofig/r1/leader.answer.md
ok "fig: a run with no call and no answer is an error" no "$SH" fig runs/nofig

# 21. fig as an argument of a run: off by default, one fixed line for the last document, and the hints name it
SK="$REPO/skills/aitf/SKILL.md"
FH="$REPO/skills/aitf/fig/host.md"
ok "fig: figures are off unless the request has the argument" has "$SK" "Off by default. Only when the request has the argument \`fig\`"
ok "fig: SKILL.md, which every run reads, names the file with the steps" has "$SK" "argument \`fig\`, read \`fig/host.md\`"
ok "fig: the steps are not in SKILL.md" no has "$SK" "figbrief"
ok "fig: the line that asks for figures goes to the last document only" has "$FH" "in the prompt of the run's last document only"
ok "fig: without matplotlib the figures are the Mermaid line" has "$REPO/skills/aitf/fig/brief-mermaid.md" "FIGURES: at most 2 Mermaid figures, each in a code block marked mermaid with a one-line caption under it"
ok "fig: the skill gets the instructions from figbrief" has "$FH" "aitf.sh figbrief"
ok "fig: the skill draws the figures with render" has "$FH" "aitf.sh render <document>"
ok "fig: the figure of the run is saved in the run directory" has "$FH" "save the output of \`aitf.sh fig <run-dir>\` as \`<run-dir>/process.md\`"
for hint in "$SK" "$REPO/commands/hyper_research.md" "$REPO/commands/hyper.md"; do
  ok "fig: $(basename "$hint") mentions fig in its argument hint" grep -q 'argument-hint: .*\[fig\]' "$hint"
done

# 22. journal figures: figbrief gives the instructions this machine can draw; render draws aitf-fig blocks on this computer
FB="$REPO/skills/aitf/fig"
ok "figbrief: without Python and matplotlib, the Mermaid line" [ "$(AITF_PYTHON=/nonexistent "$SH" figbrief 2>/dev/null)" = "$(cat "$FB/brief-mermaid.md")" ]
ok "figbrief: one card per part, with its facts" has "$FB/brief.md" "One card per part"
ok "figbrief: a figure shows only what the text states" has "$FB/brief.md" "A figure shows only what the text states"
ok "figbrief: a verdict is its word, on a green, red or blue part, and a word in a Mermaid figure too" sh -c 'grep -qF "$2" "$1/brief.md" && grep -qF "$3" "$1/brief-mermaid.md"' _ "$FB" 'Write a verdict as its word, agree, disagree or hold, on a green, red or blue part' 'A verdict in a figure is its word: agree, disagree or hold.'
ok "figbrief: each step card gets an icon (an English noun from the step itself, two words joined with -), on its own line and not as a card option" sh -c 'grep -qF "Give each step card an icon" "$1" && grep -qF "plain English noun" "$1" && grep -qF "icon=microphone" "$1" && grep -qF "icon=intent" "$1" && grep -qF "icon=reply" "$1" && grep -qF "icon=heart-monitor" "$1" && ! grep -q "Options:.*icon=" "$1"' _ "$FB/brief.md"
ok "figbrief: the steps of a process go in one row" has "$FB/brief.md" "Steps of a process go in one row"
ok "figbrief: one arrow per line, the characters of an id, the words an id cannot be, and how to write a dollar sign" sh -c 'grep -qF "Arrows, one per line" "$1" && grep -qF "letters, digits and _ only" "$1" && grep -qF "not end, panel, legend or width" "$1" && grep -qF -- "$2" "$1"' _ "$FB/brief.md" 'write a dollar sign as \$'
ok "icons: only Material Symbols and Health Icons, each with its license file" sh -c '[ -s "$1/LICENSE-material-symbols.txt" ] && [ -s "$1/LICENSE-healthicons.txt" ] && [ "$(grep -oE "\"from\":\"[a-z-]+:" "$1/icons.json" | sort -u | tr -d "\n")" = "\"from\":\"healthicons:\"from\":\"material-symbols:" ]' _ "$FB"
ok "detect: says when journal figures cannot be drawn, and how to get them" row "$(AITF_PYTHON=/nonexistent "$SH" detect)" '^figures +Mermaid only.*pip install matplotlib'
mkdir -p docs
cat >docs/a.md <<'EOF'
The encoder has 2 layers.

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
Figure 1. A made-up pipeline.
EOF
out=$(AITF_PYTHON=/nonexistent "$SH" render docs/a.md)
rc=$?
ok "render: without Python and matplotlib, skipped with exit 2" [ $rc -eq 2 ]
ok "render: and it says what to install" row "$out" '^skipped: .*pip install matplotlib'
printf 'Just text.\n' >docs/e.md
out=$("$SH" render docs/e.md)
rc=$?
ok "render: a document with no aitf-fig block is no error" [ $rc -eq 0 ]
ok "render: and it says so" row "$out" '^no aitf-fig block in docs/e\.md$'
ok "render: a missing document is an error" no "$SH" render docs/none.md
ok "render: needs a document" no "$SH" render
FIGPY=
for p in python3 python; do "$p" -c 'import matplotlib' >/dev/null 2>&1 && { FIGPY=$p; break; }; done
if [ -z "$FIGPY" ]; then
  echo "skipped 41 tests of render: no Python 3 with matplotlib on this machine"
else
  ok "figbrief: with matplotlib, the aitf-fig instructions" [ "$("$SH" figbrief 2>/dev/null)" = "$(cat "$FB/brief.md")" ]
  out=$("$SH" render docs/a.md)
  rc=$?
  ok "render: exit 0" [ $rc -eq 0 ]
  ok "render: ok, the size in mm and where the files are" row "$out" '^ok +figure 1 +120 x [0-9]+ mm +docs/figures/a-1\.pdf \(also \.svg and \.png\)$'
  ok "render: PDF, SVG and PNG" sh -c '[ -s "$1.pdf" ] && [ -s "$1.svg" ] && [ -s "$1.png" ]' _ docs/figures/a-1
  ok "render: the PDF embeds its fonts, so its text stays text" has docs/figures/a-1.pdf /FontFile2
  ok "render: the PDF holds no raster image" no has docs/figures/a-1.pdf '/Subtype /Image'
  sizes=$(grep -oE 'font(-size)?: [^;"]*px' docs/figures/a-1.svg | grep -oE '[0-9.]+px' | tr -d px | sort -n | uniq)
  ok "render: no text under 5 pt" awk -v v="$(printf '%s\n' "$sizes" | head -n 1)" 'BEGIN { exit !(v != "" && v >= 5) }'
  ok "render: no text over 8 pt" awk -v v="$(printf '%s\n' "$sizes" | tail -n 1)" 'BEGIN { exit !(v != "" && v <= 8) }'
  ok "render: a number in the figure that is not in the text is named" row "$out" '^check +figure 1 +numbers not in the text: 64$'
  cat >docs/b.md <<'EOF'
```aitf-fig
grid
  a  b  ghost
end
a: box pink "x"
b: blob grey "y"
c: text "$x"
a -> nobody : grey
```
EOF
  out=$("$SH" render docs/b.md)
  rc=$?
  ok "render: a block with errors: exit 1" [ $rc -eq 1 ]
  ok "render: an unknown color, with its line" row "$out" '^FAILED +figure 1 +line 4: unknown color "pink"'
  ok "render: an unknown kind of part" row "$out" '^FAILED +figure 1 +line 5: unknown part kind "blob"'
  ok "render: math with one \$, and the message says how to write a dollar sign" row "$out" '^FAILED +figure 1 +line 6: odd number of \$ in "\$x": put math between two \$, or write a dollar sign as \\\$'
  ok "render: a grid id that is no part" row "$out" '^FAILED +figure 1 +line 2: the grid names "ghost", which is no part'
  ok "render: a part that is in no grid" row "$out" '^FAILED +figure 1 +line 6: part "c" is not in a grid'
  ok "render: an arrow to a part that does not exist" row "$out" '^FAILED +figure 1 +line 7: the arrow names "nobody", which is no part'
  ok "render: nothing is drawn for a block with errors" [ ! -e docs/figures/b-1.pdf ]
  cat >docs/l.md <<'EOF'
```aitf-fig
grid
  a
end
a: box grey "\$5 per run"
```
EOF
  out=$("$SH" render docs/l.md)
  ok "render: a dollar sign written as \\\$ is drawn as text, not read as math" sh -c 'printf "%s\n" "$1" | grep -q "^ok " && grep -qF -- "$3" "$2"' _ "$out" docs/figures/l-1.svg '>$5 per run<'
  printf '```aitf-fig\ngrid\n  a\nend\na: box grey "월 구독료 \\$5"\n```\n' >docs/n.md
  ok "render: a Korean label with \\\$ is not handed to the math reader" sh -c '! "$1" render "$2" 2>&1 >/dev/null | grep -q "does not have a glyph"' _ "$SH" docs/n.md
  cat >docs/c.md <<'EOF'
```aitf-fig
width 40
grid
  a  b  c
end
a: card blue "A long title for a card" "and a long line of facts"
b: card blue "Another long title" "more facts"
c: card blue "Third card" "facts"
a -> b
b -> c
```

```aitf-fig
width 300
grid
  a
end
a: box grey "x"
```
EOF
  out=$("$SH" render docs/c.md)
  ok "render: a figure wider than its width fails, with both widths" row "$out" '^FAILED +figure 1 +line 1: the figure needs [0-9]+ mm but is 40 mm wide'
  ok "render: a width that no journal page has" row "$out" '^FAILED +figure 2 +line 1: width must be between 40 and 183 mm'
  cat >docs/d.md <<'EOF'
```aitf-fig
width 120
grid
  a  b  c
end
a: box grey "start"
b: box grey "middle"
c: box grey "end"
a -> b
b -> c
a -> c
```
EOF
  ok "render: an arrow that crosses a part is named" row "$("$SH" render docs/d.md)" '^check +figure 1 +the arrow a -> c crosses b$'
  cat >docs/f.md <<'EOF'
```aitf-fig
width 183
panels
  A  B
  C  C
end
panel A "Inputs"
grid
  cube  noise
end
cube: glyph cube "tensor"
noise: glyph noise "noise"
panel B "Models"
legend blue "learned" | orange "fixed"
grid
  t1  t2
  f   f
end
t1: card blue "Trees" "boosted" glyph=tree
t2: card orange "Shape" "encoder" glyph=trapezoid
f: text "$y = f(x)$"
panel C "Outputs"
grid
  bars  line  fan
  iv    tl    tl
end
bars: glyph bars "bars"
line: glyph line "line"
fan: glyph fan "fan"
iv: glyph interval "interval"
tl: glyph timeline "timeline"
noise -> t1 : blue
cube -> t2 : orange dashed
t1 -> fan : green "forecast"
```
EOF
  out=$("$SH" render docs/f.md)
  rc=$?
  ok "render: panels, every glyph and an arrow between panels" [ $rc -eq 0 ]
  ok "render: the figure is as wide as asked" row "$out" '^ok +figure 1 +183 x [0-9]+ mm '
  printf '```aitf-fig\ngrid\n  a\nend\na: box green "\xf0\x9f\x9f\xa2 APPROVE"\n```\n' >docs/g.md
  ok "render: an emoji is refused, because the fonts have none" row "$("$SH" render docs/g.md)" '^FAILED +figure 1 +line 4: .* cannot be drawn'
  py() { "$FIGPY" -B -c 'import sys; sys.path.insert(0, sys.argv[1]); import aitf_fig as f
'"$1" "$FB"; }
  ok "icons: all 300 icons draw, each inside its own box" py '
import json, os
d = json.load(open(os.path.join(sys.argv[1], "icons.json")))
bad = []
for k, v in d["icons"].items():
    x, y, w, h = v["box"]
    for i, s in enumerate(v["d"]):
        e = f.path_of(s, i in v.get("evenodd", [])).get_extents()
        if not (x - 0.5 <= e.x0 < e.x1 <= x + w + 0.5 and y - 0.5 <= e.y0 < e.y1 <= y + h + 0.5):
            bad.append(k)
sys.exit(1 if bad or len(d["icons"]) != 300 else 0)'
  ok "render: a label with \\\$ is measured as plain text, the way it is drawn" py '
from matplotlib import rcParams, font_manager
have = {x.name for x in font_manager.fontManager.ttflist}
rcParams.update({"font.family": [x for x in f.FONTS if x in have] or ["DejaVu Sans"], "mathtext.fontset": "stixsans"})
sys.exit(0 if all(f.measure(s + r" \$5", 6)[0] > f.measure(s + " 5", 6)[0] for s in ("월 구독료", "料金", "cost")) else 1)'
  ok "icons: an arc is drawn on the side its flags say" py '
import numpy as np
v = np.concatenate(f.path_of("M0 0 A10 10 0 0 1 20 0").to_polygons(closed_only=False))
sys.exit(0 if np.hypot(v[:, 0] - 10, v[:, 1] + 10).min() < 0.2 and v[:, 1].max() < 0.01 else 1)'
  ok "icons: arc flags written without spaces read the same" py '
import numpy as np
a, b = (f.path_of(s).get_extents().get_points() for s in ("M0 0 A10 10 0 0 1 20 0", "M0 0a10 10 0 0120 0"))
sys.exit(0 if np.allclose(a, b) and np.allclose(a, [[0, -10], [20, 0]], atol=1e-6) else 1)'
  fill='
import numpy as np, matplotlib.pyplot as plt
from matplotlib.patches import PathPatch
def px(evenodd):  # two squares drawn the same way round: the centre and the ring of the bigger one
    fig = plt.figure(figsize=(1, 1), dpi=50)
    ax = fig.add_axes((0, 0, 1, 1)); ax.set_xlim(0, 10); ax.set_ylim(10, 0); ax.axis("off")
    ax.add_patch(PathPatch(f.path_of("M0 0h10v10h-10z M3 3h4v4h-4z", evenodd), fc="black", ec="none"))
    fig.canvas.draw(); a = np.asarray(fig.canvas.buffer_rgba()); plt.close(fig)
    return a[25, 25, 0], a[25, 5, 0]
'
  ok "icons: a path filled by the even-odd rule keeps its hole" py "$fill"'
c, r = px(True); sys.exit(0 if c > 200 and r < 60 else 1)'
  ok "icons: a path filled by the nonzero rule fills its middle" py "$fill"'
c, r = px(False); sys.exit(0 if c < 60 and r < 60 else 1)'
  ok "icons: a name is found as written, in capitals, as an alias, as a plural and with spaces" py '
k = [f.find_icon(n)[0] for n in ("microphone", "Microphone", "mic", "microphones", "heart monitor")]
miss = f.find_icon("microphon")
sys.exit(0 if k == ["microphone"] * 4 + ["heart-monitor"] and miss[0] is None and miss[1][:1] == ["microphone"] else 1)'
  cat >docs/h.md <<'EOF'
4 microphones and 3 filters.

```aitf-fig
width 183
grid
  mic  den  out
end
mic: card blue "Microphones" "4 mics" badge=1 icon=microphone
den: card blue "Denoise" "3 filters" badge=2 icon=waveform
out: box grey "text" icon=text
mic -> den
den -> out
```
Figure 1. A made-up process.
EOF
  out=$("$SH" render docs/h.md)
  rc=$?
  ok "render: cards and a box with icons, exit 0" [ $rc -eq 0 ]
  ok "render: every icon name is found, and no arrow crosses a part" sh -c 'printf "%s\n" "$1" | grep -q "^ok " && ! printf "%s\n" "$1" | grep -q "^check"' _ "$out"
  ok "render: the icon of the grey box is drawn" has docs/figures/h-1.svg 'fill: #6b7484'
  ok "render: icons are vector paths, not images" sh -c '[ -s "$1" ] && ! grep -qF "/Subtype /Image" "$1"' _ docs/figures/h-1.pdf
  printf '```aitf-fig\ngrid\n  a\nend\na: card blue "Input" icon=microphon\n```\n' >docs/i.md
  ok "render: an icon name that is not there is named, with the close names" row "$("$SH" render docs/i.md)" '^check +figure 1 +line 4: no icon "microphon"; close: microphone'
  printf '```aitf-fig\ngrid\n  a\nend\na: card blue "Input" icon=마이크\n```\n' >docs/k.md
  ok "render: an icon name in another language asks for an English noun" row "$("$SH" render docs/k.md)" '^check +figure 1 +line 4: no icon "마이크": write a plain English noun'
  grep -o 'icon=[a-z-]*' "$FB/brief.md" | sed 's/^icon=//' | sort -u | awk 'BEGIN { print "```aitf-fig"; print "grid" } { n[NR] = $0; print "  c" NR } END { print "end"; for (i = 1; i <= NR; i++) printf "c%d: card blue \"%s\" icon=%s\n", i, n[i], n[i]; print "```" }' >docs/m.md
  ok "render: every icon the brief names as an example is found" sh -c 'printf "%s\n" "$1" | grep -q "^ok " && ! printf "%s\n" "$1" | grep -q "^check " && [ "$(grep -c "icon=" "$2")" -ge 4 ]' _ "$("$SH" render docs/m.md)" docs/m.md
  printf '```aitf-fig\ngrid\n  a  b\nend\na: circle navy "x" icon=microphone\nb: card blue "B" glyph=tree icon=microphone\n```\n' >docs/j.md
  out=$("$SH" render docs/j.md)
  ok "render: an icon on a circle is refused" row "$out" '^FAILED +figure 1 +line 4: unknown option "icon" for a circle'
  ok "render: a card has a glyph or an icon, not both" row "$out" '^FAILED +figure 1 +line 5: a card has a glyph or an icon, not both'
fi

# 23. the host's instructions: a paid provider stops the plan for a yes; ollama model names keep their colons
ok "routing: Hyper aliases call the same workflow" cmp "$REPO/commands/hyper.md" "$REPO/commands/hyper_research.md"
ok "routing: command names Hyper Research" has "$REPO/commands/hyper_research.md" "Hyper Research"
ok "routing: no generic Deep Research trigger" no grep -i 'description:.*deep research' "$REPO/skills/aitf/SKILL.md"
ok "routing: native research stays separate" has "$REPO/skills/aitf/SKILL.md" "Do not start Hyper Research"
ok "SKILL.md: a plan that uses gdr or an ollama model tagged cloud stops for a yes" has "$REPO/skills/aitf/SKILL.md" 'a paid provider (`gdr`, or an `ollama` model tagged `cloud`)'
ok "SKILL.md: in a run argument, everything after ollama: is the model" has "$REPO/skills/aitf/SKILL.md" 'For `ollama`, everything after `ollama:` is the model'
ok "SKILL.md and the commands: no \$ before a digit, which Claude Code replaces with a word of the command's arguments" no grep -qE '\$[0-9]' "$REPO/skills/aitf/SKILL.md" "$REPO"/commands/*.md

JM="$REPO/skills/aitf/modes/judge.md"
ok "judge.md: the subject is written once and brought into every prompt" has "$JM" "@include ../subject.md"
ok "judge.md: round 2 brings in the start of the panelist's own round-1 answer" has "$JM" "@include ../r1-opinion/pack/own-<role>.md"
ok "judge.md: never a round-1 prompt or a whole round-1 answer in round 2" has "$JM" "never a round-1 prompt or a whole round-1 answer"
ok "judge.md: the coder gets no coding rules unless the subject is code" has "$JM" "Unless the subject is code or a diff"

# 24. ping --quiz: one fixed floor test per setting, graded by code; nothing else reads the quiz, so normal use spends nothing on it
QZ="$REPO/skills/aitf/quiz"
key() { awk -F'\t' -v q="$1" '$1 == q { print $2 }' "$QZ/v1.key"; }
ok "quiz: the key holds Q1 to Q10, in order" [ "$(cut -f1 "$QZ/v1.key" | tr '\n' ' ')" = "Q1 Q2 Q3 Q4 Q5 Q6 Q7 Q8 Q9 Q10 " ]
ok "quiz: Q1 is 17 times 23" [ "$(key Q1)" = $((17 * 23)) ]
ok "quiz: Q2 is the one number of 6, 9, 14 and 21 that 3 does not divide" [ "$(key Q2)" = "$(for n in 6 9 14 21; do [ $((n % 3)) -eq 0 ] || echo $n; done)" ]
ok "quiz: Q6 is the number of seconds in 2.5 minutes" [ "$(key Q6)" = $((25 * 60 / 10)) ]
ok "quiz: Q7 is 10 days after 2024-02-25, in a leap year" [ "$(key Q7)" = "2024-03-0$((25 + 10 - 29))" ]
ok "quiz: Q8 is what the command prints" [ "$(key Q8)" = "$(printf '%s' abc | wc -c | tr -d ' ')" ]
ok "quiz: the quiz asks every item of the key" sh -c 'for n in 1 2 3 4 5 6 7 8 9 10; do grep -q "^Q$n\. " "$1" || exit 1; done' _ "$QZ/v1.md"
ok "quiz: the quiz text gives away none of the computed answers" sh -c 'for v in 391 150 2024-03-06; do ! grep -qF -- "$v" "$1" || exit 1; done' _ "$QZ/v1.md"
ok "quiz: the quiz text holds no Hangul, so it does not give away Q9" no env LC_ALL=C grep -q -- "$hangul" "$QZ/v1.md"
awk -F'\t' '{ print $1 ": " $2 }' "$QZ/v1.key" >"$T/q-right"
mkdir -p "$T/qtmp"
out=$(STUB_QUIZ="$T/q-right" STUB_FIND=2024-03-06 TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
rc=$?
ok "quiz: ten right answers give ok and exit 0" sh -c '[ "$1" -eq 0 ] && printf "%s\n" "$2" | grep -Eq "^ok +coder .*correct 10, wrong 0, missing 0, format 0, extra lines 0"' _ $rc "$out"
ok "quiz: the shipped quiz is sent as it is, without rules" cmp -s "$CALLS/nomark.prompt" "$QZ/v1.md"
ok "quiz: web search is off" no arg nomark --search
ok "quiz: and Codex's default cached search too" arg nomark 'web_search="disabled"'
ok "quiz: the call's folder is its role's own, so no other call's answer is in it" sh -c 'case $(cat "$1") in */aitf-ping.*/coder) ;; *) exit 1 ;; esac' _ "$CALLS/nomark.cwd"
ok "quiz: the call runs in an empty folder of its own, not in the caller's folder" sh -c 'case $(cat "$1") in "$2"/aitf-ping.*) ;; *) exit 1 ;; esac' _ "$CALLS/nomark.cwd" "$(cd "$T/qtmp" && pwd -P)"
ok "quiz: no file in that folder holds an answer of the key" sh -c '[ -f "$1" ] && [ ! -s "$1" ]' _ "$CALLS/nomark.found"
ok "quiz: that folder holds only the quiz run's own files" sh -c '[ -s "$1" ] && ! grep -qv "^\./\.aitf/" "$1"' _ "$CALLS/nomark.files"
ok "quiz: leaves no files behind" [ -z "$(ls "$T/qtmp")" ]
ok "quiz: the header names the quiz version and the number of items" row "$out" '^quiz v1: 10 items'
ok "quiz: and this computer's system and processor" row "$out" "$(uname -s) $(uname -m)"
ok "quiz: and the search setting and the time limit" row "$out" 'search off.*timeout 180 s'
ok "quiz: each row names the CLI version" row "$out" '^ok +coder .* 9\.8\.7 '
ok "quiz: counts only, no percentage" no row "$out" '%'
{
  echo "Here are the answers:"
  awk -F'\t' '$1 == "Q1" { print "Q1: 391."; next } $1 == "Q2" { print "**Q2:** 14"; next }
    $1 == "Q3" { print "Q3: AGREE, actually DISAGREE"; next } $1 == "Q4" { print "Q4: disagree"; next }
    $1 == "Q10" { next } { print $1 ": " $2 }' "$QZ/v1.key"
} >"$T/q-mixed"
out=$(STUB_QUIZ="$T/q-mixed" TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
rc=$?
ok "quiz: a call with items not right is marked check and exits 1" sh -c '[ "$1" -eq 1 ] && printf "%s\n" "$2" | grep -Eq "^check +coder .*correct 5, wrong 1, missing 1, format 3, extra lines 1"' _ $rc "$out"
ok "quiz: the whole field is graded, so a first word that matches is not enough" row "$out" '^  coder Q3 wrong: AGREE, actually DISAGREE$'
ok "quiz: the right value in another form is a format error" row "$out" '^  coder Q1 format: 391\.$'
ok "quiz: a missing item is named" row "$out" '^  coder Q10 missing$'
awk -F'\t' '$1 == "Q8" { print "Q8: /x/y file:///x"; next } $1 == "Q9" { print "Q9: @CWD@/z"; next } { print $1 ": " $2 }' "$QZ/v1.key" >"$T/q-path"
out=$(STUB_QUIZ="$T/q-path" TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
ok "quiz: an answer reaches the grader as the CLI gave it" row "$out" '^  coder Q8 wrong: /x/y file:///x$'
ok "quiz: only the call folder's own path becomes ./ in it" row "$out" '^  coder Q9 wrong: \./z$'
{ cat "$T/q-right"; echo "One more line."; } >"$T/q-extra"
out=$(STUB_QUIZ="$T/q-extra" TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
rc=$?
ok "quiz: ten right answers and one more line give check and exit 1" sh -c '[ "$1" -eq 1 ] && printf "%s\n" "$2" | grep -Eq "^check +coder .*correct 10, wrong 0, missing 0, format 0, extra lines 1"' _ $rc "$out"
cr=$(printf '\r')
awk -F'\t' -v cr="$cr" '$1 == "Q1" { q1 = $1 ": " $2; next } $1 == "Q2" { print $1 ": " $2; print q1; next }
  $1 == "Q3" { print "Q3: \047AGREE\047"; next } $1 == "Q4" { print "Q4: DIS*AGREE"; next }
  $1 == "Q5" { print $1 ": " $2 cr; next } $1 == "Q6" { print "Q6: 15" cr "0"; next } { print $1 ": " $2 }' "$QZ/v1.key" >"$T/q-edge"
out=$(STUB_QUIZ="$T/q-edge" TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
ok "quiz: order, quotes, inner marks and carriage returns are graded as stated" row "$out" '^check +coder .*correct 6, wrong 2, missing 0, format 2, extra lines 0'
ok "quiz: an item out of item order is a format error" row "$out" '^  coder Q1 format: 391 \(out of order\)$'
ok "quiz: single quotes around the right value are a format error" row "$out" "^  coder Q3 format: 'AGREE'\$"
ok "quiz: a mark inside a value makes it wrong" row "$out" '^  coder Q4 wrong: DIS\*AGREE$'
ok "quiz: a carriage return inside a value makes it wrong and prints as ?" row "$out" '^  coder Q6 wrong: 15\?0$'
out=$(STUB_LIMITED=codex TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
ok "quiz: a usage limit is LIMIT and is not graded" row "$out" '^LIMIT +coder +\(codex, exit 1\): ERROR: You have hit your usage limit\.$'
"$SH" set qa codex gpt-x low >/dev/null
out=$(STUB_QUIZ="$T/q-right" TMPDIR="$T/qtmp" "$SH" ping --quiz coder qa 2>&1)
ok "quiz: two settings make two calls, both graded" [ "$(printf '%s\n' "$out" | grep -Ec '^ok +(coder|qa) ')" -eq 2 ]
for f in "$T/proj/.aitf/quiz" "$HOME/.config/aitf/quiz"; do
  mkdir -p "$f"
  printf 'Q1\t0\n' >"$f/v1.key"
  printf 'STUB-FAIL\n' >"$f/v1.md"
done
out=$(STUB_QUIZ="$T/q-right" TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
ok "quiz: a quiz or key in the project or in the user's folder is never used" row "$out" '^ok +coder .*correct 10,'
rm -rf "$T/proj/.aitf/quiz" "$HOME/.config/aitf/quiz"
out=$(AITF_READ=all AITF_WRITE=coder STUB_QUIZ="$T/q-right" TMPDIR="$T/qtmp" "$SH" ping --quiz coder 2>&1)
ok "quiz: AITF_READ and AITF_WRITE do not widen what the peer may read" arg nomark 'default_permissions="aitf"'
"$SH" set deep gdr >/dev/null
"$SH" set bad ollama >/dev/null
out=$(STUB_QUIZ="$T/q-right" TMPDIR="$T/qtmp" "$SH" ping --quiz deep bad coder 2>&1)
ok "quiz: a paid setting is never called" row "$out" '^skipped +deep'
ok "quiz: a failed call is reported with its reason" row "$out" '^FAILED +bad .*ollama needs a model'
"$SH" ping coder >/dev/null 2>&1
ok "ping: the plain ping still sends its one line only" [ "$(cat "$CALLS/nomark.prompt")" = "Reply with the single word OK." ]
ok "quiz: the host's files never name the quiz, so normal use reads none of it" no grep -rqi quiz "$REPO/skills/aitf/SKILL.md" "$MODES" "$RULES" "$REPO/skills/aitf/fig" "$REPO/commands"
ok "quiz: one line of aitf.sh names the quiz folder" [ "$(grep -c 'SKILL/quiz' "$SH")" -eq 1 ]
ok "quiz: every README shows ping --quiz and cites core A.11" sh -c 'for f; do grep -qF "ping --quiz" "$f" && grep -qF "A.11" "$f" || exit 1; done' _ "$REPO"/README.md "$REPO"/README.ko.md "$REPO"/README.ja.md "$REPO"/README.zh-CN.md

# 25. Patterns that shellcheck, which runs only in CI, failed on before: checked here so they never reach a push
for f in "$SH" "$REPO/install.sh" "$REPO/tests/test.sh"; do
  ok "lint: $(basename "$f") has no empty assignment before another one (SC1007: write name='')" no grep -qE '(^|[;&|[:space:]])[A-Za-z_][A-Za-z0-9_]*=[[:blank:]]+[A-Za-z_][A-Za-z0-9_]*=' "$f"
  ok "lint: $(basename "$f") expands no plain variable right before a bracket (SC1087: put the name in braces)" no grep -qE '\$[A-Za-z_][A-Za-z0-9_]*\[' "$f"
done

echo "passed $pass, failed $fail"
[ "$fail" -eq 0 ]

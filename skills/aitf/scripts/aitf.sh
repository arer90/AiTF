#!/usr/bin/env bash
# aitf.sh - send prompts to AI CLIs by role, in parallel, and collect the answers.
#
#   aitf.sh init ["goal and criteria"]    create a project goal once, or read it
#   aitf.sh model [role provider model effort]  list roles or change a project role
#   aitf.sh preview <dir> [role ...]      assembled input bytes; AITF_MAX_BYTES caps one run or ask
#   aitf.sh reuse <dir> <role>            compare current input with the saved prompt
#   aitf.sh cite <source> <id> <passage>  local text match only
#   AITF_REVIEW=ring aitf.sh pack <dir>   one peer per answer; default all
#   aitf.sh frontier on|off|status          project preference; AITF_FRONTIER=on|off overrides one invocation
#   aitf.sh detect                        provider CLIs on this machine: installed? logged in?
#   aitf.sh roles [dir]                   who plays which role: provider, model, effort, rule topics
#   aitf.sh set <role> <provider> [model] [effort]   change a role in your settings (every project)
#   aitf.sh set rules.<role> <topic> ...  change the rule topics a role receives
#   aitf.sh unset <role>|rules.<role>     take a line out of your settings (a shipped role goes back to its default)
#   aitf.sh ping [role ...]               connection test: one short call per distinct setting
#   aitf.sh ping --quiz [role ...]        10 questions with fixed answers per distinct setting, each reply line graded by code
#   aitf.sh rules <role> [dir]            the rules text that <role> receives
#   aitf.sh ask <role> <prompt> <answer>  one call
#   aitf.sh run <dir> [role ...]          every <role>.prompt.md in <dir> (or only the roles named), in parallel
#                                         -> <role>.answer.md
#   aitf.sh pack <dir> [title]            anonymize <dir>/*.answer.md -> <dir>/pack/all.md, for-<role>.md, own-<role>.md, labels.tsv
#   aitf.sh fig <run-dir>                 the run as a Mermaid flowchart: round, role, AI, ok or FAILED, bytes, seconds
#   aitf.sh figbrief                      figure instructions for a run's last document: aitf-fig if render can draw it, else Mermaid
#   aitf.sh render <document>             draw the aitf-fig blocks of <document> -> <dir>/figures/<name>-<n>.pdf, .svg, .png
#
# A role is a line "<role> = <provider> [model] [effort]" in roles.conf; "-" keeps the CLI's own default.
# Providers: claude | codex | agy (login) - ollama (local) - gdr (Gemini Deep Research API, paid)
#   An ollama model tagged cloud (<name>:cloud, <name>:<size>-cloud) runs on ollama.com and is paid too:
#   roles lists the paid roles, and ping never calls them.
#   - web <app> [model]: the deep research of an app's own website (chatgpt, gemini, claude), run by the user
#     with their subscription. aitf.sh writes <role>.sent.md, says WAITING with what to do, and the role is ok
#     once the user has saved the report as <role>.answer.md. Run it again with "run <dir> <role>".
# First match wins: <dir>/roles.conf, <dir>/../roles.conf, <project>/.aitf/roles.conf,
#   ~/.config/aitf/roles.conf, then the roles.conf shipped with this skill.
# Every prompt is sent as rules/core.md + the topics of "rules.<role> = ..." + the prompt file, in which
#   a line "@include <file>" is replaced by that file. Rule files are looked up in <project>/.aitf/rules/,
#   ~/.config/aitf/rules/, then this skill's rules/.
# <project> is the directory whose .aitf/ holds <dir> (else the current directory); peers run there.
# Peers cannot write files (but see AITF_WRITE). claude and codex peers get no MCP tools. Peers read files
#   below <project> only (codex also the system paths that tools need): bring anything else in with @include.
# A prompt that holds key-shaped text (an API key, a private key) is not sent.
# run prints one line per role: ok, FAILED, LIMIT or WAITING (a web role), the provider, model and effort, and the bytes sent and received. The
#   reason shown for a failure is the last line of the CLI's log that names an error, a limit, a denial or a timeout. LIMIT:
#   the CLI reported a usage or rate limit; its line is shown, with the reset time if it printed one. Lines of the prompt
#   in the log do not count.
# Every call adds a line to calls.tsv next to its prompt: role, AI, exit code, bytes sent, bytes received, seconds.
#   fig draws those lines and, as the host's own, each answer file of a round with no sent prompt beside it. <run-dir>
#   is the directory that holds the round directories. A prompt that was not sent is no call and is not drawn.
# Prompts and answers in <project>/.aitf/ stay out of git: run, ask and pack write a .gitignore there if it has none.
# pack gives a role the same label in every round directory of a run. The absolute path of <project> becomes "./"
#   in the bundles and in each answer that ask or run brings back; an answer file that you wrote stays as it is.
# render needs Python 3 with matplotlib, draws on this computer and sends nothing anywhere. Per figure it prints ok
#   with the size and the files, FAILED with the line of the block and the reason, or check (a number that is not in
#   the text, an arrow that crosses a part, a character that no font has).
# Env: AITF_TIMEOUT=<seconds per call>  default 1200, gdr 3600
#      CLAUDE_CODE_MAX_RETRIES=<n>      retries of a failed request by a claude peer: 3 here, Claude Code's own default 10
#      AITF_SEARCH=0                    web off for codex (search) and claude (web tools); agy keeps its web search
#      AITF_WRITE="<role> ..."          roles allowed to edit files in the project directory (codex only)
#      AITF_READ=all                    codex peers read outside <project> too, as roles in AITF_WRITE always do
#      AITF_SECRETS=allow               send a prompt although it holds key-shaped text
#      AITF_PYTHON=<command>            the Python 3 with matplotlib for figbrief, render and detect (default python3, then python)
set -u

snapshot=
SKILL=$(cd "$(dirname "$0")/.." && pwd)
USERCONF=${XDG_CONFIG_HOME:-$HOME/.config}/aitf

PROJ=.aitf # the project's .aitf directory
ROOT=         # the project directory, when the run directory is inside its .aitf
NORULES=      # set by ping only: send the prompt without the rules
# Shapes of API keys and private keys: ask does not send a prompt that holds one.
KEYS='(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}'
KEYS="$KEYS"'|AIza[0-9A-Za-z_-]{30,}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY'

anchor() { # anchor <dir>: point PROJ and ROOT at the .aitf directory that holds <dir>
  local d
  [ -n "$1" ] || return 0
  d=$(cd "$1" 2>/dev/null && pwd -P) || return 0
  while [ -n "$d" ]; do
    if [ "${d##*/}" = .aitf ]; then
      PROJ=$d
      ROOT=${d%/.aitf}
      return 0
    fi
    d=${d%/*}
  done
}

private() { # keep prompts and answers out of git: give the project's .aitf a .gitignore unless it has one
  if [ -n "$ROOT" ] && [ ! -e "$PROJ/.gitignore" ]; then
    printf '%s\n' '# Written by aitf.sh: run output stays out of git; roles.conf and rules/*.md can be committed.' \
      '*' '!roles.conf' '!rules/' '!rules/*.md' >"$PROJ/.gitignore"
  fi
}

abspath() { printf '%s/%s' "$(cd "$(dirname "$1")" && pwd -P)" "$(basename "$1")"; }

bytes() { # bytes <file> -> its size in bytes, 0 when it is not there
  if [ -f "$1" ]; then wc -c <"$1" | tr -d ' '; else echo 0; fi
}

reason() { # reason <log> [prompt] -> the last line that names an error, a limit, a denial or a timeout; else the last line
  local l # lines of the prompt do not count: codex writes the prompt to its log
  l=$(grep -vxF -f "${2:-/dev/null}" "$1" 2>/dev/null | grep -iE 'error|limit|denied|timed out' | tail -n 1)
  [ -n "$l" ] || l=$(tail -n 1 "$1" 2>/dev/null)
  printf '%s' "$l"
}

limit() { # limit <log> <prompt> <provider> -> the last line in which the CLI reports a usage or rate limit
  # Lines of the prompt do not count. codex writes the prompt, its answer and the project directory to the same log, so
  # only its ERROR lines count there.
  grep -vxF -f "$2" "$1" 2>/dev/null | if [ "$3" = codex ]; then grep '^ERROR'; else cat; fi |
    grep -iE 'usage limit|hit your [a-z0-9 -]*limit|rate[ _-]?limit|quota|resource_exhausted|too many requests|(^|[^0-9])429([^0-9]|$)' |
    tail -n 1
}

usage() { awk 'NR > 1 && /^#/ { print substr($0, 3); next } NR > 1 { exit }' "$0"; }

conf_get() { # conf_get <key> <dir> -> value of the first "<key> = value" line in the lookup chain
  local k=$1 d=$2 f v
  for f in ${d:+"$d/roles.conf" "$d/../roles.conf"} "$PROJ/roles.conf" "$USERCONF/roles.conf" "$SKILL/roles.conf"; do
    [ -f "$f" ] || continue
    v=$(awk -v k="$k" '{
      line = $0; sub(/#.*/, "", line); i = index(line, "="); if (!i) next
      key = substr(line, 1, i - 1); val = substr(line, i + 1)
      gsub(/^[ \t]+|[ \t]+$/, "", key); gsub(/^[ \t]+|[ \t]+$/, "", val)
      if (key == k && val != "") { print val; exit }
    }' "$f")
    [ -n "$v" ] && { printf '%s' "$v"; return 0; }
  done
  return 1
}

installed() { # installed <provider>: is its CLI on this machine? (web needs none)
  case $1 in
    web) return 0 ;;
    gdr) command -v gemini-api >/dev/null 2>&1 ;;
    *) command -v "$1" >/dev/null 2>&1 ;;
  esac
}

spec_of() { # spec_of <role> <dir> -> "provider [model] [effort]"; a provider name is a role too
  # A value "A | B | C" lists choices: the first whose CLI is installed wins, else the first.
  local v rest alt first=
  if v=$(conf_get "$1" "$2"); then
    rest=$v
    while :; do
      alt=${rest%%|*}
      alt=$(printf '%s' "$alt" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
      [ -n "$first" ] || first=$alt
      installed "${alt%% *}" && { printf '%s' "$alt"; return 0; }
      [ "${rest#*|}" != "$rest" ] || break
      rest=${rest#*|}
    done
    printf '%s' "$first"
    return 0
  fi
  case $1 in claude | codex | agy | ollama | gdr) printf '%s' "$1" ;; *) return 1 ;; esac
}

webask() { # webask <role> <app> <model> <sent-file> <answer-file>: the user runs the app's deep research
  [ -s "$5" ] && return 0
  local url step
  case $2 in
    chatgpt) url=https://chatgpt.com/
      step="In Chat, choose + > Deep research. If missing, try Instant and reopen +. If tool search is available, try Deep research or 심층 리서치. Confirm the tool is selected before sending." ;;
    gemini) url=https://gemini.google.com/
      step="Choose Add files > Deep Research. After submitting, review the plan and select Start research." ;;
    claude) url=https://claude.ai/
      step="Enable web search, choose + > Research and check for the blue indicator." ;;
    *) url="the $2 website"; step="Select the site's research mode." ;;
  esac
  {
    echo "1. Open $url and sign in with your own account."
    echo "2. $step${3:+ Select model $3 before sending.}"
    echo "3. Paste the whole text of $4 unchanged and send it in research mode."
    echo "4. Save the finished report as text in $5"
    echo "If unavailable, leave this role WAITING. Do not substitute a search reply or an API result."
  } >"$5.log"
  echo "WAITING $1: $2 deep research by you, steps in $5.log" >&2
  return 3
}

paid() { # paid <provider> [model]: the call is billed and the prompt leaves this computer (gdr, an ollama cloud model)
  case $1 in
    gdr) return 0 ;;
    ollama) case ${2:-} in *:cloud | *:*-cloud) return 0 ;; esac ;;
  esac
  return 1
}

role_names() { # every role named in the lookup chain, shipped ones first
  local d=$1 f
  for f in "$SKILL/roles.conf" "$USERCONF/roles.conf" "$PROJ/roles.conf" ${d:+"$d/../roles.conf" "$d/roles.conf"}; do
    [ -f "$f" ] && sed -n 's/^[[:space:]]*\([A-Za-z0-9_-][A-Za-z0-9_-]*\)[[:space:]]*=.*/\1/p' "$f"
  done | awk '!seen[$0]++'
}

rule_file() { # rule_file <topic> -> the first rule file for that topic: project, user, then shipped
  local f
  for f in "$PROJ/rules/$1.md" "$USERCONF/rules/$1.md" "$SKILL/rules/$1.md"; do
    [ -f "$f" ] && { printf '%s' "$f"; return 0; }
  done
  return 1
}

topics_of() { # topics_of <role> <dir> -> its rule topics besides core
  # A web role with no topics of its own gets the researcher's, so that it is asked the same as the researcher.
  conf_get "rules.$1" "$2" && return 0
  case $(spec_of "$1" "$2") in web*) conf_get rules.researcher "$2" ;; esac
  return 0
}

project_dir() {
  mkdir -p "$PROJ" || return 2
  anchor "$PROJ"
  private
}

init_goal() {
  if [ $# -eq 0 ]; then cat "$PROJ/goal.md"; return; fi
  [ $# -eq 1 ] && [ -n "$1" ] || return 2
  project_dir || return 2
  (set -C; printf '%s\n' "$1" >"$PROJ/goal.md") || {
    echo "Cannot create goal.md. Use init without arguments to resume." >&2
    return 2
  }
}

check_limit() {
  [[ $AITF_MAX_BYTES =~ ^[1-9][0-9]{0,14}$ ]] && [ "$1" -le "$AITF_MAX_BYTES" ] && return 0
  echo "Input $1 bytes exceeds budget or invalid AITF_MAX_BYTES (positive integer required)" >&2
  return 2
}

# Keep the exact input that was budgeted, including trailing newlines.
prepare_round() {
  local d=$1 f role size total=0 only
  shift
  only=" $* "
  for f in "$d"/*.prompt.md; do
    [ -f "$f" ] || continue
    role=$(basename "$f" .prompt.md)
    [ "$only" = "  " ] || case $only in *" $role "*) ;; *) continue ;; esac
    build "$role" "$f" "$d" >"$snapshot/$role.input" || return 2
    size=$(bytes "$snapshot/$role.input")
    echo "$role $size B"
    total=$((total + size))
  done
  echo "total $total B"
  [ "$total" -gt 0 ] || return 2
  [ -z "${AITF_MAX_BYTES+x}" ] || check_limit "$total"
}

# The temporary directory holds only inputs assembled for this invocation.
budget_run() (
  local action=$1 snapshot
  shift
  anchor "$1"
  snapshot=$(mktemp -d "${TMPDIR:-/tmp}/aitf-budget.XXXXXXXX") || return 2
  trap 'rm -f "$snapshot"/*.input; rmdir "$snapshot"' EXIT
  if [ "$action" = preview ]; then prepare_round "$@"; return; fi
  prepare_round "$@" >/dev/null || return 2
  run "$@"
)

reuse() {
  local d=$1 r=$2
  anchor "$d"
  [[ $r =~ ^[a-zA-Z0-9_-]+$ ]] && [ -s "$d/$r.answer.md" ] && [ -f "$d/$r.prompt.md" ] || return 2
  (set -o pipefail; build "$r" "$d/$r.prompt.md" "$d" | cmp -s - "$d/$r.sent.md") || return 1
  echo "Input matches. Verify source, date, model and answer before reuse: $d/$r.answer.md"
}

cite() {
  [ -f "$1" ] && [ -n "$2" ] && [ -n "$3" ] || return 2
  case $2$3 in *$'\n'*) return 2 ;; esac
  grep -Fqi -- "$2" <"$1" && grep -Fq -- "$3" <"$1" || { echo "HOLD: identifier or passage missing"; return 1; }
  echo "Text match only. Check identity, context and claim support in the original."
}

frontier_mode() {
  local mode=${AITF_FRONTIER-off}
  if [ "${AITF_FRONTIER+x}" != x ] && [ -e "$PROJ/frontier" ]; then
    [ -f "$PROJ/frontier" ] || return 2
    mode=$(cat "$PROJ/frontier") || return 2
  fi
  case $mode in
    on|off) echo "$mode" ;;
    *) echo "Invalid Frontier setting: use on or off" >&2; return 2 ;;
  esac
}

frontier() {
  local tmp
  case $1 in
    status) frontier_mode; return ;;
    on|off) ;;
    *) usage; return 2 ;;
  esac
  project_dir || return 2
  [ ! -d "$PROJ/frontier" ] || return 2
  tmp=$(mktemp "$PROJ/.frontier.XXXXXX") || return 2
  printf '%s\n' "$1" >"$tmp" && mv -f "$tmp" "$PROJ/frontier" || return 2
  echo "Project Frontier: $1"
}

rules_text() { # rules_text <role> <dir> -> core rules plus the role's topics; fails if a topic has no file
  local t f mode rc=0
  mode=$(frontier_mode) || return 2
  for t in core $(topics_of "$1" "$2"); do
    if f=$(rule_file "$t"); then
      cat "$f"
      echo
    else
      echo "no rule file for topic '$t'" >&2
      rc=1
    fi
  done
  if [ "$mode" = on ]; then
    cat "$SKILL/modes/frontier.md" || return 2
    echo
  fi
  return $rc
}

build() { # build <role> <prompt-file> <dir> -> rules, then the prompt with its @include lines expanded
  local line f
  if [ -z "$NORULES" ]; then
    rules_text "$1" "$3" || return 1
    printf -- '---\n\n'
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      "@include "*)
        f=${line#@include }
        f=${f%"${f##*[![:space:]]}"}
        case $f in /*) ;; *) f=$3/$f ;; esac
        [ -f "$f" ] || { echo "missing include: $f" >&2; return 1; }
        cat "$f"
        echo ;;
      *) printf '%s\n' "$line" ;;
    esac
  done <"$2"
}

call() { # call <provider> <model> <effort> <prompt-file> <answer-file> <write: 1 or empty>
  # Runs in a background subshell; exec makes the CLI itself the process to kill on timeout.
  local p=$1 m=$2 e=$3 in=$4 out=$5 w=$6 search=--search web=WebSearch,WebFetch
  if [ "${AITF_SEARCH:-1}" = 0 ]; then search='' web=''; fi
  [ -z "$ROOT" ] || cd "$ROOT" || exit 2
  case $p in
    claude)
      # The file tools are offered but not pre-approved: claude then reads below its own directory only.
      # claude -p asks no folder trust, so a project's .claude settings (hooks, env) would apply: read the user's only.
      # 3 retries of a failed request (429, 5xx), not Claude Code's 10, so a peer at its limit ends in time; a value the user set wins.
      exec env -u CLAUDECODE CLAUDE_CODE_MAX_RETRIES="${CLAUDE_CODE_MAX_RETRIES:-3}" claude -p --strict-mcp-config --setting-sources user \
        --tools "Read,Grep,Glob${web:+,$web}" ${web:+--allowedTools "$web"} \
        ${m:+--model "$m"} ${e:+--effort "$e"} <"$in" >"$out" 2>"$out.log" ;;
    codex)
      # No MCP tools: --ignore-user-config drops the servers in config.toml, the two --disable those of plugins and apps.
      # A permission profile lets commands read the project directory and the system paths that tools need, nothing else.
      # It hides ~/.gitconfig, and git stops when it may not open that file, so git gets an empty global config.
      # Write mode and AITF_READ=all use Codex's older sandbox, which reads everything.
      if [ -n "$w" ]; then
        set -- -s workspace-write
      elif [ "${AITF_READ:-}" = all ]; then
        set -- -s read-only
      else
        export GIT_CONFIG_GLOBAL=/dev/null
        set -- -c 'default_permissions="aitf"' \
          -c 'permissions.aitf.filesystem={":minimal"="read",":slash_tmp"="deny",":tmpdir"="deny",":workspace_roots"={"."="read"}}'
      fi
      # Without --search Codex keeps its default cached web search, so web off needs this setting too.
      [ -n "$search" ] || set -- "$@" -c 'web_search="disabled"'
      exec codex $search exec --skip-git-repo-check --ignore-user-config --disable plugins --disable apps "$@" \
        ${m:+-m "$m"} ${e:+-c "model_reasoning_effort=\"$e\""} -o "$out" - <"$in" >"$out.log" 2>&1 ;;
    agy)
      # Default mode asks before a read outside its directory, and a headless run cannot ask: the call ends empty.
      exec agy --sandbox --settings '{"agentMode":"","permissions":{"deny":["write_file(*)","command(*)"]}}' \
        ${m:+--model "$m"} ${e:+--effort "$e"} --print "$(cat "$in")" >"$out" 2>"$out.log" </dev/null ;;
    ollama)
      [ -n "$m" ] || { echo "ollama needs a model: <role> = ollama <model>" >"$out.log"; exit 2; }
      # Without these flags the answer holds the model's thinking text and the cursor codes of word wrap.
      # --hidethinking came in Ollama 0.9.0, and an older ollama stops at a flag it does not know.
      set -- --nowordwrap
      if ollama run --help </dev/null 2>/dev/null | grep -q -- --hidethinking; then set -- "$@" --hidethinking; fi
      exec ollama run "$@" "$m" <"$in" >"$out" 2>"$out.log" ;;
    gdr)
      exec gemini-api agent run "$(cat "$in")" --agent "${m:-deep-research-preview-04-2026}" >"$out" 2>"$out.log" </dev/null ;;
  esac
}

ask() { # ask <role> <prompt-file> <answer-file>
  local role=$1 in=$2 out=$3 d spec p m e w='' sent t n=0 rc pid k t0=$SECONDS
  [ -r "$in" ] || { echo "FAILED $role: cannot read $in" >&2; return 2; }
  in=$(abspath "$in")
  out=$(abspath "$out")
  d=$(dirname "$in")
  anchor "$d"
  private
  spec=$(spec_of "$role" "$d") || { echo "FAILED $role: no such role in roles.conf" >&2; return 2; }
  set -- $spec
  p=$1 m=${2:-} e=${3:-}
  [ "$m" = - ] && m=
  [ "$e" = - ] && e=
  case $p in claude | codex | agy | ollama | gdr | web) ;; *) echo "FAILED $role: unknown provider '$p'" >&2; return 2 ;; esac
  case " ${AITF_WRITE:-} " in *" $role "*) w=1 ;; esac
  if [ -n "$w" ] && [ "$p" != codex ]; then echo "FAILED $role: write mode works with codex only" >&2; return 2; fi
  if [ -n "${AITF_MAX_BYTES+x}" ] && [ -z "${snapshot:-}" ]; then
    local input
    input=$(build "$role" "$in" "$d" && printf .) || return 2
    input=${input%.}
    check_limit "$(printf '%s' "$input" | wc -c)" || return 2
  fi
  if [ "$p" = web ]; then
    [ -n "$m" ] || { echo "FAILED $role: web needs an app: <role> = web chatgpt|gemini|claude [model]" >&2; return 2; }
    [ -s "$out" ] && return 0 # the user saved the report: keep it
  else
    : >"$out"
  fi
  sent=${out%.answer.md}.sent.md
  if [ -n "${snapshot:-}" ]; then
    cat "$snapshot/$role.input"
  elif [ -n "${AITF_MAX_BYTES+x}" ]; then
    printf '%s' "$input"
  else
    build "$role" "$in" "$d"
  fi >"$sent" 2>"$out.log" || { echo "FAILED $role: $(cat "$out.log")" >&2; return 2; }
  k=$(grep -naE -- "$KEYS" "$sent" | cut -d: -f1 | tr '\n' ' ')
  if [ -n "$k" ] && [ "${AITF_SECRETS:-}" != allow ]; then
    echo "key-shaped text in $sent line ${k% }: not sent. Remove it; only the user may choose AITF_SECRETS=allow" >"$out.log"
    echo "FAILED $role: $(cat "$out.log")" >&2
    return 2
  fi
  if [ "$p" = web ]; then webask "$role" "$m" "$e" "$sent" "$out"; return $?; fi
  t=${AITF_TIMEOUT:-1200}
  [ "$p" = gdr ] && t=${AITF_TIMEOUT:-3600}
  call "$p" "$m" "$e" "$sent" "$out" "$w" &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$n" -ge "$t" ]; then
      kill "$pid" 2>/dev/null
      echo "timed out after ${t}s" >>"$out.log"
      break
    fi
    sleep 2
    n=$((n + 2))
  done
  wait "$pid"
  rc=$?
  if [ $rc -eq 0 ] && [ ! -s "$out" ]; then
    rc=1
    sent=$(reason "$out.log" "${out%.answer.md}.sent.md")
    echo "empty answer${sent:+: $sent}" >>"$out.log"
  fi
  if [ $rc -ne 0 ]; then
    k=LIMIT
    sent=$(limit "$out.log" "${out%.answer.md}.sent.md" "$p")
    [ -n "$sent" ] || { k=FAILED; sent=$(reason "$out.log" "${out%.answer.md}.sent.md"); }
    sent=$(printf '%s' "$sent" | cut -c1-200)
    [ -n "$NORULES" ] || sent="$sent [log: $out.log]" # ping deletes its files, so it names no log
    echo "$k $role ($p, exit $rc): $sent" >&2
  fi
  # the host reads this file: as in pack, the project directory becomes ./ (shorter, and no home folder in the run's files)
  if [ $rc -eq 0 ] && (relpaths <"$out" >"$out.rel"); then mv -f "$out.rel" "$out"; fi
  rm -f "$out.rel"
  # ping keeps no files, so it records no call
  [ -n "$NORULES" ] || printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$role" "$spec" "$rc" \
    "$(bytes "${out%.answer.md}.sent.md")" "$(bytes "$out")" "$((SECONDS - t0))" >>"$d/calls.tsv"
  return $rc
}

state() { # state <role> <message>: LIMIT when ask reported a usage or rate limit, else FAILED
  case $2 in "LIMIT $1 "*) echo LIMIT ;; *) echo FAILED ;; esac
}

run() { # run <dir> [role ...]
  local d=$1 f role code msg size rc=0 found=0 s only
  shift
  only=" $* "
  anchor "$d"
  private
  for f in "$d"/*.prompt.md; do
    [ -e "$f" ] || continue
    role=$(basename "$f" .prompt.md)
    [ "$only" = "  " ] || case $only in *" $role "*) ;; *) continue ;; esac
    found=1
    rm -f "$d/$role.status"
    (
      msg=$(ask "$role" "$f" "$d/$role.answer.md" 2>&1 >/dev/null)
      printf '%s\n%s\n' "$?" "$msg" >"$d/$role.status"
    ) &
  done
  [ $found -eq 1 ] || { echo "no <role>.prompt.md files in $d${*:+ for: $*}" >&2; return 2; }
  wait
  for f in "$d"/*.prompt.md; do
    role=$(basename "$f" .prompt.md)
    [ "$only" = "  " ] || case $only in *" $role "*) ;; *) continue ;; esac
    { read -r code; read -r msg; } <"$d/$role.status"
    size="sent $(bytes "$d/$role.sent.md") B, answer $(bytes "$d/$role.answer.md") B"
    if [ "$code" = 0 ]; then
      echo "ok      $role  ($(spec_of "$role" "$d"))  $size"
    elif [ "${msg#WAITING }" != "$msg" ]; then
      echo "WAITING $role  ${msg#WAITING $role: }"
      [ $rc -ne 0 ] || rc=3
    else
      s=$(state "$role" "$msg")
      printf '%-7s %s  %s  %s\n' "$s" "$role" "${msg#"$s $role"}" "$size"
      rc=1
    fi
  done
  return $rc
}

relpaths() { # stdin -> stdout: the project directory's absolute path becomes "./", in file:// links too
  local url='file://[^][:space:]<>()"`]*' line out u p
  [ -n "$ROOT" ] || { cat; return; }
  while IFS= read -r line || [ -n "$line" ]; do
    out=
    while [[ $line =~ $url ]]; do # a link into the project becomes a plain path, its %XX bytes decoded
      u=${BASH_REMATCH[0]}
      p=${u#file://}
      case $p in # not printf -v: in bash 3.2 an empty result unsets the variable or repeats an earlier result
        *%*) p=${p//\\/\\\\}; p=$(printf %b "${p//%/\\x}" 2>/dev/null) ;;
      esac
      case $p in "$ROOT" | "$ROOT"/*) ;; *) p=$u ;; esac
      out=$out${line%%"$u"*}$p
      line=${line#*"$u"}
    done
    line=$out$line out=
    while [[ $line == *"$ROOT"* ]]; do
      out=$out${line%%"$ROOT"*}
      line=${line#*"$ROOT"}
      case $line in
        /*) out=$out. ;;
        [A-Za-z0-9_-]* | .[A-Za-z0-9_-]*) out=$out$ROOT ;; # another directory whose name starts the same way
        *) out=$out./ ;;
      esac
    done
    printf '%s\n' "$out$line"
  done
}

pack() { # pack <dir> [title]: label the answers A, B, C... without names
  local d=$1 title=$2 f role other L tab next_role
  case ${AITF_REVIEW-all} in all|ring) ;; *) echo "Use all or ring" >&2; return 2 ;; esac
  tab=$(printf '\t')
  anchor "$d"
  private
  mkdir -p "$d/pack"
  # A role keeps the label it has in the other round directories of the run; new roles get the free letters in random order.
  {
    cat "$d"/../*/pack/labels.tsv 2>/dev/null
    for f in "$d"/*.answer.md; do
      [ -s "$f" ] && echo "$RANDOM $(basename "$f" .answer.md)"
    done | sort -n | cut -d' ' -f2-
  } | awk -F'\t' '
    NF > 1 { if (!($2 in lab) && !($1 in used)) { lab[$2] = $1; used[$1] = 1 }; next }
    { role[++n] = $0 }
    END {
      for (i = 1; i <= n; i++) {
        if (!(role[i] in lab)) {
          do { L = sprintf("%c", 65 + k++) } while (L in used)
          lab[role[i]] = L
          used[L] = 1
        }
        print lab[role[i]] "\t" role[i]
      }
    }' | sort | while IFS=$tab read -r L role; do
    printf '%s\t%s\t%s\n' "$L" "$role" "$(spec_of "$role" "$d" || echo '?')"
  done >"$d/pack/.labels"
  rm -f "$d/pack/"*.md "$d/pack/labels.tsv"
  mv "$d/pack/.labels" "$d/pack/labels.tsv"
  [ -s "$d/pack/labels.tsv" ] || { echo "no answers in $d" >&2; return 2; }
  while IFS=$tab read -r L role _; do
    {
      printf '## %s %s\n\n' "$title" "$L"
      relpaths <"$d/$role.answer.md"
      printf '\n'
    } >"$d/pack/.one"
    cat "$d/pack/.one" >>"$d/pack/all.md"
    if [ "${AITF_REVIEW-all}" = ring ]; then
      next_role=$(awk -F'\t' -v r="$role" 'NR==1 {first=$2} take {print $2; exit} $2==r {take=1} END {if ($2==r) print first}' "$d/pack/labels.tsv")
      [ "$next_role" = "$role" ] || cat "$d/pack/.one" >>"$d/pack/for-$next_role.md"
    else
      while IFS=$tab read -r _ other _; do
        [ "$other" = "$role" ] || cat "$d/pack/.one" >>"$d/pack/for-$other.md"
      done <"$d/pack/labels.tsv"
    fi
    # the start of the role's own answer, where round 1 asks for the position, for its next round: a heading (#, a bold
    # line, or a short first line) stays; then at most 3 lines of text, ended early by a blank line, a heading or 800 bytes
    {
      printf '## The start of your own %s\n\n' "$title"
      awk '{ sub(/\r$/, "") } !NF { if (n) exit; next }
        /^[ \t]*#/ || /^[ \t]*\*\*[^*]*\*\*[ \t:]*$/ || (!n && length($0) <= 40) { if (n) exit; print; next }
        { print; b += length($0); if (++n == 3 || b > 800) exit }' "$d/$role.answer.md" | relpaths
      printf '\n'
    } >"$d/pack/own-$role.md"
  done <"$d/pack/labels.tsv"
  rm -f "$d/pack/.one"
  echo "packed $(wc -l <"$d/pack/labels.tsv" | tr -d ' ') answers into $d/pack (who is who: labels.tsv)"
}

fig() { # fig <run-dir>: the run as a Mermaid flowchart, one group per round directory, drawn from what the rounds hold
  local d=${1%/} r f s t b
  s=$(
    for r in "$d"/*/; do
      r=${r%/}
      t=$(
        if [ -f "$r/calls.tsv" ]; then
          while IFS= read -r f; do printf 'C\t%s\n' "$f"; done <"$r/calls.tsv"
        fi
        for f in "$r"/*.answer.md; do
          [ -s "$f" ] || continue
          b=${f%.answer.md}.sent.md
          if [ -f "$b" ]; then b=$(bytes "$b"); else b=''; fi
          printf 'A\t%s\t%s\t%s\n' "$(basename "$f" .answer.md)" "$(bytes "$f")" "$b"
        done
      )
      if [ -n "$t" ]; then printf 'R\t%s\n%s\n' "${r##*/}" "$t"; fi
    done
  )
  [ -n "$s" ] || { echo "no calls and no answers in the round directories of $d" >&2; return 2; }
  # C is a call that ask recorded. A is an answer file, used when the round has no call of that role: with no sent
  # prompt beside it the host wrote it, and with one an older aitf.sh made the call and kept no record.
  # Color repeats what a node says in words: green for ok, red for FAILED, grey for the host's own answer.
  printf '%s\n' "$s" | awk -F'\t' '
    function clean(x) { gsub(/"|<|>|&|#|`|\\/, "", x); return x } # what would end or change a quoted label
    BEGIN { print "```mermaid"; print "flowchart LR" }
    $1 == "R" {
      if (g) print "  end"
      g++
      n = 0
      split("", last)
      printf "  subgraph g%d[\"%s\"]\n", g, clean($2)
    }
    $1 == "C" {
      id = "c" g "_" (++n)
      printf "    %s[\"%s<br/>%s<br/>%s<br/>sent %d B<br/>answer %d B<br/>%d s\"]:::%s\n", id, clean($2), clean($3), \
        ($4 == 0 ? "ok" : "FAILED, exit " clean($4)), $5, $6, $7, ($4 == 0 ? "ok" : "failed")
      if ($2 in last) again = again "  " last[$2] " -. again .-> " id "\n"
      last[$2] = id
    }
    $1 == "A" && !($2 in last) {
      if ($4 == "") printf "    c%d_%d[\"%s<br/>this session<br/>answer %d B\"]:::host\n", g, ++n, clean($2), $3
      else printf "    c%d_%d[\"%s<br/>call not recorded<br/>sent %d B<br/>answer %d B\"]\n", g, ++n, clean($2), $4, $3
    }
    END {
      print "  end"
      for (i = 1; i < g; i++) printf "  g%d --> g%d\n", i, i + 1
      printf "%s", again
      print "  classDef ok fill:#d4edda,stroke:#1e7e34,color:#000"
      print "  classDef failed fill:#f8d7da,stroke:#b02a37,color:#000"
      print "  classDef host fill:#e2e3e5,stroke:#6c757d,color:#000"
      print "```"
    }'
}

figpy() { # figpy -> the first Python 3 that has matplotlib: $AITF_PYTHON, else python3, else python
  local p
  if [ -n "${AITF_PYTHON:-}" ]; then set -- "$AITF_PYTHON"; else set -- python3 python; fi
  for p in "$@"; do
    "$p" -c 'import sys, matplotlib; sys.exit(sys.version_info < (3, 8))' >/dev/null 2>&1 && { echo "$p"; return 0; }
  done
  return 1
}

figbrief() { # figbrief: the figure instructions for a run's last document, in the form this computer can draw
  local p
  if p=$(figpy); then
    echo "journal figures: on ($p with matplotlib)" >&2
    cat "$SKILL/fig/brief.md"
  else
    echo "journal figures: off, Mermaid instead (no Python 3 with matplotlib)" >&2
    cat "$SKILL/fig/brief-mermaid.md"
  fi
}

render() { # render <document>: draw its aitf-fig blocks to <dir>/figures/<name>-<n>.pdf, .svg and .png
  local f=$1 p
  [ -f "$f" ] || { echo "no such file: $f" >&2; return 2; }
  grep -q '```aitf-fig' "$f" || { echo "no aitf-fig block in $f"; return 0; }
  p=$(figpy) || { echo "skipped: journal figures need Python 3 with matplotlib: python3 -m pip install matplotlib"; return 2; }
  "$p" "$SKILL/fig/aitf_fig.py" "$f"
}

roles() { # roles [dir]
  local d=$1 r spec cli costly=
  anchor "$d"
  printf '%-12s %-8s %-24s %-8s %-8s %s\n' ROLE PROVIDER MODEL EFFORT CLI RULES
  for r in $(role_names "$d"); do
    spec=$(spec_of "$r" "$d") || continue
    set -- $spec
    cli=$1
    [ "$cli" = gdr ] && cli=gemini-api
    [ "$cli" = web ] && cli=bash # no CLI: the user runs it in a browser
    if command -v "$cli" >/dev/null 2>&1; then cli=found; else cli=missing; fi
    printf '%-12s %-8s %-24s %-8s %-8s %s\n' "$r" "$1" "${2:--}" "${3:--}" "$cli" "core $(topics_of "$r" "$d")"
    if paid "$1" "${2:-}"; then costly="$costly $r"; fi
  done
  [ -z "$costly" ] || echo "paid:$costly - each call is billed and sends the prompt off this computer; ping never calls these"
  if [ -f "$USERCONF/roles.conf" ]; then
    echo "your settings: $USERCONF/roles.conf"
  elif [ ! -f "$PROJ/roles.conf" ]; then
    echo "your settings: none yet, the shipped defaults are in use (first run: do change mode)"
  fi
  if [ -f "$PROJ/roles.conf" ]; then echo "project settings: $PROJ/roles.conf"; fi
}

set_conf() { # set_conf <key> <value...>: write "<key> = <value>" to the user's roles.conf
  local k=$1 f=$USERCONF/roles.conf t
  shift
  case $k in
    rules.*)
      for t in "$@"; do
        rule_file "$t" >/dev/null || { echo "no rule file for topic '$t'" >&2; return 2; }
      done ;;
    *[!A-Za-z0-9_-]*) echo "bad role name '$k': letters, digits, - and _ only" >&2; return 2 ;;
    *)
      case $1 in
        claude | codex | agy | ollama | gdr | web) ;;
        *) echo "unknown provider '$1': use claude, codex, agy, ollama, gdr or web" >&2; return 2 ;;
      esac ;;
  esac
  mkdir -p "$USERCONF" || return 2
  [ -f "$f" ] || echo "# AiTF settings: <role> = <provider> [model] [effort]" >"$f"
  awk -v k="$k" '{
    line = $0; sub(/#.*/, "", line); i = index(line, "="); key = substr(line, 1, i - 1)
    gsub(/[ \t]/, "", key)
    if (!(i && key == k)) print
  }' "$f" >"$f.tmp" && mv "$f.tmp" "$f" || return 2
  echo "$k = $*" >>"$f"
  echo "saved: $k = $*  ($f)"
}

unset_conf() { # unset_conf <key>: take "<key> = ..." out of the user's roles.conf
  local k=$1 f=$USERCONF/roles.conf v
  [ -f "$f" ] && grep -qE "^[[:space:]]*${k}[[:space:]]*=" "$f" || { echo "not in $f: $k" >&2; return 2; }
  awk -v k="$k" '{
    line = $0; sub(/#.*/, "", line); i = index(line, "="); key = substr(line, 1, i - 1)
    gsub(/[ \t]/, "", key)
    if (!(i && key == k)) print
  }' "$f" >"$f.tmp" && mv "$f.tmp" "$f" || return 2
  if v=$(conf_get "$k" ""); then echo "removed: $k  ($f); now: $k = $v"; else echo "removed: $k  ($f)"; fi
}

grade() { # grade <key> <answer>: "correct N, wrong N, missing N, format N, extra lines N", then each item not correct
  # The whole field after "Q<n>:" is graded, so "AGREE, actually DISAGREE" is wrong; the right value with quotes,
  # bold, a final period, another case or out of item order is a format error. Spaces and blank lines do not count.
  # Exit 0 only when every item is correct and no other line came back. Control characters print as "?".
  # shellcheck disable=SC1112 # the curly quotes are awk patterns: an answer may wrap its value in them
  awk -F'\t' -v cc='[\001-\037\177]' '
    FNR == NR { key[$1] = $2; pos[$1] = ++n; id[n] = $1; next }
    {
      t = $0
      sub(/\r$/, "", t); sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t)
      if (t == "") next
      u = t; sub(/^[-+>#]+[ \t]*/, "", u); q = ""
      if (match(t, /^Q[0-9]+:/)) { q = substr(t, 1, RLENGTH - 1); b = 1 }
      else if (match(u, /^[*`]*Q[0-9]+[*` \t]*[:.)-][*`]*/)) { q = substr(u, 1, RLENGTH); gsub(/[^Q0-9]/, "", q); t = u; b = 0 }
      if (!(q in key) || (q in got)) { extra++; next }
      got[q] = substr(t, RLENGTH + 1); bare[q] = b
      if (pos[q] < last) late[q] = 1; else last = pos[q]
    }
    END {
      for (i = 1; i <= n; i++) {
        q = id[i]
        if (!(q in got)) { miss++; out = out q " missing\n"; continue }
        v = got[q]; sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v)
        if (bare[q] && !late[q] && v == key[q]) { right++; continue }
        w = v # strip a final period and quotes or marks around the value, in any order
        do { p = w; sub(/[.]$/, "", w); sub(/^("|'\''|`|\*|“|”|‘|’)+/, "", w); sub(/("|'\''|`|\*|“|”|‘|’)+$/, "", w)
          sub(/^[ \t]+/, "", w); sub(/[ \t]+$/, "", w) } while (w != p)
        s = v; gsub(cc, "?", s)
        if (toupper(w) == toupper(key[q])) { form++; out = out q " format: " s (late[q] ? " (out of order)" : "") "\n" }
        else { bad++; out = out q " wrong: " s "\n" }
      }
      printf "correct %d, wrong %d, missing %d, format %d, extra lines %d\n%s", right, bad, miss, form, extra, out
      exit (right == n && extra == 0 ? 0 : 1)
    }' "$1" "$2"
}

ping() { # ping [--quiz] [role ...]: one short call per distinct setting, without rules or web search
  local d w q='' r spec seen="|" rc=0 f code msg v g s
  if [ "${1:-}" = --quiz ]; then
    shift
    q=$SKILL/quiz/v1 # only the shipped quiz: a project or the user's folder never supplies the key
    if [ ! -r "$q.md" ] || [ ! -r "$q.key" ]; then echo "no quiz at $q.md" >&2; return 2; fi
  fi
  d=$(mktemp -d "${TMPDIR:-/tmp}/aitf-ping.XXXXXX") || return 2
  if [ -n "$q" ]; then
    echo "quiz v1: $(grep -c . "$q.key") items, one call per setting, each reply line graded by code; the counts hold for this computer and these settings only"
    echo "$(uname -s) $(uname -m); no rules sent; search off (agy keeps its web search); timeout ${AITF_TIMEOUT:-180} s"
  fi
  # shellcheck disable=SC2046 # role names are single words, one per line: splitting them is intended
  [ $# -gt 0 ] || set -- $(role_names "")
  for r in "$@"; do
    if ! spec=$(spec_of "$r" ""); then
      echo "FAILED  $r  no such role in roles.conf"
      rc=1
      continue
    fi
    if paid $spec; then echo "skipped $r  ($spec: paid, never called by ping)"; continue; fi
    case $spec in web*) echo "skipped $r  ($spec: run by you in the browser)"; continue ;; esac
    case $seen in *"|$spec|"*) echo "same    $r  ($spec)"; continue ;; esac
    seen="$seen$spec|"
    # Each quiz call gets an empty folder of its own, where a peer finds neither the key, a project's files nor another
    # call's answer: the folder that holds a .aitf becomes the call's directory.
    w=$d
    [ -z "$q" ] || w=$d/$r/.aitf/quiz
    # The setting is written before the prompt, so no prompt goes out without it. The call looks up its setting here
    # first: the one checked above, not a roles.conf above the temp folder.
    { mkdir -p "$w" && printf '%s = %s\n' "$r" "$spec" >>"$w/roles.conf" &&
      if [ -n "$q" ]; then cp "$q.md" "$w/$r.prompt.md"; else echo "Reply with the single word OK." >"$w/$r.prompt.md"; fi; } ||
      { echo "FAILED  $r  could not write the call's files"; rc=1; }
  done
  NORULES=1
  AITF_SEARCH=0
  AITF_TIMEOUT=${AITF_TIMEOUT:-180}
  if [ -z "$q" ]; then
    if ls "$d"/*.prompt.md >/dev/null 2>&1; then run "$d" || rc=1; fi
  else
    AITF_READ='' AITF_WRITE='' # the default read limits keep each peer inside its own empty folder
    for w in "$d"/*/.aitf/quiz; do
      if [ -d "$w" ]; then run "$w" >/dev/null & fi
    done
    wait
    for f in "$d"/*/.aitf/quiz/*.prompt.md; do
      [ -e "$f" ] || continue
      w=${f%/*}
      r=$(basename "$f" .prompt.md)
      code=1 msg="FAILED $r no status file" # kept when the call wrote no status
      { read -r code; read -r msg; } 2>/dev/null <"$w/$r.status"
      if [ "$code" != 0 ]; then
        s=$(state "$r" "$msg")
        printf '%-7s %s  %s\n' "$s" "$r" "${msg#"$s $r"}"
        rc=1
        continue
      fi
      spec=$(spec_of "$r" "$w")
      quick sh -c '"$1" --version >"$2" 2>&1' _ "${spec%% *}" "$w/$r.version"
      v=$(grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' "$w/$r.version" 2>/dev/null | head -n 1)
      if g=$(grade "$q.key" "$w/$r.answer.md"); then s=ok; else s=check; rc=1; fi
      printf '%-7s %s  (%s)  %s  %s\n' "$s" "$r" "$spec" "${v:--}" "$(printf '%s\n' "$g" | head -n 1)"
      printf '%s\n' "$g" | sed -n '2,$p' | sed "s/^/  $r /"
    done
  fi
  rm -rf "$d"
  return $rc
}

quick() { # quick <command...>: exit status of a status command; 124 if it takes more than 20 seconds
  local p n=0
  "$@" </dev/null >/dev/null 2>&1 &
  p=$!
  while kill -0 "$p" 2>/dev/null; do
    [ "$n" -lt 100 ] || { kill "$p" 2>/dev/null; return 124; }
    sleep 0.2
    n=$((n + 1))
  done
  wait "$p"
}

detect() { # per provider: is the CLI installed, and does its own status command say it is logged in
  local p cli state next
  printf '%-9s %-8s %-14s %s\n' PROVIDER CLI LOGIN NEXT
  for p in claude codex agy ollama gdr; do
    cli=$p state=ok next=
    [ "$p" = gdr ] && cli=gemini-api
    if ! command -v "$cli" >/dev/null 2>&1; then
      case $p in
        ollama) next="optional: local models" ;;
        gdr) next="optional: paid Deep Research API" ;;
        *) next="install the $cli CLI, then log in" ;;
      esac
      printf '%-9s %-8s %-14s %s\n' "$p" missing - "$next"
      continue
    fi
    case $p in
      claude) quick env -u CLAUDECODE claude auth status || { state="not logged in" next="run: claude auth login"; } ;;
      codex) quick codex login status || { state="not logged in" next="run: codex login"; } ;;
      agy) quick agy models || { state="not logged in" next="run: agy login"; } ;;
      ollama) quick ollama list || { state="not running" next="run: ollama serve"; } ;;
      gdr) state="not checked" next="paid API; check with: gemini-api whoami" ;;
    esac
    printf '%-9s %-8s %-14s %s\n' "$p" found "$state" "$next"
  done
  if p=$(figpy); then
    printf '%-9s %s\n' figures "journal figures on: $p with matplotlib"
  else
    printf '%-9s %s\n' figures "Mermaid only; for journal figures (PDF, SVG, PNG): python3 -m pip install matplotlib"
  fi
}

case ${1:-} in
  init) shift; init_goal "$@" ;;
  model)
    if [ $# -eq 1 ]; then roles ""; exit; fi
    [ $# -ge 3 ] && [ $# -le 5 ] || { usage; exit 2; }
    shift
    project_dir || exit 2
    USERCONF="$PROJ" set_conf "$@" ;;
  cite) [ $# -eq 4 ] || exit 2; cite "$2" "$3" "$4" ;;
  reuse) [ $# -eq 3 ] || exit 2; reuse "$2" "$3" ;;
  preview) [ $# -ge 2 ] || exit 2; budget_run "$@" ;;
  frontier) [ $# -eq 2 ] || { usage; exit 2; }; frontier "$2" ;;
  detect) detect ;;
  roles) roles "${2:-}" ;;
  set) [ $# -ge 3 ] || { usage; exit 2; }; shift; set_conf "$@" ;;
  unset) [ $# -eq 2 ] || { usage; exit 2; }; unset_conf "$2" ;;
  ping) shift; ping "$@" ;;
  rules) [ $# -ge 2 ] || { usage; exit 2; }; anchor "${3:-}"; rules_text "$2" "${3:-}" ;;
  ask) [ $# -eq 4 ] || { usage; exit 2; }; ask "$2" "$3" "$4" ;;
  run) [ $# -ge 2 ] || { usage; exit 2; }; if [ -n "${AITF_MAX_BYTES+x}" ]; then budget_run "$@"; else shift; run "$@"; fi ;;
  pack) [ $# -ge 2 ] || { usage; exit 2; }; pack "$2" "${3:-Answer}" ;;
  fig) [ $# -eq 2 ] || { usage; exit 2; }; fig "$2" ;;
  figbrief) figbrief ;;
  render) [ $# -eq 2 ] || { usage; exit 2; }; render "$2" ;;
  *) usage; exit 2 ;;
esac

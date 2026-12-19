#!/usr/bin/env bash
# aitf.sh - send prompts to AI CLIs by role, in parallel, and collect the answers.
#
#   aitf.sh detect                        provider CLIs on this machine: installed? logged in?
#   aitf.sh roles [dir]                   who plays which role: provider, model, effort, rule topics
#   aitf.sh set <role> <provider> [model] [effort]   change a role in your settings (every project)
#   aitf.sh set rules.<role> <topic> ...  change the rule topics a role receives
#   aitf.sh unset <role>|rules.<role>     take a line out of your settings (a shipped role goes back to its default)
#   aitf.sh ping [role ...]               connection test: one short call per distinct setting
#   aitf.sh rules <role> [dir]            the rules text that <role> receives
#   aitf.sh ask <role> <prompt> <answer>  one call
#   aitf.sh run <dir> [role ...]          every <role>.prompt.md in <dir> (or only the roles named), in parallel
#                                         -> <role>.answer.md
#   aitf.sh pack <dir> [title]            anonymize <dir>/*.answer.md -> <dir>/pack/all.md, for-<role>.md, labels.tsv
#
# A role is a line "<role> = <provider> [model] [effort]" in roles.conf; "-" keeps the CLI's own default.
# Providers: claude | codex | agy (login) - ollama (local) - gdr (Gemini Deep Research API, paid)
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
# Prompts and answers in <project>/.aitf/ stay out of git: run, ask and pack write a .gitignore there if it has none.
# Env: AITF_TIMEOUT=<seconds per call>  default 1200, gdr 3600
#      AITF_SEARCH=0                    web off for codex (search) and claude (web tools); agy keeps its web search
#      AITF_WRITE="<role> ..."          roles allowed to edit files in the project directory (codex only)
#      AITF_READ=all                    codex peers read outside <project> too, as roles in AITF_WRITE always do
#      AITF_SECRETS=allow               send a prompt although it holds key-shaped text
set -u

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

web_url() { # web_url <app> -> the address of the app's website
  case $1 in
    chatgpt) echo https://chatgpt.com/ ;;
    gemini) echo https://gemini.google.com/ ;;
    claude) echo https://claude.ai/ ;;
  esac
}

webask() { # webask <role> <app> <model> <sent-file> <answer-file>: the user runs the app's deep research
  [ -s "$5" ] && return 0
  local url
  url=$(web_url "$2")
  {
    echo "1. open ${url:-the $2 website} and sign in with your own account"
    echo "2. choose its deep research${3:+ and the model $3}"
    echo "3. paste the whole text of $4, unchanged"
    echo "4. save the finished report as text in $5"
  } >"$5.log"
  echo "WAITING $1: $2 deep research by you, steps in $5.log" >&2
  return 3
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

rules_text() { # rules_text <role> <dir> -> core rules plus the role's topics; fails if a topic has no file
  local t f rc=0
  for t in core $(topics_of "$1" "$2"); do
    if f=$(rule_file "$t"); then
      cat "$f"
      echo
    else
      echo "no rule file for topic '$t'" >&2
      rc=1
    fi
  done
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
      exec env -u CLAUDECODE claude -p --strict-mcp-config \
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
      exec codex $search exec --skip-git-repo-check --ignore-user-config --disable plugins --disable apps "$@" \
        ${m:+-m "$m"} ${e:+-c "model_reasoning_effort=\"$e\""} -o "$out" - <"$in" >"$out.log" 2>&1 ;;
    agy)
      # Default mode asks before a read outside its directory, and a headless run cannot ask: the call ends empty.
      exec agy --sandbox --settings '{"agentMode":"","permissions":{"deny":["write_file(*)","command(*)"]}}' \
        ${m:+--model "$m"} ${e:+--effort "$e"} --print "$(cat "$in")" >"$out" 2>"$out.log" </dev/null ;;
    ollama)
      [ -n "$m" ] || { echo "ollama needs a model: <role> = ollama <model>" >"$out.log"; exit 2; }
      exec ollama run "$m" <"$in" >"$out" 2>"$out.log" ;;
    gdr)
      exec gemini-api agent run "$(cat "$in")" --agent "${m:-deep-research-preview-04-2026}" >"$out" 2>"$out.log" </dev/null ;;
  esac
}

ask() { # ask <role> <prompt-file> <answer-file>
  local role=$1 in=$2 out=$3 d spec p m e w='' sent t n=0 rc pid k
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
  if [ "$p" = web ]; then
    [ -n "$m" ] || { echo "FAILED $role: web needs an app: <role> = web chatgpt|gemini|claude [model]" >&2; return 2; }
    [ -s "$out" ] && return 0 # the user saved the report: keep it
  else
    : >"$out"
  fi
  sent=${out%.answer.md}.sent.md
  build "$role" "$in" "$d" >"$sent" 2>"$out.log" || { echo "FAILED $role: $(cat "$out.log")" >&2; return 2; }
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
    sent=$(tail -n 1 "$out.log" 2>/dev/null)
    echo "empty answer${sent:+: $sent}" >>"$out.log"
  fi
  if [ $rc -ne 0 ]; then
    sent=$(tail -n 1 "$out.log" 2>/dev/null | cut -c1-200)
    [ -n "$NORULES" ] || sent="$sent [log: $out.log]" # ping deletes its files, so it names no log
    echo "FAILED $role ($p, exit $rc): $sent" >&2
  fi
  return $rc
}

run() { # run <dir> [role ...]
  local d=$1 f role code msg rc=0 found=0 only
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
    if [ "$code" = 0 ]; then
      echo "ok      $role  ($(spec_of "$role" "$d"))"
    elif [ "${msg#WAITING }" != "$msg" ]; then
      echo "WAITING $role  ${msg#WAITING $role: }"
      [ $rc -ne 0 ] || rc=3
    else
      echo "FAILED  $role  ${msg#FAILED $role}"
      rc=1
    fi
  done
  return $rc
}

pack() { # pack <dir> [title]: label the answers A, B, C... in random order, without names
  local d=$1 title=$2 f role other L i=0 tab
  tab=$(printf '\t')
  anchor "$d"
  private
  mkdir -p "$d/pack"
  rm -f "$d/pack/"*.md "$d/pack/labels.tsv"
  for f in "$d"/*.answer.md; do
    [ -s "$f" ] && echo "$RANDOM $(basename "$f" .answer.md)"
  done | sort -n | cut -d' ' -f2- | while IFS= read -r role; do
    i=$((i + 1))
    L=$(printf "\\$(printf '%03o' $((64 + i)))")
    printf '%s\t%s\t%s\n' "$L" "$role" "$(spec_of "$role" "$d" || echo '?')"
  done >"$d/pack/labels.tsv"
  [ -s "$d/pack/labels.tsv" ] || { echo "no answers in $d" >&2; return 2; }
  while IFS=$tab read -r L role _; do
    {
      printf '## %s %s\n\n' "$title" "$L"
      cat "$d/$role.answer.md"
      printf '\n'
    } >"$d/pack/.one"
    cat "$d/pack/.one" >>"$d/pack/all.md"
    while IFS=$tab read -r _ other _; do
      [ "$other" = "$role" ] || cat "$d/pack/.one" >>"$d/pack/for-$other.md"
    done <"$d/pack/labels.tsv"
  done <"$d/pack/labels.tsv"
  rm -f "$d/pack/.one"
  echo "packed $(wc -l <"$d/pack/labels.tsv" | tr -d ' ') answers into $d/pack (who is who: labels.tsv)"
}

roles() { # roles [dir]
  local d=$1 r spec cli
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
  done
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
  [ -f "$f" ] || echo "# AiTF settings for every project: <role> = <provider> [model] [effort]" >"$f"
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

ping() { # ping [role ...]: one short call per distinct setting, without rules or web search
  local d r spec seen="|" rc=0
  d=$(mktemp -d "${TMPDIR:-/tmp}/aitf-ping.XXXXXX") || return 2
  # shellcheck disable=SC2046 # role names are single words, one per line: splitting them is intended
  [ $# -gt 0 ] || set -- $(role_names "")
  for r in "$@"; do
    if ! spec=$(spec_of "$r" ""); then
      echo "FAILED  $r  no such role in roles.conf"
      rc=1
      continue
    fi
    case $spec in gdr*) echo "skipped $r  ($spec: paid API, never called by ping)"; continue ;; esac
    case $spec in web*) echo "skipped $r  ($spec: run by you in the browser)"; continue ;; esac
    case $seen in *"|$spec|"*) echo "same    $r  ($spec)"; continue ;; esac
    seen="$seen$spec|"
    echo "Reply with the single word OK." >"$d/$r.prompt.md"
  done
  NORULES=1
  AITF_SEARCH=0
  AITF_TIMEOUT=${AITF_TIMEOUT:-180}
  if ls "$d"/*.prompt.md >/dev/null 2>&1; then run "$d" || rc=1; fi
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
}

case ${1:-} in
  detect) detect ;;
  roles) roles "${2:-}" ;;
  set) [ $# -ge 3 ] || { usage; exit 2; }; shift; set_conf "$@" ;;
  unset) [ $# -eq 2 ] || { usage; exit 2; }; unset_conf "$2" ;;
  ping) shift; ping "$@" ;;
  rules) [ $# -ge 2 ] || { usage; exit 2; }; anchor "${3:-}"; rules_text "$2" "${3:-}" ;;
  ask) [ $# -eq 4 ] || { usage; exit 2; }; ask "$2" "$3" "$4" ;;
  run) [ $# -ge 2 ] || { usage; exit 2; }; shift; run "$@" ;;
  pack) [ $# -ge 2 ] || { usage; exit 2; }; pack "$2" "${3:-Answer}" ;;
  *) usage; exit 2 ;;
esac

#!/usr/bin/env bash
# install.sh - put the aitf skill into every AI CLI found on this machine, then show what is connected.
#   Claude Code   ~/.claude/skills/aitf and ~/.claude/commands/  (/deep_research, /deep_judge, /deep_setup, /model_change, /심층, /심층분석)
#   Codex         ~/.codex/skills/aitf, unless the aitf plugin is installed there: the skill would then show up twice
#   Antigravity   agy plugin install <this folder>
# Run it again after an update. It removes nothing and does not touch your settings in ~/.config/aitf/.
set -u
here=$(cd "$(dirname "$0")" && pwd)
sh=$here/skills/aitf/scripts/aitf.sh
n=0

if command -v claude >/dev/null 2>&1; then
  d=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
  mkdir -p "$d/skills/aitf" "$d/commands" &&
    cp -R "$here/skills/aitf/." "$d/skills/aitf/" &&
    cp "$here"/commands/*.md "$d/commands/" &&
    echo "installed  Claude Code   skill and commands in $d" && n=$((n + 1))
fi
if command -v codex >/dev/null 2>&1; then
  d=${CODEX_HOME:-$HOME/.codex}
  if [ -d "$d/plugins/cache/aitf/aitf" ]; then # where Codex CLI 0.175.0 keeps the plugin added with "codex plugin add aitf@aitf"
    echo "skipped    Codex         the aitf plugin is installed in $d: no copy of the skill is made, it would show up twice"
    n=$((n + 1))
  else
    mkdir -p "$d/skills/aitf" &&
      cp -R "$here/skills/aitf/." "$d/skills/aitf/" &&
      echo "installed  Codex         skill in $d" && n=$((n + 1))
  fi
fi
if command -v agy >/dev/null 2>&1; then
  if agy plugin install "$here" >/dev/null 2>&1; then
    echo "installed  Antigravity   plugin"
    n=$((n + 1))
  else
    echo "FAILED     Antigravity   run this to see why: agy plugin install \"$here\""
  fi
fi
[ "$n" -gt 0 ] || { echo "No AI CLI found. Install and log in to at least two of: claude, codex, agy." >&2; exit 1; }

echo
"$sh" detect
echo
"$sh" roles
echo
echo "Next: open one of the AIs and run the setup. Claude Code: /deep_setup   Codex: \$aitf setup   Antigravity: /aitf setup   (or say \"aitf setup\" in words)"

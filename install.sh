#!/usr/bin/env bash
# install.sh - put the aitf skill into every AI CLI found on this machine, then show what is connected.
#   Claude Code   ~/.claude/skills/aitf and ~/.claude/commands/  (/hyper_research; /aitf judge, task and change through the skill)
#   Codex         ~/.codex/skills/aitf, unless the aitf plugin is installed there: the skill would then show up twice
#   Antigravity   agy plugin install <this folder>
# ./install.sh --update gets the latest version first (git pull) and installs it.
# Run it again after an update. It removes only files that older versions of AiTF installed and this one no
# longer has (listed below), and does not touch your settings in ~/.config/aitf/.
set -u
here=$(cd "$(dirname "$0")" && pwd)
sh=$here/skills/aitf/scripts/aitf.sh
n=0

# --update: get the latest version of this folder from GitHub first, then install that version.
if [ "${1:-}" = --update ]; then
  [ -d "$here/.git" ] || { echo "not a git clone: $here (download it again, or clone it with git)" >&2; exit 1; }
  git -C "$here" pull --ff-only || { echo "update failed: git pull in $here (local changes there?)" >&2; exit 1; }
  exec bash "$here/install.sh"
fi

# Command files of older versions. One is removed only if it still runs the aitf skill, so a file of your own
# with the same name stays.
# Keep legacy research shortcuts. They are local Claude commands.
OLD_COMMANDS='deep_judge.md deep_setup.md model_change.md hyper_judge.md hyper_setup.md'
OLD_SKILL_FILES='modes/setup.md'

retire() { # retire <commands-dir or ""> <skill-dir>: remove what older versions left behind
  local f
  if [ -n "$1" ]; then
    for f in $OLD_COMMANDS; do
      if [ -f "$1/$f" ] && grep -q 'the `aitf` skill' "$1/$f"; then
        rm -f "$1/$f" && echo "removed    old command  $1/$f"
      fi
    done
  fi
  for f in $OLD_SKILL_FILES; do
    if [ -f "$2/$f" ] && [ ! -f "$here/skills/aitf/$f" ]; then
      rm -f "$2/$f" && echo "removed    old file     $2/$f"
    fi
  done
}

if command -v claude >/dev/null 2>&1; then
  d=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
  mkdir -p "$d/skills/aitf" "$d/commands" &&
    cp -R "$here/skills/aitf/." "$d/skills/aitf/" &&
    for src in "$here"/commands/*.md; do
      dest="$d/commands/${src##*/}"
      if [ -e "$dest" ] || [ -L "$dest" ]; then
        cmp -s "$src" "$dest" || echo "kept       existing command $dest (differs from AiTF)" >&2
      else
        cp "$src" "$dest" || exit 1
      fi
    done &&
    echo "installed  Claude Code   skill and commands in $d" && n=$((n + 1))
  retire "$d/commands" "$d/skills/aitf"
fi
if command -v codex >/dev/null 2>&1; then
  d=${CODEX_HOME:-$HOME/.codex}
  if [ -d "$d/plugins/cache/aitf/aitf" ]; then # where Codex CLI 0.175.0 keeps the plugin added with "codex plugin add aitf@aitf"
    if [ -f "$d/skills/aitf/SKILL.md" ]; then
      echo "warning    possible duplicate: $d/skills/aitf and AiTF plugin cache; both kept" >&2
    fi
    echo "skipped    Codex         the aitf plugin is installed in $d: no copy of the skill is made, it would show up twice"
    n=$((n + 1))
  else
    mkdir -p "$d/skills/aitf" &&
      cp -R "$here/skills/aitf/." "$d/skills/aitf/" &&
      echo "installed  Codex         skill in $d" && n=$((n + 1))
    retire "" "$d/skills/aitf"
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
echo "Next: open one of the AIs and run the setup. Claude Code: /aitf change   Codex: \$aitf change   Antigravity: /aitf change   (or say \"aitf change\" in words)"

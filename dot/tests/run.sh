#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

export HOME="$tmpdir/home"
export AGENT_SKILLS_HOME="$HOME/.agents/skills"
export CLAUDE_SKILLS_HOME="$HOME/.claude/skills"
export CURSOR_SKILLS_HOME="$HOME/.cursor/skills"
export CLAUDE_COMMANDS_HOME="$HOME/.claude/commands"
mkdir -p "$HOME" "$CLAUDE_COMMANDS_HOME"

# Seed a leftover pack skill and a short legacy Claude wrapper.
mkdir -p "$AGENT_SKILLS_HOME/old-pack-skill"
printf 'old-pack-skill\n' >"$AGENT_SKILLS_HOME/.agent-workflow-pack.manifest"
# Literal `$create-pr` is required to match the legacy wrapper detector.
# shellcheck disable=SC2016
printf 'Use `$create-pr` to open a pull request.\n' >"$CLAUDE_COMMANDS_HOME/create-pr.md"
printf 'custom command that must stay\n' >"$CLAUDE_COMMANDS_HOME/custom.md"

"$repo_dir/dot/bin/dot" init --only agent-skills
"$repo_dir/dot/bin/dot" update --only agent-skills
"$repo_dir/dot/bin/dot" doctor --only agent-skills

required_skills=(grill-me create-pr split-to-prs manager issue-triage)
for target in "$AGENT_SKILLS_HOME" "$CLAUDE_SKILLS_HOME" "$CURSOR_SKILLS_HOME"; do
  for skill in "${required_skills[@]}"; do
    dest="$target/$skill"
    expected="$repo_dir/home/.agents/skills/$skill"
    if [[ ! -L "$dest" ]]; then
      echo "Expected symlink: $dest" >&2
      exit 1
    fi
    if [[ "$(readlink "$dest")" != "$expected" ]]; then
      echo "$dest points to $(readlink "$dest"), expected $expected" >&2
      exit 1
    fi
    if [[ ! -f "$dest/SKILL.md" ]]; then
      echo "Missing SKILL.md through $dest" >&2
      exit 1
    fi
  done
done

if [[ -e "$AGENT_SKILLS_HOME/old-pack-skill" ]]; then
  echo "Removed pack skill was not pruned." >&2
  exit 1
fi
if [[ -e "$CLAUDE_COMMANDS_HOME/create-pr.md" ]]; then
  echo "Legacy Claude wrapper was not removed." >&2
  exit 1
fi
if [[ ! -f "$CLAUDE_COMMANDS_HOME/custom.md" ]]; then
  echo "Custom Claude command was removed." >&2
  exit 1
fi

# Doctor must stay read-only: a missing skill should fail without rewriting homes.
rm -f "$CURSOR_SKILLS_HOME/grill-me"
if "$repo_dir/dot/bin/dot" doctor --only agent-skills; then
  echo "dot doctor succeeded with a missing skill." >&2
  exit 1
fi
if [[ -e "$CURSOR_SKILLS_HOME/grill-me" || -L "$CURSOR_SKILLS_HOME/grill-me" ]]; then
  echo "dot doctor rewrote skill homes." >&2
  exit 1
fi

# packages/apt parsing and Linux/macOS component dispatch.
# DOT_ROOT is read by common.sh after this file is sourced.
# shellcheck disable=SC2034
DOT_ROOT="$repo_dir"
DOT_LIB="$repo_dir/dot/lib"
# Dynamic library paths are resolved from the repository root.
# shellcheck source=/dev/null
source "$DOT_LIB/common.sh"
# shellcheck source=/dev/null
source "$DOT_LIB/components/apt.sh"

parsed_apt="$(dot_parse_apt_list "$repo_dir/packages/apt")"
for expected in build-essential curl fd-find gh git jq ripgrep shellcheck; do
  if ! printf '%s\n' "$parsed_apt" | grep -qx "$expected"; then
    echo "packages/apt parser missed $expected" >&2
    exit 1
  fi
done
if printf '%s\n' "$parsed_apt" | grep -q '^#'; then
  echo "packages/apt parser kept a comment line." >&2
  exit 1
fi

comment_list="$tmpdir/apt-comments"
cat >"$comment_list" <<'EOF'
# header comment
curl
git  # trailing comment

# blank lines above and below are ignored
jq
EOF
parsed_comments="$(dot_parse_apt_list "$comment_list")"
if [[ "$parsed_comments" != $'curl\ngit\njq' ]]; then
  echo "packages/apt parser mishandled comments or blank lines:" >&2
  printf '%s\n' "$parsed_comments" >&2
  exit 1
fi

invalid_list="$tmpdir/apt-invalid"
printf 'Not_A_Package\n' >"$invalid_list"
if dot_parse_apt_list "$invalid_list" >/dev/null 2>&1; then
  echo "packages/apt parser accepted an invalid package name." >&2
  exit 1
fi

empty_list="$tmpdir/apt-empty"
printf '# only comments\n\n' >"$empty_list"
if dot_parse_apt_list "$empty_list" >/dev/null 2>&1; then
  echo "packages/apt parser accepted an empty package list." >&2
  exit 1
fi

linux_bin="$tmpdir/linux-bin"
darwin_bin="$tmpdir/darwin-bin"
mkdir -p "$linux_bin" "$darwin_bin"
cat >"$linux_bin/uname" <<'EOF'
#!/bin/sh
echo Linux
EOF
cat >"$darwin_bin/uname" <<'EOF'
#!/bin/sh
echo Darwin
EOF
cat >"$linux_bin/apt-get" <<'EOF'
#!/bin/sh
echo "apt-get $*" >>"${DOT_APT_LOG:?}"
exit 0
EOF
cat >"$linux_bin/dpkg-query" <<'EOF'
#!/bin/sh
pkg=""
for arg in "$@"; do
  pkg="$arg"
done
if [ "$pkg" = "missing-pkg" ]; then
  exit 1
fi
printf 'install ok installed'
EOF
chmod +x "$linux_bin/uname" "$linux_bin/apt-get" "$linux_bin/dpkg-query" "$darwin_bin/uname"

linux_path="$linux_bin:/usr/bin:/bin"
darwin_path="$darwin_bin:/usr/bin:/bin"

if PATH="$darwin_path" "$repo_dir/dot/bin/dot" doctor --only apt >/dev/null 2>"$tmpdir/darwin-apt.err"; then
  echo "dot doctor --only apt succeeded on Darwin." >&2
  exit 1
fi
if ! grep -q "not available on this platform" "$tmpdir/darwin-apt.err"; then
  echo "Darwin apt dispatch did not report an unavailable component." >&2
  cat "$tmpdir/darwin-apt.err" >&2
  exit 1
fi

if PATH="$linux_path" "$repo_dir/dot/bin/dot" doctor --only homebrew >/dev/null 2>"$tmpdir/linux-brew.err"; then
  echo "dot doctor --only homebrew succeeded on Linux." >&2
  exit 1
fi
if ! grep -q "not available on this platform" "$tmpdir/linux-brew.err"; then
  echo "Linux homebrew dispatch did not report an unavailable component." >&2
  cat "$tmpdir/linux-brew.err" >&2
  exit 1
fi

if PATH="$linux_path" "$repo_dir/dot/bin/dot" doctor --only brew-maintenance >/dev/null 2>"$tmpdir/linux-maint.err"; then
  echo "dot doctor --only brew-maintenance succeeded on Linux." >&2
  exit 1
fi

# Default Linux dispatch skips macOS-only components and runs apt doctor.
linux_doctor_log="$tmpdir/linux-doctor.log"
export DOT_APT_LOG="$tmpdir/linux-apt-get.log"
: >"$DOT_APT_LOG"
PATH="$linux_path" "$repo_dir/dot/bin/dot" doctor --skip github,git,agent-skills >"$linux_doctor_log"
if ! grep -q '==> apt (doctor)' "$linux_doctor_log"; then
  echo "Linux dispatch did not run the apt component." >&2
  cat "$linux_doctor_log" >&2
  exit 1
fi
if grep -q '==> homebrew' "$linux_doctor_log" || grep -q '==> brew-maintenance' "$linux_doctor_log"; then
  echo "Linux dispatch ran a macOS-only component." >&2
  cat "$linux_doctor_log" >&2
  exit 1
fi
if [[ -s "$DOT_APT_LOG" ]]; then
  echo "dot doctor invoked apt-get; doctor must stay read-only." >&2
  cat "$DOT_APT_LOG" >&2
  exit 1
fi

# Native Linux doctor against the real package database must not install packages.
if [[ "$(uname -s)" == "Linux" ]] && command -v apt-get >/dev/null 2>&1; then
  before_status="$tmpdir/dpkg-before"
  after_status="$tmpdir/dpkg-after"
  dpkg-query -W -f='${Package} ${Status}\n' | sort >"$before_status"
  "$repo_dir/dot/bin/dot" doctor --only apt >/dev/null || true
  dpkg-query -W -f='${Package} ${Status}\n' | sort >"$after_status"
  if ! cmp -s "$before_status" "$after_status"; then
    echo "dot doctor --only apt changed installed packages." >&2
    exit 1
  fi
fi

echo "dot tests passed."

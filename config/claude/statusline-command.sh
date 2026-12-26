#!/bin/bash
# Status line mirroring ~/.config/starship.toml (Catppuccin Frappe, truecolor)
input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
[ -z "$cwd" ] && cwd=$(pwd)

c() { printf '\033[1;38;2;%sm' "$1"; }
R=$'\033[0m'
LAVENDER="186;187;241"
MAUVE="202;158;230"
PEACH="239;159;118"
GREEN="166;209;137"

# directory (truncation_length = 4, home shown as ~)
dir="$cwd"
case "$dir" in "$HOME"*) dir="~${dir#$HOME}";; esac
IFS='/' read -ra parts <<< "$dir"
if [ "${#parts[@]}" -gt 4 ]; then
  dir="…/$(IFS=/; echo "${parts[*]: -4}")"
fi
out="$(c $LAVENDER)${dir}${R}"

# git branch + status (no optional locks)
if git -C "$cwd" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null \
    || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  out="$out on $(c $MAUVE) ${branch}${R}"
  st=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)
  flags=""
  echo "$st" | grep -q '^??' && flags="${flags}?"
  echo "$st" | grep -q '^[MADRC]' && flags="${flags}+"
  echo "$st" | grep -q '^.[MD]' && flags="${flags}!"
  [ -n "$flags" ] && out="$out $(c $PEACH)[${flags}]${R}"
fi

# nodejs (only in node projects)
if [ -f "$cwd/package.json" ] && command -v node >/dev/null 2>&1; then
  out="$out via $(c $GREEN) $(node --version 2>/dev/null)${R}"
fi

# model name
model=$(echo "$input" | jq -r '.model.display_name // empty')
[ -n "$model" ] && out="$out $(c "229;200;144")${model}${R}"

# context used percentage (green < 50, yellow < 80, red otherwise)
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$used" ]; then
  pct=$(printf '%.0f' "$used")
  if [ "$pct" -ge 80 ]; then col="231;130;132"
  elif [ "$pct" -ge 50 ]; then col="229;200;144"
  else col="$GREEN"; fi
  out="$out $(c "$col")ctx ${pct}%${R}"
fi

printf '%s\n' "$out"

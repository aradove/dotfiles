#!/usr/bin/env bash
# Status line: session name | folder | git branch | model, powerline style
input=$(cat)

dir=$(jq -r '.workspace.current_dir' <<<"$input")
transcript=$(jq -r '.transcript_path' <<<"$input")
model=$(jq -r '.model.display_name' <<<"$input")

# /rename writes "customTitle" to the transcript. The last one wins.
name=$(tac "$transcript" 2>/dev/null | grep -m1 -o '"customTitle":"[^"]*"' | cut -d'"' -f4)
branch=$(git -C "$dir" branch --show-current 2>/dev/null)

# 256-color codes, as in the shell prompt
PURPLE=90
BLUE=26
LIGHT_BLUE=32
GREEN=28
WHITE=15
BLACK=0
SEP=$'\ue0b0'          # powerline arrow
BRANCH_ICON=$'\ue0a0'  # git branch glyph

# Append one colored segment. The arrow takes the previous segment's color.
out=""
prev=""
segment() {
  local bg=$1 fg=$2 text=$3
  [ -n "$prev" ] && out+="\e[38;5;${prev};48;5;${bg}m${SEP}"
  out+="\e[38;5;${fg};48;5;${bg}m ${text} "
  prev=$bg
}

segment "$PURPLE" "$WHITE" "${name:-unnamed}"
segment "$BLUE" "$WHITE" "${dir/#$HOME/\~}"
[ -n "$branch" ] && segment "$GREEN" "$BLACK" "$BRANCH_ICON $branch"
segment "$LIGHT_BLUE" "$WHITE" "$model"

# Close with an arrow into the default background
out+="\e[0;38;5;${prev}m${SEP}\e[0m"
printf '%b\n' "$out"

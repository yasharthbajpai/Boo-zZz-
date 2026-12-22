#!/bin/bash
# Installs Boo for zsh, and the graphical ghost for Ghostty if you use it.
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
boo_dir="$config_home/boo"
zshrc="${ZDOTDIR:-$HOME}/.zshrc"
begin="# >>> boo >>>"
end="# <<< boo <<<"

# The Ghostty config in use, in Ghostty's own order of precedence.
ghostty_config=""
mac_dir="$HOME/Library/Application Support/com.mitchellh.ghostty"
for f in "$mac_dir/config.ghostty" "$mac_dir/config" \
         "$config_home/ghostty/config.ghostty" "$config_home/ghostty/config"; do
  if [ -s "$f" ]; then ghostty_config="$f"; break; fi
done

# Remove Boo's marked block. Writes through symlinks, so dotfile setups survive.
strip_block() {
  local file="$1" tmp
  [ -f "$file" ] && grep -qF "$begin" "$file" || return 0
  if ! grep -qF "$end" "$file"; then
    echo "Found \"$begin\" but no \"$end\" in $file. Please fix that by hand first." >&2
    exit 1
  fi
  tmp="$(mktemp)"
  awk -v b="$begin" -v e="$end" '$0==b{skip=1} !skip{print} $0==e{skip=0}' "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

add_block() {
  local file="$1" line="$2"
  if [ -f "$file" ] && [ ! -e "$file.before-boo" ]; then cp -p "$file" "$file.before-boo"; fi
  strip_block "$file"
  # Start on a fresh line even if the file does not end with one.
  if [ -s "$file" ] && [ -n "$(tail -c1 "$file")" ]; then echo >> "$file"; fi
  printf '%s\n%s\n%s\n' "$begin" "$line" "$end" >> "$file"
}

if [ "${1:-}" = "--uninstall" ]; then
  strip_block "$zshrc"
  if [ -n "$ghostty_config" ]; then strip_block "$ghostty_config"; fi
  rm -f "$boo_dir/boo.zsh" "$boo_dir/ghost.glsl" "$boo_dir/boo-name"
  rmdir "$boo_dir" 2>/dev/null || true
  echo "Boo is gone. Open a new terminal to finish. Bye, little ghost."
  exit 0
elif [ $# -gt 0 ]; then
  echo "Usage: ./install.sh [--uninstall]" >&2
  exit 1
fi

command -v zsh >/dev/null || { echo "Boo needs zsh." >&2; exit 1; }

mkdir -p "$boo_dir"
cp "$here/boo.zsh" "$here/ghost.glsl" "$boo_dir/"
add_block "$zshrc" "[[ -r \"$boo_dir/boo.zsh\" ]] && source \"$boo_dir/boo.zsh\""
echo "Added Boo to $zshrc"

if [ -z "$ghostty_config" ] && { command -v ghostty >/dev/null || [ -d /Applications/Ghostty.app ]; }; then
  ghostty_config="$config_home/ghostty/config"
  mkdir -p "$(dirname "$ghostty_config")"
fi
if [ -n "$ghostty_config" ]; then
  add_block "$ghostty_config" "custom-shader = $boo_dir/ghost.glsl"
  echo "Added the ghost to $ghostty_config"
  echo "Restart Ghostty, then try: boo help"
else
  echo "Open a new terminal, then try: boo help"
fi
command -v claude >/dev/null || echo "Tip: install Claude Code to use 'boo why', 'boo idea' and questions."

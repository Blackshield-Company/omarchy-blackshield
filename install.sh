#!/usr/bin/env bash
# Blackshield installer. Omarchy only.
# Usage: ./install.sh [phase]
#   desktop (default)  theme + shell + cursor + fonts
#   theme shell cursor fonts hold edid
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PHASE="${1:-desktop}"
if [[ $# -gt 0 ]]; then
  shift
fi

die() { echo "error: $*" >&2; exit 1; }

# Files this run would replace are saved here first (paths relative to HOME).
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/blackshield/backup-$(date +%Y%m%d-%H%M%S)"
BACKED_UP=0

# Save an existing file that differs from the one about to replace it.
backup_if_changed() {
  local new="$1" old="$2" rel
  [[ -e "$old" || -L "$old" ]] || return 0
  cmp -s -- "$new" "$old" && return 0
  rel="${old#"$HOME"/}"
  mkdir -p "$BACKUP_DIR/$(dirname -- "$rel")"
  cp -a -- "$old" "$BACKUP_DIR/$rel"
  BACKED_UP=$((BACKED_UP + 1))
}

# Copy a file, or a folder's contents, into place, backing up whatever it overwrites.
install_files() {
  local src="$1" dest="$2" f
  if [[ -d "$src" ]]; then
    while IFS= read -r -d '' f; do
      backup_if_changed "$f" "$dest/${f#"$src"/}"
    done < <(find "$src" -type f -print0)
    mkdir -p "$dest"
    cp -a "$src/." "$dest/"
  else
    backup_if_changed "$src" "$dest"
    mkdir -p "$(dirname -- "$dest")"
    cp -a "$src" "$dest"
  fi
}

report_backups() {
  if [[ "$BACKED_UP" -gt 0 ]]; then
    echo "saved $BACKED_UP file(s) that were replaced to $BACKUP_DIR"
  fi
}
trap report_backups EXIT

require_omarchy() {
  if [[ ! -d /usr/share/omarchy ]] && ! command -v omarchy-theme-set >/dev/null; then
    die "This script only supports Omarchy."
  fi
}

install_theme() {
  local dest="$HOME/.config/omarchy/themes/blackshield"
  install_files "$ROOT/theme/blackshield" "$dest"
  echo "theme -> $dest"
  if command -v omarchy-theme-set >/dev/null; then
    omarchy-theme-set blackshield
  fi
}

install_shell() {
  local base="$HOME/.config/omarchy"
  install_files "$ROOT/shell/bin" "$base/bin"
  install_files "$ROOT/shell/plugins" "$base/plugins"
  install_files "$ROOT/shell/bar" "$base/bar"
  install_files "$ROOT/shell/branding" "$base/branding"
  install_files "$ROOT/shell/shell.json" "$base/shell.json"
  echo "shell -> $base"
}

install_cursor() {
  local dest="$HOME/.local/share/icons/Blackshield"
  install_files "$ROOT/cursors/Blackshield" "$dest"
  echo "cursor -> $dest"
}

install_fonts() {
  cat "$ROOT/fonts/KELMSCOTT-NOTICE.txt"
  echo
  echo "Install Kelmscott Mono from its source. This kit does not ship the font."
}

install_hold() {
  local dest="$HOME/.config/hypr/scripts"
  install_files "$ROOT/scripts/hold-wide-mode" "$dest/hold-wide-mode"
  chmod +x "$dest/hold-wide-mode"
  echo "installed $dest/hold-wide-mode"
  echo "autostart hint: exec-once = $HOME/.config/hypr/scripts/hold-wide-mode"
}

require_omarchy

case "$PHASE" in
  desktop)
    [[ $# -eq 0 ]] || die "unexpected arguments: $*"
    install_theme
    install_shell
    install_cursor
    install_fonts
    ;;
  theme)
    [[ $# -eq 0 ]] || die "unexpected arguments: $*"
    install_theme
    ;;
  shell)
    [[ $# -eq 0 ]] || die "unexpected arguments: $*"
    install_shell
    ;;
  cursor)
    [[ $# -eq 0 ]] || die "unexpected arguments: $*"
    install_cursor
    ;;
  fonts)
    [[ $# -eq 0 ]] || die "unexpected arguments: $*"
    install_fonts
    ;;
  hold)
    [[ $# -eq 0 ]] || die "unexpected arguments: $*"
    install_hold
    ;;
  edid)
    exec "$ROOT/scripts/install-edid.sh" "$@"
    ;;
  *)
    die "unknown phase: $PHASE (desktop, theme, shell, cursor, fonts, hold, edid)"
    ;;
esac

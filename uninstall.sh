#!/usr/bin/env bash
# Removes CyberMP. Cyberpunk 2077, its saves and Visual C++ stay.
set -euo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/common.sh"
find_all
mkdir -p "$DATA_DIR"
take_lock || die "Close CyberMP first. / Сначала закрой CyberMP."
prefix_busy && die "Close Cyberpunk 2077 and CyberMP first. / Сначала закрой Cyberpunk и CyberMP."
echo "Will be deleted / будет удалено:"
printf '  %s\n' "$LAUNCHER_DIR" "$DATA_DIR" "$BIN" "$DESKTOP"
if [[ ${1:-} != --yes ]]; then
  read -r -p "Delete / удалить? [y/N] " a
  [[ $a == [yYдД]* ]] || exit 1
fi
rm -rf "$LAUNCHER_DIR" "$LAUNCHER_DIR.new" "$LAUNCHER_DIR.old" "$PREFIX/cybermp-download" "$DATA_DIR"
rm -f "$DESKTOP"
if [[ -f $BIN ]] && grep -q cybermp-linux/common.sh "$BIN"; then rm -f "$BIN"; fi
say "Removed. / Удалено."

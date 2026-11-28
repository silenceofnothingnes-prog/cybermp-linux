#!/usr/bin/env bash
# Installs CyberMP into the Proton prefix of the Steam copy of Cyberpunk 2077. Run again to update.
# No root. Options: --archive FILE (use a downloaded .nsis.7z)  --yes (no question)  --no-start
set -euo pipefail
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/common.sh"
ARCHIVE="" YES="" START=1
while (($#)); do
  case $1 in
    --archive) ARCHIVE=$(readlink -f "${2:?--archive needs a file}"); shift 2 ;;
    --yes) YES=1; shift ;;
    --no-start) START=""; shift ;;
    *) die "Unknown option: $1" ;;
  esac
done
((EUID)) || die "Do not run as root. / Не запускай от root."
for c in curl python3 sha256sum flock pgrep; do
  command -v $c >/dev/null || die "Missing program: $c / Не хватает программы: $c"
done
SEVENZ=$(command -v 7z || command -v 7zz || command -v 7za) ||
  die "Install 7-Zip (Arch: 7zip, Debian/Ubuntu: 7zip or p7zip-full, Fedora: p7zip-plugins). / Установи 7-Zip."
find_all
pgrep -x steam >/dev/null || die "Start Steam first. / Сначала запусти Steam."
mkdir -p "$DATA_DIR"
take_lock || die "Close CyberMP first. / Сначала закрой CyberMP."
prefix_busy && die "Close Cyberpunk 2077 and CyberMP first. / Сначала закрой Cyberpunk и CyberMP."

say "Game / игра:  $GAME_DIR"
say "Prefix:       $PREFIX"
say "Proton:       $PROTON_DIR"
[[ $PROTON_DIR == *"Proton - Experimental" ]] || say "Note: only Proton Experimental was tested. / Проверялся только Proton Experimental."

REPO=Cyber-MP/CyberMP-Launcher-Releases
mapfile -t REL < <(curl -fsSL --retry 3 "https://api.github.com/repos/$REPO/releases/latest" | python3 -I -c '
import json, re, sys
r = json.load(sys.stdin)
a = [x for x in r["assets"] if x["name"].endswith("-x64.nsis.7z")][0]
ok = (re.fullmatch(r"[\w.+-]+", r["tag_name"]) and re.fullmatch(r"[\w.+-]+", a["name"])
      and re.fullmatch(r"sha256:[0-9a-f]{64}", a.get("digest") or ""))
assert ok, "unexpected release data"
print(r["tag_name"], a["name"], a["digest"][7:], a["size"], sep="\n")')
((${#REL[@]} == 4)) || die "Could not read the CyberMP release from GitHub. / Не удалось получить релиз с GitHub."
TAG=${REL[0]} NAME=${REL[1]} SHA=${REL[2]} SIZE=${REL[3]}

vc_ok() {  # msvcp140.dll 14.40 or newer
  python3 -I - "$PREFIX/pfx/drive_c/windows/system32/msvcp140.dll" <<'PY'
import struct, sys
try: d = open(sys.argv[1], "rb").read()
except OSError: sys.exit(1)
i = d.find(b"\xbd\x04\xef\xfe")
if i < 0: sys.exit(1)
ms, = struct.unpack_from("<I", d, i + 8)
sys.exit(not ((ms >> 16, ms & 0xffff) >= (14, 40)))
PY
}

# A launcher archive shipped next to this script is used instead of downloading it.
[[ -z $ARCHIVE && -f $HERE/$NAME ]] && ARCHIVE="$HERE/$NAME"

echo
echo "Will download / будет скачано:"
[[ -n $ARCHIVE ]] || echo "  - CyberMP $TAG, $((SIZE / 1000000)) MB, github.com/$REPO"
vc_ok || echo "  - Microsoft Visual C++ 2015-2022 x64, ~25 MB, aka.ms (silent install = you accept Microsoft's license)"
echo "It is installed into the game's Proton prefix. / Всё ставится в префикс игры."
if [[ -z $YES ]]; then
  read -r -p "Press Enter to install, Ctrl+C to cancel. / Enter: установить, Ctrl+C: отмена. " _
fi

if (( $(df -Pk "$PREFIX" | awk 'NR==2{print $4}') < 4000000 )); then
  die "Need 4 GB free in the game's Steam library. / Нужно 4 ГБ свободного места."
fi
CACHE="$PREFIX/cybermp-download"
STAGE="$LAUNCHER_DIR.new"
OLD="$LAUNCHER_DIR.old"
# an earlier run was interrupted between the two moves below
[[ -d $OLD && ! -d $LAUNCHER_DIR ]] && mv "$OLD" "$LAUNCHER_DIR"
mkdir -p "$CACHE" "${LAUNCHER_DIR%/*}"
trap 'rm -rf "$STAGE"' EXIT

if [[ -z $ARCHIVE ]]; then
  ARCHIVE="$CACHE/$NAME"
  if [[ ! -f $ARCHIVE ]]; then
    say "Downloading / скачиваю: $NAME"
    curl -fL --retry 3 -C - -o "$ARCHIVE.part" "https://github.com/$REPO/releases/download/$TAG/$NAME"
    mv "$ARCHIVE.part" "$ARCHIVE"
  fi
fi
say "Checking SHA-256 / сверяю SHA-256"
if [[ $(sha256sum < "$ARCHIVE" | cut -d' ' -f1) != "$SHA" ]]; then
  [[ $ARCHIVE == "$CACHE/"* ]] && rm -f "$ARCHIVE"
  die "Checksum does not match GitHub, nothing was installed. / Хеш не совпал, ничего не установлено."
fi

if vc_ok; then
  say "Visual C++ is recent enough. / Visual C++ уже свежий."
else
  say "Installing Visual C++ (can take a minute) / ставлю Visual C++"
  curl -fL --retry 3 -o "$CACHE/vc_redist.x64.exe" https://aka.ms/vs/17/release/vc_redist.x64.exe
  (setup_env; run_proton "$CACHE/vc_redist.x64.exe" /install /quiet /norestart) >"$DATA_DIR/vc_redist.log" 2>&1 9>&- &
  vc_pid=$!
  for ((i = 0; i < 300; i++)); do kill -0 $vc_pid 2>/dev/null || break; sleep 1; done
  if kill -0 $vc_pid 2>/dev/null; then   # Proton hangs sometimes; do not wait forever
    stop_prefix || true
    die "Proton did not respond for 5 minutes. Start Cyberpunk from Steam once, close it, and run install.sh again. / Proton завис. Запусти и закрой Cyberpunk в Steam и повтори установку."
  fi
  wait $vc_pid || true
  vc_ok || die "Visual C++ did not install, see $DATA_DIR/vc_redist.log / Visual C++ не установился."
fi

say "Unpacking / распаковываю"
rm -rf "$STAGE"; mkdir -p "$STAGE"
rc=0; "$SEVENZ" x -y -bd -o"$STAGE" "$ARCHIVE" >/dev/null 2>&1 || rc=$?
((rc <= 1)) || die "Unpacking failed (7z code $rc). / Ошибка распаковки."   # 1 = warnings only
for f in CyberMP.exe resources/mp/CyberMP.dll resources/mp/data/game/cybermp_game.exe; do
  [[ -f $STAGE/$f ]] || die "Unexpected archive contents: no $f / В архиве нет $f"
done
rm -rf "$OLD"
[[ -d $LAUNCHER_DIR ]] && mv "$LAUNCHER_DIR" "$OLD"
mv "$STAGE" "$LAUNCHER_DIR"
rm -rf "$OLD" "$CACHE"
link_dlls

mkdir -p "${BIN%/*}" "${DESKTOP%/*}"
install -m644 "$HERE/common.sh" "$DATA_DIR/common.sh"
# keep a cybermp script that did not come from this package
if [[ -e $BIN ]] && ! grep -q cybermp-linux/common.sh "$BIN"; then
  cp -p "$BIN" "$BIN.bak"; say "Old script saved / старый скрипт сохранён: $BIN.bak"
fi
install -m755 "$HERE/cybermp" "$BIN.tmp"; mv -f "$BIN.tmp" "$BIN"
ICON="$LAUNCHER_DIR/resources/app.asar.unpacked/assets/icon.png"
[[ -f $ICON ]] && install -m644 "$ICON" "$DATA_DIR/icon.png"
cat > "$DESKTOP" <<DESK
[Desktop Entry]
Type=Application
Name=CyberMP
Comment=Cyberpunk 2077 multiplayer launcher (Proton)
Exec="$BIN"
Icon=$DATA_DIR/icon.png
Categories=Game;
Terminal=false
DESK

echo
# Tell the launcher where the game is, unless it already has a path. Other settings stay as they are.
CONF="$PREFIX/pfx/drive_c/users/steamuser/AppData/Roaming/CyberMP/config.json"
python3 -I - "$CONF" "$(game_win_path)" <<'PY' || say "Enter the game path in the launcher / укажи путь к игре в лаунчере: $(game_win_path)"
import json, os, sys
conf, game = sys.argv[1:]
try:
    with open(conf, encoding="utf-8") as f: data = json.load(f)
except FileNotFoundError: data = {}
if not data.get("gameLocation"):
    data["gameLocation"] = game
    os.makedirs(os.path.dirname(conf), exist_ok=True)
    with open(conf + ".tmp", "w", encoding="utf-8") as f: json.dump(data, f, indent="\t", ensure_ascii=False)
    os.replace(conf + ".tmp", conf)
PY

say "Done. Next time start CyberMP from the app menu. / Готово. Дальше запускай CyberMP из меню приложений."
if [[ -n $START ]]; then
  say "Starting the launcher / запускаю лаунчер"
  exec 9>&-
  setsid -f "$BIN" </dev/null >/dev/null 2>&1
fi

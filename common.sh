# shellcheck shell=bash
# Shared by install.sh, cybermp and uninstall.sh. Not meant to be run directly.
APPID=1091500
DATA_DIR="$HOME/.local/share/cybermp-linux"
BIN="$HOME/.local/bin/cybermp"
DESKTOP="$HOME/.local/share/applications/cybermp.desktop"

say() { printf '==> %s\n' "$*"; }
die() {
  printf 'ERROR: %s\n' "$*" >&2
  if [[ ! -t 2 ]]; then   # started from the menu: there is no terminal to read
    if   command -v zenity  >/dev/null; then zenity --error --no-markup --title=CyberMP --text="$*" 2>/dev/null
    elif command -v kdialog >/dev/null; then kdialog --title CyberMP --error "$*" 2>/dev/null
    elif command -v notify-send >/dev/null; then notify-send CyberMP "$*" 2>/dev/null
    fi
  fi
  exit 1
}

vdf() { sed -n "s/^[[:space:]]*\"$2\"[[:space:]]*\"\\(.*\\)\"[[:space:]]*\$/\\1/p" "$1" | sed 's/\\\\/\\/g'; }

find_steam() {
  local d
  STEAM_ROOT=""
  for d in "${CYBERMP_STEAM_ROOT:-}" "$HOME/.local/share/Steam" "$HOME/.steam/root" "$HOME/.steam/steam" "$HOME/.steam/debian-installation"; do
    [[ -n $d && -f $d/steamapps/libraryfolders.vdf ]] && { STEAM_ROOT=$(readlink -f "$d"); break; }
  done
  if [[ -z $STEAM_ROOT ]]; then
    [[ -d $HOME/.var/app/com.valvesoftware.Steam || -d $HOME/snap/steam ]] &&
      die "Only native Steam is supported; found Flatpak/Snap Steam. / Нужен обычный Steam, не Flatpak/Snap."
    die "Steam not found. / Steam не найден."
  fi
  LIBS=("$STEAM_ROOT")
  while IFS= read -r d; do LIBS+=("$d"); done < <(vdf "$STEAM_ROOT/steamapps/libraryfolders.vdf" path)
}

# app_dir APPID -> sets APP_DIR and APP_LIB
app_dir() {
  local lib name
  for lib in "${LIBS[@]}"; do
    [[ -f $lib/steamapps/appmanifest_$1.acf ]] || continue
    name=$(vdf "$lib/steamapps/appmanifest_$1.acf" installdir | head -n1)
    [[ -n $name && -d $lib/steamapps/common/$name ]] || continue
    APP_DIR="$lib/steamapps/common/$name"; APP_LIB=$lib
    return 0
  done
  return 1
}

find_all() {
  find_steam
  app_dir $APPID || die "Cyberpunk 2077 (Steam) is not installed. / Cyberpunk 2077 не установлен в Steam."
  GAME_DIR=$APP_DIR; GAME_LIB=$APP_LIB
  GAME_EXE="$GAME_DIR/bin/x64/Cyberpunk2077.exe"
  PREFIX="$GAME_LIB/steamapps/compatdata/$APPID"
  [[ -f $GAME_EXE ]] || die "Cyberpunk2077.exe not found, let Steam finish installing the game. / Дождись установки игры в Steam."
  [[ -d $PREFIX/pfx/drive_c ]] ||
    die "Start Cyberpunk 2077 from Steam once, close it, and try again. / Один раз запусти Cyberpunk из Steam, закрой и повтори."

  PROTON_DIR="${CYBERMP_PROTON:-}"
  if [[ -z $PROTON_DIR && -f $PREFIX/config_info ]]; then   # the Proton this prefix already uses
    PROTON_DIR=$(sed -n 2p "$PREFIX/config_info")
    PROTON_DIR=${PROTON_DIR%/files/share/fonts/}
  fi
  if [[ ! -f $PROTON_DIR/proton ]]; then
    app_dir 1493710 || die "Install Proton Experimental in Steam. / Установи Proton Experimental в Steam."
    PROTON_DIR=$APP_DIR
  fi
  local rid
  RUNTIME=""
  rid=$(vdf "$PROTON_DIR/toolmanifest.vdf" require_tool_appid | head -n1)
  if [[ -n $rid ]]; then
    if ! app_dir "$rid" || [[ ! -x $APP_DIR/_v2-entry-point ]]; then
      die "Steam Linux Runtime is missing. Run: steam steam://install/$rid / Нет Steam Linux Runtime, выполни эту команду."
    fi
    RUNTIME="$APP_DIR/_v2-entry-point"
  fi
  LAUNCHER_DIR="$PREFIX/pfx/drive_c/users/steamuser/AppData/Local/Programs/cybermp-launcher"
  LAUNCHER="$LAUNCHER_DIR/CyberMP.exe"
}

game_win_path() { printf 'Z:%s\n' "${GAME_EXE//\//\\}"; }

prefix_busy() {
  local p
  for p in /proc/[0-9]*; do
    [[ $(cat "$p/comm" 2>/dev/null) == wineserver* ]] || continue
    tr '\0' '\n' 2>/dev/null < "$p/environ" | grep -Fxq -e "STEAM_COMPAT_DATA_PATH=$PREFIX" -e "WINEPREFIX=$PREFIX/pfx" -e "WINEPREFIX=$PREFIX/pfx/" && return 0
  done 2>/dev/null
  return 1
}

stop_prefix() {
  local ws="$PROTON_DIR/files/bin/wineserver"
  [[ -x $ws ]] || ws="$PROTON_DIR/dist/bin/wineserver"
  WINEPREFIX="$PREFIX/pfx" "$ws" -k 2>/dev/null
  sleep 2
}

take_lock() { exec 9>"${XDG_RUNTIME_DIR:-$DATA_DIR}/cybermp-linux.lock"; flock -n 9; }

setup_env() {
  # With CUDA hidden, the NVIDIA driver crashes in vkCreateDevice and the game exits silently.
  unset CUDA_VISIBLE_DEVICES
  # Hybrid laptops: use the NVIDIA card. CYBERMP_GPU=any turns this off.
  if [[ ${CYBERMP_GPU:-auto} == auto ]] && compgen -G '/proc/driver/nvidia/gpus/*' >/dev/null; then
    export DXVK_FILTER_DEVICE_NAME=NVIDIA VKD3D_FILTER_DEVICE_NAME=NVIDIA
  fi
  local libs l
  for l in "${LIBS[@]}"; do libs="${libs:+$libs:}$l/steamapps"; done
  export STEAM_COMPAT_CLIENT_INSTALL_PATH="$STEAM_ROOT" STEAM_COMPAT_DATA_PATH="$PREFIX"
  export STEAM_COMPAT_INSTALL_PATH="$GAME_DIR" STEAM_COMPAT_LIBRARY_PATHS="$libs"
  export STEAM_COMPAT_TOOL_PATHS="$PROTON_DIR${RUNTIME:+:${RUNTIME%/*}}"
  export SteamAppId=$APPID SteamGameId=$APPID PROTON_USE_XALIA=0
  if app_dir 1826330; then export PROTON_EAC_RUNTIME="$APP_DIR"; fi
}

# Runs a Windows program. fd 9 (the lock) stays with this shell only.
run_proton() {
  local cmd=("$PROTON_DIR/proton" waitforexitandrun "$@")
  [[ -z $RUNTIME ]] || cmd=("$RUNTIME" --verb=waitforexitandrun -- "${cmd[@]}")
  "${cmd[@]}" 9>&-
}

# CyberMP.dll needs these from mp\bin, but the game does not find them there under Wine (error 126).
link_dlls() {
  local mp="$LAUNCHER_DIR/resources/mp" d
  for d in curl discord_game_sdk libcrypto-3-x64 libuv lua51 sentry V8 yaml-cpp; do
    [[ -f $mp/bin/$d.dll && ! -e $mp/data/game/$d.dll ]] || continue
    ln -sfn "../../bin/$d.dll" "$mp/data/game/$d.dll"
  done
}

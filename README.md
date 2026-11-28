# CyberMP on Linux (unofficial)

[Русский](#русский) · [English](#english)

## Русский

Адаптация официального лаунчера CyberMP (мультиплеер для Cyberpunk 2077) для работы на Linux.

**Это не нативный порт и не другой лаунчер.** CyberMP выпускается только для Windows. Скрипты ставят официальный лаунчер без изменений, запускают его через Steam Proton и обходят ошибки, из-за которых мод на Linux не работает: старый Visual C++, ошибку 126, скрытую CUDA на NVIDIA.

Файлов мода и игры здесь нет: мод скачивается с официального GitHub и сверяется по SHA-256.
Проект не связан с CyberMP и CD PROJEKT RED.

### Что нужно

- Cyberpunk 2077 в Steam (GOG и Epic не поддерживаются)
- обычный Steam, не Flatpak и не Snap
- Proton Experimental и один запуск игры из Steam
- `curl`, `python3`, `7z`, `flock`, `pgrep` и 4 ГБ места

### Установка

1. Запусти Steam, закрой Cyberpunk.
2. Скачай и установи:

       curl -fLO https://github.com/silenceofnothingnes-prog/cybermp-linux/releases/latest/download/cybermp-linux.tar.gz && tar xzf cybermp-linux.tar.gz && bash cybermp-linux/install.sh

3. Нажми Enter. Установщик сам скачает CyberMP (813 МБ) с официального GitHub, укажет лаунчеру путь к игре и запустит его. Отдельно ничего скачивать не нужно.
4. Выбери сервер и подключись. Первая загрузка может быть долгой. В следующий раз запускай CyberMP из меню приложений.

Если официальный `cybermp-launcher-…-x64.nsis.7z` последней версии лежит рядом с `install.sh`, он берётся вместо скачивания.

Обновить мод: снова `bash install.sh`. Удалить: `bash uninstall.sh`.

### Если не работает

| Что видно | Что делать |
|---|---|
| «Уже запущен» или лаунчер не открывается | `~/.local/bin/cybermp --stop` (закроет и обычный Cyberpunk) |
| Установщик пишет, что Proton завис | Запусти и закрой Cyberpunk в Steam, повтори установку |
| После `--stop` всё равно висит | Перезагрузка: процессы могли застрять в драйвере видеокарты |
| `failed to connect` | Попробуй ещё раз и другой сервер |
| `CyberMP.dll ... error code: 126` в `resources/mp/logs` | Закрой всё и запусти CyberMP снова: ссылки на DLL создаются при запуске |
| Игра молча закрывается | `PROTON_LOG=1 ~/.local/bin/cybermp`, лог: `~/steam-1091500.log` |
| Выбрана не та видеокарта | `CYBERMP_GPU=any ~/.local/bin/cybermp` |

В логах бывают имя пользователя и пути. Проверь их, прежде чем выкладывать.

Античит: скрипты его не меняют и не обходят. Серверы, которые требуют EAC, могут не пустить с Linux.

### Что проверено

Установка и запуск лаунчера проверены на одной машине, вход на сервер из этого пакета подтвердил автор. Машина: Garuda Linux, RTX 3050 Laptop (драйвер 620.73), Proton Experimental 11.0, CyberMP 1.0.4. Другие дистрибутивы, видеокарты AMD/Intel, другие версии Proton и Steam Deck не проверялись.

## English

An adaptation of the official CyberMP launcher (multiplayer for Cyberpunk 2077) for running on Linux.

**This is not a native port or a different launcher.** CyberMP is released for Windows only. These scripts install the official launcher unmodified, run it through Steam Proton and work around the errors that keep the mod from working on Linux: the old Visual C++ runtime, error 126, and hidden CUDA on NVIDIA.

No mod or game files are included: the mod is downloaded from its official GitHub and checked by SHA-256.
Not affiliated with CyberMP or CD PROJEKT RED.

### Requirements

- Cyberpunk 2077 on Steam (GOG and Epic are not supported)
- native Steam, not Flatpak or Snap
- Proton Experimental, and the game started from Steam once
- `curl`, `python3`, `7z`, `flock`, `pgrep` and 4 GB of space

### Install

1. Start Steam, close Cyberpunk.
2. Download and install:

       curl -fLO https://github.com/silenceofnothingnes-prog/cybermp-linux/releases/latest/download/cybermp-linux.tar.gz && tar xzf cybermp-linux.tar.gz && bash cybermp-linux/install.sh

3. Press Enter. The installer downloads CyberMP (813 MB) from its official GitHub, sets the game path and starts the launcher. Nothing else to download.
4. Pick a server and connect. The first load can take a while. Next time start CyberMP from the app menu.

If the official `cybermp-launcher-…-x64.nsis.7z` of the latest version is next to `install.sh`, it is used instead of downloading.

Update: run `bash install.sh` again. Remove: `bash uninstall.sh`.

### Troubleshooting

| Symptom | Fix |
|---|---|
| "Already running", or the launcher does not open | `~/.local/bin/cybermp --stop` (also closes regular Cyberpunk) |
| Installer says Proton did not respond | Start and close Cyberpunk in Steam, run the installer again |
| Still stuck after `--stop` | Reboot: processes may be stuck in the GPU driver |
| `failed to connect` | Try again, then another server |
| `CyberMP.dll ... error code: 126` in `resources/mp/logs` | Close everything and start CyberMP again: the DLL links are made at start |
| Game closes silently | `PROTON_LOG=1 ~/.local/bin/cybermp`, log: `~/steam-1091500.log` |
| Wrong GPU | `CYBERMP_GPU=any ~/.local/bin/cybermp` |

Logs can contain your user name and paths. Check them before posting.

Anti-cheat: these scripts do not change or bypass it. Servers that require EAC may refuse Linux players.

### Tested

Installing and starting the launcher were tested on one machine, and the author reports joining a server with this package. Machine: Garuda Linux, RTX 3050 Laptop (driver 620.73), Proton Experimental 11.0, CyberMP 1.0.4. Other distributions, AMD/Intel GPUs, other Proton versions and Steam Deck are untested.

## License

[MIT](LICENSE), for these scripts only. CyberMP, Cyberpunk 2077 and Microsoft Visual C++ have their own licenses.

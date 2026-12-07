# Far XIII

Конфигуратор существующей установки **Far Manager 3**: добавляет цветовую схему XIII, профиль Windows Terminal, рекомендуемые настройки терминала и набор x64-плагинов.

Far Manager сам не устанавливается — инсталлятор только настраивает уже существующую installed или portable копию.

## Возможности

- автоматический поиск `Far.exe` или ручной выбор папки;
- поддержка installed и portable-копий Far Manager 3;
- создание backup конфигурации Far перед импортом цветов;
- импорт `[XIII]_colors.farconfig`;
- добавление профиля Far Manager в Windows Terminal через JSON Fragment;
- установка Far-профиля как `defaultProfile` в Windows Terminal;
- настройка запуска, копирования, предупреждений и keybindings Windows Terminal;
- копирование bundled x64-плагинов в `Far\Plugins`.

SF Mono не распространяется инсталлятором. В профиле Windows Terminal используется fallback-список `SF Mono, Cascadia Mono`: если SF Mono уже установлен, будет использоваться он, иначе — Cascadia Mono из Windows Terminal.

## Требования

- Windows 10 или новее;
- Far Manager 3;
- x64 Far Manager для bundled plugins;
- Windows Terminal, если нужен профиль/настройки терминала;
- Inno Setup 7 — только для сборки инсталлятора из исходников.

## Установка

1. Закройте все окна Far Manager.
2. Запустите `Far_XIII-setup.exe`.
3. Выберите нужные компоненты:
   - Windows Terminal profile;
   - Windows Terminal settings;
   - XIII color scheme;
   - bundled plugins.
4. Проверьте или укажите папку, содержащую `Far.exe`.

Если Far установлен в `Program Files`, копирование плагинов может потребовать повышенных прав. Portable-копия в пользовательской папке обычно не требует elevation.

### Silent install

```cmd
Far_XIII-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /FARDIR="C:\Path\To\Far" /COMPONENTS="wt,wtsettings,colors,plugins"
```

Дополнительно можно указать:

```cmd
/DIR="C:\Path\To\FarXIII" /LOG="C:\Path\setup.log"
```

`/ALLOWRUNNINGFAR` отключает проверку запущенного Far и предназначен только для controlled tests: запущенный Far может перезаписать импортированные настройки или держать plugin DLL заблокированными.

## Что изменяется в Windows Terminal

Профиль создаётся как JSON Fragment:

```text
%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\FarXIII\far_profile.json
```

Fragments не умеют изменять глобальные настройки, поэтому компонент `wtsettings` дополнительно редактирует существующие `settings.json` stable/preview/canary/unpackaged копий Windows Terminal:

- `defaultProfile` — Far Manager;
- `launchMode` — `maximized`;
- `copyOnSelect` — `true`;
- `warning.confirmCloseAllTabs` — `false`;
- `warning.multiLinePaste` — `never`;
- keybindings для copy/paste/duplicate pane/fullscreen.

Перед записью рядом с каждым `settings.json` создаётся backup:

```text
settings.json.bak-yyyyMMdd-HHmmss
```

PowerShell 5.1 не сохраняет JSONC-комментарии при перезаписи JSON, поэтому backup является исходной копией файла.

Если SF Mono найден в системе, в `profiles.defaults` также записываются:

- `background: #162130`;
- `colorScheme: Dimidium`;
- `font.face: SF Mono`;
- `font.size: 11`.

## Плагины

Bundled plugins копируются рекурсивно в:

```text
<выбранная папка Far>\Plugins
```

Сейчас включены только x64 builds:

| Плагин | Лицензия | Исходный код |
|---|---|---|
| AdvCmpEx | BSD 3-Clause | https://github.com/FarPlugins/AdvCmpEx |
| VisRen | BSD 3-Clause | https://github.com/FarPlugins/VisRen |
| FileCopyEx3 | GPL-3.0-or-later | https://github.com/michaellukashov/filecopyex3 |
| TorrentInfo | GPL-3.0-or-later | https://svn.code.sf.net/p/farplugs/code/TorrentInfo/ |

Плагины остаются объектами своих собственных лицензий. Ссылки на corresponding source для GPL-компонентов приведены в таблице выше. Копия этих notices и полный текст GPL-3.0 также находятся в `assets/far/plugins` и копируются вместе с плагинами при установке.

## Uninstall

Uninstall удаляет:

- файлы самого инсталлятора;
- установленные bundled plugin files;
- Windows Terminal fragment `FarXIII`.

Uninstall намеренно не удаляет и не откатывает:

- импортированную цветовую схему Far;
- backup файлы;
- глобальные изменения `settings.json` Windows Terminal.

## Сборка

```powershell
git clone https://github.com/xthree-mods/Far_XIII.git
cd Far_XIII
powershell -NoProfile -ExecutionPolicy Bypass -File installer/build.ps1 -Version 0.1.0
```

Результат:

```text
installer/out/Far_XIII-setup.exe
```

Папка `installer/out` не хранится в git.

## Структура

```text
assets/
  far/
    [XIII]_colors.farconfig
    plugins/          # bundled x64 third-party plugins
  wt/
    Install-WTFragment.ps1
    Update-WTSettings.ps1
installer/
  Far_XIII.iss
  build.ps1
```

## Лицензия

Оригинальные installer scripts, PowerShell helpers и конфигурация XIII распространяются под **GPL-3.0-or-later**. Полный текст лицензии: [LICENSE](LICENSE).

Third-party plugins в `assets/far/plugins` распространяются под их собственными лицензиями, указанными выше и/или в сопроводительных файлах плагинов. Far Manager и Windows Terminal также являются отдельными продуктами с собственными лицензиями.

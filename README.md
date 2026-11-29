<img src="Resources/AppIcon.png" alt="rAction icon" width="80" />

# rAction

**English** · [Русский](#русский)

Native macOS Finder Sync Extension that brings Windows-style right-click file creation and quick folder actions directly into Finder (including empty space inside folders).

### Features
- **Create files in one click**: `TXT`, `Markdown`, `JSON`, `Word (.docx, A4)`, `PowerPoint (.pptx)`, `Excel (.xlsx)` + custom templates folder.
- **Inline rename**: creates the file and immediately activates filename editing in Finder (no modal popups).
- **Quick actions**: `Copy Path` and `Open Location in Terminal`.
- **Customizable**: enable/disable any format or action, switch menu language (`EN` / `RU`), configure name templates (`{date}`, `{time}`, `{datetime}`), optional menu bar icon & launch at login.

### Download & Install (Apple Silicon)
1. Download `rAction-v1.0.0-arm64.zip` from [Releases](https://github.com/DamianDream/rAction/releases/latest).
2. Unzip and move `rAction.app` to `/Applications`.
3. Remove the Gatekeeper quarantine attribute (ad-hoc signed build):
   ```bash
   xattr -cr /Applications/rAction.app
   ```
4. Open **rAction.app**, click **Open Finder Extension Settings…**, and enable **rAction**.

### Build from Source
```bash
make install
```

---

## Русский

Нативное расширение для macOS Finder (Finder Sync Extension), которое добавляет в контекстное меню правой кнопки мыши (включая пустое место в папке) создание файлов и быстрые действия с директорией.

### Возможности
- **Создание файлов в один клик**: `TXT`, `Markdown`, `JSON`, `Word (.docx, A4)`, `PowerPoint (.pptx)`, `Excel (.xlsx)` + папка для своих шаблонов.
- **Мгновенное переименование**: файл создаётся без диалоговых окон и сразу открывается поле ввода имени в Finder.
- **Дополнительные действия**: `Copy Path` (копировать путь) и `Open Location in Terminal` (открыть папку в Терминале).
- **Гибкие настройки**: включение/отключение отдельных форматов, язык меню (`EN` / `RU`), шаблоны имён (`{date}`, `{time}`, `{datetime}`), иконка в менюбаре и автозапуск.

### Установка (Apple Silicon)
1. Скачайте `rAction-v1.0.0-arm64.zip` из [Releases](https://github.com/DamianDream/rAction/releases/latest).
2. Распакуйте и перенесите `rAction.app` в `/Applications`.
3. Снимите карантин Gatekeeper (локальная ad-hoc подпись):
   ```bash
   xattr -cr /Applications/rAction.app
   ```
4. Запустите **rAction.app**, нажмите **Open Finder Extension Settings…** и включите **rAction**.

### Сборка из исходников
```bash
make install
```

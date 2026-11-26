<p align="center">
  <img src="assets/icon.png" width="112" alt="Логотип PasteImage: планшет буфера обмена с картинкой">
</p>

<h1 align="center">PasteImage</h1>

<p align="center">
  ⌘V в Finder вставляет картинку из буфера обмена файлом.<br>
  Скриншот, картинка из браузера или из Telegram — сразу PNG в открытой папке.
</p>

<p align="center">
  <a href="https://github.com/imbabyboy/PasteImageFromBuffer/releases/latest/download/PasteImage.dmg"><img src="https://img.shields.io/badge/%D0%A1%D0%BA%D0%B0%D1%87%D0%B0%D1%82%D1%8C%20%D0%B4%D0%BB%D1%8F%20macOS-5B5BF0?style=for-the-badge&logo=apple&logoColor=white" alt="Скачать для macOS"></a>
</p>

<p align="center">
  <a href="#установка">Установка</a> ·
  <a href="#как-пользоваться">Как пользоваться</a> ·
  <a href="#разрешения">Разрешения</a> ·
  <a href="#сборка-из-исходников">Сборка</a> ·
  <a href="CHANGELOG.md">Изменения</a> ·
  <a href="https://github.com/imbabyboy/PasteImageFromBuffer/issues">Сообщить о проблеме</a>
</p>

<p align="center">
  <a href="https://github.com/imbabyboy/PasteImageFromBuffer/releases"><img src="https://img.shields.io/github/v/release/imbabyboy/PasteImageFromBuffer?label=release&color=5B5BF0" alt="Последний релиз"></a>
  <a href="https://github.com/imbabyboy/PasteImageFromBuffer/actions/workflows/ci.yml"><img src="https://github.com/imbabyboy/PasteImageFromBuffer/actions/workflows/ci.yml/badge.svg?branch=main" alt="Статус CI"></a>
  <a href="#что-нужно"><img src="https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white" alt="macOS 13 и новее"></a>
  <a href="#что-нужно"><img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-555555" alt="Apple Silicon и Intel"></a>
  <a href="Sources/PasteImage.swift"><img src="https://img.shields.io/badge/Swift-AppKit%20%2B%20SwiftUI-F05138?logo=swift&logoColor=white" alt="Swift"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="Лицензия MIT"></a>
</p>

<p align="center">
  <img src="assets/screenshot.png" width="380" alt="Окно PasteImage: статус, подсказка про ⌘V, галочки «Показывать в трее» и «Автозапуск»">
</p>

В macOS нельзя просто взять и вставить картинку из буфера в Finder: ⌘V ничего не делает, и приходится гонять её через Telegram, Превью или «Новый из буфера». PasteImage это исправляет. Маленькое приложение (меньше 1 МБ) живёт в строке меню и делает так, чтобы ⌘V в Finder сохранял картинку файлом.

## Что умеет

- **⌘V в Finder.** Картинка из буфера сохраняется в открытую папку как `Картинка 2026-11-26 в 14.03.05.png` и сразу выделяется — можно нажать Enter и переименовать. Если окна Finder нет — на рабочий стол.
- **Не мешает обычной вставке.** Скопированные файлы Finder вставляет сам, а при переименовании файла или в поиске ⌘V вставляет текст как обычно. В других программах ⌘V не трогается.
- **Форматы как есть.** PNG, JPEG, GIF и HEIC сохраняются без перекодирования, всё остальное (TIFF, картинки из браузеров) — в PNG.
- **Значок в трее.** Статус, «Остановить сервис», настройки и выход. Значок можно спрятать.
- **Автозапуск** при входе в систему — галочкой в окне.
- **Любая раскладка.** ⌘V ловится по физической клавише, в русской раскладке тоже работает.

## Установка

1. Скачайте [PasteImage.dmg](https://github.com/imbabyboy/PasteImageFromBuffer/releases/latest/download/PasteImage.dmg) и перетащите PasteImage в «Программы». Есть и [PasteImage.zip](https://github.com/imbabyboy/PasteImageFromBuffer/releases/latest/download/PasteImage.zip), старые версии — на [странице релизов](https://github.com/imbabyboy/PasteImageFromBuffer/releases).
2. Приложение не подписано сертификатом разработчика Apple, поэтому при первом запуске macOS его заблокирует. Выполните в Терминале:
   ```sh
   xattr -cr /Applications/PasteImage.app
   ```
   или откройте «Системные настройки» → «Конфиденциальность и безопасность» и внизу нажмите «Всё равно открыть».
3. Запустите PasteImage и включите его в «Универсальном доступе» — кнопка «Открыть настройки» в окне ведёт прямо туда. Статус сменится на зелёный «Работает».
4. При первой вставке macOS спросит, можно ли управлять Finder, — «Разрешить».

> [!NOTE]
> После обновления на новую версию macOS может снова попросить доступ в «Универсальном доступе»: у неподписанного приложения каждая сборка для системы — новая программа. Если галочка стоит, а статус «Нужен доступ», удалите PasteImage из списка кнопкой «−» и включите заново.

## Как пользоваться

Скопируйте картинку (⌃⇧⌘4 — скриншот области в буфер, «Скопировать изображение» в браузере или Telegram), откройте папку в Finder и нажмите **⌘V**.

| В буфере | ⌘V в Finder |
| --- | --- |
| Картинка | файл в открытой папке, выделен |
| Файлы, скопированные в Finder | обычная вставка Finder |
| Картинка, а вы переименовываете файл или ищете | обычная вставка текста |
| Ничего подходящего | обычное поведение Finder |

**Окно настроек** — запустите PasteImage ещё раз из «Программ» или Spotlight, либо значок в трее → «Настройки…».

| Настройка | Что делает |
| --- | --- |
| Показывать в трее | значок в строке меню; без него приложение работает невидимо |
| Автозапуск при входе в систему | `~/Library/LaunchAgents/io.github.imbabyboy.pasteimage.plist` |
| Остановить сервис | перестаёт перехватывать ⌘V, приложение остаётся запущенным |
| Выйти | закрывает приложение |

## Разрешения

| Разрешение | Зачем |
| --- | --- |
| Универсальный доступ | увидеть нажатие ⌘V раньше Finder и понять, не редактируете ли вы имя файла |
| Управление Finder (Apple Events) | узнать, какая папка открыта, и выделить сохранённый файл |

Приложение ничего не отправляет в сеть, не читает буфер обмена без нажатия ⌘V в Finder и не хранит ничего, кроме двух настроек.

## Что нужно

- macOS 13 Ventura или новее
- Apple Silicon или Intel — сборка универсальная

## Сборка из исходников

Нужны Command Line Tools (`xcode-select --install`), Xcode не обязателен.

```sh
tools/build.sh             # → dist/PasteImage.dmg, dist/PasteImage.zip
tools/build.sh --install   # собрать, поставить в /Applications и перезапустить
```

Весь код — один файл [`Sources/PasteImage.swift`](Sources/PasteImage.swift), иконка рисуется кодом в [`tools/makeicon.swift`](tools/makeicon.swift). Версия — в файле [`VERSION`](VERSION).

### Релизы

Мерж в `main`, который меняет код, иконку или сборку, собирает приложение на GitHub Actions и выкладывает `PasteImage.dmg` и `PasteImage.zip` в релиз `v<VERSION>`. Новая версия в `VERSION` — новый релиз, та же — файлы в релизе заменяются. Заметки к релизу берутся из [CHANGELOG.md](CHANGELOG.md). Ссылки `releases/latest/download/PasteImage.dmg` всегда ведут на последнюю сборку.

Устройство и договорённости — в [CONTRIBUTING.md](CONTRIBUTING.md).

## Ограничения

- Работает только в Finder: в диалогах «Сохранить/Открыть» других программ ⌘V не перехватывается.
- Приложение не подписано и не нотаризовано — отсюда `xattr` при установке и повторный доступ после обновлений.
- Если нажать ⌘V, когда на рабочем столе выделен файл, а окна Finder нет, картинка сохранится на рабочий стол.

## Лицензия

[MIT](LICENSE).

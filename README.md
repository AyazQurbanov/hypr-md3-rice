# Hyprland Material Design 3 — Multi-Theme Desktop Rice (EndeavourOS)

![All 5 Material Design 3 Themes](./assets/preview-all-themes.svg)

Готовый к развертыванию комплект конфигураций (**dotfiles**) для **EndeavourOS (Arch Linux) + Hyprland** в стиле **Material Design 3 (Dark Mode)** с мгновенным сквозным переключением 5 цветовых тем, набором виджетов рабочего стола на базе **AGS v2 / Astal** и идемпотентным установщиком [`install.sh`](./install.sh).

> **Интерактивное офлайн-превью:** откройте [`preview.html`](./preview.html) в любом браузере, чтобы вживую покликать темы, воркспейсы, Dashboard, Quick Settings, Fuzzel и Hyprlock без зависимостей.

### Превью всех 5 тем

| Graphite *(default)* | Amethyst |
| :---: | :---: |
| ![Graphite](./assets/preview-graphite.svg) | ![Amethyst](./assets/preview-amethyst.svg) |
| **Slate** | **Sage** |
| ![Slate](./assets/preview-slate.svg) | ![Sage](./assets/preview-sage.svg) |

<details>
<summary><b>Mocha (теплый темно-кофейный и песочный янтарь)</b></summary>

![Mocha](./assets/preview-mocha.svg)

</details>

---

## Содержание
- [Архитектура проекта](#архитектура-проекта)
- [5 тем Material Design 3 (WCAG AA)](#5-тем-material-design-3-wcag-aa)
- [Как работает движок переключения тем](#как-работает-движок-переключения-тем)
- [Виджеты и интерфейс (AGS / Astal)](#виджеты-и-интерфейс-ags--astal)
- [Пошаговая установка на EndeavourOS](#пошаговая-установка-на-endeavouros)
- [Таблица горячих клавиш](#таблица-горячих-клавиш)
- [Кастомизация (мониторы, погода, NVIDIA)](#кастомизация-мониторы-погода-nvidia)

---

## Архитектура проекта

```text
hypr-md3-rice/
├── install.sh                       # Идемпотентный установщик (бэкап, пакеты, NVIDIA, симлинки)
├── design-system/                   # Спецификация дизайн-системы (ui-ux-pro-max + WCAG аудит)
├── themes/                          # Единый источник правды (tokens.json) для 5 палитр
│   ├── graphite/tokens.json         # (по умолчанию)
│   ├── amethyst/tokens.json
│   ├── slate/tokens.json
│   ├── sage/tokens.json
│   └── mocha/tokens.json
├── wallpapers/                      # 5 минималистичных темных обоев MD3 (SVG + 1920x1080 PNG)
├── scripts/
│   ├── theme-switch.sh              # Генератор и live-переключатель всех active-theme.*
│   ├── theme-menu.sh                # Быстрый выбор палитры через Fuzzel (Super + T)
│   ├── wallpaper-picker.sh          # Выбор обоев из ~/Pictures/Wallpapers и MD3 (Super + Shift + W)
│   ├── foot-fastfetch.sh            # Floating Foot (100x25) со случайным логотипом Fastfetch
│   ├── sys-monitor.sh               # Телеметрия CPU / RAM / GPU (NVIDIA, AMD, Intel) / Disk
│   ├── weather.sh                   # Погода Open-Meteo (+ fallback wttr.in), без API-ключей
│   ├── clipboard.sh                 # Обертка над cliphist + wl-copy
│   ├── night-light.sh               # Управление hyprsunset (4200K)
│   └── screenshot.sh                # Snipping Tool стек: wayfreeze + slurp + grim + satty + gradia
└── config/
    ├── hypr/                        # Модульный Hyprland, hyprlock, hypridle
    │   ├── hyprland.conf
    │   ├── hyprlock.conf
    │   ├── hypridle.conf
    │   ├── active-theme.conf
    │   └── conf.d/                  # monitors, hardware, appearance, animations, windowrules, keybinds, autostart
    ├── ags/                         # Графический стек AGS v2 / Astal (GTK3 + TypeScript/TSX + SCSS)
    ├── fuzzel/                      # Лаунчер в стиле MD3 Search Bar
    ├── gtk-3.0/ & gtk-4.0/          # adw-gtk3-dark + динамические @define-color
    ├── qt5ct/ & qt6ct/              # 21-ролевая цветовая схема Fusion QPalette
    ├── kitty/ & foot/               # Конфиги терминалов + live-перезагрузка цветов
    └── starship/                    # Промпт Starship с палитрой [palettes.md3]
```

---

## 5 тем Material Design 3 (WCAG AA)

Все 5 тем спроектированы в темном режиме без «кислотных» оттенков и прошли математический аудит контрастности **WCAG 2.1 AA** (0 нарушений по всем 18 парам «текст / фон» и «контур / поверхность»; основной текст — 14.6:1–15.7:1, вторичный — ≥ 6.19:1):

| Тема | Характер | `surface` | `surface-container` | `primary` | `primary-container` | `on-surface` | Обои |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`graphite`** *(default)* | Строгий монохромный графит и платина | `#111111` | `#1A1A1A` | `#E2E2E2` | `#363636` | `#EAEAEA` | `graphite.png` |
| **`amethyst`** | Приглушенная сливово-угольная база и лаванда | `#131118` | `#211D2A` | `#D0BCFF` | `#483775` | `#E7E1EE` | `amethyst.png` |
| **`slate`** | Холодная сталь и мягкий ледяной синий | `#101418` | `#1C222A` | `#A8C7FA` | `#244473` | `#E1E5EC` | `slate.png` |
| **`sage`** | Спокойный хвойно-темный и мягкий шалфей | `#101512` | `#1C241F` | `#A6D3B8` | `#264D38` | `#E0E6E2` | `sage.png` |
| **`mocha`** | Теплый темно-кофейный и кремовый песок | `#161311` | `#26211E` | `#E6C2A3` | `#5B3F26` | `#ECE4DE` | `mocha.png` |

**Единая геометрия MD3:**
- Пилюли `999px` для воркспейсов, тумблеров, слайдеров и чипов.
- Карточки `16px–24px` с тонким структурным контуром `1px solid $outline-variant`.
- Шрифты: **Inter** (UI), **JetBrainsMono Nerd Font** (терминалы и телеметрия), **Material Symbols Rounded** (иконки).
- Кривые анимаций Hyprland и CSS: `emphasized (0.2, 0.0, 0.0, 1.0)`, `emphasizedDecel (0.05, 0.7, 0.1, 1.0)`, `emphasizedAccel (0.3, 0.0, 0.8, 0.15)`.

---

## Как работает движок переключения тем

Скрипт `./scripts/theme-switch.sh <theme_name>` читает `themes/<theme_name>/tokens.json` через `jq` и атомарно обновляет все целевые файлы системы:

1. `~/.config/ags/style/active-theme.scss` → перекомпилирует `main.scss` через `sass` и отправляет `ags request "reload-css"` (мгновенный hot-reload без перезапуска бара и виджетов).
2. `~/.config/hypr/active-theme.conf` → перезагружает Hyprland (`hyprctl reload`), обновляя рамки, тени и экран блокировки `hyprlock`.
3. `~/.config/gtk-3.0/active-theme.css` и `~/.config/gtk-4.0/active-theme.css` → переопределяет `@define-color` поверх `adw-gtk3-dark`.
4. `~/.config/fuzzel/active-theme.ini` → обновляет палитру лаунчера.
5. `~/.config/qt5ct/colors/active-theme.ini` и `~/.config/qt6ct/colors/active-theme.ini` → обновляет 21-ролевую схему Qt5/Qt6.
6. `~/.config/kitty/active-theme.conf` (с live-перезагрузкой по `SIGUSR1`), `~/.config/foot/active-theme.ini` и `~/.config/starship/starship.toml`.
7. Плавно меняет обои через `swww img` с MD3-кривой `grow`.

**Три способа сменить тему:**
- В **Центре управления** (`Super + N`) — 5 цветных свотчей в один клик.
- Через **быстрое меню тем** (`Super + T`) — выбор в Fuzzel.
- Из терминала: `~/.local/share/hypr-md3-rice/scripts/theme-switch.sh amethyst`.

---

## Виджеты и интерфейс (AGS / Astal)

1. **Статус-бар (`Bar.tsx`):**
   - Pill-индикаторы воркспейсов с морфинг-анимацией ширины активного рабочего стола.
   - Заголовок активного окна, компактный MPRIS мини-плеер, системный трей, кликабельный индикатор раскладки (`EN` / `RU`), часы-кнопка Дашборда и кнопка Центра управления.
2. **Desktop Dashboard (`Dashboard.tsx` — `Super + G` / `Super + Tab`):**
   - Поддерживает режим **оверлея** и кнопку **Pin** (закрепление виджета на нижнем слое рабочего стола).
   - **Системный монитор:** круговые индикаторы CPU, RAM, GPU (`nvidia-smi` / `amdgpu` / `i915`), температуры и линейный бар корневого диска.
   - **Медиаплеер (MPRIS):** скругленная обложка, название/исполнитель, MD3 Filled/Tonal кнопки и интерактивный ползунок перемотки.
   - **Часы, календарь и погода:** крупная типографика времени, интерактивная сетка календаря на месяц и виджет погоды (Open-Meteo + `wttr.in` без API-ключей).
   - **Буфер обмена (`cliphist`) и Быстрые заметки:** переключение вкладок, копирование и удаление элементов в один клик.
3. **Центр управления (`QuickSettings.tsx` — `Super + N`), Уведомления (`Notifications.tsx`) и `OSD.tsx`:**
   - **Theme Picker** из 5 кружков-свотчей.
   - MD3-тумблеры Wi-Fi, Bluetooth, «Не беспокоить», Ночной свет (`hyprsunset`), Профиль питания (`power-profiles-daemon`).
   - Слайдеры громкости (с раскрывающимся выбором аудиоустройств PipeWire) и яркости, центр уведомлений и всплывающий OSD.

---

## Пошаговая установка на EndeavourOS

### 1. Подготовка после чистой установки EndeavourOS
Обновите систему и убедитесь, что установлен `git` (в EndeavourOS `yay` уже предустановлен):

```bash
sudo pacman -Syu --needed git base-devel
```

### 2. Клонирование и запуск установщика
Клонируйте репозиторий и запустите идемпотентный установщик:

```bash
git clone https://github.com/AyazQurbanov/hypr-md3-rice.git
cd hypr-md3-rice
chmod +x install.sh
./install.sh
```

Дополнительные флаги `install.sh`:
- `./install.sh --theme amethyst` — установить и сразу активировать выбранную тему.
- `./install.sh --copy` — скопировать конфиги в `~/.config/` вместо симлинков.
- `./install.sh --skip-packages` — пропустить шаг установки пакетов через `pacman`/`yay`.

Что скрипт сделает автоматически:
1. Создаст бэкап существующих конфигов в `~/.config.bak.YYYYMMDD_HHMMSS`.
2. Установит Hyprland, AGS/Astal, `swww`, `fuzzel`, `hyprlock`, `hypridle`, `hyprsunset`, `foot`, `fastfetch`, `nautilus` (GTK4/Libadwaita MD3), `starship`, `cliphist`, `wayfreeze` + `grim` + `slurp` + `satty` + `gradia`, `helium-browser`, `ayugram-desktop`, `adw-gtk-theme`, `qt5ct`/`qt6ct` и шрифты (`Inter`, `JetBrainsMono Nerd Font`, `Material Symbols Rounded`).
3. Проверит видеокарту через `lspci`: при наличии **NVIDIA** автоматически активирует блок переменных (`LIBVA_DRIVER_NAME=nvidia`, `GBM_BACKEND=nvidia-drm`, `NVD_BACKEND=direct`, `no_hardware_cursors = true`) в `~/.config/hypr/conf.d/hardware.conf`.
4. Развернет конфиги в `~/.config/`, настроит темный режим GTK и применит тему по умолчанию (`graphite`).

### 3. Вход в сессию Hyprland
Перезагрузите компьютер или выйдите из сессии, выберите **Hyprland** на экране входа (SDDM / GDM / Ly) и войдите.

---

## Таблица горячих клавиш

Раскладка хоткеев адаптирована из [`AyazQurbanov/mangowm-violet-rice`](https://github.com/AyazQurbanov/mangowm-violet-rice) и полностью переведена на нативный **Wayland + Material Design 3** стек (`foot`, `fuzzel`, `nautilus` GTK4, `wayfreeze` + `satty` + `gradia`):

| Комбинация | Действие |
| :--- | :--- |
| `Super + Enter` | Floating **Foot** (`100×25`) со случайным логотипом Fastfetch |
| `Super + Shift + Enter` | Обычный тайловый терминал **Foot** |
| `Super + Q` | Закрыть активное окно |
| `Super + Space` / `Super + D` | Лаунчер приложений (**Fuzzel** MD3 Search Bar) |
| `Super + E` | **Nautilus** (GNOME Files — GTK4/Libadwaita, автоматически красится в активную тему MD3) |
| `Super + B` | Helium Browser |
| `Super + A` | AyuGram Desktop |
| `Super + F` / `Super + Shift + F` | Полноэкранный режим / Максимизация с баром |
| `Super + Shift + T` | Переключить тайлинг / floating |
| `Super + V` | История буфера обмена (`cliphist` + Fuzzel) |
| `Super + Shift + W` | Выбор обоев (`~/Pictures/Wallpapers` + MD3 обои через `swww`) |
| `Super + Shift + S` | **Snipping Tool (как в Win 11):** мгновенная заморозка экрана (`wayfreeze`) → область → редактор **Satty** (аннотации, автокопирование и сохранение) |
| `Print` | Быстрый снип: заморозка экрана (`wayfreeze`) → область → сразу в буфер обмена |
| `Super + Print` | **Gradia** (GTK4/MD3-студия скриншотов: область/окно/экран + оформление и аннотации) |
| `Shift + Print` | Скриншот всего экрана → буфер + `~/Pictures/Screenshots/` |
| `Super + G` / `Super + Tab` | Открыть / скрыть **Desktop Dashboard** (виджеты рабочего стола) |
| `Super + N` | Открыть / скрыть **Центр управления** (Quick Settings + Theme Picker) |
| `Super + T` | Быстрое меню переключения 5 тем (`theme-menu.sh`) |
| `Super + Shift + N` | Переключить Ночной свет (`hyprsunset` 4200K) |
| `Super + L` | Заблокировать экран (`hyprlock`) |
| `Super + J` / `Super + K` | Переключение фокуса по стеку окон (вперед / назад) |
| `Super + Стрелки` | Переместить фокус по направлению |
| `Super + Shift + Стрелки` | Переместить активное окно |
| `Super + Ctrl + Стрелки` | Изменить размер активного окна |
| `Super + 1..9` / `Super + Shift + 1..9` | Переключение воркспейсов / перенос окна на воркспейс |
| `Super + S` / `Super + Shift + Z` | Открыть / отправить окно в Scratchpad |
| `Super + ЛКМ / ПКМ` | Перемещение / изменение размера окна мышью |
| `Alt + Shift` | Переключение раскладки клавиатуры (`EN` / `RU`) |
| `Super + Shift + R` | Перезагрузить Hyprland и CSS AGS без выхода из сессии |
| `Super + Shift + M` | Выйти из сессии Hyprland |
| `XF86Audio*` / `XF86MonBrightness*` | Громкость, медиа и яркость с всплывающим MD3 OSD |

---

## Кастомизация (мониторы, погода, NVIDIA)

- **Мониторы:** отредактируйте `~/.config/hypr/conf.d/monitors.conf` (посмотреть имена выходов можно командой `hyprctl monitors all`).
- **Погода (фиксированный город):** по умолчанию координаты определяются автоматически без API-ключей. Чтобы закрепить город вручную, создайте `~/.config/hypr-md3/weather.conf`:
  ```bash
  LAT="55.7558"
  LON="37.6173"
  CITY="Moscow"
  ```
- **NVIDIA DRM KMS:** убедитесь, что в параметрах ядра EndeavourOS (systemd-boot или GRUB) включен `nvidia_drm.modeset=1` и `nvidia_drm.fbdev=1`.
- **Собственная тема:** скопируйте любую папку из `themes/` (например `themes/graphite/`), измените цвета в `tokens.json`, добавьте обои в `wallpapers/` и добавьте имя темы в массив `VALID_THEMES` внутри `scripts/theme-switch.sh`.

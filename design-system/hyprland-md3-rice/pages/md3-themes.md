# Material Design 3 — Multi-Theme Dark System Specification

> **Override for:** `design-system/hyprland-md3-rice/MASTER.md`
> **Generated with:** `ui-ux-pro-max` design intelligence + mathematical WCAG 2.1 AA contrast audit.
> **Target Stack:** EndeavourOS (Arch Linux) + Hyprland + AGS/Astal (GTK3) + Fuzzel + Hyprlock + GTK3/4 + Qt5/6 + Kitty/Foot + Starship.

## 1. Typography & Iconography
- **UI Sans:** `Inter` (weights 400, 500, 600, 700) — clean neutral geometry for bars, cards, labels, and notifications.
- **Monospace / Telemetry:** `JetBrainsMono Nerd Font` — terminal emulators (`kitty`, `foot`), prompt (`starship`), tabular numbers (`font-variant-numeric: tabular-nums`) in system monitors and clock counters.
- **Icons:** `Material Symbols Rounded` (variable font, optical size 20/24, rounded glyphs) — zero emoji as structural icons.

## 2. Material Design 3 Shape & Surface Geometry
| Token | Value | Usage |
|-------|-------|-------|
| `--radius-pill` | `999px` | Workspace pills, Quick Settings toggles, audio/brightness sliders, badges, chips |
| `--radius-card` | `20px` | Desktop Dashboard cards (System Monitor, Media, Weather, Clipboard), Quick Settings drawer |
| `--radius-card-lg` | `24px` | Top-level popovers, OSD containers, Hyprlock card |
| `--radius-card-sm` | `16px` | Compact nested cards, notification popups, album art containers |
| `--radius-bar` | `16px` | Floating status bar pill / container |
| `--border-hairline` | `1px solid $outline-variant` | Structural edge definition on dark tonal surfaces (no heavy drop shadows) |

## 3. Material Design 3 Motion System
All Hyprland compositor animations and GTK/AGS CSS transitions follow MD3 easing tokens:
- **Emphasized:** `cubic-bezier(0.2, 0.0, 0.0, 1.0)` — 250–350ms (windows, workspace pills, drawer reveal)
- **Emphasized Decelerate (Enter):** `cubic-bezier(0.05, 0.7, 0.1, 1.0)` — 250–300ms (overlays, notifications entering)
- **Emphasized Accelerate (Exit):** `cubic-bezier(0.3, 0.0, 0.8, 0.15)` — 180–220ms (faster exit than enter)
- **Standard:** `cubic-bezier(0.2, 0.0, 0.0, 1.0)` — 180ms (hover/press state layer shifts, without layout shift)

## 4. Verified 5-Theme Tonal Matrix (WCAG 2.1 AA Audited)

Every theme passes **0 contrast failures** across all 18 tested foreground/background pairs:
- `on-surface` / `surface`: **14.57:1 – 15.70:1** (WCAG AAA)
- `on-surface-variant` / `surface-container-highest`: **6.19:1 – 6.83:1** (WCAG AA+)
- `on-primary` / `primary`: **7.80:1 – 14.22:1** (WCAG AAA)
- `on-primary-container` / `primary-container`: **>= 7.5:1** (WCAG AAA)
- `outline` / `surface-container`: **4.75:1 – 5.31:1** (exceeds 3.0:1 non-text UI threshold)

| Theme | Mood | Surface | Surface Container | Primary | On Primary | Primary Container | Swatch |
|-------|------|---------|-------------------|---------|------------|-------------------|--------|
| `graphite` *(default)* | Monochrome architectural charcoal | `#111111` | `#1A1A1A` | `#E2E2E2` | `#141414` | `#363636` | `#E2E2E2` |
| `amethyst` | Muted plum-charcoal & lavender | `#131118` | `#211D2A` | `#D0BCFF` | `#2F1D5C` | `#483775` | `#D0BCFF` |
| `slate` | Cool steel & glacier blue | `#101418` | `#1C222A` | `#A8C7FA` | `#0B2E5E` | `#244473` | `#A8C7FA` |
| `sage` | Calm botanical forest & mint | `#101512` | `#1C241F` | `#A6D3B8` | `#0E3521` | `#264D38` | `#A6D3B8` |
| `mocha` | Warm espresso & sand amber | `#161311` | `#26211E` | `#E6C2A3` | `#412A16` | `#5B3F26` | `#E6C2A3` |

<div align="center">

# Aurora

**An adaptive, customizable Bash prompt — 10 distinct layouts, pluggable themes, live TUI configurator, zero dependencies.**

<br>

<img src="docs/availability.svg" alt="Aurora availability — Linux and Bash live now; macOS, Windows, Zsh, and Fish coming soon" width="720">

<br>

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Bash](https://img.shields.io/badge/Bash-4.4%2B-4EAA25?logo=gnubash&logoColor=white)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/Platform-Linux-87d787?logo=linux&logoColor=white)](https://github.com/shakerbr/shell-prompt-style)

[Installation](#installation) · [Configurator](#live-configurator) · [Styles](#styles) · [Themes](#themes) · [Custom Themes](#custom-themes) · [Configuration](#configuration) · [License](#license)

</div>

---

Aurora keeps your `~/.bashrc` clean with a **single `source` line** while living in its own modular directory. Only the fast prompt hot-path loads at shell startup — config, CLI, previews, and the interactive TUI are **lazy-loaded on demand**.

### Preview

<div align="center">
  <img src="docs/preview-dark.png" alt="Aurora prompt — dark mode" width="780"><br>
  <sub><strong>Dark</strong> — aurora theme (classic style)</sub>
</div>

<div align="center">
  <img src="docs/preview-light.png" alt="Aurora prompt — light mode" width="780"><br>
  <sub><strong>Light</strong> — aurora theme (classic style)</sub>
</div>

The live prompt auto-switches between dark and light via <code>AURORA_MODE="auto"</code>.

---

## Highlights

| | |
|---|---|
| **Separate & lazy-loaded** | 1-line `source` in `~/.bashrc`; CLI/TUI never parse at startup |
| **Live configurator** | `aurora config` opens a scrollable TUI with instant dark/light preview |
| **10 distinct layouts** | `classic` · `compact` · `minimal` · `powerline` · `bubbles` · `split` · `panel` · `tree` · `bracket` · `underline` |
| **Pluggable themes** | 6 built-in `.theme` files + drop-in custom themes in `~/.config/aurora-prompt/themes/` |
| **Adaptive mode** | Auto-detect Ptyxis / GNOME / macOS / `COLORFGBG`, or force dark/light |
| **Fast Git** | Single `git status --porcelain=v2` call — branch, dirty/staged/untracked, ahead/behind, stash |
| **Environment check** | `aurora doctor` verifies Bash, Git, auto-detection, Nerd Font, and config paths |
| **Safe hooks** | Chains cleanly with `PROMPT_COMMAND` (string/array) & `DEBUG` traps; preserves exit codes |

---

## Installation

### Prerequisites

| Dependency | Required | Notes |
|---|---|---|
| Bash 4.4+ | Yes | Recommended for `PS0` input styling reset (4.0–4.3 runs safely without input styling) |
| Git | No | Needed only for git prompt segments (Git 2.31+ recommended for single-call `--show-stash`) |
| `dconf` / `gsettings` | No | Used for `AURORA_MODE="auto"` on Ptyxis / GNOME; falls back to macOS appearance, `COLORFGBG`, then dark |

### Setup

```bash
git clone https://github.com/shakerbr/shell-prompt-style.git ~/.config/aurora-prompt
bash ~/.config/aurora-prompt/install.sh --bin
source ~/.bashrc
aurora doctor
```

Flags for `install.sh`:
- `--bin` — symlinks `bin/aurora` to `~/.local/bin/aurora` so `aurora` works in scripts and non-interactive shells too.
- `--symbols-font` — optional, downloads `SymbolsNerdFontMono-Regular.ttf` (~2 MB) to `~/.local/share/fonts/` to unlock rounded `bubbles`/`powerline` caps without replacing your monospace font.

Existing setups that `source .../bashrc` continue to work via a compatibility shim pointing to `aurora.sh`.

---

## Live Configurator

```bash
aurora config
```

- **Live preview** rendered by the real Aurora prompt engine (dynamic viewport fits 24-row terminals)
- **Arrow keys / `hjkl` / `Space`** to switch styles, themes, arrows, connectors, and toggles instantly
- **`d`** to toggle preview background (`auto` / `dark` / `light`)
- **`p`** to preview `ok`, `err` (exit 127), or `both`
- **`s`** to save to `~/.config/aurora-prompt/config` and apply immediately in your current shell
- **`r`** to revert unsaved changes, **`q`** to quit

### CLI Commands

```bash
aurora preview             # Show all 10 styles in your active theme
aurora preview themes      # Show all themes (built-in + custom) in your active style
aurora style powerline     # Switch layout style and save
aurora theme dracula       # Switch color palette and save
aurora mode auto           # Switch dark/light mode (auto | dark | light)
aurora doctor              # Check Bash, Git, auto-detection, Nerd Font, and config
aurora status              # Show active configuration and paths
aurora reset               # Remove custom config and restore defaults
aurora help                # Show CLI usage
```

---

## Styles

All 10 layouts use the active theme's color tokens across both dark and light modes:

| Style | Layout |
|---|---|
| `classic` | 2-line connected layout (`╭─ ✔ ─── user@host in 🗀 dir on ⎇ main time` / `╰─❯❯❯`) |
| `compact` | Tight 1-line inline (`✔ user@host dir (branch) ❯`) |
| `minimal` | Minimal 2-line layout (no user/host/icons, arrow turns red on error) |
| `powerline` | Continuous solid colored ribbon (`flat` by default — no Nerd Font required) |
| `bubbles` | Separated floating pill badges (rounded caps with `AURORA_POWERLINE_SEP=round`) |
| `split` | Full-width 2-edge bar (left context, faint rule fill, right metadata) |
| `panel` | Closed 3-line framed card with theme-accent border |
| `tree` | Vertical nested hierarchy tree (`╭─`, `├─`, `╰─`) |
| `bracket` | Bracketed 1-line layout (`[✔][user@host][dir][branch][time] $`) |
| `underline` | Header above a theme-accent underline rule |

---

## Themes

| Theme | Character |
|---|---|
| `aurora` | Soft purples and greens — the default |
| `dracula` | Classic Dracula-inspired contrast |
| `cyberpunk` | Neon pink and cyan |
| `forest` | Earthy greens |
| `ocean` | Cool blues and teals |
| `mono` | Grayscale, distraction-free |

## Custom Themes

Drop any `<name>.theme` file into `~/.config/aurora-prompt/themes/` (copy a file from [`themes/`](themes/) as a starting point). It automatically overrides matching built-in themes and appears in `aurora preview themes` and `aurora config`.

---

## Configuration

User preferences live in `~/.config/aurora-prompt/config` (keeping `git pull` conflict-free). You can also set any `AURORA_*` variable in `~/.bashrc` before sourcing `aurora.sh`.

| Variable | Default | Options / Description |
|---|---|---|
| `AURORA_STYLE` | `classic` | `classic` · `compact` · `minimal` · `powerline` · `bubbles` · `split` · `panel` · `tree` · `bracket` · `underline` |
| `AURORA_THEME` | `aurora` | Any built-in or custom `.theme` name |
| `AURORA_MODE` | `auto` | `auto` · `dark` · `light` |
| `AURORA_ARROW_STYLE` | `chevron` | `chevron` · `arrow` · `lambda` · `dollar` · `rocket` · `minimal` |
| `AURORA_CONNECTOR_STYLE` | `rounded` | `rounded` · `sharp` · `dots` · `dashes` · `none` |
| `AURORA_POWERLINE_SEP` | `flat` | `flat` (no Nerd Font) · `arrow` · `round` · `slant` (Nerd Font) |
| `AURORA_BOLD_INPUT` | `true` | Bold typed commands (Bash 4.4+) |
| `AURORA_INPUT_COLOR` | `6:4` | `dark:light` 256-color pair (`0–255` each), or `""` to disable |
| `AURORA_DIR_STYLE` | `full` | `full` · `truncate` · `basename` |
| `AURORA_TIME_FORMAT` | `24h` | `24h` · `12h` |
| `AURORA_SHOW_*` | `true` | `USER`, `HOST`, `TIME`, `GIT`, `GIT_STASH`, `GIT_UPSTREAM`, `TIMER`, `VENV`, `JOBS`, `SSH`, `EXIT_CODE` |
| `AURORA_TIMER_THRESHOLD` | `3` | Seconds before timer appears |

---

## Project layout

```
shell-prompt-style/
├── .github/workflows/ci.yml # Syntax, ShellCheck, and smoke tests
├── aurora.sh                # Lean entry point, defaults, lazy CLI stub, hooks
├── bin/aurora               # Executable wrapper (symlinked by `install.sh --bin`)
├── lib/
│   ├── theme.sh             # Auto dark/light detection + cached pluggable theme loader
│   ├── context.sh           # Timer, dir, single-call git, venv, jobs, clock
│   ├── segments.sh          # Shared segment & pill builders
│   ├── layouts.sh           # 10 focused per-style layout renderers
│   ├── config.sh            # Schema, save, reset (lazy-loaded)
│   ├── cli.sh               # CLI commands, galleries, `aurora doctor` (lazy-loaded)
│   └── tui.sh               # Live interactive TUI configurator (lazy-loaded)
├── themes/                  # 6 built-in dark+light `.theme` files
├── install.sh               # Installer / uninstaller (`--bin`, `--symbols-font`)
├── bashrc                   # Backward-compatibility shim sourcing aurora.sh
├── tests/smoke.sh           # Automated smoke & PTY test suite
├── docs/                    # Screenshots & availability graphic
├── LICENSE                  # MIT
└── README.md
```

---

## Uninstall

```bash
bash ~/.config/aurora-prompt/install.sh uninstall
source ~/.bashrc
```

Your backup at `~/.bashrc.aurora.bak` is left untouched.

---

## License

Released under the [MIT License](LICENSE).

Copyright © 2026 [Shaker Br](https://github.com/shakerbr) · [shbhky@gmail.com](mailto:shbhky@gmail.com)

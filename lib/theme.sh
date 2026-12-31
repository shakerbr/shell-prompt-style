# Aurora v2.0 — Dark/light auto-detection, pluggable theme loader, and input color resolver.
# Theme files live in themes/<name>.theme or ~/.config/aurora-prompt/themes/<name>.theme.

__AURORA_LOADED_THEME_KEY=""

# Return the user themes directory (created on demand by users).
__aurora_user_themes_dir() {
    printf '%s' "${AURORA_THEMES_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/aurora-prompt/themes}"
}

# List available theme names (built-in + custom user themes, deduplicated, sorted order).
__aurora_list_themes() {
    local -A seen=()
    local -a names=()
    local dir f name
    for dir in "${__AURORA_ROOT}/themes" "$(__aurora_user_themes_dir)"; do
        [[ -d "$dir" ]] || continue
        for f in "$dir"/*.theme; do
            [[ -r "$f" ]] || continue
            name="${f##*/}"
            name="${name%.theme}"
            if [[ -z "${seen[$name]:-}" ]]; then
                seen["$name"]=1
                names+=("$name")
            fi
        done
    done
    __AURORA_AVAILABLE_THEMES=("${names[@]}")
}

# ── Dark/Light Auto-Detection ─────────────────────────────────
__aurora_is_light() {
    case "$AURORA_MODE" in
        light) return 0 ;;
        dark)  return 1 ;;
    esac

    # Step 1: Ptyxis terminal preference (overrides system setting)
    if command -v dconf &>/dev/null; then
        local ptyxis_style
        ptyxis_style=$(dconf read /org/gnome/Ptyxis/interface-style 2>/dev/null)
        ptyxis_style=${ptyxis_style//\'/}
        case "$ptyxis_style" in
            dark)  return 1 ;;
            light) return 0 ;;
        esac
    fi

    # Step 2: GNOME desktop preference (only when Ptyxis follows system or isn't set)
    if command -v gsettings &>/dev/null; then
        local scheme
        scheme=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)
        scheme=${scheme//\'/}
        case "$scheme" in
            prefer-dark)          return 1 ;;
            prefer-light|default) return 0 ;;
        esac
    fi

    # Step 3: macOS system appearance
    if [[ "$OSTYPE" == darwin* ]] && command -v defaults &>/dev/null; then
        if [[ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" == "Dark" ]]; then
            return 1
        fi
        return 0
    fi

    # Step 4: COLORFGBG heuristic (set by xterm/rxvt/kitty/etc.)
    if [[ -n "${COLORFGBG:-}" ]]; then
        local bg="${COLORFGBG##*;}"
        if [[ "$bg" =~ ^[0-9]+$ ]]; then
            (( bg >= 7 )) && return 0 || return 1
        fi
    fi

    # Safe fallback: assume dark
    return 1
}

# ── Pluggable Theme Loader (cached per theme+mode) ────────────
# Arg $1: "true" for light mode, "false" for dark mode
__aurora_load_theme() {
    local light="$1"
    local theme_name="$AURORA_THEME"
    # Prevent path traversal in theme names.
    [[ "$theme_name" =~ ^[a-zA-Z0-9._-]+$ ]] || theme_name="aurora"

    local cache_key="${theme_name}:${light}"
    local user_dir
    user_dir="$(__aurora_user_themes_dir)"
    local theme_file=""
    if [[ -r "${user_dir}/${theme_name}.theme" ]]; then
        theme_file="${user_dir}/${theme_name}.theme"
        cache_key="user:${cache_key}"
    elif [[ -r "${__AURORA_ROOT}/themes/${theme_name}.theme" ]]; then
        theme_file="${__AURORA_ROOT}/themes/${theme_name}.theme"
    else
        theme_file="${__AURORA_ROOT}/themes/aurora.theme"
        cache_key="aurora:${light}"
    fi

    # Skip re-sourcing when theme and mode haven't changed.
    [[ "$__AURORA_LOADED_THEME_KEY" == "$cache_key" ]] && return 0
    __AURORA_LOADED_THEME_KEY="$cache_key"

    # shellcheck source=/dev/null
    source "$theme_file"
}

# ── Command Input Color ───────────────────────────────────────
# Sets __AURORA_INPUT_CODE to a validated 0-255 color code, or empty.
# Format: "dark:light" — both sides required (e.g. "183:27").
__aurora_resolve_input_color() {
    __AURORA_INPUT_CODE=""
    local light="$1"
    local pair="$AURORA_INPUT_COLOR"
    [[ -z "$pair" || "$pair" != *:* ]] && return 0

    local dark="${pair%%:*}"
    local light_c="${pair#*:}"
    [[ -z "$dark" || -z "$light_c" || "$light_c" == *:* ]] && return 0
    [[ "$dark" =~ ^[0-9]+$ && "$light_c" =~ ^[0-9]+$ ]] || return 0
    (( dark >= 0 && dark <= 255 && light_c >= 0 && light_c <= 255 )) || return 0

    if [[ "$light" == true ]]; then
        __AURORA_INPUT_CODE="$light_c"
    else
        __AURORA_INPUT_CODE="$dark"
    fi
}

# Aurora v2.0 — Configuration schema, path, save, and reset.
# Loaded on demand by `aurora`.

__AURORA_OPT_STYLES=(classic compact minimal powerline bubbles split panel tree bracket underline)
__AURORA_OPT_MODES=(auto dark light)
__AURORA_OPT_ARROWS=(chevron arrow lambda dollar rocket minimal)
__AURORA_OPT_CONNECTORS=(rounded sharp dots dashes none)
__AURORA_OPT_PL_SEPS=(flat arrow round slant)
__AURORA_OPT_DIRS=(full truncate basename)
__AURORA_OPT_TIMES=(24h 12h)

__aurora_config_path() {
    printf '%s' "${AURORA_CONFIG_FILE:-${XDG_CONFIG_HOME:-$HOME/.config}/aurora-prompt/config}"
}

__aurora_save_config() {
    local cfg cfg_dir
    cfg="$(__aurora_config_path)"
    case "$cfg" in
        */*) cfg_dir="${cfg%/*}" ;;
        *)   cfg_dir="." ;;
    esac
    mkdir -p "$cfg_dir"

    cat > "$cfg" <<EOF
# Aurora prompt configuration (managed by \`aurora config\` or edit manually).

AURORA_STYLE=$(printf '%q' "$AURORA_STYLE")
AURORA_THEME=$(printf '%q' "$AURORA_THEME")
AURORA_MODE=$(printf '%q' "$AURORA_MODE")
AURORA_ARROW_STYLE=$(printf '%q' "$AURORA_ARROW_STYLE")
AURORA_CONNECTOR_STYLE=$(printf '%q' "$AURORA_CONNECTOR_STYLE")
AURORA_POWERLINE_SEP=$(printf '%q' "$AURORA_POWERLINE_SEP")
AURORA_DIR_STYLE=$(printf '%q' "$AURORA_DIR_STYLE")
AURORA_TIME_FORMAT=$(printf '%q' "$AURORA_TIME_FORMAT")

AURORA_BOLD_INPUT=$(printf '%q' "$AURORA_BOLD_INPUT")
AURORA_INPUT_COLOR=$(printf '%q' "$AURORA_INPUT_COLOR")

AURORA_SHOW_USER=$(printf '%q' "$AURORA_SHOW_USER")
AURORA_SHOW_HOST=$(printf '%q' "$AURORA_SHOW_HOST")
AURORA_SHOW_TIME=$(printf '%q' "$AURORA_SHOW_TIME")
AURORA_SHOW_GIT=$(printf '%q' "$AURORA_SHOW_GIT")
AURORA_SHOW_GIT_STASH=$(printf '%q' "$AURORA_SHOW_GIT_STASH")
AURORA_SHOW_GIT_UPSTREAM=$(printf '%q' "$AURORA_SHOW_GIT_UPSTREAM")
AURORA_SHOW_TIMER=$(printf '%q' "$AURORA_SHOW_TIMER")
AURORA_TIMER_THRESHOLD=$(printf '%q' "$AURORA_TIMER_THRESHOLD")
AURORA_SHOW_VENV=$(printf '%q' "$AURORA_SHOW_VENV")
AURORA_SHOW_JOBS=$(printf '%q' "$AURORA_SHOW_JOBS")
AURORA_SHOW_SSH=$(printf '%q' "$AURORA_SHOW_SSH")
AURORA_SHOW_EXIT_CODE=$(printf '%q' "$AURORA_SHOW_EXIT_CODE")

AURORA_SYM_FOLDER=$(printf '%q' "$AURORA_SYM_FOLDER")
AURORA_SYM_GIT=$(printf '%q' "$AURORA_SYM_GIT")
AURORA_SYM_TIMER=$(printf '%q' "$AURORA_SYM_TIMER")
AURORA_SYM_VENV=$(printf '%q' "$AURORA_SYM_VENV")
AURORA_SYM_SSH=$(printf '%q' "$AURORA_SYM_SSH")
AURORA_SYM_JOBS=$(printf '%q' "$AURORA_SYM_JOBS")
AURORA_SYM_SUCCESS=$(printf '%q' "$AURORA_SYM_SUCCESS")
AURORA_SYM_FAIL=$(printf '%q' "$AURORA_SYM_FAIL")
AURORA_SYM_DIRTY=$(printf '%q' "$AURORA_SYM_DIRTY")
AURORA_SYM_STAGED=$(printf '%q' "$AURORA_SYM_STAGED")
AURORA_SYM_UNTRACKED=$(printf '%q' "$AURORA_SYM_UNTRACKED")
AURORA_SYM_AHEAD=$(printf '%q' "$AURORA_SYM_AHEAD")
AURORA_SYM_BEHIND=$(printf '%q' "$AURORA_SYM_BEHIND")
AURORA_SYM_STASH=$(printf '%q' "$AURORA_SYM_STASH")
EOF

    # Invalidate theme cache so any updated theme takes effect on the very next prompt.
    __AURORA_LOADED_THEME_KEY=""
}

__aurora_reset_config() {
    local cfg
    cfg="$(__aurora_config_path)"
    if [[ -f "$cfg" ]]; then
        rm -f "$cfg"
        echo "Removed $cfg. Restart your shell (or run \`source ~/.bashrc\`) for defaults."
    else
        echo "No custom config found at $cfg."
    fi
}

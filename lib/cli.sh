# Aurora v2.0 — CLI commands, preview galleries, and `aurora doctor`.
# Loaded on demand by `aurora`.

# Render a sample prompt string using the real layout engine.
# Arg $1: exit_code, Arg $2: is_light ("true"/"false"), Arg $3: sample_cmd
__aurora_render_sample() {
    local exit_code="$1"
    local is_light="$2"
    local sample_cmd="${3:-git status}"

    local _dir="${__aurora_dir_text:-}" _br="${__aurora_git_branch:-}" _fl="${__aurora_git_flags:-}"
    local _ve="${__aurora_venv_name:-}" _jc="${__aurora_job_count:-0}" _tm="${__aurora_time_text:-}"
    local _du="${__aurora_last_duration:-}" _ps1="${PS1:-}"

    # shellcheck disable=SC2088
    __aurora_dir_text="~/projects/aurora"
    # shellcheck disable=SC2088
    [[ "$AURORA_DIR_STYLE" == "truncate" ]] && __aurora_dir_text="~/p/aurora"
    [[ "$AURORA_DIR_STYLE" == "basename" ]] && __aurora_dir_text="aurora"

    if [[ "$AURORA_SHOW_GIT" == true ]]; then
        __aurora_git_branch="main"
        __aurora_git_flags=" ${AURORA_SYM_DIRTY} ${AURORA_SYM_UNTRACKED}"
        [[ "$AURORA_SHOW_GIT_UPSTREAM" == true ]] && __aurora_git_flags+=" ${AURORA_SYM_AHEAD}2"
        [[ "$AURORA_SHOW_GIT_STASH" == true ]]    && __aurora_git_flags+=" ${AURORA_SYM_STASH}1"
    else
        __aurora_git_branch=""
        __aurora_git_flags=""
    fi

    [[ "$AURORA_SHOW_VENV" == true ]] && __aurora_venv_name="venv" || __aurora_venv_name=""
    [[ "$AURORA_SHOW_JOBS" == true ]] && __aurora_job_count=1 || __aurora_job_count=0
    if [[ "$AURORA_SHOW_TIME" == true ]]; then
        [[ "$AURORA_TIME_FORMAT" == "12h" ]] && __aurora_time_text="12:45 PM" || __aurora_time_text="12:45"
    else
        __aurora_time_text=""
    fi
    [[ "$AURORA_SHOW_TIMER" == true ]] && __aurora_last_duration="4s" || __aurora_last_duration=""

    __aurora_render_layout "$exit_code" "$is_light"
    local rendered="${PS1@P}${sample_cmd}"$'\e[0m'
    rendered="${rendered//\\[/}"
    rendered="${rendered//\\]/}"
    rendered="${rendered//$'\001'/}"
    rendered="${rendered//$'\002'/}"
    rendered="${rendered#$'\n'}"
    __aurora_rendered_sample="$rendered"

    __aurora_dir_text="$_dir" __aurora_git_branch="$_br" __aurora_git_flags="$_fl"
    __aurora_venv_name="$_ve" __aurora_job_count="$_jc" __aurora_time_text="$_tm"
    __aurora_last_duration="$_du" PS1="$_ps1"
}

__aurora_preview_all() {
    local target="${1:-styles}"
    local is_light=false
    __aurora_is_light && is_light=true
    local orig_style="$AURORA_STYLE" orig_theme="$AURORA_THEME"
    local mode_label
    mode_label="$([[ "$is_light" == true ]] && echo light || echo dark)"

    if [[ "$target" == "themes" ]]; then
        __aurora_list_themes
        printf '\n\e[1mAurora v2.0 — Theme Gallery\e[0m  (style: \e[1m%s\e[0m, mode: \e[1m%s\e[0m)\n' \
            "$AURORA_STYLE" "$mode_label"
        printf '\e[2m────────────────────────────────────────────────────────────\e[0m\n'
        local t
        for t in "${__AURORA_AVAILABLE_THEMES[@]}"; do
            AURORA_THEME="$t"
            __aurora_render_sample 0 "$is_light" "ls -la"
            printf '\n\e[1;36m▸ %s\e[0m\n%s\n' "$t" "$__aurora_rendered_sample"
        done
        AURORA_THEME="$orig_theme"
        __AURORA_LOADED_THEME_KEY=""
        # shellcheck disable=SC2016
        printf '\n\e[2mRun `aurora preview styles` to compare all 10 layouts.\e[0m\n\n'
        return 0
    fi

    printf '\n\e[1mAurora v2.0 — Style Gallery\e[0m  (theme: \e[1m%s\e[0m, mode: \e[1m%s\e[0m)\n' \
        "$AURORA_THEME" "$mode_label"
    printf '\e[2m────────────────────────────────────────────────────────────\e[0m\n'
    local s
    for s in "${__AURORA_OPT_STYLES[@]}"; do
        AURORA_STYLE="$s"
        __aurora_render_sample 0 "$is_light" "ls -la"
        printf '\n\e[1;36m▸ %s\e[0m\n%s\n' "$s" "$__aurora_rendered_sample"
    done
    AURORA_STYLE="$orig_style"
    # shellcheck disable=SC2016
    printf '\n\e[2mRun `aurora preview themes` to compare themes, or `aurora config` for the live TUI.\e[0m\n\n'
}

__aurora_doctor() {
    local ok=$'\e[32m✔\e[0m' warn=$'\e[33m!\e[0m' fail=$'\e[31m✘\e[0m'
    echo "Aurora v2.0 — Environment Check"
    echo "───────────────────────────────"

    if [[ "$__AURORA_HAS_PS0" == true ]]; then
        echo "  $ok Bash: $BASH_VERSION (PS0 input styling supported)"
    else
        echo "  $warn Bash: $BASH_VERSION (upgrade to 4.4+ for bold/colored typed input)"
    fi

    if command -v git &>/dev/null; then
        local gv
        gv="$(git --version 2>/dev/null)"
        echo "  $ok Git: $gv"
    else
        echo "  $warn Git: not found (git segments disabled)"
    fi

    local detected="dark"
    __aurora_is_light && detected="light"
    local detectors=""
    command -v dconf &>/dev/null && detectors+="dconf "
    command -v gsettings &>/dev/null && detectors+="gsettings "
    [[ -n "${COLORFGBG:-}" ]] && detectors+="COLORFGBG "
    [[ -z "$detectors" ]] && detectors="none (fallback: dark)"
    echo "  $ok Mode: AURORA_MODE=$AURORA_MODE → detected $detected  [sources: ${detectors% }]"

    local nerd_found=false
    if command -v fc-list &>/dev/null && fc-list 2>/dev/null | grep -qiE "nerd|symbols nerd"; then
        nerd_found=true
    fi
    if [[ "$nerd_found" == true ]]; then
        echo "  $ok Nerd Font: detected (arrow/round/slant caps supported)"
    elif [[ "$AURORA_POWERLINE_SEP" != "flat" ]]; then
        echo "  $fail Nerd Font: NOT found, but AURORA_POWERLINE_SEP=$AURORA_POWERLINE_SEP (will show boxes; run 'install.sh --symbols-font' or set flat)"
    else
        echo "  $warn Nerd Font: not found (AURORA_POWERLINE_SEP=flat keeps display clean; run 'install.sh --symbols-font' for rounded caps)"
    fi

    __aurora_list_themes
    echo "  $ok Themes (${#__AURORA_AVAILABLE_THEMES[@]}): ${__AURORA_AVAILABLE_THEMES[*]}"
    echo "  $ok Config: $(__aurora_config_path) $([[ -f "$(__aurora_config_path)" ]] && echo "(present)" || echo "(defaults)")"
    echo "  $ok Custom themes dir: $(__aurora_user_themes_dir)"

    if command -v aurora &>/dev/null; then
        echo "  $ok CLI: aurora available"
    fi
}

__aurora_dispatch() {
    local cmd="${1:-config}"
    shift 2>/dev/null || true

    case "$cmd" in
        config|prefs|ui|configure)
            # shellcheck source=lib/tui.sh
            source "${__AURORA_ROOT}/lib/tui.sh"
            __aurora_config_tui
            ;;
        preview|gallery|styles)
            __aurora_preview_all "${1:-styles}"
            ;;
        themes)
            __aurora_preview_all themes
            ;;
        style)
            if [[ -z "${1:-}" ]]; then
                echo "Current style: $AURORA_STYLE"
                echo "Available: ${__AURORA_OPT_STYLES[*]}"
                return 0
            fi
            AURORA_STYLE="$1"
            __aurora_save_config
            echo "Aurora style set to '$AURORA_STYLE' and saved."
            ;;
        theme)
            __aurora_list_themes
            if [[ -z "${1:-}" ]]; then
                echo "Current theme: $AURORA_THEME"
                echo "Available: ${__AURORA_AVAILABLE_THEMES[*]}"
                return 0
            fi
            AURORA_THEME="$1"
            __aurora_save_config
            echo "Aurora theme set to '$AURORA_THEME' and saved."
            ;;
        mode)
            if [[ -z "${1:-}" ]]; then
                echo "Current mode: $AURORA_MODE"
                echo "Available: ${__AURORA_OPT_MODES[*]}"
                return 0
            fi
            AURORA_MODE="$1"
            __aurora_save_config
            echo "Aurora mode set to '$AURORA_MODE' and saved."
            ;;
        doctor|check)
            __aurora_doctor
            ;;
        status)
            __aurora_list_themes
            echo "Aurora v2.0"
            echo "  root:   $__AURORA_ROOT"
            echo "  config: $(__aurora_config_path)"
            echo "  style:  $AURORA_STYLE"
            echo "  theme:  $AURORA_THEME  (${#__AURORA_AVAILABLE_THEMES[@]} available)"
            echo "  mode:   $AURORA_MODE"
            echo "  arrow:  $AURORA_ARROW_STYLE"
            echo "  conn:   $AURORA_CONNECTOR_STYLE"
            echo "  plsep:  $AURORA_POWERLINE_SEP"
            ;;
        reset)
            __aurora_reset_config
            ;;
        help|-h|--help)
            cat <<'EOF'
Aurora v2.0 — Adaptive Bash Prompt

Usage:
  aurora [config]        Open the live interactive configurator TUI
  aurora preview [mode]  Show all 10 styles (default) or all themes (`aurora preview themes`)
  aurora style [name]    View or switch layout style
  aurora theme [name]    View or switch color theme (built-in + custom user themes)
  aurora mode [mode]     View or switch mode (auto, dark, light)
  aurora doctor          Check Bash, Git, auto-detection, Nerd Font, and config paths
  aurora status          Show active configuration and paths
  aurora reset           Remove custom config file and restore defaults
  aurora help            Show this help message
EOF
            ;;
        *)
            echo "Unknown command: $cmd (try 'aurora help')" >&2
            return 1
            ;;
    esac
}

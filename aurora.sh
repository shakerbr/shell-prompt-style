# ╔══════════════════════════════════════════════════════════════╗
# ║  ✨ Aurora v2.0 — Adaptive Customizable Bash Prompt        ║
# ║  Source this file from ~/.bashrc, then run `aurora config`  ║
# ╚══════════════════════════════════════════════════════════════╝
#
# Author:  Shaker Br  <shbhky@gmail.com>
# GitHub:  https://github.com/shakerbr/shell-prompt-style
# License: MIT

# Locate installation directory in pure Bash (works even with empty PATH).
__aurora_src="${BASH_SOURCE[0]}"
case "$__aurora_src" in
    */*) __AURORA_ROOT="$(cd "${__aurora_src%/*}" && pwd)" ;;
    *)   __AURORA_ROOT="$PWD" ;;
esac
unset __aurora_src

# ── Load User Overrides (if present) ──────────────────────────
# Keep your settings outside the repo so `git pull` stays conflict-free.
__aurora_config_file="${AURORA_CONFIG_FILE:-${XDG_CONFIG_HOME:-$HOME/.config}/aurora-prompt/config}"
if [[ -r "$__aurora_config_file" ]]; then
    # shellcheck source=/dev/null
    source "$__aurora_config_file"
fi
unset __aurora_config_file

# ── Defaults (overridden by config file or env vars) ──────────
: "${AURORA_STYLE=classic}"           # classic | compact | minimal | powerline | bubbles | split | panel | tree | bracket | underline
: "${AURORA_THEME=aurora}"            # built-in (themes/*.theme) or custom (~/.config/aurora-prompt/themes/*.theme)
: "${AURORA_MODE=auto}"               # auto | dark | light
: "${AURORA_ARROW_STYLE=chevron}"     # chevron | arrow | lambda | dollar | rocket | minimal
: "${AURORA_CONNECTOR_STYLE=rounded}" # rounded | sharp | dots | dashes | none
: "${AURORA_POWERLINE_SEP=flat}"      # flat (no Nerd Font) | arrow | round | slant (Nerd Font)
: "${AURORA_DIR_STYLE=full}"          # full | truncate | basename
: "${AURORA_TIME_FORMAT=24h}"         # 24h | 12h

: "${AURORA_BOLD_INPUT=true}"         # Bold typed commands (Bash 4.4+)
# dark:light 256-color pair (0-255 each), e.g. "183:27", or "" to disable.
# Note: codes 0-15 follow your terminal palette; 16-255 are fixed.
: "${AURORA_INPUT_COLOR=6:4}"

: "${AURORA_SHOW_USER=true}"
: "${AURORA_SHOW_HOST=true}"
: "${AURORA_SHOW_TIME=true}"
: "${AURORA_SHOW_GIT=true}"
: "${AURORA_SHOW_GIT_STASH=true}"
: "${AURORA_SHOW_GIT_UPSTREAM=true}"
: "${AURORA_SHOW_TIMER=true}"
: "${AURORA_TIMER_THRESHOLD=3}"
: "${AURORA_SHOW_VENV=true}"
: "${AURORA_SHOW_JOBS=true}"
: "${AURORA_SHOW_SSH=true}"
: "${AURORA_SHOW_EXIT_CODE=true}"

: "${AURORA_SYM_FOLDER=🗀}"
: "${AURORA_SYM_GIT=⎇ }"
: "${AURORA_SYM_TIMER=◴}"
: "${AURORA_SYM_VENV=⧉}"
: "${AURORA_SYM_SSH=⌁}"
: "${AURORA_SYM_JOBS=⚙}"
: "${AURORA_SYM_SUCCESS=✔}"
: "${AURORA_SYM_FAIL=✘}"
: "${AURORA_SYM_DIRTY=✎}"
: "${AURORA_SYM_STAGED=●}"
: "${AURORA_SYM_UNTRACKED=+}"
: "${AURORA_SYM_AHEAD=⇡}"
: "${AURORA_SYM_BEHIND=⇣}"
: "${AURORA_SYM_STASH=≡}"

# Bash 4.4+ is required for PS0 (used to reset typed-command styling).
if (( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4) )); then
    __AURORA_HAS_PS0=true
else
    __AURORA_HAS_PS0=false
fi

# ── Load Hot-Path Prompt Engine Modules ───────────────────────
# (config.sh, cli.sh, and tui.sh are lazy-loaded only when `aurora` is called.)
# shellcheck source=lib/theme.sh
source "${__AURORA_ROOT}/lib/theme.sh"
# shellcheck source=lib/context.sh
source "${__AURORA_ROOT}/lib/context.sh"
# shellcheck source=lib/segments.sh
source "${__AURORA_ROOT}/lib/segments.sh"
# shellcheck source=lib/layouts.sh
source "${__AURORA_ROOT}/lib/layouts.sh"

# ── Lazy CLI Stub ─────────────────────────────────────────────
aurora() {
    if ! declare -F __aurora_dispatch &>/dev/null; then
        # shellcheck source=lib/config.sh
        source "${__AURORA_ROOT}/lib/config.sh"
        # shellcheck source=lib/cli.sh
        source "${__AURORA_ROOT}/lib/cli.sh"
    fi
    __aurora_dispatch "$@"
}

# ── Main Prompt Builder ──────────────────────────────────────
__aurora_build_prompt() {
    local exit_code=$?
    __aurora_in_prompt=1

    __aurora_timer_stop

    local is_light=false
    __aurora_is_light && is_light=true

    __aurora_format_dir
    __aurora_collect_git
    __aurora_collect_venv
    __aurora_collect_jobs
    __aurora_format_time
    __aurora_render_layout "$exit_code" "$is_light"

    unset __aurora_in_prompt
    # Preserve exit code for downstream PROMPT_COMMAND hooks (e.g. VTE OSC-133).
    return "$exit_code"
}

# ── Hook Installation (idempotent, preserves existing hooks) ──
__aurora_install_hooks() {
    export VIRTUAL_ENV_DISABLE_PROMPT=1

    # Top-level one-shot snippet so `trap -p DEBUG` sees any pre-existing DEBUG trap
    # even when this file is `source`d without `set -T` (functrace).
    # shellcheck disable=SC2016
    local _dbg_init='[[ "$AURORA_SHOW_TIMER" == true && -z "${__aurora_dbg_ready:-}" ]] && { __aurora_dbg_ready=1; __aurora_install_debug_trap "$(trap -p DEBUG)"; }'

    if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 1) )) \
        && [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a "* ]]; then
        local _pc_item _has=false _has_dbg=false
        for _pc_item in "${PROMPT_COMMAND[@]}"; do
            [[ "$_pc_item" == "__aurora_build_prompt" ]] && _has=true
            [[ "$_pc_item" == *"__aurora_install_debug_trap"* ]] && _has_dbg=true
        done
        if [[ "$_has" == false ]]; then
            PROMPT_COMMAND=("__aurora_build_prompt" "${PROMPT_COMMAND[@]}")
        fi
        if [[ "$AURORA_SHOW_TIMER" == true && "$_has_dbg" == false ]]; then
            PROMPT_COMMAND+=("$_dbg_init")
        fi
    else
        # shellcheck disable=SC2178,SC2128
        case ";${PROMPT_COMMAND:-};" in
            *";__aurora_build_prompt;"*) ;;
            ";;") PROMPT_COMMAND="__aurora_build_prompt" ;;
            *)    PROMPT_COMMAND="__aurora_build_prompt; ${PROMPT_COMMAND}" ;;
        esac
        # shellcheck disable=SC2128
        if [[ "$AURORA_SHOW_TIMER" == true && "${PROMPT_COMMAND}" != *"__aurora_install_debug_trap"* ]]; then
            # shellcheck disable=SC2178,SC2128
            PROMPT_COMMAND="${PROMPT_COMMAND}; ${_dbg_init}"
        fi
    fi

    if [[ "$__AURORA_HAS_PS0" == true ]]; then
        case "${PS0:-}" in
            *'\e[0m'*|*'\033[0m'*) ;;
            "") export PS0='\[\e[0m\]' ;;
            *)  export PS0="${PS0}"'\[\e[0m\]' ;;
        esac
    fi
}

# Allow running directly as `bash aurora.sh preview` / `bash aurora.sh doctor`
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    aurora "$@"
else
    __aurora_install_hooks
fi

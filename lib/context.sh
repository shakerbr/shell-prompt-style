# Aurora v2.0 — Runtime context collectors (timer, dir, git, venv, jobs).

# ── Command Timer ─────────────────────────────────────────────
__aurora_timer_start() {
    [[ -n "${__aurora_in_prompt:-}" ]] && return
    case "${BASH_COMMAND:-}" in
        __aurora_build_prompt*|__aurora_timer_*) return ;;
    esac
    __aurora_cmd_timer=${__aurora_cmd_timer:-$SECONDS}
}

__aurora_timer_stop() {
    if [[ -z "${__aurora_cmd_timer:-}" ]]; then
        __aurora_last_duration=""
        return
    fi
    local elapsed=$(( SECONDS - __aurora_cmd_timer ))
    unset __aurora_cmd_timer
    local threshold="$AURORA_TIMER_THRESHOLD"
    [[ "$threshold" =~ ^[0-9]+$ ]] || threshold=3

    if (( elapsed >= 3600 )); then
        __aurora_last_duration="$(( elapsed / 3600 ))h $(( (elapsed % 3600) / 60 ))m $(( elapsed % 60 ))s"
    elif (( elapsed >= 60 )); then
        __aurora_last_duration="$(( elapsed / 60 ))m $(( elapsed % 60 ))s"
    elif (( elapsed >= threshold )); then
        __aurora_last_duration="${elapsed}s"
    else
        __aurora_last_duration=""
    fi
}

# Chain onto any existing DEBUG trap without clobbering it.
# Arg $1: output of `trap -p DEBUG` captured at top-level scope.
__aurora_install_debug_trap() {
    [[ "$AURORA_SHOW_TIMER" != true ]] && return
    local current_trap="${1:-}"
    if [[ "$current_trap" == *"__aurora_timer_start"* ]]; then
        return
    fi
    if [[ -n "$current_trap" ]]; then
        local prev_cmd="${current_trap#trap -- \'}"
        prev_cmd="${prev_cmd%\' DEBUG}"
        prev_cmd="${prev_cmd//\'\\\'\'/\'}"
        # shellcheck disable=SC2064
        trap "__aurora_timer_start; ${prev_cmd}" DEBUG
    else
        trap '__aurora_timer_start' DEBUG
    fi
}

# ── Smart Directory (pure Bash) ───────────────────────────────
__aurora_format_dir() {
    local dir="$PWD"
    if [[ "$dir" == "$HOME" ]]; then
        dir="~"
    elif [[ "$dir" == "$HOME/"* ]]; then
        dir="~${dir#"$HOME"}"
    fi

    case "$AURORA_DIR_STYLE" in
        basename)
            if [[ "$dir" == "/" ]]; then
                __aurora_dir_text="/"
            else
                __aurora_dir_text="${dir##*/}"
            fi
            ;;
        truncate)
            if [[ "$dir" == "~" || "$dir" == "/" ]]; then
                __aurora_dir_text="$dir"
                return
            fi
            local rest="$dir"
            local out=""
            if [[ "$rest" == /* ]]; then
                out="/"
                rest="${rest#/}"
            fi
            local IFS='/'
            local -a parts
            read -r -a parts <<< "$rest"
            local last=$(( ${#parts[@]} - 1 ))
            local i seg
            for (( i = 0; i < last; i++ )); do
                seg="${parts[i]}"
                if [[ "$seg" == .* && ${#seg} -gt 1 ]]; then
                    out+="${seg:0:2}/"
                elif [[ -n "$seg" ]]; then
                    out+="${seg:0:1}/"
                fi
            done
            out+="${parts[last]}"
            __aurora_dir_text="$out"
            ;;
        full|*)
            __aurora_dir_text="$dir"
            ;;
    esac
}

# ── Git Info (single `git status` call) ───────────────────────
__aurora_collect_git() {
    __aurora_git_branch=""
    __aurora_git_flags=""
    [[ "$AURORA_SHOW_GIT" != true ]] && return
    command -v git &>/dev/null || return

    local -a git_args=(--no-optional-locks status --porcelain=v2 --branch)
    if [[ "$AURORA_SHOW_GIT_STASH" == true && -z "${__aurora_git_no_stash_flag:-}" ]]; then
        git_args+=(--show-stash)
    fi

    local status_out
    if ! status_out=$(git "${git_args[@]}" 2>/dev/null); then
        if [[ "$AURORA_SHOW_GIT_STASH" == true && -z "${__aurora_git_no_stash_flag:-}" ]]; then
            __aurora_git_no_stash_flag=1
            status_out=$(git --no-optional-locks status --porcelain=v2 --branch 2>/dev/null) || return
        else
            return
        fi
    fi

    local oid="" head="" ahead=0 behind=0 stash=0
    local dirty=false staged=false untracked=false
    local line xy ab

    while IFS= read -r line; do
        case "$line" in
            "# branch.oid "*)  oid="${line#\# branch.oid }" ;;
            "# branch.head "*) head="${line#\# branch.head }" ;;
            "# branch.ab "*)
                ab="${line#\# branch.ab }"
                ahead="${ab%% *}"
                ahead="${ahead#+}"
                behind="${ab#* }"
                behind="${behind#-}"
                ;;
            "# stash "*)       stash="${line#\# stash }" ;;
            "1 "*|"2 "*)
                xy="${line:2:2}"
                [[ "${xy:0:1}" != "." ]] && staged=true
                [[ "${xy:1:1}" != "." ]] && dirty=true
                ;;
            "u "*)             dirty=true ;;
            "? "*)             untracked=true ;;
        esac
    done <<< "$status_out"

    if [[ "$head" == "(detached)" ]]; then
        __aurora_git_branch="${oid:0:7}"
    else
        __aurora_git_branch="$head"
    fi
    [[ -z "$__aurora_git_branch" ]] && return

    local flags=""
    [[ "$dirty" == true ]]     && flags+=" ${AURORA_SYM_DIRTY}"
    [[ "$staged" == true ]]    && flags+=" ${AURORA_SYM_STAGED}"
    [[ "$untracked" == true ]] && flags+=" ${AURORA_SYM_UNTRACKED}"

    if [[ "$AURORA_SHOW_GIT_UPSTREAM" == true ]]; then
        [[ "$ahead" =~ ^[0-9]+$ ]]  && (( ahead > 0 ))  && flags+=" ${AURORA_SYM_AHEAD}${ahead}"
        [[ "$behind" =~ ^[0-9]+$ ]] && (( behind > 0 )) && flags+=" ${AURORA_SYM_BEHIND}${behind}"
    fi

    if [[ "$AURORA_SHOW_GIT_STASH" == true ]]; then
        if [[ -n "${__aurora_git_no_stash_flag:-}" ]]; then
            stash=0
            local _sl
            while IFS= read -r _sl; do
                [[ -n "$_sl" ]] && (( stash++ ))
            done < <(git stash list 2>/dev/null)
        fi
        [[ "$stash" =~ ^[0-9]+$ ]] && (( stash > 0 )) && flags+=" ${AURORA_SYM_STASH}${stash}"
    fi

    __aurora_git_flags="$flags"
}

# ── Virtual Env / Conda ───────────────────────────────────────
__aurora_collect_venv() {
    __aurora_venv_name=""
    [[ "$AURORA_SHOW_VENV" != true ]] && return
    if [[ -n "${VIRTUAL_ENV:-}" ]]; then
        __aurora_venv_name="${VIRTUAL_ENV##*/}"
    elif [[ -n "${CONDA_DEFAULT_ENV:-}" && "$CONDA_DEFAULT_ENV" != "base" ]]; then
        __aurora_venv_name="$CONDA_DEFAULT_ENV"
    fi
}

# ── Background Jobs (pure Bash) ───────────────────────────────
__aurora_collect_jobs() {
    __aurora_job_count=0
    [[ "$AURORA_SHOW_JOBS" != true ]] && return
    local _jp
    while IFS= read -r _jp; do
        [[ -n "$_jp" ]] && (( __aurora_job_count++ ))
    done < <(jobs -p 2>/dev/null)
}

# ── Clock (Bash 4.2+ builtin) ────────────────────────────────
__aurora_format_time() {
    __aurora_time_text=""
    [[ "$AURORA_SHOW_TIME" != true ]] && return
    local fmt='%H:%M'
    [[ "$AURORA_TIME_FORMAT" == "12h" ]] && fmt='%I:%M %p'
    if (( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 2) )); then
        printf -v __aurora_time_text "%($fmt)T" -1
    else
        __aurora_time_text=$(date "+$fmt" 2>/dev/null)
    fi
}

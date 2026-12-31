# Aurora v2.0 — Shared prompt segment builders and formatting helpers.
# Pure presentation helpers driven strictly by theme tokens (__AURORA_C_*,
# __AURORA_ACCENT, __AURORA_P_*).

__aurora_repeat_char() {
    local ch="$1" count="$2" out=""
    (( count <= 0 )) && { __AURORA_PAD=""; return; }
    printf -v out '%*s' "$count" ''
    __AURORA_PAD="${out// /$ch}"
}

__aurora_set_arrow() {
    local a1="\[\e[38;5;${__AURORA_C_ARR1}m\]"
    local a2="\[\e[1;38;5;${__AURORA_C_ARR2}m\]"
    local a3="\[\e[1;38;5;${__AURORA_C_ARR3}m\]"
    case "$AURORA_ARROW_STYLE" in
        arrow)     __AURORA_ARROW="${a2}➜" ;;
        lambda)    __AURORA_ARROW="${a2}λ" ;;
        dollar)    __AURORA_ARROW="${a2}\$" ;;
        rocket)    __AURORA_ARROW="${a2}🚀" ;;
        minimal)   __AURORA_ARROW="${a2}▸" ;;
        chevron|*) __AURORA_ARROW="${a1}❯${a2}❯${a3}❯" ;;
    esac
}

__aurora_set_connectors() {
    local f="\[\e[38;5;${__AURORA_C_FAINT}m\]"
    case "$AURORA_CONNECTOR_STYLE" in
        sharp)     __AURORA_CON_TOP="${f}┌─"; __AURORA_CON_BOT="${f}└─"; __AURORA_CON_MID="${f}├─"; __AURORA_CON_FILL="─" ;;
        dots)      __AURORA_CON_TOP="${f}┊ "; __AURORA_CON_BOT="${f}┊ "; __AURORA_CON_MID="${f}┊ "; __AURORA_CON_FILL="·" ;;
        dashes)    __AURORA_CON_TOP="${f}──"; __AURORA_CON_BOT="${f}──"; __AURORA_CON_MID="${f}──"; __AURORA_CON_FILL="─" ;;
        none)      __AURORA_CON_TOP="";       __AURORA_CON_BOT="";       __AURORA_CON_MID="";       __AURORA_CON_FILL=" " ;;
        rounded|*) __AURORA_CON_TOP="${f}╭─"; __AURORA_CON_BOT="${f}╰─"; __AURORA_CON_MID="${f}├─"; __AURORA_CON_FILL="─" ;;
    esac
}

__aurora_pl_glyphs() {
    case "$AURORA_POWERLINE_SEP" in
        arrow) __AURORA_PL_SEP=$'\ue0b0'; __AURORA_PL_OPEN=""; __AURORA_PL_CLOSE=$'\ue0b0' ;;
        round) __AURORA_PL_SEP=$'\ue0b4'; __AURORA_PL_OPEN=$'\ue0b6'; __AURORA_PL_CLOSE=$'\ue0b4' ;;
        slant) __AURORA_PL_SEP=$'\ue0bc'; __AURORA_PL_OPEN=""; __AURORA_PL_CLOSE=$'\ue0bc' ;;
        flat|*) __AURORA_PL_SEP=""; __AURORA_PL_OPEN=""; __AURORA_PL_CLOSE="" ;;
    esac
}

__aurora_single_arrow() {
    local exit_code="$1"
    local color="$__AURORA_C_ARR2"
    (( exit_code != 0 )) && color="$__AURORA_C_ERR"
    if [[ "$AURORA_ARROW_STYLE" != "chevron" ]]; then
        __AURORA_SINGLE_ARROW="${__AURORA_ARROW}\[\e[0m\]"
    else
        __AURORA_SINGLE_ARROW="\[\e[1;38;5;${color}m\]❯\[\e[0m\]"
    fi
}

__aurora_input_style() {
    local is_light="$1"
    __AURORA_INPUT_SEQ=""
    if [[ "${__AURORA_HAS_PS0:-false}" == true ]]; then
        __aurora_resolve_input_color "$is_light"
        if [[ "$AURORA_BOLD_INPUT" == true || -n "$__AURORA_INPUT_CODE" ]]; then
            local style_code=""
            [[ "$AURORA_BOLD_INPUT" == true ]] && style_code="1"
            if [[ -n "$__AURORA_INPUT_CODE" ]]; then
                [[ -n "$style_code" ]] && style_code+=";"
                style_code+="38;5;${__AURORA_INPUT_CODE}"
            fi
            __AURORA_INPUT_SEQ="\[\e[${style_code}m\]"
        fi
    fi
}

# Populates all shared __AURORA_S_* (styled), __AURORA_T_* (plain text),
# and pill arrays (__AURORA_SEG_BG / FG / TXT) for layouts.
__aurora_build_segments() {
    local exit_code="$1"
    local is_light="$2"

    __aurora_load_theme "$is_light"
    __aurora_set_connectors
    __aurora_set_arrow
    __aurora_single_arrow "$exit_code"
    __aurora_input_style "$is_light"

    __AURORA_R='\[\e[0m\]'
    __AURORA_B='\[\e[1m\]'
    __AURORA_F="\[\e[38;5;${__AURORA_C_FAINT}m\]"
    __AURORA_ACC="\[\e[38;5;${__AURORA_ACCENT}m\]"
    __AURORA_WIDTH="${COLUMNS:-80}"
    [[ "$__AURORA_WIDTH" =~ ^[0-9]+$ ]] || __AURORA_WIDTH=80
    __AURORA_EXIT_CODE="$exit_code"

    local r="$__AURORA_R" b="$__AURORA_B" f="$__AURORA_F"
    local short_host="${HOSTNAME%%.*}"
    local is_ssh=false
    [[ "$AURORA_SHOW_SSH" == true && ( -n "${SSH_CLIENT:-}" || -n "${SSH_TTY:-}" ) ]] && is_ssh=true

    # Normalized symbols (trim trailing space so icons never create double gaps).
    local sym_dir="${AURORA_SYM_FOLDER% }"
    local sym_git="${AURORA_SYM_GIT% }"
    local sym_timer="${AURORA_SYM_TIMER% }"
    local sym_venv="${AURORA_SYM_VENV% }"
    local sym_jobs="${AURORA_SYM_JOBS% }"

    if (( exit_code == 0 )); then
        __AURORA_S_EXIT="\[\e[38;5;${__AURORA_C_OK}m\]${b}${AURORA_SYM_SUCCESS}${r}"
        __AURORA_T_EXIT="${AURORA_SYM_SUCCESS}"
    elif [[ "$AURORA_SHOW_EXIT_CODE" == true ]]; then
        __AURORA_S_EXIT="\[\e[38;5;${__AURORA_C_ERR}m\]${b}${AURORA_SYM_FAIL} ${exit_code}${r}"
        __AURORA_T_EXIT="${AURORA_SYM_FAIL} ${exit_code}"
    else
        __AURORA_S_EXIT="\[\e[38;5;${__AURORA_C_ERR}m\]${b}${AURORA_SYM_FAIL}${r}"
        __AURORA_T_EXIT="${AURORA_SYM_FAIL}"
    fi

    __AURORA_S_TIMER="" __AURORA_T_TIMER=""
    if [[ "$AURORA_SHOW_TIMER" == true && -n "$__aurora_last_duration" ]]; then
        # shellcheck disable=SC2016
        __AURORA_S_TIMER="\[\e[38;5;${__AURORA_C_GOLD}m\]${sym_timer} \${__aurora_last_duration}${r}"
        __AURORA_T_TIMER="${sym_timer} ${__aurora_last_duration}"
    fi

    __AURORA_S_UH="" __AURORA_T_UH=""
    if [[ "$is_ssh" == true ]]; then
        __AURORA_S_UH="\[\e[1;38;5;${__AURORA_C_SSH}m\]${AURORA_SYM_SSH} ssh${r} "
        __AURORA_T_UH="${AURORA_SYM_SSH} ssh "
        if [[ "$AURORA_SHOW_USER" == true ]]; then
            __AURORA_S_UH+="\[\e[1;38;5;${__AURORA_C_SSH}m\]\u${r}"
            __AURORA_T_UH+="${USER:-$(id -un 2>/dev/null)}"
        fi
        if [[ "$AURORA_SHOW_HOST" == true ]]; then
            [[ "$AURORA_SHOW_USER" == true ]] && { __AURORA_S_UH+="\[\e[1;38;5;${__AURORA_C_FAINT}m\]@${r}"; __AURORA_T_UH+="@"; }
            __AURORA_S_UH+="\[\e[38;5;${__AURORA_C_SSH}m\]\h${r}"
            __AURORA_T_UH+="$short_host"
        fi
    else
        if [[ "$AURORA_SHOW_USER" == true ]]; then
            __AURORA_S_UH+="\[\e[1;38;5;${__AURORA_C_USER}m\]\u${r}"
            __AURORA_T_UH+="${USER:-$(id -un 2>/dev/null)}"
        fi
        if [[ "$AURORA_SHOW_HOST" == true ]]; then
            [[ "$AURORA_SHOW_USER" == true ]] && { __AURORA_S_UH+="\[\e[1;38;5;${__AURORA_C_FAINT}m\]@${r}"; __AURORA_T_UH+="@"; }
            __AURORA_S_UH+="\[\e[38;5;${__AURORA_C_HOST}m\]\h${r}"
            __AURORA_T_UH+="$short_host"
        fi
    fi

    local dir_prefix=""
    __AURORA_T_DIR="$__aurora_dir_text"
    [[ -n "$sym_dir" ]] && { dir_prefix="${sym_dir} "; __AURORA_T_DIR="${sym_dir} ${__aurora_dir_text}"; }
    # shellcheck disable=SC2016
    __AURORA_S_DIR="\[\e[1;38;5;${__AURORA_C_DIR}m\]${dir_prefix}\${__aurora_dir_text}${r}"
    # shellcheck disable=SC2016
    __AURORA_S_DIR_BARE="\[\e[1;38;5;${__AURORA_C_DIR}m\]\${__aurora_dir_text}${r}"

    local git_prefix=""
    __AURORA_S_GIT="" __AURORA_S_GIT_BARE="" __AURORA_T_GIT=""
    if [[ -n "$__aurora_git_branch" ]]; then
        [[ -n "$sym_git" ]] && git_prefix="${sym_git} "
        # shellcheck disable=SC2016
        __AURORA_S_GIT=" ${f}on ${r}\[\e[38;5;${__AURORA_C_GIT}m\]${git_prefix}\${__aurora_git_branch}\${__aurora_git_flags}${r}"
        # shellcheck disable=SC2016
        __AURORA_S_GIT_BARE="\[\e[38;5;${__AURORA_C_GIT}m\]${git_prefix}\${__aurora_git_branch}\${__aurora_git_flags}${r}"
        __AURORA_T_GIT="${git_prefix}${__aurora_git_branch}${__aurora_git_flags}"
    fi

    __AURORA_S_VENV="" __AURORA_T_VENV=""
    if [[ -n "$__aurora_venv_name" ]]; then
        local vp=""
        [[ -n "$sym_venv" ]] && vp="${sym_venv} "
        # shellcheck disable=SC2016
        __AURORA_S_VENV="\[\e[38;5;${__AURORA_C_VENV}m\]${vp}\${__aurora_venv_name}${r}"
        __AURORA_T_VENV="${vp}${__aurora_venv_name}"
    fi

    __AURORA_S_JOBS="" __AURORA_T_JOBS=""
    if (( __aurora_job_count > 0 )); then
        local jp=""
        [[ -n "$sym_jobs" ]] && jp="${sym_jobs} "
        __AURORA_S_JOBS="\[\e[38;5;${__AURORA_C_JOBS}m\]${jp}${__aurora_job_count}${r}"
        __AURORA_T_JOBS="${jp}${__aurora_job_count}"
    fi

    __AURORA_S_TIME="" __AURORA_T_TIME=""
    if [[ -n "$__aurora_time_text" ]]; then
        # shellcheck disable=SC2016
        __AURORA_S_TIME="${f}\${__aurora_time_text}${r}"
        __AURORA_T_TIME="$__aurora_time_text"
    fi

    # Joined metadata string (used by powerline, bubbles, panel, underline)
    local -a meta_parts=()
    [[ -n "$__AURORA_T_VENV" ]]  && meta_parts+=("$__AURORA_T_VENV")
    [[ -n "$__AURORA_T_TIMER" ]] && meta_parts+=("$__AURORA_T_TIMER")
    [[ -n "$__AURORA_T_JOBS" ]]  && meta_parts+=("$__AURORA_T_JOBS")
    [[ -n "$__AURORA_T_TIME" ]]  && meta_parts+=("$__AURORA_T_TIME")
    __AURORA_T_META=""
    local mp
    for mp in "${meta_parts[@]}"; do
        [[ -n "$__AURORA_T_META" ]] && __AURORA_T_META+=" · "
        __AURORA_T_META+="$mp"
    done

    # Reusable pill segment arrays (used by powerline & bubbles)
    __AURORA_SEG_BG=() __AURORA_SEG_FG=() __AURORA_SEG_TXT=()
    if (( exit_code == 0 )); then
        __AURORA_SEG_BG+=("$__AURORA_P_OK_BG"); __AURORA_SEG_FG+=("$__AURORA_P_OK_FG")
    else
        __AURORA_SEG_BG+=("$__AURORA_P_ERR_BG"); __AURORA_SEG_FG+=("$__AURORA_P_ERR_FG")
    fi
    __AURORA_SEG_TXT+=(" ${__AURORA_T_EXIT} ")
    if [[ -n "$__AURORA_T_UH" ]]; then
        local u_bg="$__AURORA_P_USER_BG" u_fg="$__AURORA_P_USER_FG"
        [[ "$is_ssh" == true ]] && { u_bg="$__AURORA_C_SSH"; u_fg='255'; }
        __AURORA_SEG_BG+=("$u_bg"); __AURORA_SEG_FG+=("$u_fg"); __AURORA_SEG_TXT+=(" ${__AURORA_T_UH} ")
    fi
    # shellcheck disable=SC2016
    __AURORA_SEG_BG+=("$__AURORA_P_DIR_BG"); __AURORA_SEG_FG+=("$__AURORA_P_DIR_FG"); __AURORA_SEG_TXT+=(" \${__aurora_dir_text} ")
    if [[ -n "$__aurora_git_branch" ]]; then
        # shellcheck disable=SC2016
        __AURORA_SEG_BG+=("$__AURORA_P_GIT_BG"); __AURORA_SEG_FG+=("$__AURORA_P_GIT_FG"); __AURORA_SEG_TXT+=(" ${git_prefix}\${__aurora_git_branch}\${__aurora_git_flags} ")
    fi
    if [[ -n "$__AURORA_T_META" ]]; then
        __AURORA_SEG_BG+=("$__AURORA_P_META_BG"); __AURORA_SEG_FG+=("$__AURORA_P_META_FG"); __AURORA_SEG_TXT+=(" ${__AURORA_T_META} ")
    fi
}

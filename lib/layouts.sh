# Aurora v2.0 — 10 focused, theme-driven prompt layouts (one function each).
# Relies on lib/segments.sh having populated __AURORA_S_*, __AURORA_T_*, and __AURORA_SEG_*.

__aurora_layout_classic() {
    PS1="\n"
    PS1+="${__AURORA_CON_TOP}${__AURORA_R} "
    PS1+="${__AURORA_S_EXIT}"
    [[ -n "$__AURORA_S_TIMER" ]] && PS1+=" ${__AURORA_S_TIMER}"
    [[ -n "$__AURORA_S_UH" ]]    && PS1+=" ${__AURORA_F}───${__AURORA_R} ${__AURORA_S_UH}"
    PS1+=" ${__AURORA_F}in${__AURORA_R} ${__AURORA_S_DIR}"
    PS1+="${__AURORA_S_GIT}"
    [[ -n "$__AURORA_S_VENV" ]]  && PS1+=" ${__AURORA_S_VENV}"
    [[ -n "$__AURORA_S_JOBS" ]]  && PS1+=" ${__AURORA_S_JOBS}"
    [[ -n "$__AURORA_S_TIME" ]]  && PS1+=" ${__AURORA_S_TIME}"
    PS1+="\n${__AURORA_CON_BOT}${__AURORA_R}${__AURORA_ARROW}${__AURORA_R} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_compact() {
    PS1="${__AURORA_S_EXIT}"
    [[ -n "$__AURORA_S_UH" ]]       && PS1+=" ${__AURORA_S_UH}"
    PS1+=" ${__AURORA_S_DIR_BARE}"
    [[ -n "$__AURORA_S_GIT_BARE" ]] && PS1+=" ${__AURORA_F}(${__AURORA_R}${__AURORA_S_GIT_BARE}${__AURORA_F})${__AURORA_R}"
    [[ -n "$__AURORA_S_VENV" ]]     && PS1+=" ${__AURORA_S_VENV}"
    [[ -n "$__AURORA_S_JOBS" ]]     && PS1+=" ${__AURORA_S_JOBS}"
    [[ -n "$__AURORA_S_TIMER" ]]    && PS1+=" ${__AURORA_S_TIMER}"
    [[ -n "$__AURORA_S_TIME" ]]     && PS1+=" ${__AURORA_S_TIME}"
    PS1+=" ${__AURORA_SINGLE_ARROW} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_minimal() {
    PS1="\n${__AURORA_S_DIR_BARE}"
    if [[ -n "$__aurora_git_branch" ]]; then
        # shellcheck disable=SC2016
        PS1+=" \[\e[38;5;${__AURORA_C_GIT}m\]\${__aurora_git_branch}\${__aurora_git_flags}${__AURORA_R}"
    fi
    if [[ -n "$__aurora_venv_name" ]]; then
        # shellcheck disable=SC2016
        PS1+=" \[\e[38;5;${__AURORA_C_VENV}m\](\${__aurora_venv_name})${__AURORA_R}"
    fi
    if [[ -n "$__aurora_last_duration" && "$AURORA_SHOW_TIMER" == true ]]; then
        # shellcheck disable=SC2016
        PS1+=" \[\e[38;5;${__AURORA_C_GOLD}m\]\${__aurora_last_duration}${__AURORA_R}"
    fi
    if (( __AURORA_EXIT_CODE != 0 )) && [[ "$AURORA_SHOW_EXIT_CODE" == true ]]; then
        PS1+=" \[\e[1;38;5;${__AURORA_C_ERR}m\]${__AURORA_EXIT_CODE}${__AURORA_R}"
    fi
    PS1+="\n${__AURORA_SINGLE_ARROW} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_powerline() {
    __aurora_pl_glyphs
    local pl_line="" i last=$(( ${#__AURORA_SEG_BG[@]} - 1 ))
    [[ -n "$__AURORA_PL_OPEN" ]] && pl_line+="\[\e[38;5;${__AURORA_SEG_BG[0]}m\]${__AURORA_PL_OPEN}"
    for (( i = 0; i <= last; i++ )); do
        pl_line+="\[\e[48;5;${__AURORA_SEG_BG[i]};38;5;${__AURORA_SEG_FG[i]}m\]${__AURORA_B}${__AURORA_SEG_TXT[i]}${__AURORA_R}"
        if (( i < last )); then
            [[ -n "$__AURORA_PL_SEP" ]] && pl_line+="\[\e[38;5;${__AURORA_SEG_BG[i]};48;5;${__AURORA_SEG_BG[i+1]}m\]${__AURORA_PL_SEP}"
        elif [[ -n "$__AURORA_PL_CLOSE" ]]; then
            pl_line+="\[\e[38;5;${__AURORA_SEG_BG[i]}m\]${__AURORA_PL_CLOSE}${__AURORA_R}"
        else
            pl_line+="${__AURORA_R}"
        fi
    done
    PS1="\n${pl_line}\n${__AURORA_SINGLE_ARROW} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_bubbles() {
    local bub_open="" bub_close=""
    if [[ "$AURORA_POWERLINE_SEP" == "round" ]]; then
        bub_open=$'\ue0b6'
        bub_close=$'\ue0b4'
    fi
    local bub_line="" i last=$(( ${#__AURORA_SEG_BG[@]} - 1 ))
    for (( i = 0; i <= last; i++ )); do
        (( i > 0 )) && bub_line+=" "
        [[ -n "$bub_open" ]] && bub_line+="\[\e[38;5;${__AURORA_SEG_BG[i]}m\]${bub_open}"
        bub_line+="\[\e[48;5;${__AURORA_SEG_BG[i]};38;5;${__AURORA_SEG_FG[i]}m\]${__AURORA_B}${__AURORA_SEG_TXT[i]}${__AURORA_R}"
        [[ -n "$bub_close" ]] && bub_line+="\[\e[38;5;${__AURORA_SEG_BG[i]}m\]${bub_close}${__AURORA_R}"
    done
    PS1="\n${bub_line}\n${__AURORA_SINGLE_ARROW} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_split() {
    local left_s="${__AURORA_S_EXIT}" left_p="$__AURORA_T_EXIT"
    [[ -n "$__AURORA_S_UH" ]]   && { left_s+=" ${__AURORA_S_UH}"; left_p+=" ${__AURORA_T_UH}"; }
    left_s+=" ${__AURORA_S_DIR}"; left_p+=" ${__AURORA_T_DIR}"
    [[ -n "$__AURORA_S_GIT" ]]  && { left_s+="$__AURORA_S_GIT"; left_p+=" on ${__AURORA_T_GIT}"; }
    [[ -n "$__AURORA_S_VENV" ]] && { left_s+=" ${__AURORA_S_VENV}"; left_p+=" ${__AURORA_T_VENV}"; }

    local right_s="" right_p=""
    [[ -n "$__AURORA_S_TIMER" ]] && { right_s+="$__AURORA_S_TIMER"; right_p+="$__AURORA_T_TIMER"; }
    if [[ -n "$__AURORA_S_JOBS" ]]; then
        [[ -n "$right_p" ]] && { right_s+="  "; right_p+="  "; }
        right_s+="$__AURORA_S_JOBS"; right_p+="$__AURORA_T_JOBS"
    fi
    if [[ -n "$__AURORA_S_TIME" ]]; then
        [[ -n "$right_p" ]] && { right_s+="  "; right_p+="  "; }
        right_s+="$__AURORA_S_TIME"; right_p+="$__AURORA_T_TIME"
    fi

    if [[ -n "$right_p" ]]; then
        local pad=$(( __AURORA_WIDTH - ${#left_p} - ${#right_p} - 2 ))
        if (( pad >= 3 )); then
            __aurora_repeat_char "$__AURORA_CON_FILL" "$pad"
            PS1="\n${left_s} ${__AURORA_F}${__AURORA_PAD}${__AURORA_R} ${right_s}\n${__AURORA_ARROW}${__AURORA_R} ${__AURORA_INPUT_SEQ}"
        else
            PS1="\n${left_s}  ${right_s}\n${__AURORA_ARROW}${__AURORA_R} ${__AURORA_INPUT_SEQ}"
        fi
    else
        PS1="\n${left_s}\n${__AURORA_ARROW}${__AURORA_R} ${__AURORA_INPUT_SEQ}"
    fi
}

__aurora_layout_panel() {
    local tl="╭" tr="╮" bl="╰" h="─" v="│"
    [[ "$AURORA_CONNECTOR_STYLE" == "sharp" ]] && { tl="┌"; tr="┐"; bl="└"; }

    local body_s="${__AURORA_S_EXIT}" body_p="$__AURORA_T_EXIT"
    [[ -n "$__AURORA_S_UH" ]]       && { body_s+=" ${__AURORA_ACC}${v}${__AURORA_R} ${__AURORA_S_UH}"; body_p+=" │ ${__AURORA_T_UH}"; }
    body_s+=" ${__AURORA_ACC}${v}${__AURORA_R} ${__AURORA_S_DIR}"; body_p+=" │ ${__AURORA_T_DIR}"
    [[ -n "$__AURORA_S_GIT_BARE" ]] && { body_s+=" ${__AURORA_ACC}${v}${__AURORA_R} ${__AURORA_S_GIT_BARE}"; body_p+=" │ ${__AURORA_T_GIT}"; }
    [[ -n "$__AURORA_T_META" ]]     && { body_s+=" ${__AURORA_ACC}${v}${__AURORA_R} ${__AURORA_F}${__AURORA_T_META}${__AURORA_R}"; body_p+=" │ ${__AURORA_T_META}"; }

    local inner_w=$(( __AURORA_WIDTH - 4 ))
    (( inner_w < ${#body_p} )) && inner_w=${#body_p}
    __aurora_repeat_char "$h" "$(( inner_w + 2 ))"; local top_bar="$__AURORA_PAD"
    __aurora_repeat_char " " "$(( inner_w - ${#body_p} ))"; local spaces="$__AURORA_PAD"

    PS1="\n${__AURORA_ACC}${tl}${top_bar}${tr}${__AURORA_R}"
    PS1+="\n${__AURORA_ACC}${v}${__AURORA_R} ${body_s}${spaces} ${__AURORA_ACC}${v}${__AURORA_R}"
    PS1+="\n${__AURORA_ACC}${bl}${h}${__AURORA_R}${__AURORA_ARROW}${__AURORA_R} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_tree() {
    local line1=""
    if [[ -n "$__AURORA_S_UH" ]]; then
        line1="$__AURORA_S_UH"
        [[ -n "$__AURORA_S_TIME" ]] && line1+=" ${__AURORA_F}·${__AURORA_R} ${__AURORA_S_TIME}"
    elif [[ -n "$__AURORA_S_TIME" ]]; then
        line1="$__AURORA_S_TIME"
    fi
    PS1="\n"
    if [[ -n "$line1" ]]; then
        PS1+="${__AURORA_CON_TOP}${__AURORA_R} ${line1}\n${__AURORA_CON_MID}${__AURORA_R} ${__AURORA_S_DIR}\n"
    else
        PS1+="${__AURORA_CON_TOP}${__AURORA_R} ${__AURORA_S_DIR}\n"
    fi
    local detail="" _seg
    [[ -n "$__AURORA_S_GIT_BARE" ]] && detail+="$__AURORA_S_GIT_BARE"
    for _seg in "$__AURORA_S_VENV" "$__AURORA_S_TIMER" "$__AURORA_S_JOBS"; do
        [[ -z "$_seg" ]] && continue
        [[ -n "$detail" ]] && detail+=" ${__AURORA_F}·${__AURORA_R} "
        detail+="$_seg"
    done
    [[ -n "$detail" ]] && PS1+="${__AURORA_CON_MID}${__AURORA_R} ${detail}\n"
    PS1+="${__AURORA_CON_BOT}${__AURORA_R}${__AURORA_S_EXIT} ${__AURORA_ARROW}${__AURORA_R} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_bracket() {
    local o="${__AURORA_F}[${__AURORA_R}" c="${__AURORA_F}]${__AURORA_R}"
    PS1="${o}${__AURORA_S_EXIT}${c}"
    [[ -n "$__AURORA_S_UH" ]]       && PS1+="${o}${__AURORA_S_UH}${c}"
    PS1+="${o}${__AURORA_S_DIR_BARE}${c}"
    [[ -n "$__AURORA_S_GIT_BARE" ]] && PS1+="${o}${__AURORA_S_GIT_BARE}${c}"
    [[ -n "$__AURORA_S_VENV" ]]     && PS1+="${o}${__AURORA_S_VENV}${c}"
    [[ -n "$__AURORA_S_JOBS" ]]     && PS1+="${o}${__AURORA_S_JOBS}${c}"
    [[ -n "$__AURORA_S_TIMER" ]]    && PS1+="${o}${__AURORA_S_TIMER}${c}"
    [[ -n "$__AURORA_S_TIME" ]]     && PS1+="${o}${__AURORA_S_TIME}${c}"
    local br_prompt="\[\e[1;38;5;${__AURORA_C_ARR2}m\]\$${__AURORA_R}"
    (( __AURORA_EXIT_CODE != 0 )) && br_prompt="\[\e[1;38;5;${__AURORA_C_ERR}m\]\$${__AURORA_R}"
    [[ "$AURORA_ARROW_STYLE" != "chevron" ]] && br_prompt="$__AURORA_SINGLE_ARROW"
    PS1+=" ${br_prompt} ${__AURORA_INPUT_SEQ}"
}

__aurora_layout_underline() {
    local hdr_s="" hdr_p=""
    [[ -n "$__AURORA_S_UH" ]]       && { hdr_s+="${__AURORA_S_UH}  "; hdr_p+="${__AURORA_T_UH}  "; }
    hdr_s+="$__AURORA_S_DIR_BARE"; hdr_p+="$__aurora_dir_text"
    [[ -n "$__AURORA_S_GIT_BARE" ]] && { hdr_s+="  ${__AURORA_S_GIT_BARE}"; hdr_p+="  ${__AURORA_T_GIT}"; }
    [[ -n "$__AURORA_T_META" ]]     && { hdr_s+="  ${__AURORA_F}${__AURORA_T_META}${__AURORA_R}"; hdr_p+="  ${__AURORA_T_META}"; }

    local rule_w="${#hdr_p}"
    (( rule_w < 24 )) && rule_w=24
    (( rule_w > __AURORA_WIDTH )) && rule_w="$__AURORA_WIDTH"
    __aurora_repeat_char "━" "$rule_w"
    PS1="\n${hdr_s}\n${__AURORA_ACC}${__AURORA_PAD}${__AURORA_R}\n${__AURORA_S_EXIT} ${__AURORA_SINGLE_ARROW} ${__AURORA_INPUT_SEQ}"
}

__aurora_render_layout() {
    __aurora_build_segments "$1" "$2"

    local layout="$AURORA_STYLE"
    case "$layout" in
        framed) layout="panel" ;;
        pure)   layout="minimal" ;;
    esac

    case "$layout" in
        compact)   __aurora_layout_compact ;;
        minimal)   __aurora_layout_minimal ;;
        powerline) __aurora_layout_powerline ;;
        bubbles)   __aurora_layout_bubbles ;;
        split)     __aurora_layout_split ;;
        panel)     __aurora_layout_panel ;;
        tree)      __aurora_layout_tree ;;
        bracket)   __aurora_layout_bracket ;;
        underline) __aurora_layout_underline ;;
        classic|*) __aurora_layout_classic ;;
    esac
}

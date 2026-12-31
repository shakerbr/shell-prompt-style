# Aurora v2.0 — Live interactive TUI configurator.
# Loaded on demand by `aurora config`.

__aurora_cycle_value() {
    local var_name="$1" dir="$2"
    shift 2
    local -a choices=("$@")
    local cur="${!var_name}"
    local i idx=0 len="${#choices[@]}"
    for (( i = 0; i < len; i++ )); do
        if [[ "${choices[i]}" == "$cur" ]]; then
            idx="$i"
            break
        fi
    done
    idx=$(( (idx + dir + len) % len ))
    printf -v "$var_name" '%s' "${choices[idx]}"
}

__aurora_toggle_bool() {
    local var_name="$1"
    if [[ "${!var_name}" == true ]]; then
        printf -v "$var_name" 'false'
    else
        printf -v "$var_name" 'true'
    fi
}

__aurora_config_tui() {
    if [[ ! -t 0 || ! -t 1 ]]; then
        echo "aurora config requires an interactive terminal." >&2
        return 1
    fi

    __aurora_list_themes

    local -a vars=(
        AURORA_STYLE AURORA_THEME AURORA_MODE AURORA_ARROW_STYLE
        AURORA_CONNECTOR_STYLE AURORA_POWERLINE_SEP AURORA_DIR_STYLE AURORA_TIME_FORMAT
        AURORA_BOLD_INPUT AURORA_INPUT_COLOR
        AURORA_SHOW_USER AURORA_SHOW_HOST AURORA_SHOW_TIME AURORA_SHOW_GIT
        AURORA_SHOW_GIT_STASH AURORA_SHOW_GIT_UPSTREAM AURORA_SHOW_TIMER AURORA_TIMER_THRESHOLD
        AURORA_SHOW_VENV AURORA_SHOW_JOBS AURORA_SHOW_SSH AURORA_SHOW_EXIT_CODE
    )
    local -a labels=(
        "Style (layout)" "Color Theme" "Appearance Mode" "Arrow Style"
        "Connector Style" "Powerline Sep" "Directory Style" "Time Format"
        "Bold Input" "Input Color (d:l)"
        "Show User" "Show Host" "Show Clock" "Show Git"
        "Show Git Stash" "Show Git Upstream" "Show Timer" "Timer Threshold (s)"
        "Show Venv/Conda" "Show Jobs" "Highlight SSH" "Show Exit Code"
    )
    local -a kinds=(
        style theme mode arrow
        conn plsep dir time
        bool text
        bool bool bool bool
        bool bool bool text
        bool bool bool bool
    )
    local -A snapshot=()
    local v
    for v in "${vars[@]}"; do
        snapshot["$v"]="${!v}"
    done

    local selected=0 count="${#vars[@]}" dirty=false scroll=0
    local preview_bg="auto" preview_exit="ok" status_msg=""

    __aurora_tui_cleanup() {
        printf '\e[?25h\e[?1049l\e[0m'
        stty echo icanon 2>/dev/null || true
    }
    trap '__aurora_tui_cleanup; trap - INT TERM EXIT' INT TERM EXIT

    printf '\e[?1049h\e[?25l'

    local key seq
    while true; do
        local p_light=false
        case "$preview_bg" in
            light) p_light=true ;;
            dark)  p_light=false ;;
            auto)  __aurora_is_light && p_light=true ;;
        esac

        local p_code=0
        [[ "$preview_exit" == "err" ]] && p_code=127

        local esc=$'\e'
        local bg_label="dark"
        [[ "$p_light" == true ]] && bg_label="light"
        local p_bg_seq="${esc}[48;5;235m"
        [[ "$p_light" == true ]] && p_bg_seq="${esc}[48;5;255m"
        local preview_block="" preview_lines=0 _l
        if [[ "$preview_exit" == "both" ]]; then
            __aurora_render_sample 0 "$p_light" "git status"
            while IFS= read -r _l; do
                preview_block+="${p_bg_seq}  ${_l}${esc}[K${esc}[0m"$'\n'
                (( preview_lines++ ))
            done <<< "$__aurora_rendered_sample"
            preview_block+="${p_bg_seq}${esc}[K${esc}[0m"$'\n'
            (( preview_lines++ ))
            __aurora_render_sample 127 "$p_light" "bad_cmd"
            while IFS= read -r _l; do
                preview_block+="${p_bg_seq}  ${_l}${esc}[K${esc}[0m"$'\n'
                (( preview_lines++ ))
            done <<< "$__aurora_rendered_sample"
        else
            __aurora_render_sample "$p_code" "$p_light" "git status"
            while IFS= read -r _l; do
                preview_block+="${p_bg_seq}  ${_l}${esc}[K${esc}[0m"$'\n'
                (( preview_lines++ ))
            done <<< "$__aurora_rendered_sample"
        fi

        local term_rows="${LINES:-24}"
        [[ "$term_rows" =~ ^[0-9]+$ ]] || term_rows=24
        local chrome_rows=$(( preview_lines + 7 ))
        local view_rows=$(( term_rows - chrome_rows ))
        (( view_rows < 5 )) && view_rows=5
        (( view_rows > count )) && view_rows="$count"
        if (( selected < scroll )); then
            scroll="$selected"
        elif (( selected >= scroll + view_rows )); then
            scroll=$(( selected - view_rows + 1 ))
        fi

        local buf="${esc}[H"
        local title_flag=""
        [[ "$dirty" == true ]] && title_flag=" ${esc}[33m(unsaved)${esc}[0m"
        buf+="${esc}[1;35m  ✨ Aurora v2.0 Configurator${esc}[0m${title_flag}${esc}[K"$'\n'
        buf+="${esc}[2m  ────────────────────────────────────────────────────────────────${esc}[0m${esc}[K"$'\n'
        buf+="  ${esc}[2mLIVE PREVIEW [${bg_label} · ${preview_exit}]:${esc}[0m${esc}[K"$'\n'
        buf+="$preview_block"
        buf+="${esc}[2m  ────────────────────────────────────────────────────────────────${esc}[0m${esc}[K"$'\n'

        local end=$(( scroll + view_rows ))
        (( end > count )) && end="$count"
        local i vn val disp row_line
        for (( i = scroll; i < end; i++ )); do
            vn="${vars[i]}"
            val="${!vn}"
            disp="$val"
            [[ -z "$disp" ]] && disp="(off)"
            if (( i == selected )); then
                printf -v row_line '  %s[1;36m▸ %-20s%s[0m %s[1;7m %s %s[0m%s[K\n' "$esc" "${labels[i]}" "$esc" "$esc" "$disp" "$esc" "$esc"
            elif [[ "$val" == true ]]; then
                printf -v row_line '    %-20s %s[32m● true%s[0m%s[K\n' "${labels[i]}" "$esc" "$esc" "$esc"
            elif [[ "$val" == false ]]; then
                printf -v row_line '    %-20s %s[2m○ false%s[0m%s[K\n' "${labels[i]}" "$esc" "$esc" "$esc"
            else
                printf -v row_line '    %-20s %s[33m%s%s[0m%s[K\n' "${labels[i]}" "$esc" "$disp" "$esc" "$esc"
            fi
            buf+="$row_line"
        done

        local scroll_hint=""
        (( scroll > 0 || end < count )) && scroll_hint="  ($(( scroll + 1 ))-${end}/${count})"
        buf+="${esc}[2m  ────────────────────────────────────────────────────────────────${esc}[0m${esc}[K"$'\n'
        buf+="  ${esc}[1m↑↓/jk${esc}[0m move  ${esc}[1m←→/hl/Space${esc}[0m change  ${esc}[1md${esc}[0m bg(${preview_bg})  ${esc}[1mp${esc}[0m exit(${preview_exit})  ${esc}[1ms${esc}[0m save  ${esc}[1mr${esc}[0m revert  ${esc}[1mq${esc}[0m quit${esc}[2m${scroll_hint}${esc}[0m${esc}[K"$'\n'
        if [[ -n "$status_msg" ]]; then
            buf+="  ${esc}[32m${status_msg}${esc}[0m${esc}[K"$'\n'
        else
            buf+="${esc}[K"$'\n'
        fi
        buf+="${esc}[J"

        printf '%s' "$buf"
        status_msg=""

        IFS= read -rsn1 key || break
        if [[ "$key" == $'\e' ]]; then
            IFS= read -rsn2 -t 0.05 seq || seq=""
            key+="$seq"
        fi

        local cur_var="${vars[selected]}"
        local cur_kind="${kinds[selected]}"
        local delta=0

        case "$key" in
            $'\e[A'|k|K) (( selected = (selected - 1 + count) % count )) ;;
            $'\e[B'|j|J) (( selected = (selected + 1) % count )) ;;
            $'\e[C'|l|L|" ") delta=1 ;;
            $'\e[D'|h|H) delta=-1 ;;
            ""|$'\n')
                if [[ "$cur_kind" == "text" ]]; then
                    printf '\e[?25h'
                    printf '\n  \e[1mNew value for %s\e[0m (current: %s): ' "${labels[selected]}" "${!cur_var}"
                    local new_val=""
                    IFS= read -r new_val || true
                    printf '\e[?25l'
                    printf -v "$cur_var" '%s' "$new_val"
                    dirty=true
                    status_msg="Updated ${labels[selected]}."
                else
                    delta=1
                fi
                ;;
            d|D)
                case "$preview_bg" in
                    auto)  preview_bg="dark" ;;
                    dark)  preview_bg="light" ;;
                    light) preview_bg="auto" ;;
                esac
                ;;
            p|P)
                case "$preview_exit" in
                    ok)   preview_exit="err" ;;
                    err)  preview_exit="both" ;;
                    both) preview_exit="ok" ;;
                esac
                ;;
            s|S)
                __aurora_save_config
                for v in "${vars[@]}"; do
                    snapshot["$v"]="${!v}"
                done
                dirty=false
                status_msg="Saved to $(__aurora_config_path) — active immediately!"
                ;;
            r|R)
                for v in "${vars[@]}"; do
                    printf -v "$v" '%s' "${snapshot[$v]}"
                done
                dirty=false
                status_msg="Reverted unsaved changes."
                ;;
            q|Q|$'\e')
                if [[ "$dirty" == true ]]; then
                    printf '\e[?25h'
                    printf '\n  \e[33mUnsaved changes. Save before quitting? [y/N/c]: \e[0m'
                    local ans=""
                    IFS= read -rsn1 ans || true
                    printf '\e[?25l'
                    case "$ans" in
                        y|Y) __aurora_save_config; break ;;
                        c|C) continue ;;
                        *)
                            for v in "${vars[@]}"; do
                                printf -v "$v" '%s' "${snapshot[$v]}"
                            done
                            break
                            ;;
                    esac
                fi
                break
                ;;
        esac

        if (( delta != 0 )); then
            case "$cur_kind" in
                style) __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_STYLES[@]}" ;;
                theme) __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_AVAILABLE_THEMES[@]}" ;;
                mode)  __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_MODES[@]}" ;;
                arrow) __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_ARROWS[@]}" ;;
                conn)  __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_CONNECTORS[@]}" ;;
                plsep) __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_PL_SEPS[@]}" ;;
                dir)   __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_DIRS[@]}" ;;
                time)  __aurora_cycle_value "$cur_var" "$delta" "${__AURORA_OPT_TIMES[@]}" ;;
                bool)  __aurora_toggle_bool "$cur_var" ;;
                text)
                    if [[ "$cur_var" == "AURORA_TIMER_THRESHOLD" ]]; then
                        local t="${!cur_var}"
                        [[ "$t" =~ ^[0-9]+$ ]] || t=3
                        t=$(( t + delta ))
                        (( t < 0 )) && t=0
                        AURORA_TIMER_THRESHOLD="$t"
                    else
                        continue
                    fi
                    ;;
            esac
            dirty=true
        fi
    done

    __aurora_tui_cleanup
    trap - INT TERM EXIT
}

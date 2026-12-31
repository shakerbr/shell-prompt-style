#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AURORA_FILE="$REPO_ROOT/aurora.sh"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

assert_contains() {
    local haystack="$1" needle="$2" label="$3"
    [[ "$haystack" == *"$needle"* ]] || fail "$label (expected '$needle' in '$haystack')"
}

assert_eq() {
    local got="$1" want="$2" label="$3"
    [[ "$got" == "$want" ]] || fail "$label (got '$got', want '$want')"
}

# 1. Syntax check every script and theme file
for f in "$REPO_ROOT/aurora.sh" "$REPO_ROOT/bashrc" "$REPO_ROOT/install.sh" "$REPO_ROOT/bin/aurora" "$REPO_ROOT"/lib/*.sh "$REPO_ROOT"/themes/*.theme "$REPO_ROOT/tests/smoke.sh"; do
    bash -n "$f"
done

# 2. Lazy-load check: CLI/TUI modules are NOT loaded at shell startup
lazy_out="$(bash -c '
    source "$1"
    printf "%s|%s" \
        "$(declare -F __aurora_dispatch >/dev/null && echo loaded || echo lazy)" \
        "$(declare -F __aurora_config_tui >/dev/null && echo loaded || echo lazy)"
' _ "$AURORA_FILE")"
assert_eq "$lazy_out" "lazy|lazy" "CLI and TUI should be lazy-loaded"

# 3. All 10 distinct styles x 2 modes x 6 built-in themes + legacy aliases & fallback
for style in classic compact minimal powerline bubbles split panel tree bracket underline framed pure nonexistent-style; do
    for mode in dark light; do
        for theme in aurora dracula cyberpunk forest ocean mono nonexistent-theme; do
            out="$(AURORA_STYLE="$style" AURORA_MODE="$mode" AURORA_THEME="$theme" COLUMNS=100 bash -c '
                source "$1"
                __aurora_build_prompt
                printf "%s" "${PS1@P}"
            ' _ "$AURORA_FILE")"
            [[ -n "$out" ]] || fail "empty prompt for $style/$mode/$theme"
        done
    done
done

# 4. Powerline separators, arrows, connectors
for sep in flat arrow round slant nonexistent-sep; do
    out="$(AURORA_STYLE=powerline AURORA_POWERLINE_SEP="$sep" AURORA_MODE=dark bash -c '
        source "$1"; __aurora_build_prompt; printf "%s" "${PS1@P}"
    ' _ "$AURORA_FILE")"
    [[ -n "$out" ]] || fail "empty powerline prompt for sep=$sep"
done

for arrow in chevron arrow lambda dollar rocket minimal nonexistent-arrow; do
    out="$(AURORA_MODE=dark AURORA_ARROW_STYLE="$arrow" bash -c '
        source "$1"; __aurora_build_prompt; printf "%s" "${PS1@P}"
    ' _ "$AURORA_FILE")"
    [[ -n "$out" ]] || fail "empty prompt for arrow=$arrow"
done

for conn in rounded sharp dots dashes none nonexistent-conn; do
    out="$(AURORA_MODE=dark AURORA_CONNECTOR_STYLE="$conn" bash -c '
        source "$1"; __aurora_build_prompt; printf "%s" "${PS1@P}"
    ' _ "$AURORA_FILE")"
    [[ -n "$out" ]] || fail "empty prompt for connector=$conn"
done

# 5. Backward-compat `bashrc` shim works
shim_out="$(AURORA_MODE=dark bash -c '
    source "$1"; __aurora_build_prompt; printf "%s" "${PS1@P}"
' _ "$REPO_ROOT/bashrc")"
assert_contains "$shim_out" "❯" "bashrc compatibility shim renders prompt"

# 6. Directory styles & HOME prefix collision safety
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

FAKE_HOME="$TMP_DIR/user"
FAKE_SIMILAR="$TMP_DIR/user2/proj"
FAKE_DEEP="$FAKE_HOME/.config/my-app/src"
mkdir -p "$FAKE_SIMILAR" "$FAKE_DEEP"

out_similar="$(HOME="$FAKE_HOME" AURORA_MODE=dark AURORA_DIR_STYLE=full bash -c '
    cd "$2"; source "$1"; __aurora_format_dir; printf "%s" "$__aurora_dir_text"
' _ "$AURORA_FILE" "$FAKE_SIMILAR")"
assert_eq "$out_similar" "$FAKE_SIMILAR" "HOME prefix collision should not turn /user2 into ~2"

out_trunc="$(HOME="$FAKE_HOME" AURORA_MODE=dark AURORA_DIR_STYLE=truncate bash -c '
    cd "$2"; source "$1"; __aurora_format_dir; printf "%s" "$__aurora_dir_text"
' _ "$AURORA_FILE" "$FAKE_DEEP")"
# shellcheck disable=SC2088
assert_eq "$out_trunc" "~/.c/m/src" "truncate should preserve dot prefix"

out_base="$(HOME="$FAKE_HOME" AURORA_MODE=dark AURORA_DIR_STYLE=basename bash -c '
    cd "$2"; source "$1"; __aurora_format_dir; printf "%s" "$__aurora_dir_text"
' _ "$AURORA_FILE" "$FAKE_DEEP")"
assert_eq "$out_base" "src" "basename dir style"

# 7. Safe promptvars handling (no command execution from path)
WEIRD_DIR="$TMP_DIR/\$(touch $TMP_DIR/pwned)"
mkdir -p "$WEIRD_DIR"
bash -c '
    cd "$2"; source "$1"; __aurora_build_prompt; printf "%s" "${PS1@P}" >/dev/null
' _ "$AURORA_FILE" "$WEIRD_DIR"
[[ ! -e "$TMP_DIR/pwned" ]] || fail "command substitution in directory name executed"

# 8. Input color validation (dark:light, valid 0-255, rejects invalid, honors explicit "")
res_dark="$(AURORA_MODE=dark AURORA_INPUT_COLOR="183:27" bash -c '
    source "$1"; __aurora_resolve_input_color false; printf "%s" "$__AURORA_INPUT_CODE"
' _ "$AURORA_FILE")"
assert_eq "$res_dark" "183" "input color dark"

res_light="$(AURORA_MODE=light AURORA_INPUT_COLOR="183:27" bash -c '
    source "$1"; __aurora_resolve_input_color true; printf "%s" "$__AURORA_INPUT_CODE"
' _ "$AURORA_FILE")"
assert_eq "$res_light" "27" "input color light"

for bad in "" "183" "183:" ":27" "1:2:3" "abc:27" "256:10" "-1:10"; do
    res_bad="$(AURORA_MODE=dark AURORA_INPUT_COLOR="$bad" bash -c '
        source "$1"; __aurora_resolve_input_color false; printf "%s" "$__AURORA_INPUT_CODE"
    ' _ "$AURORA_FILE")"
    assert_eq "$res_bad" "" "invalid input color '$bad' should resolve empty"
done

# 9. Auto-detection fallback when dconf/gsettings absent
# shellcheck disable=SC2016
res_fallback_dark="$(PATH="" AURORA_MODE=auto COLORFGBG="" "$BASH" -c '
    source "$1"; __aurora_is_light && echo light || echo dark
' _ "$AURORA_FILE")"
assert_eq "$res_fallback_dark" "dark" "fallback without DE tools should be dark"

# shellcheck disable=SC2016
res_cfgbg_light="$(PATH="" AURORA_MODE=auto COLORFGBG="0;15" "$BASH" -c '
    source "$1"; __aurora_is_light && echo light || echo dark
' _ "$AURORA_FILE")"
assert_eq "$res_cfgbg_light" "light" "COLORFGBG light detection"

# shellcheck disable=SC2016
res_cfgbg_dark="$(PATH="" AURORA_MODE=auto COLORFGBG="15;0" "$BASH" -c '
    source "$1"; __aurora_is_light && echo light || echo dark
' _ "$AURORA_FILE")"
assert_eq "$res_cfgbg_dark" "dark" "COLORFGBG dark detection"

# 10. Pluggable custom user theme + path-traversal safety
USER_THEMES="$TMP_DIR/themes"
mkdir -p "$USER_THEMES"
cat > "$USER_THEMES/sunset.theme" <<'EOF'
__AURORA_C_USER='208' __AURORA_C_HOST='214' __AURORA_C_DIR='203'
__AURORA_C_GIT='220'  __AURORA_C_TIME='245' __AURORA_C_VENV='215'
__AURORA_C_SSH='196'  __AURORA_C_JOBS='208' __AURORA_C_OK='214'
__AURORA_C_ERR='196'  __AURORA_C_GOLD='220' __AURORA_C_FAINT='240'
__AURORA_C_ARR1='202' __AURORA_C_ARR2='208' __AURORA_C_ARR3='214'
__AURORA_ACCENT='208'
__AURORA_P_OK_BG='214'   __AURORA_P_OK_FG='234'
__AURORA_P_ERR_BG='196'  __AURORA_P_ERR_FG='255'
__AURORA_P_USER_BG='202' __AURORA_P_USER_FG='255'
__AURORA_P_DIR_BG='203'  __AURORA_P_DIR_FG='255'
__AURORA_P_GIT_BG='220'  __AURORA_P_GIT_FG='234'
__AURORA_P_META_BG='238' __AURORA_P_META_FG='252'
EOF
custom_out="$(AURORA_THEMES_DIR="$USER_THEMES" AURORA_THEME=sunset AURORA_MODE=dark bash -c '
    source "$1"; __aurora_load_theme false; printf "%s|%s" "$__AURORA_C_USER" "$__AURORA_ACCENT"
' _ "$AURORA_FILE")"
assert_eq "$custom_out" "208|208" "custom user theme loaded"

themes_with_custom="$(AURORA_THEMES_DIR="$USER_THEMES" AURORA_MODE=dark bash "$AURORA_FILE" preview themes)"
assert_contains "$themes_with_custom" "sunset" "custom user theme listed in theme gallery"

# 11. Git status parsing (branch, dirty, staged, untracked, stash)
REPO="$TMP_DIR/repo"
mkdir -p "$REPO"
git -C "$REPO" init -q -b main
git -C "$REPO" config user.email "test@example.com"
git -C "$REPO" config user.name "Test"
echo "a" > "$REPO/tracked.txt"
git -C "$REPO" add tracked.txt
git -C "$REPO" commit -qm "init"
echo "b" > "$REPO/tracked.txt"
git -C "$REPO" stash push -qm "s1"
echo "c" > "$REPO/tracked.txt"
echo "s" > "$REPO/staged.txt"
git -C "$REPO" add staged.txt
echo "u" > "$REPO/untracked.txt"

git_out="$(AURORA_STYLE=classic AURORA_MODE=dark AURORA_SHOW_GIT=true AURORA_SHOW_GIT_STASH=true bash -c '
    cd "$2"; source "$1"; __aurora_build_prompt
    printf "%s\n%s\n%s" "$__aurora_git_branch" "$__aurora_git_flags" "${PS1@P}"
' _ "$AURORA_FILE" "$REPO")"
assert_contains "$git_out" "main" "git branch"
assert_contains "$git_out" "✎" "git dirty flag"
assert_contains "$git_out" "●" "git staged flag"
assert_contains "$git_out" "+" "git untracked flag"
assert_contains "$git_out" "≡1" "git stash count"
git_plain="$(printf "%s" "$git_out" | sed -E $'s/\x1b\\[[0-9;]*m//g')"
assert_contains "$git_plain" "repo on ⎇ main" "single space after git icon and before 'on'"

# 12. PROMPT_COMMAND preservation (string + array) and exit code preservation
pc_out="$(bash -c '
    existing_hook() { :; }
    PROMPT_COMMAND="existing_hook"
    source "$1"
    source "$1"
    count=$(printf "%s" "$PROMPT_COMMAND" | grep -o "__aurora_build_prompt" | wc -l)
    (exit 42)
    __aurora_build_prompt
    rc=$?
    printf "count=%s rc=%s has_existing=%s" "$count" "$rc" "$([[ "$PROMPT_COMMAND" == *existing_hook* ]] && echo yes || echo no)"
' _ "$AURORA_FILE")"
assert_eq "$pc_out" "count=1 rc=42 has_existing=yes" "PROMPT_COMMAND chaining and exit code preservation"

if (( BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 1) )); then
    pca_out="$(bash -c '
        existing_hook() { :; }
        PROMPT_COMMAND=(existing_hook)
        source "$1"
        source "$1"
        printf "%s|%s" "${#PROMPT_COMMAND[@]}" "${PROMPT_COMMAND[0]}:${PROMPT_COMMAND[1]}"
    ' _ "$AURORA_FILE")"
    assert_eq "$pca_out" "3|__aurora_build_prompt:existing_hook" "array PROMPT_COMMAND chaining and idempotency"
fi

# 13. DEBUG trap chaining via top-level PROMPT_COMMAND init, idempotency, and timer-off safety
trap_out="$(bash -c '
    my_debug() { :; }
    trap "my_debug" DEBUG
    source "$1"
    source "$1"
    eval "$PROMPT_COMMAND"
    eval "$PROMPT_COMMAND"
    trap -p DEBUG
' _ "$AURORA_FILE")"
assert_contains "$trap_out" "__aurora_timer_start" "DEBUG trap keeps aurora timer"
assert_contains "$trap_out" "my_debug" "DEBUG trap preserves existing handler"
trap_count="$(printf "%s" "$trap_out" | grep -o "__aurora_timer_start" | wc -l)"
assert_eq "$trap_count" "1" "DEBUG trap chaining is idempotent"

timer_off_out="$(AURORA_SHOW_TIMER=false bash -c '
    source "$1"; eval "$PROMPT_COMMAND"; trap -p DEBUG
' _ "$AURORA_FILE")"
assert_eq "$timer_off_out" "" "AURORA_SHOW_TIMER=false should not install DEBUG trap"

# 14. Config file save/reload round-trip, CLI gallery, doctor, and bin/aurora executable
CFG="$TMP_DIR/config"
AURORA_CONFIG_FILE="$CFG" bash -c '
    source "$1"
    aurora style powerline >/dev/null
    aurora theme ocean >/dev/null
    aurora mode dark >/dev/null
' _ "$AURORA_FILE"
[[ -f "$CFG" ]] || fail "config file was not created"
roundtrip="$(AURORA_CONFIG_FILE="$CFG" bash -c '
    source "$1"; printf "%s|%s|%s" "$AURORA_STYLE" "$AURORA_THEME" "$AURORA_MODE"
' _ "$AURORA_FILE")"
assert_eq "$roundtrip" "powerline|ocean|dark" "config save/reload round-trip"

preview_out="$(AURORA_MODE=dark bash "$REPO_ROOT/bin/aurora" preview)"
for style in classic compact minimal powerline bubbles split panel tree bracket underline; do
    assert_contains "$preview_out" "$style" "preview gallery includes $style"
done

doctor_out="$(AURORA_MODE=dark bash "$REPO_ROOT/bin/aurora" doctor)"
assert_contains "$doctor_out" "Bash:" "doctor checks Bash"
assert_contains "$doctor_out" "Mode:" "doctor checks mode"
assert_contains "$doctor_out" "Themes" "doctor lists themes"

# 15. PTY smoke test for interactive `aurora config` TUI
if command -v python3 &>/dev/null; then
    TUI_CFG="$TMP_DIR/tui_config"
    python3 - "$AURORA_FILE" "$TUI_CFG" <<'PY'
import os, pty, select, subprocess, sys, time

aurora_file, cfg_file = sys.argv[1], sys.argv[2]
master, slave = pty.openpty()
env = dict(os.environ, AURORA_CONFIG_FILE=cfg_file, TERM="xterm-256color", LINES="24", COLUMNS="90")
proc = subprocess.Popen(
    ["bash", aurora_file, "config"],
    stdin=slave, stdout=slave, stderr=slave, env=env, close_fds=True,
)
os.close(slave)

def drain(timeout=0.35):
    chunks = []
    end = time.time() + timeout
    while time.time() < end:
        r, _, _ = select.select([master], [], [], 0.05)
        if r:
            try:
                data = os.read(master, 65536)
                if not data:
                    break
                chunks.append(data)
            except OSError:
                break
    return b"".join(chunks)

out = drain(0.5)
for seq in [b"l", b"j", b"l", b"d", b"p", b"s", b"q"]:
    os.write(master, seq)
    out += drain(0.2)

rc = proc.wait(timeout=3)
os.close(master)
text = out.decode("utf-8", errors="replace")
assert rc == 0, f"TUI exited with {rc}"
assert "invalid indirect expansion" not in text, f"indirect expansion error in TUI: {text!r}"
assert "bad substitution" not in text, f"bad substitution in TUI: {text!r}"
assert "Aurora v2.0 Configurator" in text, "TUI title missing"
assert "Saved to" in text, "TUI save confirmation missing"
assert os.path.exists(cfg_file), "TUI did not write config file"
cfg_text = open(cfg_file).read()
assert "AURORA_STYLE=compact" in cfg_text, f"expected compact style saved, got: {cfg_text}"
assert "AURORA_THEME=" in cfg_text, f"expected theme saved, got: {cfg_text}"
PY
fi

# 16. Installer / uninstaller smoke test against isolated HOME (including --bin)
INST_HOME="$TMP_DIR/inst_home"
mkdir -p "$INST_HOME"
printf 'export FOO=bar\n' > "$INST_HOME/.bashrc"
HOME="$INST_HOME" bash "$REPO_ROOT/install.sh" install --bin >/dev/null
assert_contains "$(cat "$INST_HOME/.bashrc")" "aurora.sh" "install adds aurora.sh source line"
assert_contains "$(cat "$INST_HOME/.bashrc")" "export FOO=bar" "install preserves existing .bashrc"
[[ -L "$INST_HOME/.local/bin/aurora" ]] || fail "install --bin did not create symlink"
HOME="$INST_HOME" bash "$REPO_ROOT/install.sh" uninstall >/dev/null
[[ "$(cat "$INST_HOME/.bashrc")" != *"aurora.sh"* ]] || fail "uninstall did not remove source line"
[[ ! -L "$INST_HOME/.local/bin/aurora" ]] || fail "uninstall did not remove bin symlink"
assert_contains "$(cat "$INST_HOME/.bashrc")" "export FOO=bar" "uninstall preserves existing .bashrc"

echo "PASS: all Aurora v2.0 smoke tests succeeded"

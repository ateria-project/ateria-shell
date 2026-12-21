#!/bin/sh
# Tests the configuration manager and the Matugen launcher. Run from anywhere:
#   sh tests/test_config_manager.sh
set -u

root_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
config_tool=$root_dir/tools/ateria-config
matugen_tool=$root_dir/tools/ateria-matugen
foot_colors=$root_dir/configs/foot/ateria/apply-colors

passed=0
failed=0
tmp=

cleanup() {
    if [ -n "$tmp" ]; then
        rm -rf -- "$tmp"
    fi
}
trap cleanup EXIT HUP INT TERM

ok() {
    passed=$((passed + 1))
    printf 'ok - %s\n' "$1"
}

not_ok() {
    failed=$((failed + 1))
    printf 'not ok - %s\n' "$1"
}

check() { # description, actual, expected
    if [ "$2" = "$3" ]; then
        ok "$1"
    else
        not_ok "$1"
        printf '  expected: %s\n  actual:   %s\n' "$3" "$2"
    fi
}

check_contains() { # description, text, needle
    case $2 in
        *"$3"*) ok "$1" ;;
        *)
            not_ok "$1"
            printf '  missing: %s\n  in:      %s\n' "$3" "$2"
            ;;
    esac
}

check_not_contains() { # description, text, needle
    case $2 in
        *"$3"*)
            not_ok "$1"
            printf '  unexpected: %s\n' "$3"
            ;;
        *) ok "$1" ;;
    esac
}

check_file() { # description, path
    if [ -f "$2" ]; then
        ok "$1"
    else
        not_ok "$1"
        printf '  missing file: %s\n' "$2"
    fi
}

check_no_file() { # description, path
    if [ -e "$2" ] || [ -L "$2" ]; then
        not_ok "$1"
        printf '  unexpected file: %s\n' "$2"
    else
        ok "$1"
    fi
}

setup() {
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/ateria-config-test.XXXXXX")
    config_home=$tmp/config
    state_home=$tmp/state
    bin_dir=$tmp/bin
    mkdir -p "$bin_dir"

    cat > "$bin_dir/niri" <<'SCRIPT'
#!/bin/sh
if [ "$1" = validate ] && [ -n "${FAKE_NIRI_FAIL:-}" ]; then
    echo 'deliberate validation failure' >&2
    exit 1
fi
exit 0
SCRIPT
    chmod +x "$bin_dir/niri"

    cat > "$bin_dir/fish" <<'SCRIPT'
#!/bin/sh
if [ "$1" = -n ]; then
    shift
    for path do
        if [ ! -f "$path" ]; then
            echo "missing validation input: $path" >&2
            exit 1
        fi
    done
fi
exit 0
SCRIPT
    chmod +x "$bin_dir/fish"

    cat > "$bin_dir/foot" <<'SCRIPT'
#!/bin/sh
if [ "$1" = --check-config ]; then
    config=$3
    while IFS= read -r line; do
        case $line in
            include=*)
                path=$(printf '%s\n' "$line" | cut -d= -f2-)
                [ -f "$path" ] || { echo "missing include: $path" >&2; exit 1; }
                ;;
        esac
    done < "$config"
fi
exit 0
SCRIPT
    chmod +x "$bin_dir/foot"

    for command in kitty matugen pkill; do
        if [ "$command" = pkill ]; then
            exit_code=1
        else
            exit_code=0
        fi
        printf '#!/bin/sh\nexit %s\n' "$exit_code" > "$bin_dir/$command"
        chmod +x "$bin_dir/$command"
    done

    export XDG_CONFIG_HOME=$config_home
    export XDG_STATE_HOME=$state_home
    export ATERIA_SOURCE_ROOT=$root_dir
    PATH=$bin_dir:$PATH
    export PATH
    unset FAKE_NIRI_FAIL || true
}

teardown() {
    rm -rf -- "$tmp"
    tmp=
}

# Run the configuration manager non-interactively and capture its output.
run_tool() {
    tool_status=0
    tool_output=$("$config_tool" "$@" </dev/null 2>&1) || tool_status=$?
}

test_install_backs_up_existing_config_and_uninstall_restores_it() {
    setup
    existing=$config_home/niri/config.kdl
    mkdir -p "$(dirname -- "$existing")"
    printf '// existing user config\n' > "$existing"

    run_tool install niri --yes
    check "niri install succeeds" "$tool_status" 0
    check_contains "installed config includes colors" \
        "$(cat "$existing")" 'include "./ateria/colors.kdl"'
    check_file "defaults installed" "$config_home/niri/ateria/defaults.kdl"
    check_file "applications seeded" "$config_home/niri/applications.kdl"
    check_file "user config seeded" "$config_home/niri/user-config.kdl"
    check_file "colors generated" "$config_home/niri/ateria/colors.kdl"

    backup=$(sed -n 's/^ *"backup": "\([^"]*\)".*/\1/p' \
        "$state_home/ateria/configs.json" | head -n 1)
    check_file "backup manifest written" "$backup/backup.json"

    run_tool uninstall niri --yes
    check "niri uninstall succeeds" "$tool_status" 0
    check "original config restored" "$(cat "$existing")" '// existing user config'
    check_no_file "defaults removed" "$config_home/niri/ateria/defaults.kdl"
    check_file "applications kept" "$config_home/niri/applications.kdl"
    check_file "user config kept" "$config_home/niri/user-config.kdl"
    check_file "colors kept" "$config_home/niri/ateria/colors.kdl"
    teardown
}

test_seed_files_are_never_overwritten() {
    setup
    user=$config_home/niri/user-config.kdl
    colors=$config_home/niri/ateria/colors.kdl
    mkdir -p "$(dirname -- "$user")" "$(dirname -- "$colors")"
    printf '// personal overrides\n' > "$user"
    printf '// current generated colors\n' > "$colors"

    run_tool install niri --yes
    check "seed file untouched" "$(cat "$user")" '// personal overrides'
    check "generated colors untouched" "$(cat "$colors")" '// current generated colors'
    teardown
}

test_kitty_has_the_same_backup_and_seed_contract() {
    setup
    existing=$config_home/kitty/kitty.conf
    mkdir -p "$(dirname -- "$existing")"
    printf '# existing kitty config\n' > "$existing"

    run_tool install kitty --yes
    check "kitty install succeeds" "$tool_status" 0
    check_contains "kitty includes colors" "$(cat "$existing")" 'include ateria-colors.conf'
    check_not_contains "no reload warning" "$tool_output" 'could not reload'
    user=$config_home/kitty/user.conf
    colors=$config_home/kitty/ateria-colors.conf
    check_file "kitty user file" "$user"
    check_file "kitty colors" "$colors"
    printf '# personal kitty overrides\n' > "$user"

    run_tool uninstall kitty --yes
    check "kitty uninstall succeeds" "$tool_status" 0
    check "kitty original restored" "$(cat "$existing")" '# existing kitty config'
    check "kitty user file kept" "$(cat "$user")" '# personal kitty overrides'
    check_file "kitty colors kept" "$colors"
    teardown
}

test_fish_has_the_same_backup_and_seed_contract() {
    setup
    existing=$config_home/fish/config.fish
    mkdir -p "$(dirname -- "$existing")"
    printf '# existing fish config\n' > "$existing"
    user=$config_home/fish/user.fish
    user_colors=$config_home/fish/user-colors.fish
    colors=$config_home/fish/ateria-colors.fish
    printf '# personal fish setup\n' > "$user"
    printf '# personal fish colors\n' > "$user_colors"
    printf '# generated fish colors\n' > "$colors"

    run_tool install fish --yes
    check "fish install succeeds" "$tool_status" 0
    check_contains "fish includes colors" "$(cat "$existing")" 'ateria-colors.fish'
    check_file "fish user file" "$user"
    check_file "fish user colors" "$user_colors"
    check_file "fish colors" "$colors"

    run_tool uninstall fish --yes
    check "fish uninstall succeeds" "$tool_status" 0
    check "fish original restored" "$(cat "$existing")" '# existing fish config'
    check "fish user file kept" "$(cat "$user")" '# personal fish setup'
    check "fish user colors kept" "$(cat "$user_colors")" '# personal fish colors'
    check "fish colors kept" "$(cat "$colors")" '# generated fish colors'
    teardown
}

test_foot_has_the_same_backup_and_seed_contract() {
    setup
    existing=$config_home/foot/foot.ini
    mkdir -p "$(dirname -- "$existing")"
    printf '# existing foot config\n' > "$existing"

    run_tool install foot --yes
    check "foot install succeeds" "$tool_status" 0
    check_contains "foot includes colors" "$(cat "$existing")" 'ateria-colors.ini'
    check_contains "foot uses xdg paths" "$(cat "$existing")" "$config_home"
    check_not_contains "foot has no home shortcut" "$(cat "$existing")" '~/.config'
    defaults=$config_home/foot/ateria/defaults.ini
    apply_colors=$config_home/foot/ateria/apply-colors
    user=$config_home/foot/user.ini
    colors=$config_home/foot/ateria-colors.ini
    check_file "foot defaults" "$defaults"
    check_file "foot apply-colors" "$apply_colors"
    check_file "foot user file" "$user"
    check_file "foot colors" "$colors"
    printf '# personal foot overrides\n' > "$user"

    run_tool uninstall foot --yes
    check "foot uninstall succeeds" "$tool_status" 0
    check "foot original restored" "$(cat "$existing")" '# existing foot config'
    check_no_file "foot defaults removed" "$defaults"
    check_no_file "foot apply-colors removed" "$apply_colors"
    check "foot user file kept" "$(cat "$user")" '# personal foot overrides'
    check_file "foot colors kept" "$colors"
    teardown
}

test_foot_live_colors_decode_saved_osc_sequences() {
    setup
    mkdir -p "$state_home/ateria"
    printf '%s\n' '\033]10;#abcdef\033\\' > "$state_home/ateria/foot-sequences"

    actual=$("$foot_colors" --stdout | od -An -tx1 | tr -d ' \n')
    check "foot sequences decoded" "$actual" '1b5d31303b236162636465661b5c'
    teardown
}

test_matugen_runtime_config_uses_xdg_paths() {
    setup
    matugen_status=0
    "$matugen_tool" image wallpaper.jpg \
        --config "$root_dir/matugen/config.toml" </dev/null >/dev/null 2>&1 \
        || matugen_status=$?
    check "matugen launcher succeeds" "$matugen_status" 0

    runtime=$state_home/ateria/matugen.toml
    check_file "matugen runtime config" "$runtime"
    content=$(cat "$runtime")
    check_contains "config path substituted" "$content" \
        "$config_home/niri/ateria/colors.kdl"
    check_contains "state path substituted" "$content" \
        "$state_home/ateria/foot-sequences"
    check_not_contains "no config token" "$content" '@CONFIG_HOME@'
    check_not_contains "no state token" "$content" '@STATE_HOME@'
    teardown
}

test_uninstall_restores_an_original_symlink() {
    setup
    external=$tmp/dotfiles/niri.kdl
    mkdir -p "$(dirname -- "$external")"
    printf '// symlinked user config\n' > "$external"
    existing=$config_home/niri/config.kdl
    mkdir -p "$(dirname -- "$existing")"
    link_target=$(realpath --relative-to "$(dirname -- "$existing")" "$external")
    ln -s "$link_target" "$existing"

    run_tool install niri --yes
    check "install succeeds over a symlink" "$tool_status" 0
    if [ -L "$existing" ]; then
        not_ok "symlink replaced by a regular file"
    else
        ok "symlink replaced by a regular file"
    fi
    check "symlink target untouched" "$(cat "$external")" '// symlinked user config'

    run_tool uninstall niri --yes
    check "uninstall succeeds" "$tool_status" 0
    if [ -L "$existing" ]; then
        ok "original symlink restored"
    else
        not_ok "original symlink restored"
    fi
    check "symlink target restored" "$(readlink "$existing")" "$link_target"
    check "symlink content readable" "$(cat "$existing")" '// symlinked user config'
    teardown
}

test_update_fast_forwards_clean_files_and_surfaces_conflicts() {
    setup
    source=$tmp/source
    mkdir -p "$source"
    cp -R "$root_dir/configs" "$source/configs"
    ATERIA_SOURCE_ROOT=$source
    export ATERIA_SOURCE_ROOT

    run_tool install niri --yes
    check "install from copied source" "$tool_status" 0

    upstream=$source/configs/niri/ateria/defaults.kdl
    installed=$config_home/niri/ateria/defaults.kdl
    printf '\n// upstream one\n' >> "$upstream"
    run_tool update niri
    check "update succeeds" "$tool_status" 0
    check_contains "clean file fast-forwards" "$(cat "$installed")" '// upstream one'

    printf '// local change\n' >> "$installed"
    printf '// upstream two\n' >> "$upstream"
    run_tool update niri
    check_contains "local change kept" "$(cat "$installed")" '// local change'
    proposed=$config_home/niri/ateria/defaults.kdl.new
    check_file "conflict written aside" "$proposed"
    check_contains "conflict has the upstream change" "$(cat "$proposed")" '// upstream two'
    run_tool status niri
    check_contains "status reports the conflict" "$tool_output" 'modified; update available'
    teardown
}

test_update_without_source_changes_is_a_no_op() {
    setup
    run_tool install niri --yes
    check "install succeeds" "$tool_status" 0
    run_tool update niri
    check "update succeeds" "$tool_status" 0
    check_contains "update reports no change" "$tool_output" 'already up to date'
    teardown
}

test_validation_failure_does_not_replace_existing_config() {
    setup
    existing=$config_home/niri/config.kdl
    mkdir -p "$(dirname -- "$existing")"
    printf '// keep me\n' > "$existing"
    FAKE_NIRI_FAIL=1
    export FAKE_NIRI_FAIL

    run_tool install niri --yes
    unset FAKE_NIRI_FAIL || true
    if [ "$tool_status" -ne 0 ]; then
        ok "failed validation exits nonzero"
    else
        not_ok "failed validation exits nonzero"
    fi
    check_contains "validation error reported" "$tool_output" 'validation failed'
    check "existing config kept" "$(cat "$existing")" '// keep me'
    check_no_file "no state written" "$state_home/ateria/configs.json"
    teardown
}

test_noninteractive_install_requires_explicit_confirmation() {
    setup
    run_tool install niri
    if [ "$tool_status" -ne 0 ]; then
        ok "install without --yes fails"
    else
        not_ok "install without --yes fails"
    fi
    check_contains "error mentions --yes" "$tool_output" '--yes'
    teardown
}

test_install_backs_up_existing_config_and_uninstall_restores_it
test_seed_files_are_never_overwritten
test_kitty_has_the_same_backup_and_seed_contract
test_fish_has_the_same_backup_and_seed_contract
test_foot_has_the_same_backup_and_seed_contract
test_foot_live_colors_decode_saved_osc_sequences
test_matugen_runtime_config_uses_xdg_paths
test_uninstall_restores_an_original_symlink
test_update_fast_forwards_clean_files_and_surfaces_conflicts
test_update_without_source_changes_is_a_no_op
test_validation_failure_does_not_replace_existing_config
test_noninteractive_install_requires_explicit_confirmation

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]

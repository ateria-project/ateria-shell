#!/bin/sh
# Ateria interactive installer.
#
# Installs the runtime packages, builds the native modules, installs the
# optional application presets and lock screen support, links the shell as
# Quickshell's default configuration and can start it. Every step is
# idempotent: running it again updates an existing installation.
#
#   ./install.sh              interactive
#   ./install.sh --yes        accept every default
#   ./install.sh --dry-run    print what would happen, change nothing
#
# Only POSIX sh and coreutils are used, so the installer itself has no
# dependencies beyond what Ateria already needs.
set -u

repo=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)

# ---------------------------------------------------------------------------
# Options
# ---------------------------------------------------------------------------

assume_yes=0
dry_run=0
distro_override=
color=auto
start_override=

usage() {
    cat <<'EOF'
usage: ./install.sh [options]

Interactively install Ateria on this machine.

options:
  -y, --yes           accept every default without asking
      --dry-run       show the default plan without asking or changing anything
      --distro NAME   override detection (arch, fedora, debian, opensuse)
      --no-start      do not offer to start Ateria when done
      --no-color      disable colored output
  -h, --help          show this help

Press Enter at any prompt to accept the default shown in brackets.
EOF
}

while [ "$#" -gt 0 ]; do
    case $1 in
        -y|--yes) assume_yes=1 ;;
        --dry-run) dry_run=1 ;;
        --distro)
            [ "$#" -ge 2 ] || { printf 'install.sh: --distro requires a name\n' >&2; exit 2; }
            distro_override=$2
            shift
            ;;
        --no-color) color=never ;;
        --no-start) start_override=no ;;
        -h|--help) usage; exit 0 ;;
        *)
            printf 'install.sh: unknown option: %s\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac
    shift
done

# A dry run is useful in scripts and CI too: show the same plan the user gets
# by pressing Enter at each prompt, without waiting for input.
if [ "$dry_run" = 1 ]; then
    assume_yes=1
fi

if [ "$assume_yes" = 0 ] && [ ! -t 0 ]; then
    printf 'install.sh: interactive input is unavailable.\n' >&2
    printf 'Run ./install.sh --yes to accept the defaults, or ./install.sh --dry-run to preview them.\n' >&2
    exit 2
fi

if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then
    printf 'install.sh: run this as your user, not with sudo.\n' >&2
    printf 'It asks for sudo only when packages or system files are installed.\n' >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------

if [ "$color" = auto ]; then
    if [ -t 1 ] && [ "${TERM:-}" != dumb ] && [ -z "${NO_COLOR:-}" ]; then
        color=always
    else
        color=never
    fi
fi

if [ "$color" = always ]; then
    reset=$(printf '\033[0m')
    bold=$(printf '\033[1m')
    dim=$(printf '\033[2m')
    accent=$(printf '\033[36m')
    green=$(printf '\033[32m')
    yellow=$(printf '\033[33m')
    red=$(printf '\033[31m')
else
    reset= bold= dim= accent= green= yellow= red=
fi

rule='------------------------------------------------------------'

section() {
    printf '\n  %s%s%s\n' "$accent$bold" "$1" "$reset"
    printf '  %s%s%s\n' "$dim" "$rule" "$reset"
}

stage() { # number, title, description
    printf '\n  %sSTEP %s / 5%s  %s%s%s\n' "$accent$bold" "$1" "$reset" "$bold" "$2" "$reset"
    printf '  %s%s%s\n' "$dim" "$3" "$reset"
}

note() {
    printf '  %s·%s %s\n' "$dim" "$reset" "$1"
}

ok() {
    printf '  %s✓%s %s\n' "$green" "$reset" "$1"
}

# For steps that only print in a dry run, do not claim they happened.
done_ok() {
    if [ "$dry_run" = 0 ]; then
        ok "$1"
    fi
}

warn() {
    printf '  %s!%s %s\n' "$yellow" "$reset" "$1"
}

die() {
    printf '\n  %s✗ %s%s\n\n' "$red" "$1" "$reset" >&2
    exit 1
}

banner() {
    printf '\n  %s%sATERIA%s\n' "$bold$accent" "$reset"
    printf '  %sSETUP WIZARD%s\n' "$bold" "$reset"
    printf '  %sInstall, configure, and launch your desktop shell.%s\n' "$dim" "$reset"
    printf '  %s%s%s\n' "$dim" "$rule" "$reset"
}

# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

# Run a command, or print it in dry-run mode.
run() {
    if [ "$dry_run" = 1 ]; then
        printf '    %s$ %s%s\n' "$dim" "$*" "$reset"
        return 0
    fi
    "$@"
}

# Same, but as root. The installer never runs as root itself.
run_sudo() {
    if [ "$(id -u)" -eq 0 ]; then
        run "$@"
    elif [ "$dry_run" = 1 ]; then
        printf '    %s$ sudo %s%s\n' "$dim" "$*" "$reset"
        return 0
    else
        sudo "$@"
    fi
}

# ---------------------------------------------------------------------------
# Distribution detection
# ---------------------------------------------------------------------------

distro_id=unknown
distro_name=Linux
distro_like=
if [ -r /etc/os-release ]; then
    # os-release is a shell file by specification.
    . /etc/os-release
    distro_id=${ID:-unknown}
    distro_name=${PRETTY_NAME:-${NAME:-Linux}}
    distro_like=${ID_LIKE:-}
fi

distro_family_for() { # id, id_like
    case $1 in
        arch|archarm|endeavouros|manjaro|cachyos|garuda|artix|arcolinux)
            printf 'arch'; return ;;
        fedora|rhel|centos|rocky|almalinux|nobara|bazzite)
            printf 'fedora'; return ;;
        debian|ubuntu|linuxmint|pop|elementary|zorin|kali|neon|raspbian)
            printf 'debian'; return ;;
        opensuse*|suse|sles|sled)
            printf 'opensuse'; return ;;
    esac
    case " $2 " in
        *" arch "*) printf 'arch' ;;
        *" fedora "*|*" rhel "*) printf 'fedora' ;;
        *" debian "*|*" ubuntu "*) printf 'debian' ;;
        *" suse "*|*" opensuse "*) printf 'opensuse' ;;
        *) printf 'unknown' ;;
    esac
}

detect_distro() {
    if [ -n "$distro_override" ]; then
        distro=$(distro_family_for "$distro_override" "")
    else
        distro=$(distro_family_for "$distro_id" "$distro_like")
    fi
}

distro_family=unknown
detect_distro

case $distro in
    arch)
        package_manager=pacman
        package_install="pacman -S --needed --noconfirm"
        distro_family="Arch Linux"
        ;;
    fedora)
        package_manager=dnf
        package_install="dnf install -y"
        distro_family="Fedora"
        ;;
    debian)
        package_manager=apt
        package_install="env DEBIAN_FRONTEND=noninteractive apt-get install -y"
        distro_family="Debian / Ubuntu"
        ;;
    opensuse)
        package_manager=zypper
        package_install="zypper --non-interactive install"
        distro_family="openSUSE"
        ;;
    *)
        package_manager=
        package_install=
        distro_family="Unknown"
        ;;
esac

# ---------------------------------------------------------------------------
# Package tables
#
# Groups are shared between distributions; each distribution function maps
# them to its own package names. Missing groups are simply empty.
# ---------------------------------------------------------------------------

arch_packages() {
    case $1 in
        core) cat <<'EOF'
quickshell qt6-base qt6-declarative qt6-multimedia qt6-wayland
networkmanager libnm bluez bluez-utils
pipewire wireplumber upower
niri matugen ffmpeg
EOF
            ;;
        build) printf '%s\n' 'cmake ninja make gcc pkgconf' ;;
        brightness) printf '%s\n' 'brightnessctl ddcutil' ;;
        recording) printf '%s\n' 'gpu-screen-recorder' ;;
        visualizer) printf '%s\n' 'cava' ;;
        fonts) printf '%s\n' 'ttf-material-symbols-variable' ;;
        lock-hyprlock) printf '%s\n' 'hyprlock' ;;
        lock-swaylock) printf '%s\n' 'swaylock' ;;
        lock-gtklock) printf '%s\n' 'gtklock' ;;
    esac
}

fedora_packages() {
    case $1 in
        core) cat <<'EOF'
quickshell niri matugen
qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtmultimedia-devel qt6-qtwayland-devel
qt6-qt5compat qt6-qtimageformats qt6-qtsvg
NetworkManager NetworkManager-libnm-devel bluez
pipewire wireplumber upower ffmpeg-free
EOF
            ;;
        build) printf '%s\n' 'cmake ninja-build make gcc-c++ pkgconf-pkg-config' ;;
        brightness) printf '%s\n' 'brightnessctl ddcutil' ;;
        recording) printf '%s\n' 'gpu-screen-recorder' ;;
        visualizer) printf '%s\n' 'cava' ;;
        lock-hyprlock) printf '%s\n' 'hyprlock' ;;
        lock-swaylock) printf '%s\n' 'swaylock' ;;
        lock-gtklock) printf '%s\n' 'gtklock' ;;
    esac
}

debian_packages() {
    case $1 in
        core) cat <<'EOF'
quickshell niri matugen
qt6-base-dev qt6-declarative-dev qt6-multimedia-dev qt6-wayland-dev
network-manager libnm-dev bluez
pipewire wireplumber upower ffmpeg
EOF
            ;;
        build) printf '%s\n' 'cmake ninja-build make g++ pkg-config' ;;
        brightness) printf '%s\n' 'brightnessctl ddcutil' ;;
        recording) printf '%s\n' 'gpu-screen-recorder' ;;
        visualizer) printf '%s\n' 'cava' ;;
        lock-hyprlock) printf '%s\n' 'hyprlock' ;;
        lock-swaylock) printf '%s\n' 'swaylock' ;;
        lock-gtklock) printf '%s\n' 'gtklock' ;;
    esac
}

opensuse_packages() {
    case $1 in
        core) cat <<'EOF'
quickshell niri matugen
qt6-base-devel qt6-declarative-devel qt6-multimedia-devel qt6-wayland-devel
qt6-svg qt6-imageformats
NetworkManager NetworkManager-devel bluez
pipewire wireplumber upower ffmpeg
EOF
            ;;
        build) printf '%s\n' 'cmake ninja make gcc-c++ pkg-config' ;;
        brightness) printf '%s\n' 'brightnessctl ddcutil' ;;
        recording) printf '%s\n' 'gpu-screen-recorder' ;;
        visualizer) printf '%s\n' 'cava' ;;
        lock-hyprlock) printf '%s\n' 'hyprlock' ;;
        lock-swaylock) printf '%s\n' 'swaylock' ;;
        lock-gtklock) printf '%s\n' 'gtklock' ;;
    esac
}

packages_for() { # distro, group
    case $1 in
        arch) arch_packages "$2" ;;
        fedora) fedora_packages "$2" ;;
        debian) debian_packages "$2" ;;
        opensuse) opensuse_packages "$2" ;;
    esac
}

# Install one group of packages. Failures are reported but never abort the
# installer; package names differ between distributions and releases.
failed_packages=
apt_lists_refreshed=0
install_group() { # group, label
    packages=$(packages_for "$distro" "$1")
    packages=$(printf '%s' "$packages" | tr '\n' ' ')
    packages=$(printf '%s' "$packages" | sed 's/^ *//; s/ *$//')
    if [ -z "$packages" ]; then
        return 0
    fi
    printf '\n'
    note "$2"

    if [ "$distro" = arch ] && [ "$dry_run" = 0 ] \
        && command -v pacman >/dev/null 2>&1; then
        available=
        unavailable=
        for package in $packages; do
            if pacman -Si "$package" >/dev/null 2>&1; then
                available="$available $package"
            else
                unavailable="$unavailable $package"
            fi
        done
        if [ -n "$unavailable" ]; then
            warn "not in the official repositories:$unavailable"
            note "see docs/INSTALL.md for where to get them"
        fi
        packages=$available
        if [ -z "$packages" ]; then
            return 0
        fi
    fi

    if [ "$distro" = debian ] && [ "$apt_lists_refreshed" = 0 ]; then
        apt_lists_refreshed=1
        run_sudo apt-get update || warn "could not refresh package lists"
    fi

    if run_sudo $package_install $packages; then
        return 0
    fi

    # One bad name makes many package managers install nothing. Retry one by
    # one so the rest still land.
    warn "batch install failed; retrying packages individually"
    for package in $packages; do
        if ! run_sudo $package_install "$package"; then
            failed_packages="$failed_packages $package"
        fi
    done
}

# ---------------------------------------------------------------------------
# Prompts
# ---------------------------------------------------------------------------

ask_yes_no() { # question, default (y|n)
    if [ "$assume_yes" = 1 ]; then
        if [ "$2" = y ]; then return 0; else return 1; fi
    fi
    if [ "$2" = y ]; then
        default_label='Y/n'
    else
        default_label='y/N'
    fi
    while :; do
        printf '\n  %s?%s %s %s[%s]%s ' "$accent" "$reset" "$1" "$dim" "$default_label" "$reset"
        answer=
        if ! IFS= read -r answer; then
            printf '\n'
            warn 'input closed; using the displayed default'
            [ "$2" = y ] && return 0 || return 1
        fi
        case $answer in
            "") [ "$2" = y ] && return 0 || return 1 ;;
            [Yy]*) return 0 ;;
            [Nn]*) return 1 ;;
            *) printf '  Please enter y or n.\n' ;;
        esac
    done
}

is_word_selected() { # list, word
    case " $1 " in
        *" $2 "*) return 0 ;;
    esac
    return 1
}

toggle_word() { # list, word
    next=
    found=0
    for word in $1; do
        if [ "$word" = "$2" ]; then
            found=1
        else
            next="$next $word"
        fi
    done
    if [ "$found" = 0 ]; then
        next="$next $2"
    fi
    printf '%s' "$next" | sed 's/^ *//; s/ *$//'
}

item_at() { # list, index
    current=0
    for word in $1; do
        current=$((current + 1))
        if [ "$current" -eq "$2" ]; then
            printf '%s' "$word"
            return 0
        fi
    done
}

# Interactive multi-select. $4 is an optional command that prints a suffix for
# an item. The result is stored in MULTI_SELECTION.
multi_select() { # title, items, selected, label command
    if [ "$assume_yes" = 1 ]; then
        MULTI_SELECTION=$3
        return 0
    fi
    _items=$2
    _selected=$3
    _label_command=${4:-}
    while :; do
        printf '\n  %s%s%s\n' "$bold" "$1" "$reset"
        _index=0
        for _item in $_items; do
            _index=$((_index + 1))
            if is_word_selected "$_selected" "$_item"; then
                _mark="$green[✓]$reset"
            else
                _mark="$dim[ ]$reset"
            fi
            _suffix=
            if [ -n "$_label_command" ]; then
                _suffix=$("$_label_command" "$_item")
            fi
            printf '    %s %s%02d%s  %-14s' \
                "$_mark" "$dim" "$_index" "$reset" "$_item"
            if [ -n "$_suffix" ]; then
                printf ' %s' "$_suffix"
            fi
            printf '\n'
        done
        printf '\n'
        printf '  %sEnter numbers to toggle (for example: 1 3), all, none, or Enter to continue:%s ' "$dim" "$reset"
        _answer=
        if ! IFS= read -r _answer; then
            printf '\n'
            warn 'input closed; keeping the selections shown'
            break
        fi
        case $_answer in
            "") break ;;
            all) _selected=$_items ;;
            none) _selected= ;;
            *)
                _valid=0
                for _token in $_answer; do
                    case $_token in
                        *[!0-9]*) continue ;;
                    esac
                    _name=$(item_at "$_items" "$_token")
                    if [ -n "$_name" ]; then
                        _selected=$(toggle_word "$_selected" "$_name")
                        _valid=$((_valid + 1))
                    fi
                done
                if [ "$_valid" -eq 0 ]; then
                    printf '  Enter a listed number, all, none, or press Enter to continue.\n'
                fi
                ;;
        esac
    done
    MULTI_SELECTION=$_selected
}

# ---------------------------------------------------------------------------
# Plan
# ---------------------------------------------------------------------------

app_names='niri kitty foot fish'

app_command() { # app name
    printf '%s' "$1"
}

app_label() { # app name
    if command -v "$(app_command "$1")" >/dev/null 2>&1; then
        printf '%s(installed)%s' "$dim" "$reset"
    else
        printf '%s(not installed)%s' "$dim" "$reset"
    fi
}

# Short hints shown next to the optional component names.
group_hint() {
    case $1 in
        brightness) printf '%s' '(brightnessctl, ddcutil)' ;;
        recording) printf '%s' '(gpu-screen-recorder)' ;;
        visualizer) printf '%s' '(Cava)' ;;
        fonts) printf '%s' '(Material Symbols)' ;;
    esac
}

group_label() { # optional group
    case $1 in
        brightness) printf '%s' 'Brightness controls (internal and external displays)' ;;
        recording) printf '%s' 'Screen recording' ;;
        visualizer) printf '%s' 'Audio visualizer (Cava)' ;;
        fonts) printf '%s' 'UI fonts (Material Symbols)' ;;
    esac
}

optional_groups='brightness recording visualizer fonts'

banner
printf '\n  %sSystem%s\n' "$bold" "$reset"
if [ -n "$distro_override" ]; then
    printf '\n  %sDistro%s   %s (override, using %s tables)\n' \
        "$bold" "$reset" "$distro_override" "$distro_family"
else
    printf '\n  %sDistro%s   %s\n' "$bold" "$reset" "$distro_name"
fi
printf '  %sSource%s   %s\n' "$bold" "$reset" "$repo"
if [ "$dry_run" = 1 ]; then
    printf '  %sMode%s     %s\n' "$bold" "$reset" 'preview only; no changes will be made'
fi
printf '\n  %sThe wizard has five short steps. You can review everything before it runs.%s\n' "$dim" "$reset"

if [ "$distro" = unknown ]; then
    warn "could not detect your distribution"
    note "package installation will be skipped; see docs/INSTALL.md"
fi

# ---------------------------------------------------------------------------
# Questions
# ---------------------------------------------------------------------------

install_core=0
stage 1 'Runtime packages' 'Install the libraries and services Ateria needs to run.'
if [ "$distro" != unknown ]; then
    if ask_yes_no "Install the packages Ateria needs to run?" y; then
        install_core=1
    fi
fi

optional_selected=
stage 2 'Optional features' 'Choose extra helpers. Use numbers to toggle, or all / none.'
if [ "$distro" != unknown ]; then
    multi_select 'Optional components' "$optional_groups" "$optional_groups" group_hint
    optional_selected=$MULTI_SELECTION
fi
if is_word_selected "$optional_selected" fonts && [ "$distro" != arch ]; then
    printf '\n'
    note "Material Symbols may not be packaged for your distribution; see docs/INSTALL.md"
fi

apps_selected=
stage 3 'App presets' 'Install Ateria configuration presets for apps on this machine.'
multi_select 'Application presets' \
    "$app_names" "$app_names" app_label
apps_selected=$MULTI_SELECTION

link_config=0
stage 4 'System integration' 'Choose where Ateria is linked and which lock screen to install.'
if ask_yes_no "Link this checkout as Quickshell's default configuration?" y; then
    link_config=1
fi

install_pam=0
if ask_yes_no "Install the Ateria lock screen (PAM stack, needs sudo)?" y; then
    install_pam=1
fi

alt_lockscreen=none
if ask_yes_no "Install an alternative lock screen as a fallback?" y; then
    if [ "$assume_yes" = 1 ]; then
        alt_lockscreen=hyprlock
    else
        printf '\n  %sAlternative lock screen%s\n' "$bold" "$reset"
        printf '    1) hyprlock %s(default)%s\n' "$dim" "$reset"
        printf '    2) swaylock\n'
        printf '    3) gtklock\n'
        printf '    4) none\n'
        printf '\n'
        while :; do
            printf '  %s?%s Choice %s[1]%s ' "$accent" "$reset" "$dim" "$reset"
            answer=
            if ! IFS= read -r answer; then
                printf '\n'
                answer=1
                warn 'input closed; using the default choice'
            fi
            case $answer in
                ""|1) alt_lockscreen=hyprlock; break ;;
                2) alt_lockscreen=swaylock; break ;;
                3) alt_lockscreen=gtklock; break ;;
                4) alt_lockscreen=none; break ;;
                *) printf '  Choose 1, 2, 3, or 4.\n' ;;
            esac
        done
    fi
fi

start_shell=0
default_config=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/default
if [ "$start_override" = no ]; then
    :
elif command -v quickshell >/dev/null 2>&1 \
    && quickshell list 2>/dev/null | grep -Fq "Config path: $default_config/shell.qml"; then
    printf '\n'
    note "Ateria is already running; restart it yourself to pick up changes"
elif ask_yes_no "Start Ateria when the installation finishes?" y; then
    start_shell=1
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------

plan=
plan_count=0
add_plan() {
    plan_count=$((plan_count + 1))
    plan="$plan
  $accent$plan_count.$reset $1"
}

[ "$install_core" = 1 ] && add_plan "install the core packages with $package_manager"
for group in $optional_selected; do
    add_plan "install: $(group_label "$group")"
done
[ -n "$apps_selected" ] && add_plan "configure presets for: $apps_selected"
[ "$link_config" = 1 ] && add_plan "link $default_config"
[ "$install_pam" = 1 ] && add_plan "install the lock screen PAM stack"
[ "$alt_lockscreen" != none ] && [ "$distro" != unknown ] \
    && add_plan "install $alt_lockscreen as a fallback lock screen"
[ "$start_shell" = 1 ] && add_plan "start Ateria"

stage 5 'Review and install' 'Nothing runs until you confirm this plan.'
section 'Your install plan'
if [ -z "$plan" ]; then
    printf '  No optional actions selected. Native modules will still be built.\n'
else
    printf '%s\n' "$plan"
fi

if ! ask_yes_no "Proceed?" y; then
    printf '\n  cancelled\n\n'
    exit 0
fi

# ---------------------------------------------------------------------------
# Install
# ---------------------------------------------------------------------------

if [ "$distro" != unknown ]; then
    if [ "$install_core" = 1 ] || [ -n "$optional_selected" ] || [ "$alt_lockscreen" != none ]; then
        if [ "$(id -u)" -ne 0 ] && ! command -v sudo >/dev/null 2>&1; then
            die "sudo is required to install packages"
        fi
    fi
    section 'Packages'
    if [ "$install_core" = 1 ]; then
        install_group core 'Core runtime'
    fi
    install_group build 'Build tools'
    for group in $optional_selected; do
        install_group "$group" "$(group_label "$group")"
    done
    if [ "$alt_lockscreen" != none ]; then
        install_group "lock-$alt_lockscreen" "$alt_lockscreen"
    fi
    if [ -n "$failed_packages" ]; then
        warn "these packages could not be installed:$failed_packages"
        note "see docs/INSTALL.md for alternate sources"
    fi
fi

section 'Native modules'
if run sh "$repo/tools/ateria-native-modules"; then
    done_ok "native modules built and installed"
else
    warn "the native module build failed"
    note "run ./tools/ateria-native-modules to see the full error"
fi

section 'Application presets'
for app in $apps_selected; do
    if ! command -v "$(app_command "$app")" >/dev/null 2>&1; then
        note "skipping $app: $(app_command "$app") is not installed"
        continue
    fi
    if "$repo/tools/ateria-config" status "$app" 2>/dev/null | grep -q "^$app: not installed"; then
        if run sh "$repo/tools/ateria-config" install "$app" --yes; then
            done_ok "$app preset installed"
        else
            warn "could not install the $app preset"
        fi
    else
        if run sh "$repo/tools/ateria-config" update "$app"; then
            done_ok "$app preset updated"
        else
            warn "could not update the $app preset"
        fi
    fi
done

section 'Quickshell configuration'
if [ "$link_config" = 0 ]; then
    note "skipped"
elif [ -L "$default_config" ] && [ "$(readlink -f -- "$default_config")" = "$repo" ]; then
    ok "already linked: $default_config"
elif [ -d "$default_config" ] && [ ! -L "$default_config" ]; then
    warn "$default_config is a directory"
    note "move it away and link it manually, or Quickshell will not use this checkout"
else
    if [ -e "$default_config" ] || [ -L "$default_config" ]; then
        backup_target=$default_config.backup.$(date +%Y%m%d%H%M%S)
        run mv -- "$default_config" "$backup_target" \
            && note "kept the previous entry as $backup_target"
    fi
    if run mkdir -p "$(dirname -- "$default_config")" && run ln -sfn "$repo" "$default_config"; then
        done_ok "linked $default_config -> $repo"
    else
        warn "could not link $default_config"
    fi
fi

if [ "$install_pam" = 1 ]; then
    section 'Lock screen'
    if run sh "$repo/tools/ateria-pam" install; then
        done_ok "PAM stack installed"
    else
        warn "could not install the PAM stack"
        note "run ./tools/ateria-pam install later"
    fi
fi

if [ "$start_shell" = 1 ]; then
    section 'Starting Ateria'
    if run sh "$repo/tools/ateria-shell" -d; then
        done_ok "Ateria started"
    else
        warn "could not start Ateria"
        note "run ./tools/ateria-shell to see the error"
    fi
fi

section 'Done'
if [ "$dry_run" = 1 ]; then
    ok "dry run complete; nothing was changed"
else
    ok "Ateria is installed"
    note "restart the shell after updates, or run ./tools/ateria-shell -d"
fi
printf '\n'

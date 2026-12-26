#!/usr/bin/env bash
#
# Universal Linux Vim + Tmux installer
# Best-effort support for common Linux distributions/package managers.
#
# Usage:
#   chmod +x install-vim-tmux-universal.sh
#   ./install-vim-tmux-universal.sh
#   sudo ./install-vim-tmux-universal.sh
#
# Optional:
#   ./install-vim-tmux-universal.sh --no-backup
#
set -Eeuo pipefail

NO_BACKUP=0
for arg in "$@"; do
    case "$arg" in
        --no-backup) NO_BACKUP=1 ;;
        -h|--help)
            echo "Usage: $0 [--no-backup]"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Usage: $0 [--no-backup]"
            exit 2
            ;;
    esac
done

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

# Identify the account that should receive the configuration.
if [[ "${EUID}" -eq 0 ]]; then
    if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
        TARGET_USER="${SUDO_USER}"
    else
        TARGET_USER="root"
    fi
else
    TARGET_USER="$(id -un)"
fi

command -v getent >/dev/null 2>&1 || die "'getent' is required."
PASSWD_ENTRY="$(getent passwd "${TARGET_USER}" || true)"
[[ -n "${PASSWD_ENTRY}" ]] || die "Could not find account: ${TARGET_USER}"

TARGET_HOME="$(printf '%s\n' "${PASSWD_ENTRY}" | cut -d: -f6)"
[[ -n "${TARGET_HOME}" && -d "${TARGET_HOME}" ]] || die "Invalid home directory: ${TARGET_HOME}"

TARGET_GROUP="$(id -gn "${TARGET_USER}")"

if [[ "${EUID}" -eq 0 ]]; then
    ROOT_CMD=()
elif command -v sudo >/dev/null 2>&1; then
    ROOT_CMD=(sudo)
else
    die "Administrator privileges are required. Run as root or install sudo."
fi

run_root() {
    "${ROOT_CMD[@]}" "$@"
}

# Install packages using the package manager available on the host.
install_packages() {
    if command -v apt-get >/dev/null 2>&1; then
        log "Detected APT (Debian / Ubuntu family)"
        run_root apt-get update
        run_root apt-get install -y vim tmux git curl ca-certificates

    elif command -v dnf >/dev/null 2>&1; then
        log "Detected DNF (Fedora / RHEL / AlmaLinux / Rocky Linux)"
        run_root dnf install -y vim-enhanced tmux git curl ca-certificates

    elif command -v yum >/dev/null 2>&1; then
        log "Detected YUM (older RHEL / CentOS family)"
        run_root yum install -y vim-enhanced tmux git curl ca-certificates

    elif command -v zypper >/dev/null 2>&1; then
        log "Detected Zypper (openSUSE / SUSE)"
        run_root zypper --non-interactive refresh
        run_root zypper --non-interactive install vim tmux git curl ca-certificates

    elif command -v pacman >/dev/null 2>&1; then
        log "Detected Pacman (Arch / Manjaro)"
        run_root pacman -Sy --needed --noconfirm vim tmux git curl ca-certificates

    elif command -v apk >/dev/null 2>&1; then
        log "Detected APK (Alpine Linux)"
        run_root apk update
        run_root apk add vim tmux git curl ca-certificates

    elif command -v xbps-install >/dev/null 2>&1; then
        log "Detected XBPS (Void Linux)"
        run_root xbps-install -Sy vim tmux git curl ca-certificates

    elif command -v emerge >/dev/null 2>&1; then
        log "Detected Portage (Gentoo)"
        run_root emerge --ask=n app-editors/vim app-misc/tmux dev-vcs/git net-misc/curl app-misc/ca-certificates

    elif command -v eopkg >/dev/null 2>&1; then
        log "Detected eopkg (Solus)"
        run_root eopkg update-repo
        run_root eopkg install -y vim tmux git curl ca-certificates

    elif command -v nix-env >/dev/null 2>&1; then
        log "Detected Nix package manager"
        # NixOS users may prefer declarative system configuration.
        # nix-env is a per-user profile installation, not a system-wide install.
        nix-env -iA nixpkgs.vim nixpkgs.tmux nixpkgs.git nixpkgs.curl

    elif command -v brew >/dev/null 2>&1; then
        log "Detected Homebrew on Linux"
        brew install vim tmux git curl

    else
        die "No supported package manager found. Install Vim, Tmux, Git and curl manually, then rerun."
    fi
}

install_packages

for cmd in vim tmux git; do
    command -v "${cmd}" >/dev/null 2>&1 || die "${cmd} was not found after installation."
done

# Back up files that this installer manages.
BACKUP_DIR="${TARGET_HOME}/.config-backups/vim-tmux-$(date +%Y%m%d-%H%M%S)"
MANAGED_FILES=(.vimrc .tmux.conf .bashrc)
if [[ "${NO_BACKUP}" -eq 0 ]]; then
    mkdir -p "${BACKUP_DIR}"
    for config in "${MANAGED_FILES[@]}"; do
        if [[ -f "${TARGET_HOME}/${config}" ]]; then
            cp -a "${TARGET_HOME}/${config}" "${BACKUP_DIR}/${config}"
            echo "Backed up ${config} to ${BACKUP_DIR}/"
        fi
    done
else
    log "Backup disabled by --no-backup"
fi

log "Installing Gruvbox Vim colorscheme"
VIM_PLUGIN_DIR="${TARGET_HOME}/.vim/pack/plugins/start/gruvbox"
mkdir -p "${TARGET_HOME}/.vim/undo" "$(dirname "${VIM_PLUGIN_DIR}")"

if [[ -d "${VIM_PLUGIN_DIR}/.git" ]]; then
    git -C "${VIM_PLUGIN_DIR}" pull --ff-only
elif [[ -e "${VIM_PLUGIN_DIR}" ]]; then
    warn "${VIM_PLUGIN_DIR} exists but is not a Git checkout; leaving it unchanged."
else
    git clone --depth 1 https://github.com/morhetz/gruvbox.git "${VIM_PLUGIN_DIR}"
fi

log "Writing .vimrc"
cat > "${TARGET_HOME}/.vimrc" <<'VIMRC'
" ========================================
" General Settings
" ========================================

syntax enable

set number
set relativenumber
set showmatch
set cursorline
set background=dark
set termguicolors

" ========================================
" Indentation
" ========================================

set tabstop=4
set shiftwidth=4
set expandtab
set autoindent
set smartindent

" ========================================
" Visual Tweaks
" ========================================

set nowrap
set scrolloff=5
set wildmenu
set incsearch
set hlsearch
set signcolumn=yes

" ========================================
" Search
" ========================================

set ignorecase
set smartcase

" ========================================
" Editing
" ========================================

set backspace=indent,eol,start
set updatetime=300
set mouse=a

" ========================================
" Window Management
" ========================================

set splitbelow
set splitright

" ========================================
" Persistent Undo
" ========================================

set undofile
set undodir=~/.vim/undo//

" ========================================
" Colour Scheme
" ========================================

colorscheme gruvbox
VIMRC

log "Writing .tmux.conf"
cat > "${TARGET_HOME}/.tmux.conf" <<'TMUXCONF'
# ========================================
# Quick split shortcuts
# ========================================

bind h split-window -h
bind v split-window -v

# ========================================
# Easy pane navigation (Alt + Arrow Keys)
# ========================================

bind -n M-Left  select-pane -L
bind -n M-Right select-pane -R
bind -n M-Up    select-pane -U
bind -n M-Down  select-pane -D

# ========================================
# Show pane headers
# ========================================

set -g pane-border-status top
set -g pane-border-format ' #P | #T '
set -g automatic-rename on

# ========================================
# Name current pane
# Press Ctrl+b, then Shift+N
# ========================================

bind-key N command-prompt -p "Pane name:" "select-pane -T '%%'"
TMUXCONF

log "Adding Bash Tmux startup and pane-name helper"

# Replace only this installer's own block, preserving the rest of .bashrc.
BASHRC="${TARGET_HOME}/.bashrc"
touch "${BASHRC}"
TEMP_BASHRC="$(mktemp)"
awk '
    BEGIN { skip=0 }
    /^# >>> vim-tmux-universal managed block >>>$/ { skip=1; next }
    /^# <<< vim-tmux-universal managed block <<<$/
        { skip=0; next }
    !skip { print }
' "${BASHRC}" > "${TEMP_BASHRC}"

cat >> "${TEMP_BASHRC}" <<'BASHCONFIG'

# >>> vim-tmux-universal managed block >>>
# Typing "tmux" with no arguments attaches to or creates the SERVER session.
# Tmux subcommands such as "tmux ls" and "tmux source-file ..." still work.
tmux() {
    if [[ "$#" -eq 0 ]]; then
        command tmux new-session -A -s SERVER
    else
        command tmux "$@"
    fi
}

# Rename the currently active tmux pane: name DATABASE
name() {
    if [[ "$#" -eq 0 ]]; then
        printf 'Usage: name PANE_NAME\n'
        return 2
    fi

    if [[ -z "${TMUX:-}" ]]; then
        printf 'Error: name must be run inside a tmux session.\n' >&2
        return 1
    fi

    command tmux select-pane -T "$*"
}
# <<< vim-tmux-universal managed block <<<
BASHCONFIG

mv "${TEMP_BASHRC}" "${BASHRC}"

# Set ownership for files created by this script when run as root/sudo.
if [[ "${EUID}" -eq 0 ]]; then
    chown -R "${TARGET_USER}:${TARGET_GROUP}" \
        "${TARGET_HOME}/.vim" \
        "${TARGET_HOME}/.vimrc" \
        "${TARGET_HOME}/.tmux.conf" \
        "${TARGET_HOME}/.bashrc"
    if [[ -d "${BACKUP_DIR}" ]]; then
        chown -R "${TARGET_USER}:${TARGET_GROUP}" "${BACKUP_DIR}"
    fi
fi

log "Checking Bash syntax"
bash -n "${BASHRC}" || die "Bash syntax error in ${BASHRC}"

log "Verifying installed programs"
vim --version | head -n 1
tmux -V
git --version

cat <<EOF

================================================
 Vim + Tmux + Bash setup completed successfully
================================================

Target user: ${TARGET_USER}
Home:        ${TARGET_HOME}

Configuration:
  ${TARGET_HOME}/.vimrc
  ${TARGET_HOME}/.tmux.conf
  ${TARGET_HOME}/.bashrc

Gruvbox:
  ${VIM_PLUGIN_DIR}

EOF

if [[ "${NO_BACKUP}" -eq 0 ]]; then
    printf 'Backup directory:\n  %s\n\n' "${BACKUP_DIR}"
fi

cat <<'NEXT'
Reload Bash configuration:
  source ~/.bashrc

Start or attach to the default Tmux session:
  tmux

Create or attach to a named session:
  tmux new-session -A -s SERVER2

List Tmux sessions:
  tmux ls

Reload Tmux configuration inside a session:
  tmux source-file ~/.tmux.conf

Rename the active pane:
  name DATABASE

Tmux shortcuts (default prefix is Ctrl+b):
  Ctrl+b, h          Split left/right
  Ctrl+b, v          Split top/bottom
  Alt+Arrow          Move between panes
  Ctrl+b, Shift+n    Prompt to name current pane

Notes:
  - The Bash function starts/attaches to session SERVER only when tmux
    is typed without arguments. With arguments, it passes them to tmux.
  - "tmux" is a terminal multiplexer, not a background system service.
  - Alt+Arrow requires the terminal to pass Alt key combinations.
  - Gruvbox installation requires GitHub network access.
  - NixOS declarative setups may need Vim/Tmux added to configuration.nix
    or a Home Manager configuration instead of nix-env.
  - This is a best-effort installer for common Linux distributions.
    No script can guarantee support for every Linux derivative or
    custom/minimal system.
NEXT

# Linux Server Setup

A collection of automated installation and configuration scripts for Linux servers. Simplify Linux administration, initial server setup, configuration and deployment of commonly used tools.

## Quick Installation

Install Vim, Tmux, Gruvbox and Bash customizations with a single command:

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/linux-server-setup/main/vim-tmux/install-vim-tmux-universal.sh | sudo bash
```

**That's it!** The installer automatically detects the available package manager, installs the required packages and configures your environment.

> **Security:** Review the installation script before executing it with administrator privileges.

## Features

- Automated Linux software installation.
- Multi-distribution package manager detection.
- Vim and Tmux configuration.
- Gruvbox color scheme.
- Bash aliases and functions.
- Automatic Tmux session startup.
- Custom Tmux pane naming.
- Backup of existing configurations.
- Reusable Linux administration scripts.

## Supported Linux Distributions

| Distribution | Package Manager |
|---|---|
| Ubuntu | APT |
| Debian | APT |
| Linux Mint | APT |
| AlmaLinux | DNF |
| Rocky Linux | DNF |
| RHEL | DNF |
| CentOS | DNF / YUM |
| Fedora | DNF |
| Arch Linux | Pacman |
| Manjaro | Pacman |
| openSUSE | Zypper |
| SUSE | Zypper |
| Alpine Linux | APK |
| Gentoo | Portage |
| Void Linux | XBPS |
| Solus | eopkg |
| NixOS | Nix |

*Compatibility depends on package availability and distribution configuration. NixOS declarative installations may require manual configuration.*

## Repository Structure

```text
linux-server-setup/
│
├── README.md
│
├── vim-tmux/
│   └── install-vim-tmux-universal.sh
│
├── monitoring/
├── security/
├── networking/
├── backup/
└── utilities/
```

## Available Scripts

### 1. Vim + Tmux Setup

**Script:** `vim-tmux/install-vim-tmux-universal.sh`

Installs and configures Vim and Tmux with a productivity-focused environment.

#### Vim Configuration

- Syntax highlighting
- Absolute and relative line numbers
- Gruvbox color scheme
- Four-space indentation
- Search highlighting
- Persistent undo
- Mouse support
- Window splitting configuration

#### Tmux Configuration

- Horizontal and vertical split shortcuts
- Alt + Arrow Keys pane navigation
- Pane numbers and titles
- Automatic pane naming
- Custom pane naming shortcut

#### Bash Customization

- `tmux` automatically creates or attaches to the SERVER session.
- `name DATABASE` renames the current Tmux pane.
- Existing Bash configuration is preserved outside the managed block.

### Installation

```bash
git clone https://github.com/YOUR_USERNAME/linux-server-setup.git

cd linux-server-setup

chmod +x vim-tmux/install-vim-tmux-universal.sh

sudo ./vim-tmux/install-vim-tmux-universal.sh
```

Reload Bash:

```bash
source ~/.bashrc
```

### Usage

Start or attach to the default Tmux session:

```bash
tmux
```

Create another session:

```bash
tmux new -s SERVER2
```

List sessions:

```bash
tmux ls
```

Rename the current pane:

```bash
name DATABASE
```

Reload Tmux configuration:

```bash
tmux source-file ~/.tmux.conf
```

### Tmux Shortcuts

| Shortcut | Action |
|---|---|
| Ctrl+B, H | Horizontal split |
| Ctrl+B, V | Vertical split |
| Alt+Left | Navigate left |
| Alt+Right | Navigate right |
| Alt+Up | Navigate up |
| Alt+Down | Navigate down |
| Ctrl+B, Shift+N | Rename pane |

## Requirements

- Linux operating system.
- Bash shell.
- Administrator privileges for package installation.
- Internet connectivity.

## Contributions

Contributions, improvements and suggestions are welcome.

- Open an issue to report a problem.
- Submit a pull request with improvements.
- Suggest additional Linux distributions and installation scripts.

## Disclaimer

These scripts are provided as-is. Review scripts before executing them on production servers. Always maintain backups of important configurations and data.

## License

MIT License. See [LICENSE](LICENSE) for details.

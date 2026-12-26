# Linux Server Setup

A collection of automated installation and configuration scripts for Linux servers. The goal is to simplify server administration, initial setup, system configuration and deployment of commonly used tools.

## Features

- Automated installation of commonly used Linux tools.
- Multi-distribution Linux support.
- Preconfigured Vim and Tmux environments.
- Bash aliases and functions for productivity.
- Backup of existing configuration files.
- Reusable scripts for Linux server administration.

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
| SUSE Linux | Zypper |
| Alpine Linux | APK |
| Gentoo | Portage |
| Void Linux | XBPS |
| Solus | eopkg |
| NixOS | Nix |
 
*Package installation support depends on the distribution, available repositories and system configuration. See individual scripts for compatibility details.*

## Repository Structure

```text
linux-server-setup/
├── README.md
├── vim-tmux/
│   └── install-vim-tmux-universal.sh
├── monitoring/
├── security/
├── networking/
├── backup/
└── utilities/
```

## Available Scripts

### 1. Vim + Tmux Setup

**Script:** `vim-tmux/install-vim-tmux-universal.sh`

Automatically installs and configures Vim and Tmux with a productivity-focused environment.

**Vim configuration:**
- Syntax highlighting
- Absolute and relative line numbering
- Gruvbox color scheme
- Four-space indentation
- Search highlighting
- Persistent undo
- Mouse support
- Window splitting configuration

**Tmux configuration:**
- Horizontal and vertical split shortcuts
- Navigation using Alt + Arrow Keys
- Pane numbering and titles
- Automatic pane naming
- Custom pane naming shortcut

**Bash customization:**
- Automatically create or attach to the `SERVER` Tmux session when running `tmux`.
- Rename the active Tmux pane using the `name` function.
- Preserve existing Bash configuration outside the managed block.

#### Installation

Clone the repository:

```bash
git clone https://github.com/YOUR_USERNAME/linux-server-setup.git

cd linux-server-setup
```

Run the installer:

```bash
chmod +x vim-tmux/install-vim-tmux-universal.sh

sudo ./vim-tmux/install-vim-tmux-universal.sh
```

Reload Bash:

```bash
source ~/.bashrc
```

#### Usage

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

Rename the active pane:

```bash
name DATABASE
```

Reload Tmux configuration:

```bash
tmux source-file ~/.tmux.conf
```

#### Tmux Shortcuts

| Shortcut | Action |
|---|---|
| Ctrl+B, then H | Horizontal split |
| Ctrl+B, then V | Vertical split |
| Alt+Left | Move to left pane |
| Alt+Right | Move to right pane |
| Alt+Up | Move to upper pane |
| Alt+Down | Move to lower pane |
| Ctrl+B, then Shift+N | Rename pane |

## Requirements

- Linux operating system.
- Bash shell.
- Administrator privileges for system package installation.
- Internet connectivity for package downloads and GitHub theme installation.

## Contributions

Contributions, improvements and suggestions are welcome.

If you find an issue or have an idea for improvement, please open a GitHub issue or submit a pull request.

## Disclaimer

These scripts are provided as-is. Review scripts before executing them on production servers. Always maintain backups of important configurations and data.

## License

MIT License. See [LICENSE](LICENSE) for details.

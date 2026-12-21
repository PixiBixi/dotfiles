# shellcheck shell=bash disable=SC2034
# Single list of the config/ files deployed to $HOME, sourced by init_mac.sh (deploys)
# and check-drift.sh (checks). Paths are relative to the repo.

# Live and repo stay in sync
SYMLINK_FILES=(
    "config/.zshrc"
    "config/.bashrc"
    "config/.config/shell/env.sh"
    "config/.zsh_alias"
    "config/.zsh_functions"
    "config/.zsh_mac"
    "config/.zsh_linux"
    "config/.wezterm.lua"
    "config/.config/ghostty/config"
    "config/.markdownlint.json"
    "config/.gitconfig"
    "config/.gitconfig_perso"
    "config/.tmux.conf"
    "config/.config/git/allowed_signers"
    "config/.config/git/ignore"
    "config/.config/mpv/mpv.conf"
    "config/.local/bin/tg-run"
    "config/.local/bin/helm-charts-update"
    "config/.local/bin/wezterm-pane-picker"
    "config/.local/bin/wezterm-claude-picker"
    "config/.local/bin/wezterm-restore"
    "config/.local/bin/close-done-tabs"
    "config/.local/bin/pullparallel"
)

# Copied, must stay identical. A launchd agent has no TCC rights on ~/Documents, so a
# symlink into the repo exits 126. Keep slack-restart.sh a copy.
COPY_FILES=(
    "config/.local/bin/slack-restart.sh"
)

# Copied, then edited per machine: a diff is expected
MACHINE_FILES=(
    "config/.gitconfig_work"
)

# Not deployed by the dotfiles step (see setup_kubeswitch), only compared
CHECK_ONLY_FILES=(
    "config/.ssh/config"
    "config/.kube/switch-config.yaml"
)

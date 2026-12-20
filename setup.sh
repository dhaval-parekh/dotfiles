#!/usr/bin/env bash
###  Setup a new machine
## Usage: bash setup.sh
## No step needs an SSH key. The script restores the SSH keys in step 4.

set -uo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

##################################################################################################
## 1. Xcode Command Line Tools
if ! xcode-select --print-path &> /dev/null; then
    echo "-- Installing the Xcode Command Line Tools. Confirm the dialog."
    xcode-select --install &> /dev/null

    until xcode-select --print-path &> /dev/null; do
        sleep 5
    done
fi

##################################################################################################
## 2. Homebrew and all packages
bash "$DOTFILES/scripts/brew.sh"

if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

##################################################################################################
## 3. GitHub login over HTTPS
if ! gh auth status &> /dev/null; then
    echo "-- Sign in to GitHub. The browser opens."
    gh auth login --hostname github.com --git-protocol https --web
fi
gh auth setup-git

##################################################################################################
## 4. SSH keys and GPG keys from the private repository "dotfiles-secrets"
read -rp "Restore the SSH keys and the GPG keys from GitHub? [y/N] " answer
if [ "$answer" = "y" ] || [ "$answer" = "Y" ]; then
    bash "$DOTFILES/scripts/secrets-restore.sh" \
        || echo "The restore failed. Run scripts/secrets-restore.sh again later."
fi

##################################################################################################
## 5. oh-my-zsh. The installer keeps the existing .zshrc.
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    echo "-- Installing oh-my-zsh..."
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

##################################################################################################
## 6. Config files
bash "$DOTFILES/scripts/link.sh"

##################################################################################################
## 7. Git configuration
git config --global user.email "dmparekh007@gmail.com"
git config --global user.name "Dhaval Parekh"
git config --global init.defaultBranch main
git config --global gpg.program gpg

## Sign commits only when a GPG secret key is on this machine.
if [ -n "$(gpg --list-secret-keys --with-colons 2> /dev/null)" ]; then
    git config --global commit.gpgsign true
fi

##################################################################################################
## 8. Node, global npm tools and the AI coding agents
bash "$DOTFILES/scripts/agents.sh"

##################################################################################################
## 9. macOS preferences
bash "$DOTFILES/scripts/osx.sh"

echo "Setup completed. Restart the machine."

#!/usr/bin/env bash
## Usage: bash scripts/brew.sh
## Installs Homebrew, then installs every package in the Brewfile.

set -uo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

##################################################################################################
## Install Homebrew.
if ! command -v brew &> /dev/null && [ ! -x /opt/homebrew/bin/brew ]; then
    echo "-- Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

if [ -x /opt/homebrew/bin/brew ]; then
    BREW_BIN=/opt/homebrew/bin/brew
else
    BREW_BIN="$(command -v brew)"
fi

## Add Homebrew to the login shell. Do not add the line twice.
SHELLENV_LINE="eval \"\$(${BREW_BIN} shellenv)\""
touch "$HOME/.zprofile"
if ! grep -qF "$SHELLENV_LINE" "$HOME/.zprofile"; then
    printf '\n%s\n' "$SHELLENV_LINE" >> "$HOME/.zprofile"
fi
eval "$("$BREW_BIN" shellenv)"

##################################################################################################
## Install packages.
echo "-- Homebrew update."
brew update

echo "-- Installing packages from the Brewfile."
if ! brew bundle --file "$DOTFILES/Brewfile"; then
    echo "Some packages failed. Read the output above, then run this script again."
fi

echo "-- Brew cleanup."
brew cleanup

echo "Homebrew setup completed."

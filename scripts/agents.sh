#!/usr/bin/env bash
## Usage: bash scripts/agents.sh
## Installs Node, the global npm tools and the agy CLI.
## The Brewfile installs claude, codex, copilot and the Antigravity app.

set -uo pipefail

##################################################################################################
## Node through nvm.
export NVM_DIR="$HOME/.nvm"
mkdir -p "$NVM_DIR"

NVM_SH="$(brew --prefix nvm 2> /dev/null)/nvm.sh"
if [ -s "$NVM_SH" ]; then
    set +u
    # shellcheck disable=SC1090
    . "$NVM_SH"
    if ! nvm ls default &> /dev/null; then
        echo "-- Installing Node LTS..."
        nvm install --lts
        nvm alias default 'lts/*'
    fi
    nvm use default > /dev/null
    set -u

    echo "-- Installing global npm tools..."
    npm install -g @automattic/vip pm2
else
    echo "nvm is missing. Run scripts/brew.sh first."
fi

##################################################################################################
## Antigravity CLI (agy). Homebrew has the app only, not the CLI.
if ! command -v agy &> /dev/null && [ ! -x "$HOME/.local/bin/agy" ]; then
    echo "-- Installing the Antigravity CLI..."
    curl -fsSL https://antigravity.google/cli/install.sh | bash
fi

##################################################################################################
## graphify. The rules in config/claude/CLAUDE.md name this tool.
if command -v pipx &> /dev/null && ! command -v graphify &> /dev/null; then
    echo "-- Installing graphify..."
    pipx install graphifyy
fi

##################################################################################################
## Each agent keeps its token on the machine. The repository does not store tokens.
cat << 'EOF'

Sign in to each agent once. Start the agent and follow its sign-in prompt:
  claude
  codex
  copilot
  agy
EOF

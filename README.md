# Dhaval's Dotfiles

These files set up a new Mac. No step needs an SSH key.

### Setup on a fresh machine

1. Sign in to the App Store. The Brewfile installs Xcode from it.
2. Clone the repository over HTTPS.
3. Run the setup script.

```
git clone https://github.com/dhaval-parekh/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./setup.sh
```

The setup script does these steps in order:

1. It installs the Xcode Command Line Tools.
2. It installs Homebrew and every package in the `Brewfile`.
3. It signs in to GitHub over HTTPS with `gh auth login`.
4. It restores the SSH keys and the GPG keys from the private repository `dotfiles-secrets`.
5. It installs oh-my-zsh.
6. It links the config files into the home directory.
7. It sets the Git configuration.
8. It installs Node, the global npm tools and the AI coding agents.
9. It sets the macOS preferences.

### SSH keys and GPG keys

The private repository `dotfiles-secrets` holds one encrypted file, `secrets.tar.gz.gpg`.
The file holds `~/.ssh` and the GPG secret keys.
GPG encrypts the file with AES256 and a passphrase before the upload.
The plain keys never leave the machine.

**Make or update the backup.** Run this each time a key changes:

```
bash scripts/secrets-backup.sh
```

The script asks for the backup passphrase, checks that the passphrase opens the file, then uploads the file.
The script creates the private repository on the first run.

**Restore on a new Mac.** The setup script does this in step 4. To do it by hand:

```
brew install gh gnupg
gh auth login
bash scripts/secrets-restore.sh
```

The restore script stops if a file in `~/.ssh` has different content. It never replaces a key.

Rules for the passphrase:

- Use five random words or more. The script refuses a passphrase of less than 16 characters.
- Keep the passphrase outside the Mac, for example in a password manager or on paper.
- Nobody can recover a lost passphrase. A lost passphrase means a lost backup.

Old versions of the file stay in the history of `dotfiles-secrets`.
If a key or the passphrase leaks, replace the key. A new backup does not remove the old one.

Both scripts accept `--local <file>`. With it, they write or read a local file and do not use GitHub.

### AI coding agents

| Agent | Installed by |
| --- | --- |
| Claude Code (`claude`) | `Brewfile` |
| Codex (`codex`) | `Brewfile` |
| GitHub Copilot CLI (`copilot`) | `Brewfile` |
| Antigravity app | `Brewfile` |
| Antigravity CLI (`agy`) | `scripts/agents.sh` |

Each agent keeps its token on the machine. This repository is public and stores no token.
Sign in to each agent once after the setup.

### Structure

```
	- Brewfile        -- All Homebrew packages, casks and App Store apps.
	- setup.sh        -- Runs every step on a fresh machine.
	- scripts         -- Contains all scripts.
	- config          -- Contains all config files.
	- config/claude   -- Rules and settings for Claude Code.
```

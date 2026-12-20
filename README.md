# Dhaval's Dotfiles

These files set up a new Mac. No step needs an SSH key or an iCloud login.

## Part 1: Before you leave the old Mac

Do these steps while the old Mac still works.

1. Update the encrypted backup of the SSH keys and the GPG keys.

   ```
   bash ~/dotfiles/scripts/secrets-backup.sh
   ```

2. Make sure that the backup passphrase is in a place outside the Mac.
3. Push every local change in `~/dotfiles` to GitHub.
4. Optional: save the lists of installed packages to `~/migration`.

   ```
   bash ~/dotfiles/scripts/backup.sh
   ```

## Part 2: Set up the new Mac

1. Complete the macOS setup assistant.
2. Open the App Store and sign in. The `Brewfile` installs Xcode from the App Store.
3. Open Terminal and install the Xcode Command Line Tools. They provide `git`.

   ```
   xcode-select --install
   ```

4. Wait until the installer shows that it is complete.
5. Clone this repository over HTTPS.

   ```
   git clone https://github.com/dhaval-parekh/dotfiles.git ~/dotfiles
   ```

6. Run the setup script.

   ```
   cd ~/dotfiles
   bash ./setup.sh
   ```

7. Answer the prompts of the setup script. The table below shows each prompt.
8. Restart the Mac.

### Prompts of the setup script

| Prompt | Answer |
| --- | --- |
| Password for Homebrew | The login password of the Mac. |
| GitHub sign-in | Press Enter. The browser opens. Type the code from the terminal. |
| `Restore the SSH keys and the GPG keys from GitHub? [y/N]` | Type `y`. |
| `Backup passphrase:` | The backup passphrase from Part 1. |
| Password for the macOS preferences | The login password of the Mac. |

### What the setup script does

1. It installs the Xcode Command Line Tools, if they are missing.
2. It installs Homebrew and every package in the `Brewfile`.
3. It signs in to GitHub over HTTPS with `gh auth login`.
4. It restores the SSH keys and the GPG keys from the private repository `dotfiles-secrets`.
5. It installs oh-my-zsh.
6. It links the config files into the home directory.
7. It sets the Git configuration.
8. It installs Node, the global npm tools and the AI coding agents.
9. It sets the macOS preferences.

You can run the setup script again. It does not install a package twice and it does not replace a key.

## Part 3: After the setup

1. Check that the SSH key works with GitHub.

   ```
   ssh -T git@github.com
   ```

2. Start each AI coding agent once and follow its sign-in prompt: `claude`, `codex`, `copilot`, `agy`.
3. Sign in to the hosting tools: `gcloud`, `terminus` and `vip`.
4. Open Docker Desktop once and accept its terms.
5. Install these apps by hand. Homebrew does not provide them: Keynote, Kindle, Toggl Track, FileZilla.

## Run one step only

Each script works alone. Use this table when only one part needs a new run.

| Task | Command |
| --- | --- |
| Install or update the packages | `bash scripts/brew.sh` |
| Link the config files | `bash scripts/link.sh` |
| Install Node and the AI coding agents | `bash scripts/agents.sh` |
| Set the macOS preferences | `bash scripts/osx.sh` |
| Make or update the backup of the keys | `bash scripts/secrets-backup.sh` |
| Restore the keys | `bash scripts/secrets-restore.sh` |

## SSH keys and GPG keys

The private repository `dotfiles-secrets` holds one encrypted file, `secrets.tar.gz.gpg`.
The file holds `~/.ssh` and the GPG secret keys.
GPG encrypts the file with AES256 and a passphrase before the upload.
The plain keys never leave the machine.

**Make or update the backup.** Run this each time a key changes:

```
bash scripts/secrets-backup.sh
```

The script asks for the backup passphrase and checks that the passphrase opens the file.
Then the script uploads the file, downloads it again and compares the two copies.
The script creates the private repository on the first run.

A GPG dialog can open before the passphrase prompt.
The dialog wants the passphrase of the GPG key, not the backup passphrase.

**Restore on a new Mac.** The setup script does this in step 4. To do it by hand:

```
brew install gh gnupg
gh auth login
bash scripts/secrets-restore.sh
```

The restore script stops if a file in `~/.ssh` has different content. It never replaces a key.

**Test the backup.** This command restores into temporary directories and changes no real key:

```
mkdir -m 700 /tmp/gpgtest
SSH_DIR=/tmp/sshtest GNUPGHOME=/tmp/gpgtest bash scripts/secrets-restore.sh
diff -r ~/.ssh /tmp/sshtest
rm -rf /tmp/sshtest /tmp/gpgtest
```

The `diff` command shows only `agent` and `known_hosts.old`. The backup does not include them.

Rules for the passphrase:

- Use five random words or more. The script refuses a passphrase of less than 16 characters.
- Keep the passphrase outside the Mac, for example in a password manager or on paper.
- Nobody can recover a lost passphrase. A lost passphrase means a lost backup.

Old versions of the file stay in the history of `dotfiles-secrets`.
If a key or the passphrase leaks, replace the key. A new backup does not remove the old one.

The scripts use the repository `dotfiles-secrets` of the account that is signed in to `gh`.
Two variables change that. Both scripts read them:

```
DOTFILES_SECRETS_OWNER=other-account DOTFILES_SECRETS_REPO=other-name bash scripts/secrets-restore.sh
```

Use `DOTFILES_SECRETS_OWNER` when `gh` is signed in to a different account, for example a work account.
That account needs access to the repository.

Both scripts accept `--local <file>`. With it, they write or read a local file and do not use GitHub.

## AI coding agents

| Agent | Installed by |
| --- | --- |
| Claude Code (`claude`) | `Brewfile` |
| Codex (`codex`) | `Brewfile` |
| GitHub Copilot CLI (`copilot`) | `Brewfile` |
| Antigravity app | `Brewfile` |
| Antigravity CLI (`agy`) | `scripts/agents.sh` |

Each agent keeps its token on the machine. This repository is public and stores no token.

## Keep the repository up to date

- To add a package, add a line to the `Brewfile`, then run `brew bundle --file ~/dotfiles/Brewfile`.
- To add a shell setting, edit `config/.zshrc`. The file `~/.zshrc` is a link to it.
- To change the rules for Claude Code, edit `config/claude/CLAUDE.md`. The file `~/.claude/CLAUDE.md` is a link to it.
- After a change to a key, run `bash scripts/secrets-backup.sh`.

## Structure

```
	- Brewfile        -- All Homebrew packages, casks and App Store apps.
	- setup.sh        -- Runs every step on a fresh machine.
	- scripts         -- Contains all scripts.
	- config          -- Contains all config files.
	- config/claude   -- Rules and settings for Claude Code.
```

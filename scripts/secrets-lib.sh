#!/usr/bin/env bash
## Shared code for secrets-backup.sh and secrets-restore.sh.
## Do not run this file. The two scripts load it.

## Set DOTFILES_SECRETS_OWNER to use a GitHub account or organization
## that is not the account of the current "gh" login.
SECRETS_REPO_OWNER="${DOTFILES_SECRETS_OWNER:-}"
SECRETS_REPO_NAME="${DOTFILES_SECRETS_REPO:-dotfiles-secrets}"
SECRETS_FILE="secrets.tar.gz.gpg"
SSH_DIR="${SSH_DIR:-$HOME/.ssh}"
MIN_PASSPHRASE_LENGTH=16

PASSPHRASE=""

die() {
    echo "Error: $*" >&2
    exit 1
}

require_command() {
    command -v "$1" > /dev/null 2>&1 || die "The command '$1' is missing. Install it with: brew install $2"
}

## Reads the passphrase into PASSPHRASE.
## Pass "confirm" to ask twice and to enforce the minimum length.
read_passphrase() {
    local mode="${1:-}" again=""

    if [ -t 0 ]; then
        read -rsp "Backup passphrase: " PASSPHRASE
        echo
        if [ "$mode" = "confirm" ]; then
            read -rsp "Backup passphrase again: " again
            echo
            [ "$PASSPHRASE" = "$again" ] || die "The two passphrases are different."
        fi
    else
        IFS= read -r PASSPHRASE || true
    fi

    [ -n "$PASSPHRASE" ] || die "The passphrase is empty."
    if [ "$mode" = "confirm" ] && [ "${#PASSPHRASE}" -lt "$MIN_PASSPHRASE_LENGTH" ]; then
        die "The passphrase needs $MIN_PASSPHRASE_LENGTH characters or more."
    fi
}

## Encrypts stdin to the file $1 with the passphrase.
encrypt_to() {
    gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 3 \
        --no-symkey-cache --symmetric --cipher-algo AES256 \
        --s2k-digest-algo SHA512 --s2k-count 65011712 \
        --output "$1" 3< <(printf '%s\n' "$PASSPHRASE")
}

## Decrypts the file $1 to stdout with the passphrase.
decrypt_from() {
    gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 \
        --no-symkey-cache --decrypt "$1" 3< <(printf '%s\n' "$PASSPHRASE")
}

## Downloads the encrypted archive from the repository $1 to the file $2.
download_archive() {
    gh api -H "Accept: application/vnd.github.raw" "repos/$1/contents/$SECRETS_FILE" > "$2"
}

## Prints "owner/name" of the private repository for the backup.
secrets_repo() {
    local owner="$SECRETS_REPO_OWNER"
    if [ -z "$owner" ]; then
        owner="$(gh api user --jq .login)" || die "GitHub login failed. Run: gh auth login"
    fi
    echo "$owner/$SECRETS_REPO_NAME"
}

#!/usr/bin/env bash
## Usage: bash scripts/secrets-restore.sh
##        bash scripts/secrets-restore.sh --local /path/to/secrets.tar.gz.gpg
##
## Downloads the encrypted archive from the private GitHub repository
## "dotfiles-secrets", then restores ~/.ssh and the GPG secret keys.
## With --local, the script reads the archive from a file and downloads nothing.
##
## The script never replaces a file that has different content.

set -euo pipefail
umask 077

# shellcheck source=scripts/secrets-lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/secrets-lib.sh"

LOCAL_INPUT=""
if [ "${1:-}" = "--local" ]; then
    LOCAL_INPUT="${2:-}"
    [ -f "$LOCAL_INPUT" ] || die "The file '$LOCAL_INPUT' does not exist."
fi

require_command gpg gnupg

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

##################################################################################################
## Get the archive.
ARCHIVE="$WORK_DIR/$SECRETS_FILE"
if [ -n "$LOCAL_INPUT" ]; then
    cp "$LOCAL_INPUT" "$ARCHIVE"
else
    require_command gh gh
    REPO="$(secrets_repo)"
    echo "-- Downloading from $REPO..."
    gh api -H "Accept: application/vnd.github.raw" "repos/$REPO/contents/$SECRETS_FILE" > "$ARCHIVE" \
        || die "The download failed. Check that $REPO holds $SECRETS_FILE."
fi

##################################################################################################
## Decrypt into a private work directory.
read_passphrase

mkdir "$WORK_DIR/out"
decrypt_from "$ARCHIVE" | tar -xzf - -C "$WORK_DIR/out" \
    || die "The archive did not open. The passphrase is likely wrong."
[ -d "$WORK_DIR/out/ssh" ] || die "The archive holds no SSH directory."

##################################################################################################
## Stop before any copy if a file on this machine has different content.
CONFLICTS=""
while IFS= read -r -d '' file; do
    relative="${file#"$WORK_DIR/out/ssh/"}"
    target="$SSH_DIR/$relative"
    if [ -e "$target" ] && ! cmp -s "$file" "$target"; then
        CONFLICTS="$CONFLICTS  $target"$'\n'
    fi
done < <(find "$WORK_DIR/out/ssh" -type f -print0)

if [ -n "$CONFLICTS" ]; then
    printf 'These files exist with different content:\n%s' "$CONFLICTS" >&2
    die "Nothing was restored. Move those files away, then run the script again."
fi

##################################################################################################
## Restore the SSH directory and set strict permissions.
mkdir -p "$SSH_DIR"
cp -Rp "$WORK_DIR/out/ssh/." "$SSH_DIR/"
find "$SSH_DIR" -type d -exec chmod 700 {} +
find "$SSH_DIR" -type f -exec chmod 600 {} +
find "$SSH_DIR" -type f -name '*.pub' -exec chmod 644 {} +
echo "-- Restored $SSH_DIR"

##################################################################################################
## Restore the GPG secret keys.
if [ -s "$WORK_DIR/out/gnupg/secret-keys.asc" ]; then
    gpg --batch --import "$WORK_DIR/out/gnupg/secret-keys.asc"
    gpg --batch --import-ownertrust "$WORK_DIR/out/gnupg/ownertrust.txt"
    echo "-- Restored the GPG secret keys"
fi

echo "Done."

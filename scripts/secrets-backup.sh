#!/usr/bin/env bash
## Usage: bash scripts/secrets-backup.sh
##        bash scripts/secrets-backup.sh --local /path/to/secrets.tar.gz.gpg
##
## Makes one encrypted archive of ~/.ssh and the GPG secret keys.
## Uploads the archive to the private GitHub repository "dotfiles-secrets".
## With --local, the script writes the archive to a file and uploads nothing.
##
## Run this script again each time a key changes.
## The plain keys never leave this machine. Only the encrypted archive does.

set -euo pipefail
umask 077

# shellcheck source=scripts/secrets-lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/secrets-lib.sh"

LOCAL_OUTPUT=""
if [ "${1:-}" = "--local" ]; then
    LOCAL_OUTPUT="${2:-}"
    [ -n "$LOCAL_OUTPUT" ] || die "Give a file path after --local."
fi

require_command gpg gnupg
[ -d "$SSH_DIR" ] || die "The directory $SSH_DIR does not exist."
if [ -z "$LOCAL_OUTPUT" ]; then
    require_command gh gh
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

##################################################################################################
## Collect the GPG secret keys. GPG can ask for the passphrase of each key here.
mkdir -p "$WORK_DIR/stage/gnupg"
if [ -n "$(gpg --list-secret-keys --with-colons 2> /dev/null)" ]; then
    echo "-- Exporting the GPG secret keys..."
    echo "   A GPG dialog can open now. It wants the passphrase of the GPG key, not the backup passphrase."
    gpg --armor --export-secret-keys > "$WORK_DIR/stage/gnupg/secret-keys.asc"
    gpg --export-ownertrust > "$WORK_DIR/stage/gnupg/ownertrust.txt"
else
    echo "-- No GPG secret keys found. The archive holds the SSH directory only."
fi

##################################################################################################
## Encrypt. The plain archive goes through a pipe and never touches the disk.
echo "-- Choose or enter the backup passphrase. It protects the whole archive."
read_passphrase confirm

ARCHIVE="$WORK_DIR/$SECRETS_FILE"
SSH_PARENT="$(cd "$(dirname "$SSH_DIR")" && pwd)"
SSH_NAME="$(basename "$SSH_DIR")"

echo "-- Encrypting..."
tar -czf - \
    --exclude "$SSH_NAME/agent" \
    --exclude "$SSH_NAME/known_hosts.old" \
    -s ",^$SSH_NAME,ssh," \
    -C "$WORK_DIR/stage" gnupg \
    -C "$SSH_PARENT" "$SSH_NAME" \
    | encrypt_to "$ARCHIVE"

##################################################################################################
## Prove that the passphrase opens the archive before anything is uploaded.
FILE_COUNT="$(decrypt_from "$ARCHIVE" | tar -tzf - | grep -c '^ssh/.' || true)"
[ "$FILE_COUNT" -gt 0 ] || die "The check failed. The archive holds no SSH files."
echo "-- Check passed. The archive holds $FILE_COUNT SSH entries."

if [ -n "$LOCAL_OUTPUT" ]; then
    cp "$ARCHIVE" "$LOCAL_OUTPUT"
    echo "Done. Encrypted archive: $LOCAL_OUTPUT"
    exit 0
fi

##################################################################################################
## Upload through the GitHub API. This needs "gh auth login" only, not an SSH key.
REPO="$(secrets_repo)"

if ! VISIBILITY="$(gh repo view "$REPO" --json visibility --jq .visibility 2> /dev/null)"; then
    echo "-- Creating the private repository $REPO..."
    gh repo create "$REPO" --private --description "Encrypted backup of local secrets." > /dev/null
    VISIBILITY="$(gh repo view "$REPO" --json visibility --jq .visibility)"
fi
[ "$VISIBILITY" = "PRIVATE" ] || die "The repository $REPO is not private. Nothing was uploaded."

SHA="$(gh api "repos/$REPO/contents/$SECRETS_FILE" --jq .sha 2> /dev/null || true)"
SHA_FIELD=""
if [[ "$SHA" =~ ^[0-9a-f]{40}$ ]]; then
    SHA_FIELD=",\"sha\":\"$SHA\""
fi

echo "-- Uploading to $REPO..."
printf '{"message":"Update secrets backup %s","content":"%s"%s}' \
    "$(date +%Y-%m-%d)" "$(base64 < "$ARCHIVE" | tr -d '\n')" "$SHA_FIELD" \
    | gh api --method PUT "repos/$REPO/contents/$SECRETS_FILE" --input - > /dev/null

## Download the file again and compare it with the local archive.
download_archive "$REPO" "$WORK_DIR/downloaded" || die "The upload check failed. The download did not work."
cmp -s "$ARCHIVE" "$WORK_DIR/downloaded" || die "The upload check failed. The file on GitHub is different."
echo "-- Upload check passed. The file on GitHub matches the local archive."

echo "Done. Encrypted archive: https://github.com/$REPO/blob/HEAD/$SECRETS_FILE"
echo "Keep the passphrase outside this machine. Nobody can recover it."

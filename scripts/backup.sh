## bash backup.sh

## Backup old machine's key items
## source - https://github.com/paulirish/dotfiles/blob/master/setup-a-new-machine.sh

mkdir -p ~/migration/home
cd ~/migration

# what is worth reinstalling?
brew bundle dump --force --file ~/migration/Brewfile   # all brew, cask and mas installs
npm list -g --depth=0 	> npm-g-list.txt


# The SSH keys and the GPG keys do not go into ~/migration as plain files.
# Run scripts/secrets-backup.sh. It encrypts them and uploads them to GitHub.

cp /Library/Preferences/SystemConfiguration/com.apple.airport.preferences.plist ~/migration  # wifi

# cp -R ~/Library/Services ~/migration # automator stuff

# cp -R ~/Documents ~/migration

cp ~/.zsh_history ~/migration # back it up for fun?

# cp ~/.gitconfig.local ~/migration

# cp ~/.z ~/migration # z history file.

# Finder settings and TotalFinder settings
# Not sure how to do this yet. Really want to.

exit 0
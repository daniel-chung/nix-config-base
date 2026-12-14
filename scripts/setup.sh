#!/usr/bin/env bash
# Set up a new Mac with a machine config built on nix-config-base.
#
# Run on a fresh Mac (logged in as an administrator):
#   curl -fsSL https://raw.githubusercontent.com/daniel-chung/nix-config-base/main/scripts/setup.sh | bash
#
# It installs Xcode command line tools, Homebrew and Nix if missing, asks a few
# questions, writes a machine repo (flake.nix, home.nix, system.nix), and applies it.
#
# Answers can be given as flags instead of prompts:
#   --user you  --name work  --git-name "Your Name"  --git-email you@work.com  --dir ~/.config/nix-config
# --files-only  writes the repo and checks that it evaluates, without changing the system.
#
# This file is not used when building a configuration; Nix only reads what flake.nix references.
set -euo pipefail

BASE_URL="${BASE_URL:-github:daniel-chung/nix-config-base}"
NIX_BIN=/nix/var/nix/profiles/default/bin/nix
NIX_FLAGS=(--extra-experimental-features "nix-command flakes")

USER_NAME="" CONFIG_NAME="" GIT_NAME="" GIT_EMAIL="" DIR="" FILES_ONLY=0

say()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

# Read from the terminal, so prompts work when the script is piped from curl.
ask() {  # ask VAR "Question" "default"
  local var=$1 prompt=$2 default=${3:-} reply
  [[ -r /dev/tty ]] || die "no terminal for prompts; pass --user, --name, --git-name, --git-email instead"
  if [[ -n $default ]]; then prompt="$prompt [$default]"; fi
  read -r -p "$prompt: " reply </dev/tty
  printf -v "$var" '%s' "${reply:-$default}"
}

# Values end up inside Nix strings, so keep out characters that would need escaping.
check_nix_string() {
  [[ -n $2 ]] || die "$1 can't be empty"
  [[ $2 != *[\"\\\$]* ]] || die "$1 can't contain \", \\ or \$"
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --user)       USER_NAME=$2; shift 2 ;;
    --name)       CONFIG_NAME=$2; shift 2 ;;
    --git-name)   GIT_NAME=$2; shift 2 ;;
    --git-email)  GIT_EMAIL=$2; shift 2 ;;
    --dir)        DIR=$2; shift 2 ;;
    --files-only) FILES_ONLY=1; shift ;;
    -h|--help)    sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)            die "unknown option: $1" ;;
  esac
done

[[ $(uname -s) == Darwin ]] || die "this script is for macOS"
[[ $(uname -m) == arm64 ]]  || die "this script is for Apple Silicon Macs"
[[ $EUID -ne 0 ]]           || die "run as your normal user, not with sudo"

# ---- 1. Prerequisites ----
if [[ $FILES_ONLY -eq 0 ]]; then
  say "Checking administrator access (you may be asked for your password)"
  sudo -v </dev/tty

  if ! xcode-select -p >/dev/null 2>&1; then
    say "Installing Xcode command line tools. Finish the installer window to continue."
    xcode-select --install || true
    until xcode-select -p >/dev/null 2>&1; do sleep 5; done
  fi

  if [[ ! -x /opt/homebrew/bin/brew ]]; then
    say "Installing Homebrew"
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi

  if [[ ! -x $NIX_BIN ]]; then
    say "Installing Nix"
    sh <(curl -fsSL https://nixos.org/nix/install) --daemon </dev/tty
  fi
fi
[[ -x $NIX_BIN ]] || die "Nix isn't installed; run without --files-only first"
nix() { "$NIX_BIN" "${NIX_FLAGS[@]}" "$@"; }

# ---- 2. Questions ----
say "Machine details"
[[ -n $USER_NAME ]]   || ask USER_NAME "macOS username" "$(whoami)"
[[ -n $CONFIG_NAME ]] || ask CONFIG_NAME "Configuration name" "work"
[[ -n $GIT_NAME ]]    || ask GIT_NAME "Git name" ""
[[ -n $GIT_EMAIL ]]   || ask GIT_EMAIL "Git email" ""
[[ -n $DIR ]]         || ask DIR "Where to create the repo" "~/.config/nix-config"

[[ $CONFIG_NAME =~ ^[A-Za-z_][A-Za-z0-9_-]*$ ]] || die "configuration name must be letters, digits, - or _"
id -u "$USER_NAME" >/dev/null 2>&1 || die "no macOS user named '$USER_NAME' on this Mac (check with: whoami)"
[[ $USER_NAME == "$(whoami)" ]] || say "Note: $USER_NAME isn't the user running this script; Home Manager settings go to $USER_NAME"
check_nix_string "Git name" "$GIT_NAME"
check_nix_string "Git email" "$GIT_EMAIL"
check_nix_string "Repo folder" "$DIR"

DIR=${DIR/#\~/$HOME}                 # real path for this script
FLAKE_PATH=${DIR/#$HOME/\~}          # ~ form for the rebuild alias
if [[ -e $DIR && -n $(ls -A "$DIR" 2>/dev/null) ]]; then
  die "$DIR already exists and isn't empty; move it or pass --dir"
fi

# ---- 3. Machine repo ----
say "Creating $DIR"
mkdir -p "$DIR"
cd "$DIR"

cat > flake.nix <<EOF
{
  inputs.base.url = "$BASE_URL";

  outputs = { base, ... }: {
    darwinConfigurations.$CONFIG_NAME = base.lib.mkMac {
      user = "$USER_NAME";
      name = "$CONFIG_NAME";
      flakePath = "$FLAKE_PATH";
      darwinModules = [ ./system.nix ];
      homeModules = [ ./home.nix ];
    };
  };
}
EOF

cat > home.nix <<EOF
# Home Manager settings for this machine only. Shared ones come from nix-config-base.
{ ... }: {
  programs.git.settings.user = {
    name = "$GIT_NAME";
    email = "$GIT_EMAIL";
  };
}
EOF

cat > system.nix <<'EOF'
# macOS settings for this machine only. Shared ones come from nix-config-base.
{ ... }: {
  homebrew.casks = [ ];   # e.g. "slack"
}
EOF

git init -q -b main
git add .

# Lock as the normal user, so flake.lock isn't owned by root.
say "Locking inputs"
nix flake lock

GIT_ID=(-c "user.name=$GIT_NAME" -c "user.email=$GIT_EMAIL")
git add flake.lock
git "${GIT_ID[@]}" commit -q -m "Initial $CONFIG_NAME machine config"

if [[ $FILES_ONLY -eq 1 ]]; then
  say "Checking that the configuration evaluates"
  nix eval --raw ".#darwinConfigurations.$CONFIG_NAME.system.drvPath" >/dev/null
  say "Done. Files are in $DIR (system not changed)."
  exit 0
fi

# ---- 4. Apply ----
# The Nix installer edits these; nix-darwin refuses to replace files it doesn't recognize.
if [[ ! -e /run/current-system ]]; then
  for f in /etc/zshrc /etc/bashrc /etc/bash.bashrc; do
    if [[ -f $f && ! -L $f ]]; then
      say "Moving $f to $f.before-nix-darwin"
      sudo mv "$f" "$f.before-nix-darwin"
    fi
  done
fi

say "Applying the configuration (this takes a while the first time)"
sudo "$NIX_BIN" "${NIX_FLAGS[@]}" run nix-darwin/master#darwin-rebuild -- switch --flake "$DIR#$CONFIG_NAME"

say "Done."
cat <<EOF

Next:
  1. Set up an SSH key for GitHub:
       ssh-keygen -t ed25519 -C "$GIT_EMAIL"
       ssh-add --apple-use-keychain ~/.ssh/id_ed25519
       pbcopy < ~/.ssh/id_ed25519.pub
     Add the copied key at https://github.com/settings/keys (New SSH key), then check it:
       ssh -T git@github.com
  2. Open a new terminal. From now on, run \`rebuild\` after editing files in $FLAKE_PATH.
  3. Push the repo somewhere work allows, or keep it local:
       cd $FLAKE_PATH && git remote add origin <url> && git push -u origin main
EOF

# macOS system settings shared by every Mac (personal and work).
{ pkgs, user, ... }: {
  nixpkgs.hostPlatform = "aarch64-darwin";
  nix.settings.experimental-features = "nix-command flakes";
  system.primaryUser = user;
  users.users.${user}.home = "/Users/${user}";
  system.stateVersion = 6;

  environment.systemPackages = with pkgs; [ git ];
  homebrew = {
    enable = true;
    brews = [
      "neovim"
      "pyenv"
      "ripgrep"
      "fd"                # fd-find's Homebrew name is just "fd"
      "tree-sitter-cli"
      "fnm"
    ];
    casks = [
      "firefox"
      "ghostty"
      "font-jetbrains-mono-nerd-font"
    ];
  };

  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToEscape = true;
  };

  system.defaults = {
    NSGlobalDomain = {
      KeyRepeat = 2;                             # fastest repeat in System Settings
      InitialKeyRepeat = 15;                     # shortest delay in System Settings
      ApplePressAndHoldEnabled = false;          # repeat letters instead of accent popup
      "com.apple.swipescrolldirection" = false;  # natural scrolling off
    };

    trackpad.Clicking = true;                    # tap to click

    dock = {
      orientation = "left";
      autohide = true;
      tilesize = 36;                  # default is 64
      show-recents = false;           # hides recent apps section
      showAppExposeGestureEnabled = true;
      persistent-apps = [
        "/Applications/Ghostty.app"
        "/Applications/Firefox.app"
        "/System/Applications/Utilities/Disk Utility.app"
        "/System/Applications/System Settings.app"
        "/System/Applications/Utilities/Activity Monitor.app"
      ];
    };

    finder.AppleShowAllExtensions = true;
  };

  security.pam.services.sudo_local.touchIdAuth = true;

  nix.gc = {
    automatic = true;
    options = "--delete-older-than 30d";
  };
}

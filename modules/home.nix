# Home Manager settings shared by every Mac (personal and work).
# Machine-specific settings, such as git identity (name, email) and the `rebuild` alias, go in the consuming flake.
{ lib, pkgs, ... }: {
  home.stateVersion = "26.05";

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    shellAliases = {
      dev = "cd ~/Development";
      vi = "nvim";
    };

    profileExtra = ''
      eval "$(/opt/homebrew/bin/brew shellenv)"
    '';

    initContent = ''
      eval "$(pyenv init - zsh)"
      eval "$(fnm env --use-on-cd --shell zsh)"

      # oh-my-zsh git plugin, without the framework
      source ${pkgs.oh-my-zsh}/share/oh-my-zsh/lib/git.zsh
      source ${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins/git/git.plugin.zsh
    '';
  };

  programs.fzf.enable = true;

  programs.git = {
    enable = true;
    settings = {
      core.editor = "vim";
      init.defaultBranch = "main";
    };
  };

  home.activation.kickstartNvim = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -d "$HOME/.config/nvim" ]; then
      ${pkgs.git}/bin/git clone https://github.com/daniel-chung/kickstart.nvim.git "$HOME/.config/nvim"
    fi
  '';

  home.activation.createDevelopmentDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$HOME/Development"
  '';

  programs.tmux = {
    enable = true;
    mouse = true;
    escapeTime = 0;
    historyLimit = 50000;
    keyMode = "vi";
    terminal = "tmux-256color";
    extraConfig = ''
      set -ga terminal-overrides ",*256col*:Tc"
      set -g renumber-windows on

      # prefix = backtick
      set -g prefix '`'
      bind '`' send-prefix

      # splits (new pane keeps the current folder)
      bind '|' split-window -h -c "#{pane_current_path}"
      bind '-' split-window -v -c "#{pane_current_path}"

      # select pane: prefix + h/j/k/l
      bind h select-pane -L
      bind j select-pane -D
      bind k select-pane -U
      bind l select-pane -R

      # resize pane: prefix + Ctrl-h/j/k/l (repeatable)
      bind -r C-h resize-pane -L 5
      bind -r C-j resize-pane -D 5
      bind -r C-k resize-pane -U 5
      bind -r C-l resize-pane -R 5

      # prefix + p shows pane numbers, then press the number to jump
      set -g display-panes-time 3000
      bind p display-panes

      # show the selected pane
      set -g pane-border-style 'fg=colour238'
      set -g pane-active-border-style 'fg=colour39,bold'
      set -g window-style 'bg=colour234'
      set -g window-active-style 'bg=default'
      set -g pane-border-status top
      set -g pane-border-format "#{?pane_active,#[reverse],} #P: #{pane_current_command} #[default]"
    '';
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$python$nodejs$rust$nix_shell$cmd_duration$line_break$character";
      directory.truncation_length = 3;
      cmd_duration.min_time = 2000;
    };
  };

  programs.ghostty = {
    enable = true;
    package = null;                      # the app comes from Homebrew, so Nix only writes the config
    settings = {
      font-family = "JetBrainsMono Nerd Font";
      font-size = 14;
    };
  };
}

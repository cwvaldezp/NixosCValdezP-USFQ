{ pkgs, ... }:

{
  # ============================================================
  # ZSH
  # ============================================================
  programs.zsh.enable = true;

  # Shell predeterminado
  users.users.cvaldezp.shell = pkgs.zsh;

  # Alias
  programs.zsh.shellAliases = {
    l  = "eza";
    ll = "eza -lah --git";
    la = "eza -a";
    lt = "eza --tree --level=2";

    # Claude Code - perfiles independientes
    claude-maxAP  = "claude";
    claude-persCV = ''CLAUDE_CONFIG_DIR="$HOME/.claude-persCV" claude'';
  };

  # ============================================================
  # STARSHIP
  # ============================================================
  programs.starship = {
    enable = true;

    settings = {
      add_newline = true;
      command_timeout = 1000;

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };

      directory = {
        truncation_length = 4;
        truncate_to_repo = false;
      };

      git_branch = {
        symbol = "git:";
      };
    };
  };

  # ============================================================
  # ZOXIDE
  # ============================================================
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  # ============================================================
  # FZF
  # ============================================================
  programs.fzf = {
    keybindings = true;
    fuzzyCompletion = true;
  };
}

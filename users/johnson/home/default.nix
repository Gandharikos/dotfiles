{
  config,
  lib,
  osConfig,
  ...
}:
let
  isMinimal = osConfig ? dot && osConfig.dot.profiles.minimal.enable or false;
in
{
  imports = lib.dot.scanPaths ./.;

  my = {
    # keep-sorted start block=yes newline_separated=yes
    _1password-cli = {
      enable = !isMinimal;
      enableSshSocket = !isMinimal;
    };

    agy.enable = !isMinimal;

    atuin = {
      enable = true;
      autoLogin = !isMinimal;
    };

    backups.taildrop = {
      enable = builtins.elem osConfig.networking.hostName [
        "ymir"
        "tyr"
      ];
      directory =
        if osConfig.networking.hostName == "tyr" then
          "${config.home.homeDirectory}/Backups/freyr"
        else
          "${config.home.homeDirectory}/Documents/Backups/athena";
      schedule = "03:30";
    };

    bash.enable = true;

    bat.enable = true;

    bitwarden-cli.enable = !isMinimal;

    broot.enable = !isMinimal;

    brotab.enable = !isMinimal;

    btop.enable = true;

    carapace.enable = true;

    claude-code.enable = !isMinimal;

    codex = {
      enable = !isMinimal;
      useHeadroom = false;
    };

    direnv = {
      enable = true;
      silent = true;
    };

    duckdb.enable = !isMinimal;

    eza.enable = true;

    fastfetch.enable = true;

    fd.enable = true;

    fzf.enable = true;

    gh.enable = !isMinimal;

    git.enable = true;

    github-copilot-cli.enable = !isMinimal;

    glow.enable = !isMinimal;

    gui.apps.anki.enable = !isMinimal;

    gui.apps.bitwarden.enable = !isMinimal;

    gui.apps.discord.enable = !isMinimal;

    gui.apps.slack.enable = !isMinimal;

    gui.apps.telegram.enable = !isMinimal;

    headroom.enable = !isMinimal;

    herdr.enable = !isMinimal;

    hunk.enable = !isMinimal;

    jjui.enable = !isMinimal;

    jujutsu.enable = !isMinimal;

    kubernetes.enable = !isMinimal;

    langs = {
      cc = {
        enable = true;
      };

      ebpf = {
        enable = true;
      };

      node = {
        enable = true;
      };

      python = {
        enable = true;
      };

      rust = {
        enable = true;
      };

      # r = {
      #   enable = true;
      # };
    };

    lazygit.enable = !isMinimal;

    mail.enable = !isMinimal;

    mcp.enable = !isMinimal;

    mux = {
      default = if isMinimal then null else "herdr";
      autoStart = !isMinimal;
    };

    navi.enable = !isMinimal;

    neovim = {
      enable = true;
      distros = {
        default = lib.mkDefault (if isMinimal then "dotvim" else "lazyvim");
        dotvim.enable = lib.mkDefault true;
        lazyvim.enable = lib.mkDefault (!isMinimal);
      };
    };

    nix-index.enable = !isMinimal;

    nix-search-tv.enable = !isMinimal;

    nix-your-shell.enable = !isMinimal;

    numbat.enable = !isMinimal;

    opencode.enable = !isMinimal;

    pay-respects.enable = !isMinimal;

    pet.enable = !isMinimal;

    pi.enable = !isMinimal;

    rex.enable = !isMinimal;

    ripgrep.enable = true;

    ssh.gpgAgentForwarding = {
      enable = osConfig.dot.device.capabilities.yubikey;
      hosts = [ "ymir" ];
    };

    starship.enable = true;

    tailcat.enable = !isMinimal;

    tealdeer.enable = !isMinimal;

    tmux.enable = !isMinimal;

    tokei.enable = !isMinimal;

    topgrade.enable = !isMinimal;

    tuios.enable = !isMinimal;

    typst.enable = !isMinimal;

    wakatime.enable = !isMinimal;

    yazi.enable = !isMinimal;

    zk.enable = !isMinimal;

    zlib.enable = !isMinimal;

    zoxide.enable = true;
    # keep-sorted end
  };
}

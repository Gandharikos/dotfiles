{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.options) mkEnableOption mkOption;
  inherit (lib.types) nullOr enum;
  inherit (lib.modules) mkDefault mkIf;
  cfg = config.my.neovim;
  inherit (cfg) distros;
in
{
  imports = [
    ./dotvim.nix
    ./lazyvim.nix
  ];

  options.my.neovim = {
    enable = mkEnableOption "neovim" // {
      default = true;
    };

    distros.default = mkOption {
      type = nullOr (enum [
        "lazyvim"
        "dotvim"
      ]);
      default = "lazyvim";
      description = "The distribution loaded by bare nvim, or null for plain Neovim.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = distros.default == null || distros.${distros.default}.enable;
        message = "my.neovim.distros.default must select an enabled distribution or be null.";
      }
    ];

    programs.neovim = {
      enable = true;
      package =
        mkDefault
          inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;
      withNodeJs = mkDefault false;
      withRuby = mkDefault false;
      viAlias = mkDefault true;
      vimAlias = mkDefault true;
      vimdiffAlias = mkDefault true;
    };
  };
}

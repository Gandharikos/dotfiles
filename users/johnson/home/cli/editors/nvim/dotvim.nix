{
  self,
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.neovim;
  dotvim = self.packages.${pkgs.stdenv.hostPlatform.system}.nvim;
in
{
  options.my.neovim.distros.dotvim.enable = lib.mkEnableOption "the standalone dotvim command";

  config = lib.mkIf (cfg.enable && cfg.distros.dotvim.enable) {
    home.packages = [
      (pkgs.writeShellScriptBin "dotvim" ''
        exec ${dotvim}/bin/nvim "$@"
      '')
    ];

    # Keep one profile owner for nvim and preserve explicit NVIM_APPNAME overrides.
    programs.neovim.extraWrapperArgs = lib.optionals (cfg.distros.default == "dotvim") [
      "--run"
      ''
        case "''${NVIM_APPNAME:-nvim}" in
          nvim|dotvim) exec ${dotvim}/bin/nvim "$@" ;;
        esac
      ''
    ];
  };
}

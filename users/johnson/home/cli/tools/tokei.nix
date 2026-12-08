{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf;
  cfg = config.my.tokei;
in
{
  options.my.tokei.enable = mkEnableOption "tokei code statistics CLI";

  config = mkIf cfg.enable {
    home.packages = [ pkgs.tokei ];
  };
}

{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.meta) getExe;
  inherit (lib.dot) withUWSM;
  cfg = config.my.gui.desktop.niri;

  wl-paste = withUWSM pkgs (lib.getExe' pkgs.wl-clipboard "wl-paste") [ ];
  cliphist = getExe pkgs.cliphist;
in
{
  config = mkIf cfg.enable {
    programs.niri.settings.spawn-at-startup = [
      {
        command = wl-paste ++ [
          "--type"
          "text"
          "--watch"
          cliphist
          "store"
        ];
      }
      {
        command = wl-paste ++ [
          "--type"
          "image"
          "--watch"
          cliphist
          "store"
        ];
      }
    ];
  };
}

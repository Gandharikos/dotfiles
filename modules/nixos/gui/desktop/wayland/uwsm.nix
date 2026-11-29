{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.meta) getExe;
  inherit (config.dot.gui) session;
  sessionName = "${session.manager}-uwsm";
  uwsm' = getExe pkgs.uwsm;
in
{
  config = mkIf session.uwsm.enable {
    programs.uwsm.enable = true;
    services.displayManager.defaultSession = sessionName;
    dot.gui.session.command = "${uwsm'} start ${sessionName}.desktop";
  };
}

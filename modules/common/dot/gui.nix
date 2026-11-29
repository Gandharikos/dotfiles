{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.options) mkOption mkEnableOption;
  inherit (lib.types) enum nullOr str;
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (lib.meta) getExe;
  inherit (config) dot;

  waylandChoices = [
    "hyprland"
    "niri"
    "cosmic"
  ];
  uwsmChoices = [
    "hyprland"
    "niri"
  ];
  xorgChoices = [
    "i3"
    "bspwm"
    "awesome"
  ];
  darwinChoices = [
    "aerospace"
    "omniwm"
  ];
in
{
  # Graphical session configuration
  options.dot.gui.session = {
    backend = mkOption {
      type = enum (
        if isLinux then
          [
            "wayland"
            "xorg"
          ]
        else
          [ "darwin" ]
      );
      default = if isLinux then "wayland" else "darwin";
      description = "The graphical session backend.";
    };

    wayland.enable = mkEnableOption "Wayland desktop" // {
      default = dot.profiles.graphical.enable && dot.gui.session.backend == "wayland";
      internal = true;
      readOnly = true;
    };

    xorg.enable = mkEnableOption "Xorg desktop" // {
      default = dot.profiles.graphical.enable && dot.gui.session.backend == "xorg";
      internal = true;
      readOnly = true;
    };

    manager = mkOption {
      type = enum (
        if dot.gui.session.backend == "wayland" then
          waylandChoices
        else if dot.gui.session.backend == "xorg" then
          xorgChoices
        else
          darwinChoices
      );
      default =
        if dot.gui.session.backend == "wayland" then
          "hyprland"
        else if dot.gui.session.backend == "xorg" then
          "i3"
        else
          "aerospace";
      description = "The session manager for the selected backend.";
    };

    shell = mkOption {
      type = nullOr (enum [
        "dank-material-shell"
        "noctalia"
      ]);
      default = if isLinux && dot.gui.session.wayland.enable then "noctalia" else null;
      description = "The desktop shell to use.";
    };

    uwsm.enable = mkEnableOption "UWSM-managed desktop session" // {
      default = dot.gui.session.wayland.enable && builtins.elem dot.gui.session.manager uwsmChoices;
      internal = true;
      readOnly = true;
    };

    command = mkOption {
      type = str;
      default = getExe (builtins.getAttr dot.gui.session.manager pkgs);
      description = "Command used by the login manager to start the graphical session.";
    };
  };
}

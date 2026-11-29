{
  lib,
  config,
  ...
}:
let
  inherit (lib.dot) scanPaths;
  inherit (lib.modules) mkIf mkForce;
  # NOTE: wsl can use graphical desktop by docker, but it's not recommended
  isHeadless =
    config.dot.profiles.server.enable
    || config.dot.profiles.microvm.enable
    || config.dot.profiles.wsl.enable;
  cfg = config.dot.profiles.headless;
in
{
  imports = scanPaths ./.;
  options.dot.profiles.headless.enable = lib.mkEnableOption "enable headless profile" // {
    default = isHeadless;
  };

  config = mkIf cfg.enable {
    dot.profiles.graphical.enable = mkForce false;
    dot.nix.excludedInputs = [
      "dms"
      "hypr-dynamic-cursors"
      "hypridle"
      "hyprland"
      "niri"
      "noctalia"
      "noctalia-official-plugins"
      "noctalia-qs"
      "vicinae"
      "vicinae-extensions"
      "wallpapers"
    ];
  };
}

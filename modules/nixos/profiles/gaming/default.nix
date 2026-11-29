{
  config,
  lib,
  pkgs,
  ...
}:
let
  qs = lib.getExe pkgs.quickshell;
in
{
  imports = [ ./native-game-fixes.nix ];

  options.dot.profiles.gaming.enable = lib.mkEnableOption "desktop gaming tools and integration";

  config = lib.mkIf config.dot.profiles.gaming.enable {
    dot.profiles.graphical.enable = lib.mkDefault true;

    programs = {
      gamemode = {
        enable = true;
        enableRenice = true;
        settings = {
          general = {
            softrealtime = "auto";
            renice = 15;
          };
          custom = {
            start = "${qs} ipc call notifications disable";
            end = "${qs} ipc call notifications enable";
          };
        };
      };

      gamescope = {
        enable = true;
        enableWsi = true;
        capSysNice = true;
        args = [
          "--rt"
          "--expose-wayland"
        ];
      };

      steam = {
        enable = true;
        extraCompatPackages = [ pkgs.proton-ge-bin ];
        gamescopeSession = {
          enable = true;
          args = [
            "--rt"
            "--expose-wayland"
          ];
        };
      };
    };
  };
}

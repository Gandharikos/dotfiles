{
  lib,
  config,
  ...
}:
let
  isServer = config.dot.profiles.server.enable;
  inherit (lib.modules) mkIf;
in
{
  config = mkIf (!isServer) {
    networking.stevenblack = {
      enable = true;
      block = [
        "fakenews"
        "gambling"
        "porn"
        "social"
      ];
    };
  };
}

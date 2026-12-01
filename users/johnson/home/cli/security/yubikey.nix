{
  config,
  self,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  inherit (config.home) homeDirectory;
  inherit (lib.modules) mkIf;
in
{
  config = mkIf (pkgs.stdenv.hostPlatform.isLinux && osConfig.dot.security.u2f.enable) {
    sops.secrets.u2f_keys = {
      sopsFile = "${self}/secrets/${config.my.name}/u2f.yaml";
      path = "${homeDirectory}/.config/Yubico/u2f_keys";
    };
  };
}

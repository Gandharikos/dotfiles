{
  config,
  self,
  lib,
  osConfig,
  ...
}:
let
  inherit (config.home) homeDirectory;
  inherit (lib.modules) mkIf;
in
{
  config = mkIf osConfig.dot.yubikey.enable {
    sops.secrets.u2f_keys = {
      sopsFile = "${self}/secrets/${config.my.name}/u2f.yaml";
      path = "${homeDirectory}/.config/Yubico/u2f_keys";
    };
  };
}

{
  lib,
  ...
}:
let
  inherit (lib.options) mkOption mkEnableOption;
  inherit (lib.types) attrsOf strMatching submodule;
in
{
  options.dot.device = {
    capabilities.yubikey = mkEnableOption "YubiKey support" // {
      default = true;
    };

    yubikeys = mkOption {
      type = attrsOf (submodule {
        options.serial = mkOption {
          type = strMatching "[0-9]+";
          description = "YubiKey serial number reported by ykman.";
        };
      });
      default = {
        aegis.serial = "29642951"; # YubiKey 5C Nano — portable
        janus.serial = "30805408"; # YubiKey 5 NFC — backup
        mimir.serial = "32226619"; # YubiKey 5C NFC — primary
      };
      apply =
        devices:
        let
          serials = map (device: device.serial) (builtins.attrValues devices);
        in
        if
          !builtins.all (name: builtins.match "[a-zA-Z0-9][a-zA-Z0-9_-]*" name != null) (
            builtins.attrNames devices
          )
        then
          throw "dot.device.yubikeys names must be safe SSH handle names (letters, digits, underscores and hyphens)."
        else if builtins.length serials != builtins.length (lib.unique serials) then
          throw "dot.device.yubikeys serial numbers must be unique."
        else
          devices;
      description = "YubiKeys by SSH handle name, with a unique serial number per device.";
      example.portable.serial = "12345678";
    };
  };
}

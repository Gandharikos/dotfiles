{ config, lib, ... }:
{
  options.dot.security.u2f.enable =
    lib.mkEnableOption "PAM authentication with a registered U2F or FIDO2 key"
    // {
      default = config.dot.device.capabilities.yubikey;
      defaultText = lib.literalExpression "config.dot.device.capabilities.yubikey";
    };

  config = lib.mkIf config.dot.security.u2f.enable {
    security.pam.u2f = {
      enable = true;
      control = lib.mkDefault "sufficient";
      settings = {
        cue = true;
        authfile = "${config.dot.admin.homeDirectory}/.config/Yubico/u2f_keys";
      };
    };
  };
}

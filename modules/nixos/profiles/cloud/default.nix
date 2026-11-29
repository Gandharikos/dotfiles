{ config, lib, ... }:
let
  cfg = config.dot.profiles.cloud;
  providers = [
    "other"
    "hetzner"
    "oracle"
    "upcloud"
    "prepaidHost"
  ];
in
{
  imports = lib.dot.scanPaths ./.;

  options.dot.profiles.cloud = {
    enable = lib.mkEnableOption "the shared cloud guest profile";
    provider = lib.mkOption {
      type = lib.types.enum providers;
      default = "other";
      description = "Provider-specific settings to apply when cloud is enabled. Use other for the shared baseline only.";
    };
  }
  // lib.genAttrs providers (name: {
    enable = lib.mkOption {
      type = lib.types.bool;
      internal = true;
      readOnly = true;
      default = cfg.enable && cfg.provider == name;
      description = "Whether the active cloud provider is ${name}.";
    };
  });
}

{ config, lib, ... }:
let
  inherit (lib.modules) mkForce mkIf;
in
{
  config = mkIf config.dot.profiles.cloud.oracle.enable {
    services.thermald.enable = mkForce false;
  };
}

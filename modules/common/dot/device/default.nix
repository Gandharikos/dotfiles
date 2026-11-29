{ lib, ... }:
let
  inherit (lib.options) mkOption;
  inherit (lib.types) enum nullOr;
  inherit (lib.dot) scanPaths;
in
{
  imports = scanPaths ./.;
  # hardware
  options.dot.device = {
    gpu = mkOption {
      type = nullOr (enum [
        "intel"
        "nvidia"
        "amd"
        "hybrid-nv"
      ]);
      default = null;
      description = "The GPU of the system";
    };
    cpu = mkOption {
      type = nullOr (enum [
        "intel"
        "amd"
        "vm-intel"
        "vm-amd"
      ]);
      default = null;
      description = "The CPU of the system";
    };
  };
}

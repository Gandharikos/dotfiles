{
  config,
  inputs,
  lib,
  ...
}:
{
  config = lib.mkIf config.dot.profiles.minimal.enable {
    # Do not retain every flake input in a minimal host's system closure.
    nix = {
      nixPath = lib.mkForce [ ];
      registry = lib.mkForce { nixpkgs.flake = inputs.nixpkgs; };
    };
  };
}

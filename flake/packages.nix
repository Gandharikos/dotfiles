{
  inputs,
  lib,
  ...
}:
{
  perSystem =
    { pkgs, ... }:
    let
      builtPackages = lib.dot.callPackagesFromDir {
        directory = ../packages;
        inherit (pkgs) callPackage;
        extraArgs = { inherit inputs; };
      };

      supportedPackages = lib.filterAttrs (
        _name: package:
        package != null
        && (!(package ? meta.platforms) || lib.meta.availableOn pkgs.stdenv.hostPlatform package)
      ) builtPackages;
    in
    {
      packages = supportedPackages;
    };
}

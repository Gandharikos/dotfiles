# Standalone: do not import this fixture into any production host.
let
  deployed =
    (builtins.getFlake "github:Gandharikos/dotfiles/ec332ddcc8a2d8625956e8500e8bd96210f9fd79")
    .nixosConfigurations.athena;
  host = deployed.extendModules { modules = [ ../../hosts/athena/deploy-preflight.nix ]; };
  baseline = host.config.system.build.toplevel;
  trial = host.extendModules {
    modules = [
      { environment.etc."athena-deploy-rehearsal".text = "athena deployment rehearsal v1\n"; }
    ];
  };
in
assert
  baseline.outPath
  == "/nix/store/ipjqbpwl06hhaxdvpm1572w9d9slxd8d-nixos-system-athena-26.11.20261121.2786a2a";
{
  inherit baseline;
  candidate = trial.config.system.build.toplevel;
}

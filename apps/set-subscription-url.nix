{
  perSystem =
    { mkApp, pkgs, ... }:
    let
      python = pkgs.python3.withPackages (p: [ p.pyyaml ]);
    in
    {
      apps.set-subscription-url = mkApp {
        name = "set-subscription-url";
        description = "Atomically update proxy subscription_url and validated subscription_nodes";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.curl
          pkgs.jq
          pkgs.nix
          pkgs.openssh
          pkgs.sops
          python
        ];
        text = ''
          export FLAKE="''${FLAKE:-$PWD}"
          exec ${pkgs.bash}/bin/bash ${../scripts/set-subscription-url.sh} "$@"
        '';
      };
    };
}

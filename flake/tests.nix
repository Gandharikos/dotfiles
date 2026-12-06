{ self, lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      python = pkgs.python3.withPackages (ps: [ ps.pyyaml ]);
      testTools = with pkgs; [
        python
        bash
        coreutils
        jq
        openssh
      ];
      libTests = import ../tests/lib.nix { inherit lib; };
    in
    {
      checks = {
        lib-tests = pkgs.runCommand "lib-tests" { } ''
          echo '${builtins.toJSON libTests}' >/dev/null
          touch "$out"
        '';

        statix =
          pkgs.runCommand "statix-check"
            {
              nativeBuildInputs = [ pkgs.statix ];
            }
            ''
              statix check -c ${self}/statix.toml ${self}
              touch "$out"
            '';

        deadnix =
          pkgs.runCommand "deadnix-check"
            {
              nativeBuildInputs = [ pkgs.deadnix ];
            }
            ''
              deadnix --fail ${self}
              touch "$out"
            '';

        script-regressions = pkgs.runCommand "script-regressions" { nativeBuildInputs = testTools; } ''
          export PYTHONDONTWRITEBYTECODE=1
          unset SING_BOX SUB2SINGBOX
          python3 -m unittest discover -s ${self}/tests -v
          touch "$out"
        '';
      };

      devshells.tests = {
        devshell.name = "tests";
        packages =
          testTools
          ++ [
            pkgs.git
            pkgs.nix
          ]
          ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            pkgs.iproute2
            pkgs.util-linux
          ];
      };
    };
}

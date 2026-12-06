{ inputs, ... }:
{
  imports = [ inputs.treefmt.flakeModule ];
  perSystem =
    { config, ... }:
    {
      formatter = config.treefmt.build.wrapper;
      treefmt = {
        # package = pkgs.treefmt;
        projectRootFile = "flake.nix";
        programs = {
          # keep-sorted start
          actionlint.enable = true;
          deadnix.enable = true;
          keep-sorted.enable = true;
          nixfmt.enable = true;
          prettier.enable = true;
          ruff-check.enable = true;
          ruff-format.enable = true;
          shellcheck.enable = true;
          shfmt.enable = true;
          statix.enable = true;
          stylua.enable = true;
          taplo.enable = true;
          yamlfmt.enable = true;
          # keep-sorted end
        };

        settings = {
          on-unmatched = "info";
          tree-root-file = "flake.nix";

          global.excludes = [
            "LICENSE"
            # unsupported extensions
            "*.{gif,png,jpg,svg,tape,mts,lock,mod,sum,env,gitignore,age,pub}"
            "secrets/*"
          ];
          formatter = {
            # keep-sorted start block=yes newline_separated=yes
            actionlint = {
              includes = [
                ".github/workflows/*.yml"
                ".github/workflows/*.yaml"
              ];
            };

            deadnix = {
              priority = 1;
            };

            keep-sorted = {
              includes = [ "*" ];
            };

            nixfmt = {
              includes = [ "*.nix" ];
            };

            prettier = {
              settings = {
                write = true; # Automatically format files
                configPath = "../.prettierrc.yaml"; # relative to the flake root
              };
              includes = [ "*.{css,html,js,json,jsx,md,mdx,scss,ts}" ];
            };

            ruff-check = {
              priority = 1;
            };

            ruff-format = {
              priority = 2;
            };

            shellcheck = {
              options = [
                "--external-sources"
                "--source-path=SCRIPTDIR"
              ];
              excludes = [
                "*.envrc"
                "gdb/*"
                "zsh/*"
              ];
            };

            shfmt = {
              includes = [
                "*.envrc"
                "*.zshrc"
              ];
              excludes = [
                "gdb/*"
                "zsh/*"
              ];
            };

            statix = {
              includes = [ "*.nix" ];
            };

            taplo = {
              options = [ "format" ];
              includes = [ "*.toml" ];
            };

            yamlfmt = {
              includes = [
                "*.yml"
                "*.yaml"
              ];
            };
            # keep-sorted end
          };
        };
      };
      devshells.default = {
        commands = [
          {
            package = config.treefmt.build.wrapper;
            help = "Format all files";
            category = "nix";
          }
        ];
      };
    };
}

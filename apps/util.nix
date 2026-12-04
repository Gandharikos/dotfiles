{
  perSystem =
    { pkgs, ... }:
    {
      _module.args.mkApp =
        {
          name,
          description,
          runtimeInputs,
          text,
        }:
        {
          meta = { inherit description; };
          program = pkgs.writeShellApplication {
            inherit name runtimeInputs;
            text = ''
              export NIX_CONFIG="''${NIX_CONFIG:-}"$'\n'"extra-experimental-features = nix-command flakes pipe-operators"
            ''
            + text;
          };
        };
    };
}

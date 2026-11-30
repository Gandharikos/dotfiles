/*
  Assemble the helpers exposed as `lib.dot`. Load core first: merging the
  other files must not depend on the library being assembled.

  # Arguments
  - [lib] The extended nixpkgs library supplied by the flake.

  # Type
  `import ./lib :: AttrSet -> AttrSet`

  # Example
  ```nix
  (import ./lib { inherit lib; }).vec2 1 2
  => "1 2"
  ```
*/
{ lib, ... }:
let
  arg = { inherit lib; };
  core = import ./core.nix arg;
in
core.deepMerge [
  core
  (core.importAndMerge [
    ./paths.nix
    ./modules.nix
    ./hardware.nix
    ./geometry.nix
    ./workspaces.nix
    ./commands.nix
    ./users.nix
  ] arg)
]

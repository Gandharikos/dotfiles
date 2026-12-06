{ lib, ... }:
let
  relativeToRoot = lib.path.append ../.;
  relativeToConfig = lib.path.append ../config/.;
  getNixFiles' =
    path: builtins.readDir path |> builtins.attrNames |> lib.filter (name: lib.hasSuffix ".nix" name);
  mergeAttrs' = attrsList: attrsList |> lib.foldl' (acc: attrs: acc // attrs) { };
in
{
  /*
    Resolve paths below the repository root or its `config/` directory.
    `getFile` is another name for `relativeToRoot`; it does not read the file.

    # Arguments
    - [relativePath] Path component relative to the chosen base.

    # Type
    `relativeToRoot, relativeToConfig, getFile :: String -> Path`

    # Example
    ```nix
    relativeToConfig "hypr/hyprland.lua" == getFile "config/hypr/hyprland.lua"
    => true
    ```
  */
  inherit relativeToRoot relativeToConfig;
  getFile = relativeToRoot;
  /*
    Import immediate entries ending in `.nix` (including `default.nix`).
    Merge shallowly in name order; later files win on duplicate keys.

    # Arguments
    - [path, args] Directory and arguments for each file.

    # Type
    `importDir :: Path -> AttrSet -> AttrSet`

    # Example
    ```nix
    importDir ./hooks { inherit pkgs; }
    ```
  */
  importDir =
    path: args: getNixFiles' path |> map (name: import (path + "/${name}") args) |> mergeAttrs';
  /*
    Discover sibling modules without importing this directory's own default.nix.
    Include `.nix` entries and subdirectories with a default.nix; do not recurse.

    # Arguments
    - [path] Directory to scan.

    # Type
    `scanPaths :: Path -> [Path]`

    # Example
    ```nix
    imports = lib.dot.scanPaths ./.;
    ```
  */
  scanPaths =
    path:
    builtins.readDir path
    |> lib.attrsets.filterAttrs (
      name: _type:
      (_type == "directory" && builtins.pathExists (path + "/${name}/default.nix")) # include directories
      || (
        (name != "default.nix") # ignore default.nix
        && (lib.strings.hasSuffix ".nix" name) # include .nix files
      )
    )
    |> builtins.attrNames
    |> builtins.map (f: (path + "/${f}"));

  /*
    Load and call a directory of package definitions recursively with fixed-point
    self-references, supporting both `<name>.nix` files and `<name>/default.nix`
    subdirectories.

    # Arguments
    - [directory] Root directory containing package definitions.
    - [callPackage] Package caller (e.g. `pkgs.callPackage` or `final.callPackage`).
    - [extraArgs] Additional arguments merged into each package call.

    # Type
    `callPackagesFromDir :: { directory :: Path, callPackage :: Function, extraArgs ? AttrSet } -> AttrSet`

    # Example
    ```nix
    callPackagesFromDir { directory = ../packages; inherit (pkgs) callPackage; extraArgs = { inherit inputs; }; }
    ```
  */
  callPackagesFromDir =
    {
      directory,
      callPackage,
      extraArgs ? { },
    }:
    let
      packageFunctions = lib.filesystem.packagesFromDirectoryRecursive {
        inherit directory;
        callPackage = file: _args: import file;
      };
    in
    lib.fix (
      self:
      lib.mapAttrs (
        _name: packageData:
        let
          packageFn = packageData.default or packageData;
        in
        callPackage packageFn (self // extraArgs)
      ) packageFunctions
    );

  /*
    Expose an extras plugin under its basename in Neovim's plugin directory.

    # Arguments
    - [path] Relative path below `config/nvim/lua/plugins/extras/`.

    # Type
    `sourceLua :: String -> AttrSet`

    # Example
    ```nix
    xdg.configFile = lib.dot.sourceLua "lang/rust.lua";
    ```
  */
  sourceLua =
    path:
    let
      name = builtins.baseNameOf path;

      sourcePath = "nvim/lua/plugins/extras/${path}";

      key = "nvim/lua/plugins/${name}";
    in
    {
      "${key}".source = relativeToConfig sourcePath;
    };
}

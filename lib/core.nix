# This is the very core of the lib.
# IT MUST ONLY DEPEND ON ITSELF OR EXTERNAL LIBS TO AVOID INFINITE RECURSION.
{ lib, ... }:
rec {
  /*
    Merge plain sets, not module definitions. Recurse on colliding sets,
    concatenate and deduplicate colliding lists, otherwise take the last value.

    # Arguments
    - [attrs] Attribute sets in increasing order of precedence.

    # Type
    `deepMerge :: [AttrSet] -> AttrSet`

    # Example
    ```nix
    deepMerge [ { a.x = 1; b = [ 1 ]; } { a.y = 2; b = [ 1 2 ]; } ]
    => { a = { x = 1; y = 2; }; b = [ 1 2 ]; }
    ```
  */
  deepMerge =
    attrs:
    let
      merge = builtins.zipAttrsWith (
        _: values:
        if builtins.tail values == [ ] then
          builtins.head values
        else if builtins.all builtins.isList values then
          values |> lib.concatLists |> lib.unique
        else if builtins.all builtins.isAttrs values then
          merge values
        else
          lib.last values
      );
    in
    merge attrs;

  /*
    Resolve function-valued files recursively. Imports are merged *after*
    their parent. This does not evaluate NixOS module options or priorities.

    # Arguments
    - [file, args] Root file and arguments passed to every imported function.

    # Type
    `resolveImports :: Path -> AttrSet -> AttrSet`

    # Example
    ```nix
    resolveImports ./plugins.nix { inherit pkgs; }
    ```
  */
  resolveImports =
    file: args:
    let
      module = import file args;
    in
    if module ? imports then
      deepMerge ([ module ] ++ (builtins.map (submodule: resolveImports submodule args) module.imports))
    else
      module;

  /*
    Import each file once, without following its `imports`, then deep-merge.

    # Arguments
    - [paths, args] Ordered files and shared function arguments.

    # Type
    `importAndMerge :: [Path] -> AttrSet -> AttrSet`

    # Example
    ```nix
    importAndMerge [ ./hardware.nix ./geometry.nix ] { inherit lib; }
    ```
  */
  importAndMerge = paths: args: paths |> builtins.map (file: import file args) |> deepMerge;

  /*
    Option-type merge hook for plain attribute sets; not a complete option type.

    # Arguments
    - [_] Option location (unused).
    - [definitions] Ordered module definitions carrying a `value` field.

    # Type
    `types.attrs.merge :: [String] -> [Definition] -> AttrSet`

    # Example
    ```nix
    types.attrs.merge [ "example" ] [ { value.a = 1; } { value.b = 2; } ]
    => { a = 1; b = 2; }
    ```
  */
  types.attrs.merge =
    _: definitions: definitions |> builtins.map (definition: definition.value) |> deepMerge;
}

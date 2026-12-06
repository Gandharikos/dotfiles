{ lib, ... }:
let
  inherit (lib.trivial) mod;

  mkWorkspaceBindings =
    commands: format: n:
    let
      wsDigit = mod n 10;
      key = toString wsDigit;
    in
    builtins.map (cmd: format cmd key (toString n)) commands;

  /*
    Generate bindings in workspace order, then command order. The tenth
    workspace uses key "0" but keeps "10" as its action argument.

    # Arguments
    - [commands, format] Commands and a function taking command, key and workspace number.
    - [n] Number of workspaces, numbered from one.

    # Type
    `mkWorkspaces :: [a] -> (a -> String -> String -> b) -> Int -> [b]`

    # Example
    ```nix
    mkWorkspaces [ "go" ] (cmd: key: ws: "${cmd}:${key}:${ws}") 2
    => [ "go:1:1" "go:2:2" ]
    ```
  */
  mkWorkspaces =
    commands: format: n:
    builtins.concatLists (builtins.genList (i: mkWorkspaceBindings commands format (i + 1)) n);

  aerospaceFormat = cmd: key: workspaceNum: {
    name = "${cmd.modifier}-${key}";
    value = "${cmd.action} ${workspaceNum}";
  };

  /*
    Build an AeroSpace binding set for switching and moving windows.

    # Arguments
    - [modKey, n] Base modifier and workspace count.

    # Type
    `mkAerospaceWorkspaces :: String -> Int -> AttrSet`

    # Example
    ```nix
    (mkAerospaceWorkspaces "alt" 1).alt-shift-1
    => "move-node-to-workspace 1"
    ```
  */
  mkAerospaceWorkspaces =
    modKey: n:
    let
      ws = mkWorkspaces [
        {
          modifier = modKey;
          action = "workspace";
        }
        {
          modifier = "${modKey}-shift";
          action = "move-node-to-workspace";
        }
      ] aerospaceFormat n;
    in
    builtins.listToAttrs ws;

  /*
    Build OmniWM shortcuts for keys 1–9 and zero-based workspace IDs.

    # Arguments
    - [modKey, n] Base modifier and workspace count (capped at nine).

    # Type
    `mkOmniwmWorkspaces :: String -> Int -> [AttrSet]`

    # Example
    ```nix
    builtins.head (mkOmniwmWorkspaces "Alt" 1)
    => { id = "switchWorkspace.0"; binding = "Alt+1"; }
    ```
  */
  mkOmniwmWorkspaces =
    modKey: n:
    let
      count = lib.min 9 (lib.max 0 n);
    in
    builtins.concatLists (
      builtins.genList (i: [
        {
          id = "switchWorkspace.${toString i}";
          binding = "${modKey}+${toString (i + 1)}";
        }
        {
          id = "moveToWorkspace.${toString i}";
          binding = "${modKey}+Shift+${toString (i + 1)}";
        }
      ]) count
    );
in
{
  inherit
    mkWorkspaces
    mkAerospaceWorkspaces
    mkOmniwmWorkspaces
    ;
}

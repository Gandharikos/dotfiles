{ lib, ... }:
let
  /*
    Build `uwsm app` argv without shell quoting. Only escape the list if the
    consumer expects a shell command instead of argv.

    # Arguments
    - [pkgs] Package set providing UWSM.
    - [exe, args] Executable path and its arguments.

    # Type
    `withUWSM :: Pkgs -> Executable -> [Stringable] -> [String]`

    # Example
    ```nix
    withUWSM pkgs (lib.getExe pkgs.mpv) [ "two words.mp4" ]
    => [ "…/bin/uwsm" "app" "--" "…/bin/mpv" "two words.mp4" ]
    ```
  */
  withUWSM =
    pkgs: exe: args:
    [
      (lib.getExe pkgs.uwsm)
      "app"
      "--"
      (toString exe)
    ]
    ++ map toString args;
in
{
  inherit withUWSM;

  /*
    Launcher option type: normalize a single program string to argv, without
    shell splitting. Use a list for arguments or a path containing spaces.

    # Type
    `argv :: OptionType`

    # Example
    ```nix
    command = lib.mkOption { type = lib.dot.types.argv; default = [ ]; };
    ```
  */
  types.argv = lib.types.coercedTo lib.types.str (
    value:
    if lib.hasInfix " " value then
      throw "Use an argv list for commands with arguments or spaces."
    else
      [ value ]
  ) (lib.types.listOf lib.types.str);

  /*
    Run a store-backed shell script through UWSM.

    # Arguments
    - [pkgs] Package set for the script and UWSM.
    - [name, text] Script name and shell body.

    # Type
    `withUWSM' :: Pkgs -> String -> String -> [String]`

    # Example
    ```nix
    withUWSM' pkgs "hello" "echo hello"
    => [ "…/bin/uwsm" "app" "--" "/nix/store/…-hello" ]
    ```
  */
  withUWSM' =
    pkgs: name: text:
    withUWSM pkgs (pkgs.writeShellScript name text) [ ];
}

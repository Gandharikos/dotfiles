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

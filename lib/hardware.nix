_:
let
  /*
    *
    check if the host platform is linux and x86

    # Arguments

    - [pkgs] the package set

    # Type

    ```
    isx86Linux :: AttrSet -> Bool
    ```

    # Example

    ```nix
    isx86Linux pkgs
    => true
    ```
  */
  isx86Linux = pkgs: pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86;

  /*
    *
    Return the first configured monitor record (the list must be nonempty).

    # Arguments

    - [config] the configuration that nixosConfigurations provides

    # Type

    ```
    primaryMonitor :: AttrSet -> AttrSet
    ```

    # Example

    ```nix
    (primaryMonitor osConfig).name
    => "DP-1"
    ```
  */
  primaryMonitor = config: builtins.elemAt config.dot.device.monitors 0;
in
{
  inherit isx86Linux primaryMonitor;
}

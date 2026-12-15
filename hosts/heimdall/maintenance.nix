{ lib, ... }:
{
  # Filter the merged value rather than replacing the inherited security/boot parameters.
  # This option extension is imported only by Heimdall; other hosts retain their declarations.
  options.boot.kernelParams = lib.mkOption {
    apply = builtins.filter (
      param:
      !(builtins.elem param [
        "nohz_full=4-7"
        "i915.fastboot=1"
      ])
    );
  };
}

{
  pkgs,
  config,
  ...
}:
let
  enable = config.dot.profiles.workstation.enable;
in
{
  services.scx-loader = {
    inherit enable;
    config.default_sched = "scx_bpfland";
    schedsPackages = [ pkgs.scx.rustscheds ];
  };
}

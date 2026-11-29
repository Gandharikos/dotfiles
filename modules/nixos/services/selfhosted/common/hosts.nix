{
  config,
  lib,
  ...
}:
let
  cfg = config.dot.selfhosted;
  inherit (lib.attrsets) attrValues filterAttrs;
  inherit (lib.modules) mkIf;

  proxyHostNames = map (service: service.hostName) (
    attrValues (filterAttrs (_: service: service.localHostAlias) cfg.proxyBackends)
  );
in
{
  config = mkIf config.dot.profiles.selfhosted.enable {
    networking.hosts."127.0.0.1" = proxyHostNames;
  };
}

{
  config,
  lib,
  ...
}:
let
  cfg = config.dot.services.ollama;
in
{
  config = lib.mkIf cfg.enable {
    services.ollama = {
      enable = true;
      inherit (cfg)
        package
        host
        port
        loadModels
        openFirewall
        ;
    };
  };
}

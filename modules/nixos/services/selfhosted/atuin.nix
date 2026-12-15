{
  config,
  lib,
  ...
}:
let
  cfg = config.dot.selfhosted.services.atuin;
  selfhosted = config.dot.selfhosted;
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkOption;
  inherit (lib.types) bool int;
in
{
  options.dot.selfhosted.services.atuin =
    lib.dot.mkSelfhostedServiceOptions {
      inherit config;
      name = "atuin";
      displayName = "Atuin";
      subdomain = "atuin";
      defaultPort = 8888;
      defaultEnable = false;
    }
    // {
      openRegistration = mkOption {
        type = bool;
        default = false;
        description = "Whether new user registrations are allowed on the Atuin server.";
      };

      maxHistoryLength = mkOption {
        type = int;
        default = 1024 * 16;
        description = "Maximum length of each history item stored by the Atuin server.";
      };
    };

  config = mkIf cfg.enable {
    dot.selfhosted = {
      proxyBackends.atuin = {
        inherit (cfg)
          host
          hostName
          localHostAlias
          port
          scheme
          ;
      };
      services.gatus.endpoints = [ (lib.dot.mkGatusEndpoint "atuin" cfg) ];
    };

    # Caddy has no default request body size limit; relax Nginx's default 1m
    # limit when Nginx is selected so large Atuin Threads sync payloads succeed.
    services.nginx.virtualHosts = mkIf (selfhosted.reverseProxy == "nginx") {
      ${cfg.hostName}.extraConfig = "client_max_body_size 0;";
    };

    services.atuin = {
      enable = true;
      inherit (cfg)
        host
        port
        openRegistration
        maxHistoryLength
        ;
      database.createLocally = true;
      openFirewall = false;
    };
  };
}

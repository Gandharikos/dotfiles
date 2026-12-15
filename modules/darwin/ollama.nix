{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dot.services.ollama;
in
{
  options.dot.services.ollama = {
    enable = lib.mkEnableOption "Ollama local LLM server";

    package = lib.mkPackageOption pkgs "ollama" { };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address Ollama binds to. Use 0.0.0.0 to expose on LAN/Tailscale.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 11434;
      description = "TCP port Ollama listens on.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    launchd.user.agents.ollama = {
      serviceConfig = {
        ProgramArguments = [
          (lib.getExe cfg.package)
          "serve"
        ];
        EnvironmentVariables = {
          OLLAMA_HOST = "${cfg.host}:${toString cfg.port}";
        };
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/tmp/ollama.out.log";
        StandardErrorPath = "/tmp/ollama.err.log";
      };
    };
  };
}

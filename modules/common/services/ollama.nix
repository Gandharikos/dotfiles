{
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.options) mkEnableOption mkOption mkPackageOption;
  inherit (lib.types)
    bool
    listOf
    port
    str
    ;
in
{
  options.dot.services.ollama = {
    enable = mkEnableOption "Ollama local LLM server";

    package = mkPackageOption pkgs "ollama" { };

    host = mkOption {
      type = str;
      default = "127.0.0.1";
      description = "Address Ollama binds to. Use 0.0.0.0 to expose on LAN/Tailscale.";
    };

    port = mkOption {
      type = port;
      default = 11434;
      description = "TCP port Ollama listens on.";
    };

    loadModels = mkOption {
      type = listOf str;
      default = [ ];
      example = [ "qwen2.5:7b" ];
      description = "Models to pull automatically on NixOS (via services.ollama.loadModels).";
    };

    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to allow incoming connections to Ollama in the system firewall (NixOS firewall / macOS Application Firewall).";
    };
  };
}

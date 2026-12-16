{
  ai,
  config,
  lib,
  self,
  ...
}:
let
  cfg = config.my.opencode;
  inherit (config.sops) secrets;
  # OpenCode resolves {file:...} at startup, so only secret paths reach the store.
  fileRef = secret: "{file:${secret.path}}";
in
{
  options.my.opencode.enable = lib.mkEnableOption "OpenCode";

  config = lib.mkIf cfg.enable {
    sops.secrets = {
      openrouter_api_key.sopsFile = "${self}/secrets/${config.my.name}/credentials/openrouter.yaml";
      gemini_api_key.sopsFile = "${self}/secrets/${config.my.name}/credentials/google-ai.yaml";
    };

    programs.opencode = {
      enable = true;
      mutableSettings = true;
      enableMcpIntegration = config.my.mcp.enable or false;
      inherit (ai) skills;
      # Written to the read-only home-manager.json layer loaded via OPENCODE_CONFIG.
      settings.provider = {
        google.options.apiKey = fileRef secrets.gemini_api_key;
        openrouter.options.apiKey = fileRef secrets.openrouter_api_key;
      };
    };
  };
}

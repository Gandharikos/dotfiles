{
  ai,
  config,
  lib,
  self,
  ...
}:
let
  cfg = config.my.pi;
  piConfigDir = lib.removePrefix "${config.home.homeDirectory}/" config.programs.pi-coding-agent.configDir;
in
{
  options.my.pi.enable = lib.mkEnableOption "Pi coding agent";

  config = lib.mkIf cfg.enable {
    # Pi reads it through auth.json: {"google": {"type": "api_key", "key": "!cat <path>"}}.
    sops.secrets.gemini_api_key.sopsFile = "${self}/secrets/${config.my.name}/credentials/google-ai.yaml";

    programs.pi-coding-agent = {
      enable = true;
      mutableSettings = true;
    };

    # The Pi module has no skills option. Link each skill directory whole so
    # relative links to sibling skills keep resolving inside the store.
    home.file = lib.mapAttrs' (
      name: source: lib.nameValuePair "${piConfigDir}/skills/${name}" { inherit source; }
    ) ai.skills;
  };
}

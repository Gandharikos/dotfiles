{
  ai,
  config,
  lib,
  pkgs,
  self,
  ...
}:
let
  cfg = config.my.agy;
  # Read the key at launch so it never enters the Nix store.
  geminiApiKey = config.sops.secrets.gemini_api_key.path;
  package = pkgs.writeShellApplication {
    name = "agy";
    inherit (pkgs.antigravity-cli) meta;
    derivationArgs = { inherit (pkgs.antigravity-cli) version; };
    text = ''
      if [ -r ${lib.escapeShellArg geminiApiKey} ]; then
        GEMINI_API_KEY="$(${lib.getExe' pkgs.coreutils "cat"} ${lib.escapeShellArg geminiApiKey})"
        export GEMINI_API_KEY
      fi
      exec ${lib.getExe pkgs.antigravity-cli} "$@"
    '';
  };
  # Session-only override back to the Google sign-in backend, e.g. to resume
  # conversations started before modelProvider = "gemini" (thought signatures
  # from one backend are rejected by the other).
  agyLogin = pkgs.writeShellApplication {
    name = "agy-login";
    text = ''
      exec ${lib.getExe pkgs.antigravity-cli} --settings '{"modelProvider":""}' "$@"
    '';
  };
in
{
  options.my.agy.enable = lib.mkEnableOption "agy";

  config = lib.mkIf cfg.enable {
    sops.secrets.gemini_api_key.sopsFile = "${self}/secrets/${config.my.name}/credentials/google-ai.yaml";

    programs.antigravity-cli = {
      enable = true;
      mutableSettings = true;
      enableMcpIntegration = config.my.mcp.enable or false;
      inherit (ai) skills;
      # The key is used only when settings.json sets modelProvider = "gemini".
      inherit package;
    };

    home.packages = [ agyLogin ];
  };
}

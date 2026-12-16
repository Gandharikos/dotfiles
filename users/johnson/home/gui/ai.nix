{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.lists) optionals;
  available = lib.meta.availableOn pkgs.stdenv.hostPlatform;
  claudeEnabled = config.my.claude-code.enable or false;
  codexEnabled = config.my.codex.enable or false;
in
{
  config = mkIf osConfig.dot.profiles.graphical.enable {
    home.packages =
      with pkgs;
      optionals (available llm-agents.orca) [ orca ]
      ++ optionals (claudeEnabled && available claude-desktop) [ claude-desktop ]
      ++ optionals (codexEnabled && available chatgpt) [ chatgpt ];
  };
}

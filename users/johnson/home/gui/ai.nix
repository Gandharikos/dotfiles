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
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  available = lib.meta.availableOn pkgs.stdenv.hostPlatform;
  claudeEnabled = config.my.claude-code.enable or false;
  codexEnabled = config.my.codex.enable or false;
  hermesEnabled = osConfig.dot.services.hermes-agent.enable or false;
in
{
  config = mkIf osConfig.dot.profiles.graphical.enable {
    home.packages =
      with pkgs;
      optionals (available llm-agents.orca) [ orca ]
      ++ optionals (claudeEnabled && available claude-desktop) [ claude-desktop ]
      ++ optionals (codexEnabled && available chatgpt) [ chatgpt ]
      ++ optionals (hermesEnabled && available hermes-desktop) [ hermes-desktop ];

    xdg.desktopEntries.hermes-desktop = mkIf (isLinux && hermesEnabled) {
      name = "Hermes Desktop";
      genericName = "AI agent desktop";
      comment = "Native Electron desktop shell for Hermes Agent";
      exec = "${lib.getExe pkgs.hermes-desktop}";
      icon = "${pkgs.hermes-desktop}/share/hermes-desktop/dist/hermes.png";
      terminal = false;
      categories = [
        "Development"
        "Utility"
      ];
    };
  };
}

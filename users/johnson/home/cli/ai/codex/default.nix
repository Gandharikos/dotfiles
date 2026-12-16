{
  ai,
  config,
  lib,
  ...
}:
let
  cfg = config.my.codex;
in
{
  options.my.codex.enable = lib.mkEnableOption "codex";

  config = lib.mkIf cfg.enable {
    programs.codex = {
      enable = true;
      mutableSettings = true;
      enableMcpIntegration = config.my.mcp.enable or false;
      inherit (ai) skills;
    };
  };
}

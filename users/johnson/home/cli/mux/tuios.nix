{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  cfg = config.my.tuios;
  inherit (osConfig.dot.keyboard.keys) j l;
  configFile = (pkgs.formats.toml { }).generate "tuios.toml" {
    keybindings = {
      preset = "tmux";
      leader_key = "ctrl+a";
      # Outside prefix mode, leave editor and shell shortcuts alone.
      lock = true;
      prefix_mode = {
        prefix_selection = [ "v" ];
        # The tmux preset uses v for Review; keep it on Copy Mode's former key.
        prefix_review = [ "[" ];
        split_horizontal = [ j ];
        split_vertical = [ l ];
      };
    };
  };
in
{
  options.my.tuios.enable = lib.mkEnableOption "TUIOS terminal workspace manager" // {
    default = config.my.mux.default == "tuios";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.tuios ];
    xdg.configFile."tuios/config.toml".source = configFile;
  };
}

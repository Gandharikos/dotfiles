{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf;
  cfg = config.my.herdr;
  herdr = lib.getExe pkgs.herdr;
  backend = pkgs.vimPlugins.smart-splits-backend-herdr.src;
  smartQuit = pkgs.writeShellApplication {
    name = "herdr-smart-quit";
    runtimeInputs = [
      pkgs.herdr
      pkgs.jq
    ];
    text = builtins.readFile (lib.dot.relativeToRoot "scripts/herdr-smart-quit.sh");
  };
in
{
  options.my.herdr = {
    enable = mkEnableOption "herdr terminal workspace manager for AI coding agents" // {
      default = config.my.mux.default == "herdr";
    };
  };

  config = mkIf cfg.enable {
    home = {
      packages = [
        pkgs.jq
        smartQuit
      ];
      activation.herdrSmartSplits = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run ${herdr} plugin link ${backend} --enabled >/dev/null
      '';
    };

    programs = {
      herdr = {
        enable = true;
        package = pkgs.herdr;
        settings = {
          onboarding = false;

          keys = {
            prefix = "ctrl+a";
            detach = "prefix+d";
            reload_config = "prefix+ctrl+r";
            settings = "prefix+comma";
            workspace_picker = "prefix+s";
            goto = "prefix+w";
            close_workspace = "prefix+shift+q";
            new_tab = "prefix+t";
            close_tab = "prefix+q";
            previous_tab = "prefix+[";
            next_tab = "prefix+]";
            move_tab_previous = "prefix+shift+[";
            move_tab_next = "prefix+shift+]";
            copy_mode = "prefix+esc";
            cycle_pane_previous = "prefix+minus";
            cycle_pane_next = [
              "prefix+p"
              "prefix+="
            ];
            toggle_sidebar = [
              "prefix+b"
              "prefix+slash"
            ];
            focus_pane_left = "prefix+left";
            focus_pane_down = "prefix+down";
            focus_pane_up = "prefix+up";
            focus_pane_right = "prefix+right";
            split_vertical = "prefix+${osConfig.dot.keyboard.keys.l}";
            split_horizontal = "prefix+${osConfig.dot.keyboard.keys.j}";
            command = with osConfig.dot.keyboard.keys; [
              {
                key = "ctrl+q";
                type = "shell";
                command = lib.getExe smartQuit;
                description = "smart quit (vim/herdr)";
              }
              {
                key = "ctrl+${h}";
                type = "plugin_action";
                command = "smart-splits-backend-herdr.left";
                description = "navigate left (neovim/herdr)";
              }
              {
                key = "ctrl+${j}";
                type = "plugin_action";
                command = "smart-splits-backend-herdr.down";
                description = "navigate down (neovim/herdr)";
              }
              {
                key = "ctrl+${k}";
                type = "plugin_action";
                command = "smart-splits-backend-herdr.up";
                description = "navigate up (neovim/herdr)";
              }
              {
                key = "ctrl+${l}";
                type = "plugin_action";
                command = "smart-splits-backend-herdr.right";
                description = "navigate right (neovim/herdr)";
              }
            ];
          };

          terminal = {
            shell_mode = "auto";
            new_cwd = "follow";
          };

          update = {
            channel = "stable";
            version_check = false;
            manifest_check = true;
          };

          ui = {
            mouse_capture = true;
            pane_borders = true;
            pane_gaps = true;
            toast = {
              delivery = "terminal";
            };
          };

          experimental = {
            pane_history = false;
          };
        };
      };
    };
  };
}

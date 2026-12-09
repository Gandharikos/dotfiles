{
  lib,
  pkgs,
  config,
  osConfig,
  ...
}:
let
  inherit (osConfig.dot.keyboard) keys;
  cfg = config.my.rex;
  prefix = "ctrl+a>";
  shiftKey = key: "shift+${lib.toLower key}";
  bind = key: action: ''rex.bind("${prefix}${key}", "${action}")'';
  bindSplit =
    key: direction: ''rex.bind("${prefix}${key}", "pane.split", { direction = "${direction}" })'';
  bindFocus =
    key: direction:
    ''rex.bind("ctrl+${key}", "smart_splits_focus", { direction = "${direction}", key = "ctrl+${key}" })'';
  bindResize =
    key: direction:
    ''rex.bind("alt+${key}", "smart_splits_resize", { direction = "${direction}", key = "alt+${key}" })'';
in
{
  options.my.rex = {
    enable = lib.mkEnableOption "Rex terminal multiplexer";
    service = {
      enable = lib.mkEnableOption "personal Rex server" // {
        default = pkgs.stdenv.hostPlatform.isLinux;
      };
      tailscale = {
        enable = lib.mkEnableOption "Rex server access over Tailscale";
        hostname = lib.mkOption {
          type = lib.types.str;
          default = "${osConfig.networking.hostName}-rex";
          description = "Tailnet hostname for the personal Rex server.";
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    programs.rex = {
      enable = true;
      config = ''
        ${bind "space" "client.palette.toggle"}
        rex.bind("ctrl+enter", "pane.split.auto")

        local smart_splits = dofile("${pkgs.vimPlugins.smart-splits-backend-rex}/rex/lua/smart-splits-rex/init.lua")
        smart_splits.setup({ resize_amount = 3 })

        local function focused_block_id()
          local view = assert(rex.session.view({}))
          for _, window in ipairs(view.windows or {}) do
            if window.window_id == view.active_window_id then
              return window.focused_block_id
            end
          end
        end

        rex.action{
          name = "smart_close_pane",
          title = "Close Pane (unless in Vim)",
          run = function(ctx)
            -- Treat failed detection as Vim: forwarding ctrl+q is safer than closing the pane.
            local is_vim = smart_splits.is_vim(ctx) ~= false
            if focused_block_id() ~= ctx.block_id then
              error("smart-close: focused pane changed; retry the key", 0)
            end
            if is_vim then
              rex.client.queue("pane.send_key", { key = "ctrl+q" })
            else
              rex.client.queue("pane.close")
            end
          end,
        }
        rex.bind("ctrl+q", "smart_close_pane")

        ${bind "v" "pane.copy_mode.enter"}

        ${bind "f" "client.find.open"}

        rex.bind("${prefix}p", "client.mode.enter", { name = "prompt" })
        rex.bind("prompt/${keys.j}", "client.prompt.next")
        rex.bind("prompt/${keys.k}", "client.prompt.previous")
        rex.bind("prompt/escape", "client.mode.exit")

        -- Tmux prefix: Ctrl+A. Press it twice to send Ctrl+A to the terminal.
        rex.bind("${prefix}ctrl+a", "pane.send_key", { key = "ctrl+a" })
        ${bind "ctrl+r" "client.config.reload"}

        ${bind "t" "client.tab.new"}
        for index = 1, 9 do
          rex.bind("${prefix}" .. index, "client.tab.goto", { index = index })
        end
        ${bind "shift+g" "pane.go_to_directory"}
        ${bind "q" "client.tab.close"}
        ${bind "shift+q" "session.close"}
        ${bind keys.u "session.undo_close"}
        ${bind "[" "client.tab.previous"}
        ${bind "]" "client.tab.next"}
        ${bind "shift+[" "client.tab.move.backward"}
        ${bind "shift+]" "client.tab.move.forward"}
        ${bind "s" "session.switch"}
        ${bind "shift+s" "session.new"}
        ${bind "r" "session.refresh"}
        ${bind "tab" "session.previous"}
        ${bind "shift+tab" "session.next"}
        ${bind "z" "pane.zoom"}
        ${bind "x" "pane.close"}
        -- Vim-style "only": keys.o follows the layout so Colemak does not collide with split/move right.
        ${bind keys.o "pane.close_others"}
        ${bind (shiftKey keys.O) "client.tab.close_others"}
        ${bind "-" "pane.focus_previous"}
        ${bind "=" "pane.focus_next"}
        ${bind "b" "pane.balance"}
        ${bind "enter" "pane.float"}
        ${bind "shift+enter" "pane.new_floating"}
        ${bind "m" "pane.minimize_floating"}
        ${bind "shift+m" "pane.minimize_all_floating"}
        ${bind "/" "client.sidebar.toggle"}
        ${bind "." "client.sidebar.activity.toggle"}

        ${bindSplit keys.h "left"}
        ${bindSplit keys.j "down"}
        ${bindSplit keys.k "up"}
        ${bindSplit keys.l "right"}

        ${bindFocus keys.h "left"}
        ${bindFocus keys.j "down"}
        ${bindFocus keys.k "up"}
        ${bindFocus keys.l "right"}

        ${bindResize keys.h "left"}
        ${bindResize keys.j "down"}
        ${bindResize keys.k "up"}
        ${bindResize keys.l "right"}

        ${bind (shiftKey keys.H) "pane.move.left"}
        ${bind (shiftKey keys.J) "pane.move.down"}
        ${bind (shiftKey keys.K) "pane.move.up"}
        ${bind (shiftKey keys.L) "pane.move.right"}

        ${bind "left" "pane.focus.left"}
        ${bind "down" "pane.focus.down"}
        ${bind "up" "pane.focus.up"}
        ${bind "right" "pane.focus.right"}

        -- Program resume rules.
        -- `pi` already has a built-in Rex trust rule and native OSC 7577 support.
        rex.set("resume.trust.lazygit", {
          command = { "lazygit" },
          detect = true,
        })

        -- Neovim reports its persistence.nvim session via OSC 7577 (see config/nvim/lua/config/autocmds.lua).
        rex.set("resume.trust.nvim", {
          command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
        })

        -- agy reports its exact conversationId via OSC 7577 (see users/johnson/home/cli/ai/agy/default.nix).
        rex.set("resume.trust.agy", {
          command = { "agy", "--conversation", rex.match.uuid },
          flags = {
            ["--model"] = { "keep", values = 1 },
            ["--effort"] = { "keep", values = 1 },
            ["--mode"] = { "keep", values = 1 },
            ["--agent"] = { "keep", values = 1 },
            ["--dangerously-skip-permissions"] = "keep",
            ["--sandbox"] = "keep",
          },
        })
      '';
    };

    # The Rex app owns the server on macOS; Linux uses a personal user service.
    services.rex = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      inherit (cfg.service) enable;
      tailscale = {
        inherit (cfg.service.tailscale) enable hostname;
      };
    };
  };
}

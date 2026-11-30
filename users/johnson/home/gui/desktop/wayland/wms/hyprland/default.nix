{
  lib,
  config,
  osConfig,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib.generators) toLua;
  inherit (lib.meta) getExe getExe';
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkForce mkIf;
  inherit (lib.dot)
    relativeToConfig
    withUWSM
    withUWSM'
    ;
  inherit (config.my.gui) desktop;
  cfg = desktop.hyprland;
  dynamicCursors = pkgs.hyprlandPlugins.hypr-dynamic-cursors;
  terminal = config.my.gui.terminal.exec;
  browser = config.my.gui.browser.exec;
  fileManager = config.my.gui.fileManager.exec;
  key = osConfig.dot.keyboard.keys;
  monitorToLua = monitor: {
    output = monitor.name;
    mode = monitor.resolution;
    inherit (monitor) position;
    inherit (monitor) scale;
  };
  lang = "eng+chi_sim+chi_tra";
  noctaliaEnabled = config.programs.noctalia.enable or false;
  dmsEnabled = config.programs.dank-material-shell.enable or false;
  dmsExe = getExe' inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.default "dms";
  shellBackend =
    if desktop.shell.default == "noctalia" && noctaliaEnabled then
      "noctalia"
    else if desktop.shell.default == "dank-material-shell" && dmsEnabled then
      "dank-material-shell"
    else
      "none";
  launcherBackend =
    if desktop.launcher.default == "shell" && shellBackend == "none" then
      "none"
    else
      desktop.launcher.default;
  shotBackend =
    if desktop.shot.default == null then
      "none"
    else if desktop.shot.default == "shell" && shellBackend == "none" then
      "none"
    else
      desktop.shot.default;
  app = exe: args: lib.escapeShellArgs (withUWSM pkgs exe args);
  script = name: text: lib.escapeShellArgs (withUWSM' pkgs name text);
  watchClipboard =
    type:
    app (getExe' pkgs.wl-clipboard "wl-paste") [
      "--type"
      type
      "--watch"
      (getExe pkgs.cliphist)
      "store"
    ];
  wl-ocr = script "wl-ocr" ''
    ${getExe pkgs.grim} -g "$(${getExe pkgs.slurp})" - | ${getExe pkgs.tesseract} ${lang} - - | ${getExe' pkgs.wl-clipboard "wl-copy"}
  '';
  screenshotRegion = script "wayland-region-shot" ''
    ${getExe pkgs.grim} -g "$(${getExe pkgs.slurp})" - | ${getExe pkgs.satty} --filename -
  '';
  keyboardBacklightToggle = script "keyboard-backlight-toggle" ''
    current=$(${getExe pkgs.brightnessctl} --device="*::kbd_backlight" get)
    if [ "$current" -eq 0 ]; then
      ${getExe pkgs.brightnessctl} --device="*::kbd_backlight" set 100%
    else
      ${getExe pkgs.brightnessctl} --device="*::kbd_backlight" set 0
    fi
  '';
  hasNixpornTheme = osConfig ? nixporn && osConfig.nixporn ? palette;
  theme = lib.optionalAttrs hasNixpornTheme (
    let
      inherit (osConfig.nixporn) palette;
      inherit (palette) ansi;
      colorscheme = osConfig.nixporn.colorschemes.${osConfig.nixporn.colorscheme};
      accentName = colorscheme.accent or "blue";
      accent = if builtins.hasAttr accentName palette then palette.${accentName} else ansi.blue;
      hex = color: lib.removePrefix "#" color;
      rgb = color: "rgb(${hex color})";
      rgba = color: alpha: "rgba(${hex color}${alpha})";
    in
    {
      active_border = rgb accent;
      inactive_border = rgb ansi.bright_black;
      group_active = rgb accent;
      group_inactive = rgb ansi.black;
      group_locked_active = rgb ansi.cyan;
      group_text = rgb ansi.fg;
      background = rgb ansi.bg;
      shadow = rgba ansi.bg "99";
    }
  );
  generated = {
    mod = desktop.modKey;
    workspaces = desktop.workspace.number;
    inherit theme;
    backends = {
      launcher = launcherBackend;
      shell = shellBackend;
      shot = shotBackend;
    };
    keys = {
      inherit (key)
        I
        N
        h
        j
        k
        l
        e
        ;
    };
    commands = {
      inherit terminal;
      inherit browser;
      file_manager = fileManager;
      ocr = wl-ocr;
      screenshot_region = screenshotRegion;
      keyboard_backlight_toggle = keyboardBacklightToggle;
      playerctl = app (getExe pkgs.playerctl) [ ];
      wpctl = app (getExe' pkgs.wireplumber "wpctl") [ ];
      brightnessctl = app (getExe pkgs.brightnessctl) [ ];
      noctalia = app (getExe config.programs.noctalia.package) [ "msg" ];
      dms = app dmsExe [ ];
      dms_ipc = app dmsExe [
        "ipc"
        "call"
      ];
      vicinae = app (getExe config.programs.vicinae.package) [ ];
      hyprshot = app (getExe pkgs.hyprshot) [ ];
      grimblast = app (getExe pkgs.grimblast) [ ];
      satty = app (getExe pkgs.satty) [ ];
    };
    startup = [
      (watchClipboard "text")
      (watchClipboard "image")
    ];
    monitors = builtins.map monitorToLua osConfig.dot.device.monitors;
    plugins = {
      dynamic_cursors = "${dynamicCursors}/lib/libhypr-dynamic-cursors.so";
    };
  };
in
{
  options.my.gui.desktop.hyprland = {
    enable = mkEnableOption "Enable Hyprland" // {
      default = osConfig.dot.gui.session.wayland.enable && osConfig.dot.gui.session.manager == "hyprland";
      internal = true;
      readOnly = true;
    };
  };

  config = mkIf cfg.enable {
    home.packages = [ pkgs.lua5_4 ];

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      configType = "lua";
      settings = mkForce { };
      xwayland.enable = true;
      # UWSM owns the graphical session lifecycle and environment import.
      systemd.enable = false;
      extraConfig = builtins.readFile (relativeToConfig "hypr/hyprland.lua");
      extraLuaFiles = {
        generated = ''
          -- Generated by Home Manager. Edit config/hypr/hyprland.lua for static config.
          return ${toLua { } generated}
        '';
        "hypr.appearance" = relativeToConfig "hypr/hypr/appearance.lua";
        "hypr.binds" = relativeToConfig "hypr/hypr/binds.lua";
        "hypr.core" = relativeToConfig "hypr/hypr/core.lua";
        "hypr.input" = relativeToConfig "hypr/hypr/input.lua";
        "hypr.lib" = relativeToConfig "hypr/hypr/lib.lua";
        "hypr.rules" = relativeToConfig "hypr/hypr/rules.lua";
        "hypr.startup" = relativeToConfig "hypr/hypr/startup.lua";
        "plugins.dynamic-cursors" = relativeToConfig "hypr/plugins/dynamic-cursors.lua";
      };
    };
  };
}

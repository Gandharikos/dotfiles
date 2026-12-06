# Pure unit tests for `lib.dot` helpers.
{ lib }:
let
  inherit (lib) dot;
  argvEval =
    value:
    (lib.evalModules {
      modules = [
        {
          options.cmd = lib.mkOption {
            type = dot.types.argv;
            default = [ ];
          };
          config.cmd = value;
        }
      ];
    }).config.cmd;
in
{
  deepMergeRecursesAndDeduplicatesLists =
    let
      merged = dot.deepMerge [
        {
          a.x = 1;
          b = [
            1
            2
          ];
          c = "first";
        }
        {
          a.y = 2;
          b = [
            2
            3
          ];
          c = "second";
        }
      ];
    in
    assert
      merged == {
        a = {
          x = 1;
          y = 2;
        };
        b = [
          1
          2
          3
        ];
        c = "second";
      };
    true;

  attrsMergeHookMergesDefinitions =
    let
      merged =
        dot.types.attrs.merge
          [ "example" ]
          [
            { value.a = 1; }
            { value.b = 2; }
          ];
    in
    assert
      merged == {
        a = 1;
        b = 2;
      };
    true;

  vec2FormatsCoordinates =
    assert dot.vec2 1920 1080 == "1920 1080";
    assert dot.vec2 0 0 == "0 0";
    true;

  relativePathsMatch =
    assert dot.relativeToConfig "nvim/init.lua" == dot.getFile "config/nvim/init.lua";
    assert dot.relativeToRoot "flake.nix" == dot.getFile "flake.nix";
    true;

  sourceLuaMapsBasename =
    let
      mapped = dot.sourceLua "lang/rust.lua";
    in
    assert mapped ? "nvim/lua/plugins/rust.lua";
    assert
      mapped."nvim/lua/plugins/rust.lua".source
      == dot.relativeToConfig "nvim/lua/plugins/extras/lang/rust.lua";
    true;

  scanPathsFindsSiblingNixFilesOnly =
    let
      found = dot.scanPaths ../lib;
      names = map builtins.baseNameOf found;
    in
    assert !(builtins.elem "default.nix" names);
    assert builtins.elem "core.nix" names;
    assert builtins.elem "paths.nix" names;
    true;

  mkGatusEndpointFormatsUrl =
    let
      endpoint = dot.mkGatusEndpoint "demo" {
        scheme = "http";
        host = "127.0.0.1";
        port = 8080;
      };
    in
    assert endpoint.name == "demo";
    assert endpoint.url == "http://127.0.0.1:8080";
    assert endpoint.interval == "1m";
    assert endpoint.conditions == [ "[STATUS] < 500" ];
    true;

  mkWorkspacesHandlesTenthKey =
    let
      bindings = dot.mkWorkspaces [ "go" ] (
        cmd: key: ws:
        "${cmd}:${key}:${ws}"
      ) 10;
    in
    assert builtins.length bindings == 10;
    assert builtins.head bindings == "go:1:1";
    assert lib.last bindings == "go:0:10";
    true;

  mkAerospaceWorkspacesCreatesSwitchAndMove =
    let
      ws = dot.mkAerospaceWorkspaces "alt" 2;
    in
    assert ws.alt-1 == "workspace 1";
    assert ws.alt-shift-1 == "move-node-to-workspace 1";
    assert ws.alt-2 == "workspace 2";
    assert ws.alt-shift-2 == "move-node-to-workspace 2";
    true;

  mkOmniwmWorkspacesClampsRange =
    let
      capped = dot.mkOmniwmWorkspaces "Alt" 15;
      negative = dot.mkOmniwmWorkspaces "Alt" (-3);
    in
    assert builtins.length capped == 18;
    assert
      builtins.head capped == {
        id = "switchWorkspace.0";
        binding = "Alt+1";
      };
    assert
      lib.last capped == {
        id = "moveToWorkspace.8";
        binding = "Alt+Shift+9";
      };
    assert negative == [ ];
    true;

  argvTypeAcceptsSingleProgramOrListAndRejectsSpaces =
    assert argvEval "alacritty" == [ "alacritty" ];
    assert
      argvEval [
        "mpv"
        "two words.mp4"
      ] == [
        "mpv"
        "two words.mp4"
      ];
    assert !(builtins.tryEval (argvEval "mpv --fullscreen")).success;
    true;

  hardwareHelpersEvaluateCorrectly =
    assert dot.isx86Linux {
      stdenv.hostPlatform = {
        isLinux = true;
        isx86 = true;
      };
    };
    assert
      !(dot.isx86Linux {
        stdenv.hostPlatform = {
          isLinux = false;
          isx86 = true;
        };
      });
    assert
      (dot.primaryMonitor {
        dot.device.monitors = [
          { name = "DP-1"; }
          { name = "HDMI-1"; }
        ];
      }).name == "DP-1";
    true;
}

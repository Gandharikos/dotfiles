{
  inputs,
  lib,
  pkgs,
  yt-dlp,
  nodejs,
  ...
}:
inputs.nix-wrapper-modules.wrappers.yt-dlp.wrap {
  inherit pkgs;
  package = lib.mkForce (yt-dlp.override { jsRuntime = nodejs; });
  settings.js-runtimes = "node";
}

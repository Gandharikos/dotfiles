{ lib, pkgs, ... }:
{
  imports = lib.dot.scanPaths ./.;

  home.packages = with pkgs; [
    cursor-agent
    llm-agents.zaly
  ];
}

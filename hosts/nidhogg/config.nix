{ inputs, config, ... }:
{
  imports = [ inputs.wsl.nixosModules.default ];

  dot.primaryUser = "johnson";

  wsl = {
    enable = true;
    defaultUser = config.dot.primaryUser;
    startMenuLaunchers = true;
    wslConf = {
      automount.root = "/mnt";
      interop.appendWindowsPath = false;
      network.generateHosts = false;
    };
    interop = {
      includePath = false;
      register = true;
    };
    # Requires Docker Desktop on the Windows host.
    docker-desktop.enable = config.dot.profiles.graphical.enable;
  };
}

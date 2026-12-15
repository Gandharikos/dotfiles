{ pkgs, ... }:
{
  environment.systemPackages = [ pkgs.dot.krd ];

  dot = {
    primaryUser = "johnson";
    networking.tailscale = {
      role = "subnet-router";
      # Heimdall owns general DNS during the scoped IPv4 gateway trial.
      acceptDns = false;
      advertiseRoutes = [ "192.168.8.0/24" ];
    };
    keyboard = {
      layout = "qwerty";
      backend = "karabiner";
    };
    services = {
      karabiner.devices = [
        {
          vendorId = 1278;
          productId = 33;
        }
      ];
      ollama = {
        enable = true;
        host = "0.0.0.0";
        openFirewall = true;
      };
    };
  };

  nixporn.colorscheme = "tokyonight";
}

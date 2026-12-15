{
  dot = {
    primaryUser = "johnson";
    profiles.laptop.enable = true;
    # Heimdall owns general DNS during the scoped IPv4 gateway trial.
    networking.tailscale.acceptDns = false;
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
      ollama.enable = true;
    };
    users.johnson.home.my.gui = {
      terminal = {
        default = "rex";
        size = 14;
      };
      browser.default = "google-chrome";
    };
  };

  nixporn.transparent = true;
}

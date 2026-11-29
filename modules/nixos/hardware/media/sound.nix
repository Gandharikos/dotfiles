{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib) mkIf;
  inherit (lib.dot) isx86Linux;
in
{
  config = mkIf config.dot.profiles.graphical.enable {
    # no thanks lol
    services.pulseaudio.enable = lib.mkForce false;

    # Allows PipeWire to request realtime scheduling for low-latency audio.
    security.rtkit.enable = lib.mkForce config.services.pipewire.enable;

    # JACK applications opt in via pw-jack instead of a global LD_LIBRARY_PATH.
    environment.systemPackages = [ config.services.pipewire.package.jack ];

    # pipewire is newer and just better
    services.pipewire = {
      enable = true;

      audio.enable = true;
      pulse.enable = true;

      alsa = {
        enable = true;
        support32Bit = isx86Linux pkgs;
      };

      extraLadspaPackages = [ pkgs.rnnoise-plugin ];

      extraConfig.pipewire = {
        "10-loopback" = {
          "context.modules" = [
            {
              name = "libpipewire-module-loopback";
              args = {
                "node.description" = "playback loop";
                "audio.position" = [
                  "FL"
                  "FR"
                ];

                "capture.props" = {
                  "node.name" = "playback_sink";
                  "node.description" = "playback-sink";
                  "media.class" = "Audio/Sink";
                };

                "playback.props" = {
                  "node.name" = "playback_sink.output";
                  "node.description" = "playback-sink-output";
                  "media.class" = "Audio/Source";
                  "node.passive" = true;
                };
              };
            }
          ];
        };
      };
    };
  };
}

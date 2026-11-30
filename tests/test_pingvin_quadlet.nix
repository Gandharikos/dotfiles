let
  flake = builtins.getFlake (toString ../.);
  # Exercise Freyr's actual Quadlet, substituting only a locally built image.
  host = flake.nixosConfigurations.freyr.extendModules {
    modules = [ { dot.selfhosted.services.pingvinShare.image = "localhost/quadlet-fixture:1"; } ];
  };
  inherit (host) config pkgs;
  cfg = config.dot.selfhosted.services.pingvinShare;
  unit = pkgs.lib.findFirst (p: p.name == "pingvin-share-quadlet-unit") null config.systemd.packages;
  image = pkgs.dockerTools.buildLayeredImage {
    name = "localhost/quadlet-fixture";
    tag = "1";
    contents = [ pkgs.busybox ];
    config.Cmd = [
      "/bin/sh"
      "-ec"
      "httpd -p 3333 -h /opt/app/backend/data; exec httpd -f -p 8080 -h /opt/app/backend/data"
    ];
  };
in
assert !(config.virtualisation.oci-containers.containers ? pingvin-share);
pkgs.testers.runNixOSTest {
  name = "pingvin-quadlet";
  nodes.machine = {
    virtualisation.podman.enable = true;
    security.apparmor = {
      enable = true;
      includes."tunables/global" = ''
        include "${pkgs.apparmor-profiles}/etc/apparmor.d/tunables/global"
      '';
      policies.freyr-container = {
        path = ../hosts/freyr/container.apparmor;
        state = "enforce";
      };
    };
    systemd.packages = [ unit ];
    systemd.services = {
      podman-pingvin-share = {
        inherit (config.systemd.services.podman-pingvin-share)
          overrideStrategy
          wantedBy
          requires
          after
          path
          ;
      };
      pingvin-share-storage = {
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          mkdir -p ${cfg.dataDir}/{data,images}
          echo quadlet-ok > ${cfg.dataDir}/data/status
          touch ${cfg.dataDir}/config.yaml
          ${pkgs.podman}/bin/podman load -i ${image}
        '';
      };
    };
  };
  testScript = ''
    machine.start()
    machine.wait_for_unit("podman-pingvin-share.service")
    for port in (${toString cfg.port}, ${toString cfg.backendPort}):
        machine.wait_until_succeeds(f"curl -fsS http://127.0.0.1:{port}/status | grep -qx quadlet-ok")
    machine.succeed("podman exec pingvin-share grep -q 'freyr-container (enforce)' /proc/self/attr/current")
    machine.succeed("podman exec pingvin-share grep -Eq '^NoNewPrivs:[[:space:]]+1' /proc/self/status")
    machine.fail("podman exec pingvin-share sh -c 'echo bad > /opt/app/config.yaml'")
    machine.succeed("podman exec pingvin-share touch /opt/app/backend/data/preserved")
    machine.succeed("systemctl restart podman-pingvin-share.service")
    machine.succeed("podman exec pingvin-share test -f /opt/app/backend/data/preserved")
  '';
}

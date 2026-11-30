{ inputs, lib, ... }:
{
  imports = [ inputs.microvm.nixosModules.microvm ];

  # Only SSH identity persists; the rest of the guest remains stateless.
  services.openssh = {
    generateHostKeys = false;
    hostKeys = lib.mkForce [
      {
        path = "/var/lib/ssh-host-keys/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
  };

  microvm = {
    hypervisor = "qemu";
    vcpu = 2;
    mem = 2560;
    machineId = "356f873d-454c-4afc-bc92-a499bce5d4ed";
    socket = null;

    interfaces = [
      {
        type = "user";
        id = "loki";
        mac = "02:00:00:00:00:01";
      }
    ];

    forwardPorts = [
      {
        from = "host";
        host = {
          address = "127.0.0.1";
          port = 10022;
        };
        guest.port = 22;
      }
    ];

    volumes = [
      {
        image = "ssh-host-keys.img";
        mountPoint = "/var/lib/ssh-host-keys";
        size = 32;
        # Provision from the existing SOPS escrow before starting Loki.
        autoCreate = false;
      }
    ];

    shares = [
      {
        proto = "9p";
        tag = "ro-store";
        source = "/nix/store";
        mountPoint = "/nix/.ro-store";
        readOnly = true;
      }
    ];
  };
}

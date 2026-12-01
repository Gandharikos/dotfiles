# Evaluation only: do not start, stop, or migrate the MicroVM.
let
  flake = builtins.getFlake ("git+file://" + toString ../.);
  systems = flake.nixosConfigurations;
  loki = systems.loki.config;
  ymir = systems.ymir.config;
  ssh = ymir.home-manager.users.johnson.programs.ssh.settings;
  metadata = import ../hosts/loki/default.nix;
  rejectsProfileConflict =
    host: profiles: message:
    let
      candidate = host.extendModules { modules = [ { dot.profiles = profiles; } ]; };
    in
    builtins.any (a: !a.assertion && a.message == message) candidate.config.assertions;
in
{
  gardenHardwareLogin =
    let
      keys = map (name: builtins.readFile (../secrets/johnson/core/keys + "/id_${name}.pub")) [
        "aegis"
        "janus"
        "mimir"
      ];
      managed = (builtins.removeAttrs systems [ "installer" ]) // flake.darwinConfigurations;
    in
    assert builtins.all (
      v:
      map systems.ymir.lib.trim v.config.users.users.johnson.openssh.authorizedKeys.keys
      == map systems.ymir.lib.trim keys
    ) (builtins.attrValues managed);
    true;
  sshIdentityBoundaries =
    let
      linux = builtins.removeAttrs systems [ "installer" ];
      managed = linux // flake.darwinConfigurations;
      checkClient =
        v:
        let
          hm = v.config.home-manager.users.johnson or { };
          settings = hm.programs.ssh.settings or { };
        in
        !(hm.services.gpg-agent.enableSshSupport or false)
        && builtins.all (
          s:
          !(builtins.elem (s.data.ForwardAgent or false) [
            true
            "yes"
          ])
        ) (builtins.attrValues settings);
    in
    assert builtins.all checkClient (builtins.attrValues managed);
    assert builtins.all (
      v:
      v.config.users.users.root.openssh.authorizedKeys.keys == [ ]
      && v.config.services.openssh.settings.PermitRootLogin == "no"
      && !v.config.programs.gnupg.agent.enableSSHSupport
    ) (builtins.attrValues linux);
    assert ssh.ymir.data ? RemoteForward && !(ssh.ymir.data ? IdentityAgent);
    assert ymir.home-manager.users.johnson.services.gpg-agent.enableExtraSocket;
    true;
  athenaDeployPreflight =
    let
      c = systems.athena.config;
      lib = systems.athena.lib;
      user = c.users.users.deploy;
      keys = user.openssh.authorizedKeys.keys;
      allowed = c.services.openssh.settings.AllowUsers;
    in
    assert user.isSystemUser && user.group == "deploy" && user.extraGroups == [ ];
    assert builtins.elem "deploy" allowed && builtins.elem "johnson" allowed;
    assert builtins.length keys == 1 && user.openssh.authorizedKeys.keyFiles == [ ];
    assert
      builtins.match ''restrict,command="/nix/store/[a-z0-9]+-athena-deploy-preflight" ssh-ed25519 [^ ]+ .*'' (
        lib.trim (builtins.head keys)
      ) != null;
    assert !(builtins.elem "deploy" c.nix.settings.trusted-users);
    assert builtins.all (v: !(v.config.users.users ? deploy)) (
      builtins.attrValues (builtins.removeAttrs systems [ "athena" ])
    );
    true;
  kanidmProvisioning =
    let
      c = systems.freyr.config;
      provision = c.services.kanidm.provision;
      units = c.systemd.services;
      server = units.kanidm;
      generators = {
        copyparty = "copyparty-oauth2-secrets";
        dawarich = "dawarich-oauth2-secrets";
        fava = "fava-oauth2-secrets";
        grafana = "grafana-secret-key";
        immich = "immich-oauth2-secrets";
        paperless = "paperless-oauth2-secrets";
        pingvin-share = "pingvin-share-oidc-secret";
        seafile = "seafile-oidc-secret";
      };
      readyBeforeProvisioning =
        client:
        let
          producer = generators.${client};
          unit = producer + ".service";
        in
        provision.systems.oauth2.${client}.basicSecretFile != null
        && (builtins.elem unit server.after || builtins.elem "kanidm.service" units.${producer}.before)
        && (
          builtins.elem unit server.requires || builtins.elem "kanidm.service" units.${producer}.requiredBy
        );
      clientsWait = unit: builtins.elem unit server.before && builtins.elem unit server.requiredBy;
    in
    assert provision.enable && server.serviceConfig ? ExecStartPost;
    assert provision.adminPasswordFile == null && provision.idmAdminPasswordFile == null;
    assert !(c.sops.secrets ? kanidm-admin-password || c.sops.secrets ? kanidm-idm-admin-password);
    assert !(units ? kanidm-oauth2-provision);
    assert builtins.all readyBeforeProvisioning (builtins.attrNames generators);
    assert builtins.all clientsWait [
      "dawarich.target"
      "dawarich-init-db.service"
      "dawarich-web.service"
      "immich-server.service"
      "oauth2-proxy-copyparty.service"
      "oauth2-proxy-fava.service"
      "paperless-web.service"
      "paperless-kanidm-admin.service"
      "podman-pingvin-share.service"
      "podman-seafile.service"
    ];
    true;
  homeDecryption =
    let
      check =
        v:
        let
          c = v.config;
          hm = c.home-manager.users.johnson or null;
          identity = c.sops.secrets.johnson-home-age or null;
        in
        if hm == null || hm.sops.secrets == { } then
          identity == null
        else
          identity != null
          && identity.owner == "johnson"
          && identity.mode == "0400"
          && builtins.baseNameOf identity.sopsFile == "${c.networking.hostName}.yaml"
          && builtins.pathExists identity.sopsFile
          && hm.sops.age.keyFile == identity.path
          && hm.sops.age.sshKeyPaths == [ ];
    in
    assert builtins.all check (
      builtins.attrValues ((builtins.removeAttrs systems [ "installer" ]) // flake.darwinConfigurations)
    );
    true;
  cloudImpliesServerAndHeadless =
    assert builtins.all
      (
        host:
        let
          p = host.config.dot.profiles;
        in
        p.cloud.enable && p.server.enable && p.headless.enable && !p.graphical.enable
      )
      [
        systems.athena
        systems.freyr
      ];
    true;
  profileConflictsRejected =
    assert rejectsProfileConflict systems.freyr {
      server.enable = false;
    } "dot.profiles.cloud.enable requires dot.profiles.server.enable.";
    assert rejectsProfileConflict systems.freyr {
      headless.enable = false;
    } "dot.profiles.cloud.enable requires dot.profiles.headless.enable.";
    assert rejectsProfileConflict systems.ymir {
      graphical.enable = false;
    } "dot.profiles.gaming.enable requires dot.profiles.graphical.enable.";
    assert rejectsProfileConflict systems.sigurd {
      selfhosted.enable = true;
      server.enable = false;
    } "dot.profiles.selfhosted.enable requires dot.profiles.server.enable.";
    true;
  lokiReplacesMimir =
    assert !(systems ? mimir);
    assert loki.networking.hostName == "loki";
    assert loki.dot.profiles.microvm.enable && loki.dot.profiles.headless.enable;
    assert !loki.dot.profiles.laptop.enable && loki.time.timeZone == null;
    assert
      !(
        systems.freyr.config.dot.profiles.microvm.enable
        || systems.athena.config.dot.profiles.microvm.enable
      );
    assert !(metadata.deployable or false);
    assert !(builtins.pathExists ../hosts/loki/hardware-configuration.nix);
    assert loki.sops.secrets == { };
    true;
  vmIdentityPreserved =
    assert loki.microvm.hypervisor == "qemu";
    assert loki.microvm.vcpu == 2 && loki.microvm.mem == 2560;
    assert loki.microvm.machineId == "356f873d-454c-4afc-bc92-a499bce5d4ed";
    assert loki.microvm.socket == null;
    assert
      map (i: { inherit (i) type id mac; }) loki.microvm.interfaces == [
        {
          type = "user";
          id = "loki";
          mac = "02:00:00:00:00:01";
        }
      ];
    assert builtins.length loki.microvm.forwardPorts == 1;
    assert
      (builtins.head loki.microvm.forwardPorts).host == {
        address = "127.0.0.1";
        port = 10022;
      };
    assert (builtins.head loki.microvm.forwardPorts).guest.port == 22;
    true;
  parentAndSshRenamed =
    assert ymir.microvm.vms ? loki;
    assert !(ymir.microvm.vms ? mimir);
    assert !ymir.microvm.vms.loki.autostart;
    assert ymir.microvm.vms.loki.evaluatedConfig.config.networking.hostName == "loki";
    assert ymir.systemd.services."microvm@loki".serviceConfig.ExecStop == "";
    assert !(ymir.systemd.services ? "microvm@mimir");
    assert ssh.loki.data.HostName == "localhost" && ssh.loki.data.Port == 10022;
    assert ssh.loki.data.User == "johnson";
    assert ssh.loki.data.StrictHostKeyChecking == "ask";
    assert ssh.loki.data.GlobalKnownHostsFile == "none" && ssh.loki.data.UpdateHostKeys == false;
    assert builtins.baseNameOf ssh.loki.data.UserKnownHostsFile == "known_hosts_loki";
    assert loki.services.openssh.generateHostKeys;
    assert loki.microvm.volumes == [ ];
    assert !(ssh ? mimir);
    true;
}
